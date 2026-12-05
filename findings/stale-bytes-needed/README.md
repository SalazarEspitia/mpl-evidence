# The frontier invariant and a stale bytesNeeded, debug runtime (upstream PR 252)

**Upstream (MPLLang/mpl):** [PR 252](https://github.com/MPLLang/mpl/pull/252) (merged 2026-11-20 UTC, merge
commit [`64a1816ec`](https://github.com/MPLLang/mpl/commit/64a1816ec0e36f19f24261fa45d3ae2d55d575f7)); it fixes
[issue 213](https://github.com/MPLLang/mpl/issues/213) (closed). **Fork PR (SalazarEspitia/mpl):**
[PR 6](https://github.com/SalazarEspitia/mpl/pull/6) (branch `fix-stale-bytes-needed`, merged). **Kind:** guard.

**Run:** `./ev run stale-bytes-needed` (or `./run.sh` here). It builds the three compilers below if they aren't
built yet, runs the program on each and prints the table; it fails if a hard expectation of `manifest.sh` doesn't
hold. The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** On the debug runtime, `invariantForMutatorFrontier` (at the end of
`HM_ensureHierarchicalHeapAssurances`) checks the frontier against the request that call was given, so a program
whose IntInf results fit in a block runs without the assertion. Before the PR, a thread's `bytesNeeded` still held
its last, larger request after a runtime call that guaranteed less (a join asks for `GC_HEAP_LIMIT_SLOP` only), and
the assertion failed: issue 213 saw it on parallel-ml-bench's nearest-nbrs-ng on the debug runtime.

**How it happens.** PR 252 records in `thread->bytesNeeded` what each call of `HM_ensureHierarchicalHeapAssurances`
guarantees (`runtime/gc/local-heap.c:44`, the same at the merge commit and on main 5677a3830); the caller in
`hierarchical-heap.c` that passed the old `bytesNeeded` (with a `SAM_NOTE` on this very invariant) passes
`GC_HEAP_LIMIT_SLOP`; `newThread` (`new-object.c`) leaves 0 there instead of the new thread's size, which can exceed
a block; and `thread.h` says what the field means for the running thread.

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-73c5` | `73c55d122` | upstream main just before the merge (PR 254's merge commit; it has PR 245, so its debug runtime runs) |
| after | `up-64a1` | `64a1816ec` | PR 252's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The program.** `stale-bytes-needed.sml`: IntInf factorials and squares of a few KB, each fitting in a block, in
both branches of a `ForkJoin.par`, checked against values computed at start-up. Compiled with `-debug-runtime true`
and run as `stale-bytes-needed 3 N` at procs 4 (3 under 4 cores), 10 runs per side (`RUNS`), with N = 3000 on
16 KB pages or larger and 1000 on 4 KB pages (`BN_N`), so no result is larger than a block (that case is PR 247's,
`intinf-large-results/`). Provenance: `repro/cases/stale-bytes-needed.sml` and `.mlb` of the owner's notes (case
`bytes-needed` of `repro/run.sh`), unchanged.

**Expected.** The failure before the PR is a race (on macOS 12 of 13 runs failed, one ran right), so the hard
expectation (the guard fails otherwise) asks only that `after` and `main` never show it: every run right, in 10
runs each. Soft (a record of the bug): on `before`, at least one run stops on the assertion.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| before | invariantForMutatorFrontier's assertion, 0 of 3 right (fork branch with PR 245, on the main of the time) | the assertion in 12 of 13 runs (this folder's first runs) |
| after / main | 3 of 3 right; at block sizes 64K and 128K both builds right | 10 of 10 right |

**What was tested when.** `repro/verify-prs.sh 6` (fork PR 6 merged onto the upstream main of the time, with fork
PR 1 under both builds, against that main) and `repro/round2.sh` (64K and 128K blocks) on Linux, 2026-11-16 to
11-18 (`records/`), and macOS. Issue 213's own program (parallel-ml-bench's nearest-nbrs on the debug runtime, procs
4 to 30, an 8 GB cap: `tests/round2-mac/job-213.sh` of the notes) needs parallel-ml-bench, which `common/` doesn't
fetch yet, so it isn't run here. This folder's pair is the as-merged one, run first on macOS arm64 on 2026-11-28;
CI's tables are on the results branch.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
