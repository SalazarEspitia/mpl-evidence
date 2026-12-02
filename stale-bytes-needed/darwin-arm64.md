### The frontier invariant and a stale bytesNeeded, debug runtime (upstream PR 252, issue 213): before and after the merge, and main

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-02 00:34 UTC, 46 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| stale-bytes-needed, debug runtime, before, procs 3 | 1 right of 10; 9 crashed (SIGABRT: Assertion failed: (invariantForMutatorFrontier (s)) x9) | 0.67 s | invariantForMutatorFrontier's assertion fails in some runs, a race (Linux: 0 of 3 right; macOS: 1 of 13 right) | yes |
| stale-bytes-needed, debug runtime, after, procs 3 | 10 right of 10 | 0.16 s | right in every run (Linux: 3 of 3; macOS: 10 of 10) | yes |
| stale-bytes-needed, debug runtime, main, procs 3 | 10 right of 10 | 0.09 s | right in every run (Linux: 3 of 3; macOS: 10 of 10) | yes |

Expectations (manifest.sh, guard): 3 of 3 rows match.

- `stale-bytes-needed 3 3000` compiled with `-debug-runtime true`, at `@mpl procs 3` (page size 16384: n = 3000, so each IntInf result fits in a block), 10 runs per side. Right: exit 0 and `stale-bytes-needed: ok`.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-64a1`: `upstream main 64a1816ec (PR 252's merge)` (up:64a1816ec0e36f19f24261fa45d3ae2d55d575f7), tree 170a02969, built by common/build.sh (reused)
- `up-73c5`: `upstream main 73c55d122 (PR 254's merge; before PR 252)` (up:73c55d1225f1588e5ca9b94db03e2198f1491ba9), tree 31cb13e2f, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 15; each run's in runs.tsv.

