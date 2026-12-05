# gc-summary's bytes allocated, with collection and without (upstream PR 254)

**Upstream (MPLLang/mpl):** [PR 254](https://github.com/MPLLang/mpl/pull/254) (merged 2026-11-20 UTC, merge
commit [`73c55d122`](https://github.com/MPLLang/mpl/commit/73c55d1225f1588e5ca9b94db03e2198f1491ba9)); it answers
part of [issue 228](https://github.com/MPLLang/mpl/issues/228) (the owner's comment there). **Fork PR
(SalazarEspitia/mpl):** [PR 8](https://github.com/SalazarEspitia/mpl/pull/8) (branch `fix-bytes-allocated-stat`,
merged). **Kind:** guard.

**Run:** `./ev run bytes-allocated` (or `./run.sh` here). It builds the three compilers below if they aren't built
yet, runs the program on each and prints the table; it fails if a hard expectation of `manifest.sh` doesn't hold.
The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** gc-summary's "total bytes allocated" is what the program allocates: the same binary
reports the same count with collection on and with it off (`collection-type none max-cc-depth 0`), within 2%.
Before the PR, the chunks the runtime takes for itself (a local collection's to-space, work lists, metadata,
concurrent collections' stack snapshots) were counted as the program's, so the count grew with the collector's
work: 1.13 times the count without collection for this program.

**How it happens.** Before the PR, `HM_allocateChunkWithPurpose` (`runtime/gc/chunk.c`) added every new chunk's
size to `bytesAllocated`, whatever it was for. PR 254 counts instead where the program's frontier advances:
`HM_HH_updateValues` (`runtime/gc/hierarchical-heap.c:1156` at the merge commit, `:1288` on main 5677a3830, where
it takes the `GC_state`) adds each advance of the thread's current chunk, whether by the mutator or by the runtime
on its behalf; stack growth is counted in `growStackCurrent` (`garbage-collection.c`), a new thread and its stack
in `newThreadWithHeap` (`new-object.c`), the initial heap in `initThreadAndHeap` (`init-world.c`), and a
`setFrontier` line that counted again is removed.

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-18ad` | `18add3dc5` | upstream main just before the merge (PR 255's merge commit) |
| after | `up-73c5` | `73c55d122` | PR 254's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The program.** `alloc-count.sml`: a loop in the left branch of a `ForkJoin.par` (which the runtime collects),
with 200,000 pairs kept live so that each local collection copies them; 10,000 rounds of a 1,000-pair list summed
(prints 14985200000). Run at `@mpl procs 1 gc-summary`, then with `collection-type none max-cc-depth 0` added, once
each per side (`RUNS`); the row gives the ratio of the two "total bytes allocated" counts (summed over the
processors) and the local collections of the run with collection. Provenance: `repro/cases/alloc-count.sml` and
`.mlb` of the owner's notes (case `alloc-count` of `repro/run.sh`), unchanged.

**Expected.** Hard (the guard fails otherwise): on `after` and `main`, both runs right and the ratio within 2% of
1. Soft (a record of the bug): on `before`, a ratio above 1.02.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| before | 1.13 (fork branch on the main of the time) | 1.13 (this folder's first run: 858 / 762 MB, 18 local collections) |
| after / main | 1.00 | 1.00 (734 / 734 MB) |

**What was tested when.** `repro/verify-prs.sh 8` (fork PR 8 merged onto the upstream main of the time, against
that main) on Linux, 2026-11-16 to 11-18, with parallel-ml-bench's timing (geomean PR / main 0.998-1.010;
`records/`), and macOS. This folder's pair is the as-merged one, run first on macOS arm64 on 2026-11-28; CI's
tables are on the results branch. The PR text's comparison over 18 MLton benchmarks (`tests/round2-mac/job-p8.sh`
of the notes, a timed run) is not repeated here; it goes with the timed tables of a later step.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
