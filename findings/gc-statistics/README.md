# The GC statistics of issue 106 (fork PRs 24-29)

**Upstream (MPLLang/mpl):** [issue 106](https://github.com/MPLLang/mpl/issues/106); upstream PR: none. **Fork PRs (SalazarEspitia/mpl):** [24](https://github.com/SalazarEspitia/mpl/pull/24), [25](https://github.com/SalazarEspitia/mpl/pull/25), [26](https://github.com/SalazarEspitia/mpl/pull/26), [27](https://github.com/SalazarEspitia/mpl/pull/27), [28](https://github.com/SalazarEspitia/mpl/pull/28), [29](https://github.com/SalazarEspitia/mpl/pull/29) (drafts; 25 to 28 stacked).

**Run:** `./ev run gc-statistics` (or `./run.sh` here). It builds upstream `main` and the six PRs' heads if they
aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** Issue 106 asks for the heap's size and for statistics that mean what they say. Six fork PRs, each with a
check that holds on its own build:

| Fork PR | Branch, head | What it adds or fixes | Its check here |
|---|---|---|---|
| 24 | `gc-current-heap-size` 6f7290436 | `MPL.GC.currentHeapSize`: the blocks the runtime holds | `check1`: after building a tree of 4M leaves, the figure lies between the tree's own size (305 MiB at 80 bytes a leaf) and the program's peak memory |
| 25 | `gc-max-heap-size` daf0b4f03 (on 24) | `MPL.GC.maxHeapSize`: the peak of the blocks in use | `heapsize`: the peak at most the peak memory and within 20% of it; a reader's smallest value during the churn not below the tree's size |
| 26 | `gc-summary-heap-size` b5935445c (on 25) | gc-summary's heap section: the size at exit and at its peak | the same, and gc-summary's `heap in use, peak` within 20% of the peak memory |
| 27 | `gc-cpu-time` 35f7db457 (on 26) | each processor's CPU time in gc-summary, the concurrent collections' own | `check5`: a local and a concurrent CPU-time line per processor, no GC share above 100% |
| 28 | `gc-retire-dead-stats` 3aee0f618 (on 27) | the statistics nothing updates are removed | `check4-removed` (uses `bytesPromoted`) doesn't compile with it and does with main; `check4`'s JSON summary parses and has fewer fields per thread |
| 29 | `gc-stat-counter-fixes` 7aafbf3b4 | two counters that drift: the local collections' bytes in scope, and the live-block counter | `check5`: the bytes in scope, summed over gc-summary, smaller than main's |

24 and 29 are on upstream main 5677a3830 (24 to 28 at their heads since 2026-12-21; until then the earlier c7c2fab2d,
7e63fd355, 26f5e6b74, 1b10d0add and b8aac140f, before the block counters became atomic stores); each PR is built as
it stands on the fork, and every check compares with main 5677a3830.

**The programs** (the owner's `repro/cases/i106/`, unchanged): `check1` (a tree built in parallel, then dropped
and churned; prints `currentHeapSize` after each phase), `heapsize` (the same with `maxHeapSize`, a churn with the
tree live, and a branch that reads `currentHeapSize` 200,000 times meanwhile), `check5` (a tree kept while rounds
of short-lived parallel allocation run, so local and concurrent collections run; uses no new function, so it
compiles with main too), `check4` and `check4-removed`. All compiled with `-default-type int64`.

**Run.** Each check once at procs 1 and 4 (3 on machines with fewer than 4 cores), n 4,000,000 (`N`), 20 churn
rounds (`ROUNDS`); `check4` at procs 2 with a JSON gc-summary. Peak memory is lib.sh's (`/usr/bin/time`). A row
gives each check's figures and a yes or no for each condition.

**Expected** (macOS arm64; 2026-11-27 with the owner's script, `tests/pr-verify/out/106/`, and 2026-11-28 here):

| Check | Result |
|---|---|
| PR 24 | 412-420 MiB after the build, between 305 MiB and the peak (607-759 MB) |
| PR 25, 26 | the peak 1.2-1.8% below the peak memory; the reader's smallest value the tree's size; PR 26's heap section within 20% |
| PR 27 | one local and one concurrent CPU-time line per processor; GC share at most 100% (at procs 4 one processor's total time can read "not recorded": a concurrent collection running at exit, by design) |
| PR 29 | bytes in scope: main 615-626 GB at procs 1 and 50-54 GB at procs 4, the PR about 1.2 GB, for about 2.9 GB allocated |
| PR 28 | `check4-removed` doesn't compile; the JSON has 4 fields per thread, main 17 |

On Linux the PRs were checked the same way, each alone on the main of then (ddb5b5c08), with the same results
(records below).

**What EXPECT means here** (`manifest.sh`). Every program is expected to run right, and each PR's check to hold.
The checks compare a figure with the program's own peak memory or with main's counter, not timings, so they are
hard expectations (a finding never fails its CI job either way).

**Not here.** PR 29's second check, that the live-block counter never goes negative (main reaches -79,747; the PR
stays at 8 or more), needs MPL's tracing runtime and the trace decoder from MPL's source tree; it ran in the
owner's `repro/linux-catchup-a.sh` part S (trace6). The cost of the statistics (part T, parallel-ml-bench, timing
geomeans 0.98-1.00 against main) is a timed run, in the records only.

**Records.** [`records/`](records/): four Linux runs of `repro/linux-catchup-a.sh` part S (2026-11-22 and 11-23,
each PR alone on ddb5b5c08 and, stacked, on its parent) and two parallel-ml-bench timings (heap/main 0.993-1.003,
cpu/main 0.982-1.002).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
