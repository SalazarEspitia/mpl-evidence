### The frontier invariant and a stale bytesNeeded, debug runtime (upstream PR 252, issue 213): before and after the merge, and main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 15:04 UTC, 252 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| stale-bytes-needed, debug runtime, before, procs 4 | 1 right of 10; 9 crashed (SIGABRT: Assertion invariantForMutatorFrontier (s) failed. x9) | 0.01 s | invariantForMutatorFrontier's assertion fails in some runs, a race (Linux: 0 of 3 right; macOS: 1 of 13 right) | yes |
| stale-bytes-needed, debug runtime, after, procs 4 | 10 right of 10 | 0.02 s | right in every run (Linux: 3 of 3; macOS: 10 of 10) | yes |
| stale-bytes-needed, debug runtime, main, procs 4 | 10 right of 10 | 0.02 s | right in every run (Linux: 3 of 3; macOS: 10 of 10) | yes |

Expectations (manifest.sh, guard): 3 of 3 rows match.

- `stale-bytes-needed 3 1000` compiled with `-debug-runtime true`, at `@mpl procs 4` (page size 4096: n = 1000, so each IntInf result fits in a block), 10 runs per side. Right: exit 0 and `stale-bytes-needed: ok`.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-64a1`: `upstream main 64a1816ec (PR 252's merge)` (up:64a1816ec0e36f19f24261fa45d3ae2d55d575f7), tree 170a02969, built by common/build.sh (fresh)
- `up-73c5`: `upstream main 73c55d122 (PR 254's merge; before PR 252)` (up:73c55d1225f1588e5ca9b94db03e2198f1491ba9), tree 31cb13e2f, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 9; each run's in runs.tsv.

