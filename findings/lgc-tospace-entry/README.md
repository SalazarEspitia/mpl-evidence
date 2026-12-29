# A local collection drops the remembered entry of an object pinned while it runs

**Upstream (MPLLang/mpl):** no issue or PR yet. **Fork PRs (SalazarEspitia/mpl):**
[PR 83](https://github.com/SalazarEspitia/mpl/pull/83) (branch `fix-lgc-tospace-entry`), the fix; and
[PR 82](https://github.com/SalazarEspitia/mpl/pull/82) (branch `fix-cc-chain-suspect`), a change to the write barrier
whose tests use the same program and meet this bug.

**Run:** `./ev run lgc-tospace-entry` (or `./run.sh` here). It builds upstream `main` 45d66a4e0, fork PR 83's head
c259c8eb9 (one commit on it), that `main` with fork PR 82's head 83fbbe534 merged in, and the two PRs merged. It also builds
fork PR 83 with fork PR 52 (the fix of issue 287, below), and fork PR 83's first version on the same `main`. Then it prints the table and writes it to `out/results.md`. Until 2026-12-28 it ran `main` 41dbc1ad9 and
fork PR 83's first version, e56dced85, which fixed the same bug in the collector's walk (below).

**Claim.** On `main`, a task can read a wrong value from another task's object with no error: a cell it read
correctly later holds one of the owner's newer allocations. It is rare, about one run in 100 to 400 of the stress
test. With fork PR 83 no run goes wrong.

**How it happens** (lines at 45d66a4e0). A task's local collection walks the remembered sets of the heaps it collects
(`hierarchical-heap-collection.c:412-422`) while objects are copied to to-space and other tasks keep running. An
entangled reader loads a pointer to one of the owner's objects through its old address. `make_entangled` takes the
object's chunk first, the from-space one (`decheck.c:393`); `pinObjectInfo` then follows the forwarding pointer and
pins the to-space copy (`pin.c:84-92`). The entry for the copy is filed at the heap of the chunk taken first, so it
lands in the from-space heap's set, which the walk may be reading. The walk finds an entry whose object is in
to-space and drops it (`hierarchical-heap-collection.c:1601-1603`). The copy stays pinned, but nothing remembers it:
the owner's next collection doesn't see it as a root and frees its chunk while the reader still holds the pointer.

**The fix.** Fork PR 83 takes the chunk after the pin, from the object that was pinned, so the entry goes to the to-space
heap, where the collection files its own entries for entangled objects. Its first version left the entry in the
from-space heap and made the walk keep it when the copy is pinned below its own depth.

**The program** (`ccsusd.sml`, whose header says what a round does). Task A fills an array of 20,000 `int list` cells
and publishes it through a ref made before the fork, then stores 4M fresh cells into it, allocating garbage so that
its heap is collected. Its cousin B reads the array through the ref, keeps every cell it reads, waits while A
overwrites those slots and collects, and checks its kept cells again. A run is right when its summary line says
`wrong 0`. Release runs make 10 rounds at procs 4; the debug runs make 3.

**Expected** (recorded runs; a run of this folder makes 150 runs of `main` and of fork PR 83, so it may show no failure on
`main`):

| | main | fork PR 83 |
|---|---|---|
| GitHub's Linux x86-64 runners (2026-12-28), `main` 45d66a4e0 and c259c8eb9, 750 runs per build | 3 wrong, 2 crashed | all right |
| GitHub's Linux aarch64 runners (2026-12-28), the same, 750 runs per build | 7 wrong | all right |
| the owner's Mac (2026-12-28), the same, 750 runs per build | 2 wrong | all right |
| **the first version,** e56dced85, against `main` 41dbc1ad9: | | |
| Linux x86-64, 16 cores under WSL2 (2026-12-22), 300 runs per build | 3 wrong, one cell each | 0 wrong |
| the owner's Mac (2026-12-21), 750 runs per build | 3 wrong | 0 wrong |
| debug runtime: the Mac, 3 and 10 runs; Linux, 5 runs of the fix | right, no assertion | right, no assertion |
| an older `main` (5a90702f0), the Mac and GitHub's Linux runners together, 3,900 runs per build | 13 wrong | 0 wrong |

| other builds, runs per build | failed |
|---|---|
| fork PR 83's first version on `main` 45d66a4e0, Linux (2026-12-28), 600 on each architecture | aarch64 1 wrong, x86-64 1 crashed |
| fork PR 83 with fork PR 52, the same | none |
| fork PR 82, Linux (2026-12-28), 100 on each architecture | aarch64 1 wrong |
| fork PR 82 with fork PR 83, the same | x86-64 1 crashed |
| fork PR 82, the owner's Mac: 1,300 on 41dbc1ad9 and 500 on 45d66a4e0 | 1 wrong and 2 crashed; 5 wrong and 1 crashed |
| fork PR 82 with fork PR 83, the same (the first version, then the second) | none; none |

**The crash.** Every crash on Linux here is a segmentation fault in `forwardHHObjptr`, inside a local collection, and `main`
has it too, so fork PR 83 doesn't bring it in. It is most likely issue 287's bug, which is open: a reader pins an
object in memory that the owner's collection has already freed, and the next collection scans it. That fits the runs
with fork PR 52, but at about one crash in 300 runs, none in 600 on x86-64 isn't enough to show it. The wrong run of the
first version isn't explained.

**Not here** (in fork PR 83): the count of the entries the walk drops (`main` 45d66a4e0 dropped some in 40 of 40 runs,
the fix in none), and MLton's regression suite and MPL's examples on the fix (the same as `main`).

**Settings:** `RUNS` (150: main and 83), `RUNS52` (50, or `RUNS` when that is set: 83 with 52, and the first version), `RUNS82` (50: 82, and 82 with 83), `DRUNS` (2: the debug runtime), and those
of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
