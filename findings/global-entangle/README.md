# The depth-0 hole through entanglement

**Upstream (MPLLang/mpl):** upstream PR [297](https://github.com/MPLLang/mpl/pull/297) (merged 2026-12-20, c19004b8c); related to
[issue 115](https://github.com/MPLLang/mpl/issues/115). **Fork PR (SalazarEspitia/mpl):**
[PR 5](https://github.com/SalazarEspitia/mpl/pull/5) (branch `fix-boot-depth0-chunk`). The same root heap is the
subject of [`boot-depth0-chunk/`](../boot-depth0-chunk/) (memory) and [`depth0-root-heap/`](../depth0-root-heap/).

**Run:** `./ev run global-entangle` (or `./run.sh` here). It builds upstream `main` 1928961be and the same with fork
PR 5 if they aren't built yet, runs the program in three modes with the release and debug runtimes, then prints the
table and writes it to `out/results.md`.

**Claim.** A task that keeps objects it read through a ref in the root heap (depth 0) can have them freed under it
by the owner's local collection: a segfault, or in the debug runtime a check of a freed chunk. On upstream `main`
the program's first top-level objects are in the root heap, because the boot thread keeps allocating in its depth-0
chunk after it moves to depth 1. Fork PR 5 gives the thread a fresh depth-1 chunk right after the boot's `setDepth`
(head 2ce571770; its earlier head a0d46dd85 did it when the thread first resumed), and every run here is right with
it.

**How it happens** (lines at 1928961be). A mutable object in the root heap is exempt from entanglement management:
the read barrier returns at once for it (`assign.c:47`, `HM_HH_getDepth(objHH) == 0`), the compare-and-swap path
too (`assign.c:18`), and the write barrier never marks it a suspect (`assign.c:208`, `dd > 0`). A store of a pointer
into it pins the stored object `PIN_DOWN` at unpin depth 0 (`assign.c:189-190`), and nothing more: the objects that
one points to stay unpinned in the writer's heap. So when task A stores an array of its cells into such a ref, its
sibling B reads the array through the ref and keeps the cells, and A then drops them and allocates, A's local
collection frees cells that only B still holds.

**The program.** `ge.sml`: `ge MODE N C R` runs R rounds. In each, task A makes an array of N cells and publishes it
in a ref; its sibling B, stolen, reads the ref and keeps every cell; A overwrites the array's slots and allocates
C steps (local collections of its heap); B checks its cells. It prints `rounds R exercised E wrong W` and `end`,
where E counts the rounds in which B took the array.

| mode | the ref | on `main` |
|---|---|---|
| `global` | a top-level `val`, which the boot thread allocates in its depth-0 chunk on `main` | in the hole every round |
| `local` | made per round; round 0's is still in the boot thread's depth-0 chunk | in the hole in round 0 |
| `noread` | as `local`, but B takes no cells: the control | nothing to lose |

**The same hole through a compare-and-swap** (part `cas`). `lostcas-stress.sml`, copied from
[`cas-forwarded/`](../cas-forwarded/) (fork PR 57's test): in each round task W swaps slots of an array it read
through a ref that the main task made, while its sibling Y collects. In round 1, the program's first fork, that ref
is still in the boot thread's depth-0 chunk on `main`, so the barriers treat it as above ("How it happens"): the
array stored into it is no suspect, W's reads through it pin nothing, and Y's collections move the expected object.
W's swap is then refused while the slot holds that object under its new address. (A probe build on the earlier
temporary run classed every refused swap this way: the array not a suspect, the expected object forwarded and not
pinned.) It runs `lostcas-stress 30 200000 10` at procs 4, 3 runs per
build, on `main`, `main` + fork PR 43 and fork PR 57's head, each with and without fork PR 5. A row lists the rounds
that refused a swap over its runs (`r1x3`: round 1 in 3 runs). Only round 1 is judged: a later round can
refuse a swap with and without fork PR 5. On x86-64 that fits the read barrier's fast-path skip that fork PR 52
leaves open; one such round on macOS (round 12 of one run of `main` + fork PR 43 + fork PR 5, 2026-12-17) isn't
explained yet.

**Builds** (`common/refs.sh`): `main` is upstream `main` 1928961be (`up-1928`); `pr5` is the same with fork PR 5's
head (`f5-1928`); `-dbg` is each with the debug runtime. For `cas`: `pr43` is `main` + fork PR 43's head 660467b59
(`p43-1928`), `pr57` is fork PR 57's head 4253ecfdc, which is on 1928961be (`f57-4253`), and `+pr5` adds fork PR
5's head 2ce571770 (`p43f5-1928`, `f57f5-4253`).

**Expected:** `main` crashes in most `global` and `local` runs (release SIGSEGV in a local collection's scan,
debug a freed chunk's check); `pr5` is right in every run of every mode; `noread` is right on both. In `cas`, round
1 refuses swaps in some runs without fork PR 5 (soft: a race) and never with it (hard). On macOS, `main` crashes in
`global` as on Linux (the debug runtime also as a failed `chunk->levelHead != NULL` assertion), but in the first
macOS run `local` was right in all 3 runs on `main`: its rows are soft, so that isn't a mismatch.

**Settings:** `PARTS` (`ge cas`), `RUNS` (3), `PROCS` (4), `N` (2000), `C` (200000), `R` (5), `GE_TLIMIT` (120 s
per release run, 3 x for debug runs), `CAS_RUNS` (3), `CAS_ROUNDS` (30), and `MPL_UP_1928`, `MPL_F5_1928`,
`MPL_P43_1928`, `MPL_P43F5_1928`, `MPL_F57_4253`, `MPL_F57F5_4253` for compilers already built.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
