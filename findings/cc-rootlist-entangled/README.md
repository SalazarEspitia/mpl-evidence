# An entangled push into a finished concurrent collection's root list, against its free

**Upstream (MPLLang/mpl):** [issue 281](https://github.com/MPLLang/mpl/issues/281). **Fork PR (SalazarEspitia/mpl):**
[PR 79](https://github.com/SalazarEspitia/mpl/pull/79) (branch `fix-cc-stack-lifetime`). Issue 281's own reproducer,
for the stolen child's path, is [`write-barrier-cc-rootlist/`](../write-barrier-cc-rootlist/).

**Run:** `./ev run cc-rootlist-entangled` (or `./run.sh` here). It builds the four compilers below if they aren't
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
nothing makes a pusher on another processor finish first. Fork PR 44 (upstream PR 292) keeps that merge from
running under a stolen child; an entangled writer is not a child, so it still meets the free.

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
| `main` (`ccj-main`) | the probe on upstream `main` 1928961be |
| `pr79` (`ccj-pr79`) | the probe merged with fork PR 79 |
| `main-5w-dbg`, `pr79-5w-dbg` (`ccj-main-5w`, `ccj-pr79-5w`) | the same with fork PR 5 and upstream PR 290, debug runtime |
| `main-dbg`, `pr79-dbg` | `main` and `pr79` with the debug runtime (modes `other` and `uaf` only) |

**The debug runtime.** In `other` and `uaf`, debug runs of `main` and `pr79` alike stop before the push matters:
B reaches A's array through a ref that the boot thread allocated in the root heap, at depth 0 (the depth-0 hole,
fork PR 5 / upstream PR 297), so the barrier's check fails the `PIN_ANY` assertion in `traverseAndCheck`; with
that fixed, the debug barrier passes NULL to `traverseAndCheck` (issue 286, upstream PR 290). The `-5w` builds
carry both fixes, so their debug runs reach the push.

**Expected:** release `main` crashes in most `other` and `uaf` runs, in the barrier; `pr79` is right in every run of
every mode, and in `uaf` its push resumes at the free and is refused or lands before the close; the `-5w` debug
builds: `pr79-5w-dbg` right in every run; `main-5w-dbg` expected to crash or fail a debug check in `other` and `uaf`
(not run before this folder). The probe's own rows say whether each run forced the path (a crash prints no counts).

**Also seen:** a rare hang in `same` with the `-5w` debug runtime, on both builds. Over the runs of 2026-12-14 on
Linux aarch64 it hung once in 30 runs on each (`pr79-5w-dbg` in main's run 49357309567, `main-5w-dbg` in the 20-run
repeat 49375898709), and not in 30 runs of each on x86-64 or 5 of each on macOS. Such a run is killed at 180 s with no
output (the program prints at its end); the others take 7 to 14 s. Since `main` has it too, it isn't fork PR 79's,
and a hang in `same: pr79-5w-dbg` is a soft mismatch; a crash or a wrong result there is still a hard one. Where it
hangs isn't known yet.

**Settings:** `RUNS` (5), `PROCS` (4), `N` (1000), `D` (6), `K` (20000), `HOLD_MS` (3000), `CCJ_TLIMIT` (60 s per
release run, 3 x for debug runs), and `MPL_CCJ_MAIN`, `MPL_CCJ_PR79`, `MPL_CCJ_MAIN_5W`, `MPL_CCJ_PR79_5W` for
compilers already built.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and the probe, and write this text. I've verified it myself and reviewed it.
