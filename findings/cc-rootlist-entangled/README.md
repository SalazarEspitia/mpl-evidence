# An entangled push into a finished concurrent collection's root list, against its free

**Upstream (MPLLang/mpl):** [issue 281](https://github.com/MPLLang/mpl/issues/281). **Fork PR (SalazarEspitia/mpl):**
[PR 79](https://github.com/SalazarEspitia/mpl/pull/79) (branch `fix-cc-stack-lifetime`). Issue 281's own reproducer,
for the stolen child's path, is [`write-barrier-cc-rootlist/`](../write-barrier-cc-rootlist/).

**Run:** `./ev run cc-rootlist-entangled` (or `./run.sh` here). It builds the two compilers below if they aren't
built yet, runs the program in five modes, then prints the table and writes it to `out/results.md`.

**Claim.** A write barrier on another processor, in a task that reached a heap through entanglement, can push the
overwritten value into the heap's concurrent collection (CC) root list while the heap's owner merges the finished
collection and frees that list: a segfault in the push (`pthread_mutex_lock` or `HM_storeInChunkListWithPurpose`
under `Assignable_writeBarrier`). Fork PR 79 closes the list under each bag's lock, so a later push is refused, and
retires it through the heap records' epoch-based reclamation, so it is freed only once no barrier can still hold
it.

**How it happens** (lines at 1928961be). The barrier pushes when the heap's `ccstate` isn't `CC_UNREG`
(`assign.c:144-154`, `HM_HH_addRootForCollector` -> `CC_addToStack` -> `CC_stack_push`). When the collection has
finished (`CC_DONE`), the owner's next `GC_collect` at that depth merges it (`mergeCompletedCCs`,
`hierarchical-heap.c:844`), which frees the list with `CC_freeStack` (`concurrent-collection.c:107`): no lock, and
nothing makes a pusher on another processor finish first. Fork PR 44 (upstream PR 292, in `main` since 2026-12-21) keeps
that merge from running under a stolen child; an entangled writer is not a child, so it still meets the free.

**The probe** (fork branch `probe-cc-join`, test only, not for merging). The path needs a finished collection on a
heap that another processor is writing into, at the moment of a merge, which is rare. With `MPL_CCJ_DEPTH=D`, the
probe makes every registration skip except the first at depth D+1, holds that collection open until a barrier has
pushed into the joined parent's list (`MPL_CCJ_WANT=other`: a push from another processor; at most
`MPL_CCJ_HOLD_MS`), and prints its counts at exit. `MPL_CCJ_UAF=1` makes the first such push wait, after its NULL
test, until the merge reaches the free (the probe's hook runs just before `CC_freeStack`, or before PR 79's
`CC_retireStack`). Branch `probe-cc-join-pr79` is the probe merged with fork PR 79; the merge keeps the probe's
hooks and PR 79's single read of the list.

**The program.** `ccjoin.sml`: `ccjoin same` has the main thread overwrite its own array right after a join;
`ccjoin other` has task A publish an array, run a join, then allocate (so its `GC_collect` merges), while its
sibling B, entangled through a ref, overwrites the array's cells. The right output ends in `wrong 0` and `end`.

**Builds** (`common/refs.sh`):

| name | what |
|---|---|
| `main` (`ccj-main-41db`) | the probe on upstream `main` 41dbc1ad9 |
| `pr79` (`ccj-pr79-41db`) | the probe merged with fork PR 79's head 78a3ff44a (that `main` merged in) |
| `main-dbg`, `pr79-dbg` | the same compilers, debug runtime |

Until 2026-12-21 `main` was 1928961be and `pr79` the head ae01cd0c9 on it, with a third and fourth build (`-5w`) that
added fork PR 5 (upstream PR 297) and upstream PR 290, which the debug runs needed; both are in `main` now.

**The debug runtime.** Its runs use `@mpl heartbeat-us 5000`. At the default interval, 500 µs, the debug heap checks
that run at every heartbeat (they walk every chunk of every ancestor heap) can take longer than the interval, and the
program then hardly advances: on GitHub's aarch64 runners `same` stalled so in 4 of 1,250 runs, in 70 of 70 at 250 µs
and in none of 700 at 5 ms (2026-12-21). That is the rare "hang" this folder reported in `same` from 2026-12-14 on,
on `main` and fork PR 79 alike.

**Expected:** release `main` crashes in most `other` and `uaf` runs, in the barrier; `pr79` is right in every run of
every mode, and in `uaf` its push resumes at the free and is refused or lands before the close. With the debug runtime
`pr79-dbg` is right in every run, and `main-dbg` crashes or fails a debug check in most `other` and `uaf` runs. The
probe's own rows say whether each run forced the path (a crash prints no counts).

**Settings:** `RUNS` (5), `PROCS` (4), `N` (1000), `D` (6), `K` (20000), `HOLD_MS` (3000), `CCJ_TLIMIT` (60 s per
release run, 3 x for debug runs), and `MPL_CCJ_MAIN_41DB` and `MPL_CCJ_PR79_41DB` for compilers
already built.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and the probe, and write this text. I've verified it myself and reviewed it.
