### refFlatten and compareAndSwap (issue 268): upstream main against fork PR 37

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-06 03:30 UTC, 35 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| issue 268's program, refFlatten off (the reference) | 0 right of 1; 1 crashed (t268: compile fails: Fail: Process) | - | compiles and prints 0 | no: right=all |
| issue 268's program, main | not run | - | compile fails: TypeError (SSA2) (Linux and macOS) | not run |
| issue 268's program, fix | not run | - | right: prints 0, as with refFlatten off | not run |
| variants, refFlatten off (the reference) | 0 right of 12; 12 crashed (t268b: compile fails: Fail: Process, t268c: compile fails: Fail: Process, t268d: compile fails: Fail: Process, t268e: compile fails: Fail: Process, t268f: compile fails: Fail: Process, t268g: compile fails: Fail: Process, t268h: compile fails: Fail: Process, t268i: compile fails: Fail: Process, t268j: compile fails: Fail: Process, t268k: compile fails: Fail: Process, t268l: compile fails: Fail: Process, t268all: compile fails: Fail: Process) | - | 12 of 12 compile and run | no: right=all |
| variants, main | not run | - | 2 right of 12 (t268d, t268h); the other 10 fail to compile, TypeError (SSA2) | not run |
| variants, fix | not run | - | 12 right of 12: the output of refFlatten off | not run |
| regression test ref-flatten-cas, main | 0 right of 1; 1 crashed (compile fails: TypeError (SSA2)) | - | compile fails: TypeError (SSA2) | yes |
| regression test ref-flatten-cas, fix | 0 right of 1; 1 crashed (compile fails: Fail: Process) | - | right: prints its .ok | no: right=all |

Expectations (manifest.sh, finding): 1 of 8 rows match; 7 don't (3 on a hard expectation).

- Each program is compiled with the basis and MLton's library (`t.mlb`), then run once. Right: it compiles, exits 0, and prints what upstream main prints with `-disable-pass refFlatten` (the regression test: its `.ok`). A failed compile is counted as crashed, with the compiler's error.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `rf`: `fix-refflatten-cas-unify (fork PR 37)` (fork:4a0c750189d6bf8301ec705dc246c98c8b9de76a), tree c9eee3a22, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 670; each run's in runs.tsv.

