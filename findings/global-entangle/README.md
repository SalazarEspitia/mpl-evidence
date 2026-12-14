# The depth-0 hole through entanglement

**Upstream (MPLLang/mpl):** upstream PR [297](https://github.com/MPLLang/mpl/pull/297) (open); related to
[issue 115](https://github.com/MPLLang/mpl/issues/115). **Fork PR (SalazarEspitia/mpl):**
[PR 5](https://github.com/SalazarEspitia/mpl/pull/5) (branch `fix-boot-depth0-chunk`). The same root heap is the
subject of [`boot-depth0-chunk/`](../boot-depth0-chunk/) (memory) and [`depth0-root-heap/`](../depth0-root-heap/).

**Run:** `./ev run global-entangle` (or `./run.sh` here). It builds upstream `main` 1928961be and the same with fork
PR 5 if they aren't built yet, runs the program in three modes with the release and debug runtimes, then prints the
table and writes it to `out/results.md`.

**Claim.** A task that keeps objects it read through a ref in the root heap (depth 0) can have them freed under it
by the owner's local collection: a segfault, or in the debug runtime a check of a freed chunk. On upstream `main`
the program's first top-level objects are in the root heap, because the boot thread keeps allocating in its depth-0
chunk after it moves to depth 1. Fork PR 5 moves the thread off that chunk when it first resumes, and every run here
is right with it.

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

**Builds** (`common/refs.sh`): `main` is upstream `main` 1928961be (`up-1928`); `pr5` is the same with fork PR 5's
head (`f5-1928`); `-dbg` is each with the debug runtime.

**Expected:** `main` crashes in most `global` and `local` runs (release SIGSEGV in a local collection's scan,
debug a freed chunk's check); `pr5` is right in every run of every mode; `noread` is right on both.

**Settings:** `RUNS` (3), `PROCS` (4), `N` (2000), `C` (200000), `R` (5), `GE_TLIMIT` (120 s per release run, 3 x
for debug runs), and `MPL_UP_1928`, `MPL_F5_1928` for compilers already built.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
