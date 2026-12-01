### toBignum's assertion and an IntInf's pin and mark bits, debug runtime (upstream PR 259, issue 257): before and after the merge, and main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-01 23:04 UTC, 393 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| pin, debug runtime, before, procs 1 | 0 right of 5; 5 crashed (SIGABRT: Assertion bp->header == GC_INTINF_HEADER failed. x5) | - | toBignum's assertion fails (Linux: the pin bits) | yes |
| markpr, debug runtime, before, procs 1 | 5 right of 5 | 1.60 s | right (Linux) | - |
| pin, debug runtime, before, procs 4 | 2 right of 5; 3 crashed (SIGABRT: Assertion bp->header == GC_INTINF_HEADER failed. x3) | 0.02 s | right on Linux at procs 4; macOS: the assertion (5 of 5) | - |
| markpr, debug runtime, before, procs 4 | 0 right of 5; 5 crashed (SIGABRT: Assertion bp->header == GC_INTINF_HEADER failed. x5) | - | toBignum's assertion fails (Linux: 3 of 3 at procs 4; the mark bit) | yes |
| pin, debug runtime, after, procs 1 | 5 right of 5 | 0.01 s | right: prints 2^100 + 2 | yes |
| markpr, debug runtime, after, procs 1 | 5 right of 5 | 1.60 s | right: prints 0 | yes |
| pin, debug runtime, after, procs 4 | 5 right of 5 | 0.02 s | right: prints 2^100 + 2 | yes |
| markpr, debug runtime, after, procs 4 | 5 right of 5 | 0.60 s | right: prints 0 | yes |
| pin, debug runtime, main, procs 1 | 5 right of 5 | 0.01 s | right: prints 2^100 + 2 | yes |
| markpr, debug runtime, main, procs 1 | 5 right of 5 | 1.35 s | right: prints 0 | yes |
| pin, debug runtime, main, procs 4 | 5 right of 5 | 0.02 s | right: prints 2^100 + 2 | yes |
| markpr, debug runtime, main, procs 4 | 5 right of 5 | 0.55 s | right: prints 0 | yes |

Expectations (manifest.sh, guard): 10 of 10 rows match.

- pin and markpr compiled with `-debug-runtime true`, 5 runs per row at procs 1 and 4. Right: exit 0 and the expected value (pin: 1267650600228229401496703205378; markpr: 0).

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-a3c3`: `upstream main a3c3237c8 (before PR 259)` (up:a3c3237c87125e8536f7141bb9550c17591f113c), tree 049f3e4aa, built by common/build.sh (fresh)
- `up-ddb5`: `upstream main ddb5b5c08 (PR 259's merge; before PR 246)` (up:ddb5b5c08ec0115eddc66a3bfe202469d19f9a5c), tree 8653a8057, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 38; each run's in runs.tsv.

