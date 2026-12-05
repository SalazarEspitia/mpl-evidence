### refFlatten and compareAndSwap (issue 268): upstream main against fork PR 37

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 03:31 UTC, 139 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| issue 268's program, refFlatten off (the reference) | 1 right of 1 | 0.00 s | compiles and prints 0 | yes |
| issue 268's program, main | 0 right of 1; 1 crashed (compile fails: TypeError (SSA2)) | - | compile fails: TypeError (SSA2) (Linux and macOS) | yes |
| issue 268's program, fix | 1 right of 1 | 0.00 s | right: prints 0, as with refFlatten off | yes |
| variants, refFlatten off (the reference) | 12 right of 12 | 0.00 s | 12 of 12 compile and run | yes |
| variants, main | 2 right of 12; 10 crashed (compile fails: TypeError (SSA2) x10) | 0.00 s | 2 right of 12 (t268d, t268h); the other 10 fail to compile, TypeError (SSA2) | yes |
| variants, fix | 12 right of 12 | 0.00 s | 12 right of 12: the output of refFlatten off | yes |
| regression test ref-flatten-cas, main | 0 right of 1; 1 crashed (compile fails: TypeError (SSA2)) | - | compile fails: TypeError (SSA2) | yes |
| regression test ref-flatten-cas, fix | 1 right of 1 | 0.00 s | right: prints its .ok | yes |

Expectations (manifest.sh, finding): 8 of 8 rows match.

- Each program is compiled with the basis and MLton's library (`t.mlb`), then run once. Right: it compiles, exits 0, and prints what upstream main prints with `-disable-pass refFlatten` (the regression test: its `.ok`). A failed compile is counted as crashed, with the compiler's error.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `rf`: `fix-refflatten-cas-unify (fork PR 37)` (fork:4a0c750189d6bf8301ec705dc246c98c8b9de76a), tree c9eee3a22, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 672; each run's in runs.tsv.

