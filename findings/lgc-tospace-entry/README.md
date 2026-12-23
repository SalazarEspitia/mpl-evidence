# A local collection drops the remembered entry of an object pinned while it runs

**Upstream (MPLLang/mpl):** no issue or PR yet. **Fork PRs (SalazarEspitia/mpl):**
[PR 83](https://github.com/SalazarEspitia/mpl/pull/83) (branch `fix-lgc-tospace-entry`), the fix; and
[PR 82](https://github.com/SalazarEspitia/mpl/pull/82) (branch `fix-cc-chain-suspect`), a change to the write barrier
whose tests use the same program and meet this bug.

**Run:** `./ev run lgc-tospace-entry` (or `./run.sh` here). It builds upstream `main` 41dbc1ad9, fork PR 83's head
e56dced85, fork PR 82's head 83fbbe534 (each with that `main` merged in) and the two merged, if they aren't built
yet, then prints the table and writes it to `out/results.md`.

**Claim.** On `main`, a task can read a wrong value from another task's object with no error: a cell it read
correctly later holds one of the owner's newer allocations. It is rare, about one run in 100 to 300 of the stress
test. With fork PR 83 no run goes wrong.

**How it happens** (lines at 41dbc1ad9). A task's local collection walks the remembered sets of the heaps it collects
(`hierarchical-heap-collection.c:410-422`) while objects are copied to to-space and other tasks keep running. An
entangled reader loads a pointer to one of the owner's objects through its old address. `make_entangled` takes the
object's chunk first, the from-space one (`decheck.c:393`); `pinObjectInfo` then follows the forwarding pointer and
pins the to-space copy (`pin.c:84-92`). The entry for the copy is filed at the heap of the chunk taken first, so it
lands in the from-space heap's set, which the walk may be reading. The walk finds an entry whose object is in
to-space and drops it (`hierarchical-heap-collection.c:1589-1591`). The copy stays pinned, but nothing remembers it:
the owner's next collection doesn't see it as a root and frees its chunk while the reader still holds the pointer.
Fork PR 83 keeps the entry for a copy that is pinned below its own depth.

**The program** (`ccsusd.sml`, whose header says what a round does). Task A fills an array of 20,000 `int list` cells
and publishes it through a ref made before the fork, then stores 4M fresh cells into it, allocating garbage so that
its heap is collected. Its cousin B reads the array through the ref, keeps every cell it reads, waits while A
overwrites those slots and collects, and checks its kept cells again. A run is right when its summary line says
`wrong 0`. Release runs make 10 rounds at procs 4; the debug runs make 3.

**Expected** (recorded runs; a run of this folder makes 150 runs per build, so it may show no failure on `main`):

| | main 41dbc1ad9 | fork PR 83 |
|---|---|---|
| Linux x86-64, 16 cores under WSL2 (2026-12-22), 300 runs per build | 3 wrong, one cell each | 0 wrong |
| the owner's Mac (2026-12-21), 750 runs per build | 3 wrong | 0 wrong |
| debug runtime: the Mac, 3 and 10 runs; Linux, 5 runs of the fix | right, no assertion | right, no assertion |
| an older `main` (5a90702f0), the Mac and GitHub's Linux runners together, 3,900 runs per build | 13 wrong | 0 wrong |

| the owner's Mac (2026-12-21), 1,300 runs per build | fork PR 82 alone | fork PR 82 with fork PR 83 |
|---|---|---|
| | 3 failed (1 wrong cell, 2 crashes in `forwardHHObjptr` inside a local collection) | 0 failed |

Three failures in 1,300 runs are too few to be sure of the cause, but they fit this bug: none is left once fork PR 83
is merged in, and `main` fails the same way at the same rate.

**Not here** (in fork PR 83): the two probes that settled the cause (one counted the dropped entries, the other kept
them), the timings, MLton's regression suite and MPL's examples on the fix (the same as `main`).

**Settings:** `RUNS` (150: main and 83), `RUNS82` (50: 82, and 82 with 83), `DRUNS` (2: the debug runtime), and those
of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
