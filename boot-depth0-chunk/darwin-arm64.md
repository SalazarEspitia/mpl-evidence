### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-05 03:34 UTC, 488 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| top-ref, main, procs 1 | 3 right of 3 | 0.84 s | right (5050) | yes |
| top-ref, fix, procs 1 | 3 right of 3 | 0.08 s | right (5050) | yes |
| top-ref peak memory, procs 1 | main largest 546 MB, fix largest 4 MB; fix at most 64 MB: yes; main above 64 MB: yes | - | main 543-546 MB, the fix 3-4 MB (Linux, macOS) | yes |
| top-ref, main, procs 3 | 3 right of 3 | 0.20 s | right (5050) | yes |
| top-ref, fix, procs 3 | 3 right of 3 | 0.14 s | right (5050) | yes |
| top-ref peak memory, procs 3 | main largest 493 MB, fix largest 379 MB; fix at most 64 MB: no; main above 64 MB: yes | - | procs 4: main 566-572 MB (Linux), 484-494 (macOS); the fix 7-8 MB | no: text~fix at most 64 MB: yes |
| remembered downptr 0->1 lines, n 2000, procs 1 | main 2000, fix 0 | - | main 2000, fix 0 (Linux, macOS) | yes |
| stress 300 rounds, main, procs 1 | 2 right of 2 | 0.72 s | the same as MLton (ref-300.txt) | yes |
| stress 300 rounds, fix, procs 1 | 2 right of 2 | 0.35 s | the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16) | yes |
| stress 300 rounds, main, procs 3 | 2 right of 2 | 0.25 s | the same as MLton (ref-300.txt) | yes |
| stress 300 rounds, fix, procs 3 | 2 right of 2 | 0.22 s | the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16) | yes |
| stress 200 rounds, fix, debug runtime, procs 1 | 1 right of 2; 1 hung | 90.49 s | the same as MLton, no assertion (Linux: procs 1, 2, 4) | no: right=all |
| stress 200 rounds, fix, debug runtime, procs 2 | 1 right of 2; 1 hung | 108.40 s | the same as MLton, no assertion (Linux: procs 1, 2, 4) | no: right=all |

Expectations (manifest.sh, finding): 10 of 13 rows match; 3 don't (3 on a hard expectation).

- peak: `top-ref 100000` (a top-level ref given a fresh 100-element list 100,000 times), compiled with `-default-type int64`, 3 runs per build and procs, alternating; peak memory as lib.sh measures it. The log lines: `@mpl procs 1 log-level hh-promotion:info -- 2000`.
- stress: the fork PR's stress test (a growing live structure at the top level, refs and arrays updated with fresh data, par phases reading it), `stress N`, against the reference output for N (ref-N.txt, MLton's, from the owner's repro/cases/fork5); 2 runs per row. A wrong result here would mean the fix lost an object it moved.

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (reused)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 546; each run's in runs.tsv.

