### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-17 15:30 UTC, 79 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| top-ref, main, procs 1 | 3 right of 3 | 0.53 s | right (5050) | yes |
| top-ref, fix, procs 1 | 3 right of 3 | 0.07 s | right (5050) | yes |
| top-ref peak memory, procs 1 | main largest 543 MB, fix largest 4 MB; fix at most 64 MB: yes; main above 64 MB: yes | - | main 543-546 MB, the fix 3-4 MB (Linux, macOS) | yes |
| top-ref, main, procs 4 | 9 right of 9 | 0.25 s | right (5050) | yes |
| top-ref, fix, procs 4 | 9 right of 9 | 0.07 s | right (5050) | yes |
| top-ref peak memory, procs 4 | main 560-570 MB, fix median 9 MB, largest 9 MB, over 64 MB in 0 of 9; every fix run below every main run: yes; fix median at most 64 MB: yes | - | procs 4: main 558-582 MB (Linux CI), 484-494 (macOS); the fix 7-8 MB on the Mac and a 16-core Linux machine; on GitHub's 4-core runners a median of 14-43 MB on most hosts, but on AWS Intel hosts 40-60% of the runs keep 100-405 MB | yes |
| remembered downptr 0->1 lines, n 2000, procs 1 | main 2000, fix 0 | - | main 2000, fix 0 (Linux, macOS) | yes |
| stress 300 rounds, main, procs 1 | 2 right of 2 | 0.78 s | the same as MLton (ref-300.txt) | yes |
| stress 300 rounds, fix, procs 1 | 2 right of 2 | 0.32 s | the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16) | yes |
| stress 300 rounds, main, procs 4 | 2 right of 2 | 0.24 s | the same as MLton (ref-300.txt) | yes |
| stress 300 rounds, fix, procs 4 | 2 right of 2 | 0.18 s | the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16) | yes |
| stress 200 rounds, fix, debug runtime, procs 1 | 2 right of 2 | 10.12 s | the same as MLton, no assertion, heartbeat-us 50000 (Linux: procs 1, 2, 4) | yes |
| stress 200 rounds, fix, debug runtime, procs 2 | 2 right of 2 | 5.95 s | the same as MLton, no assertion, heartbeat-us 50000 (Linux: procs 1, 2, 4) | yes |

Expectations (manifest.sh, finding): 13 of 13 rows match.

- peak: `top-ref 100000` (a top-level ref given a fresh 100-element list 100,000 times), compiled with `-default-type int64`, 3 runs per build at procs 1 and 9 at procs 4, alternating; peak memory as lib.sh measures it. The log lines: `@mpl procs 1 log-level hh-promotion:info -- 2000`.
- stress: the fork PR's stress test (a growing live structure at the top level, refs and arrays updated with fresh data, par phases reading it), `stress N`, against the reference output for N (ref-N.txt, MLton's, from the owner's repro/cases/fork5); 2 runs per row. A wrong result here would mean the fix lost an object it moved. The debug rows run with `@mpl heartbeat-us 50000`: at every heartbeat the debug runtime walks the whole stack to check the promotion stack (findPromotableFrame, assertions only), and this test's stack is 20,000 frames deep, so at the default 500 us it barely moves on GitHub's runners.

Builds:
- `f5-2ce5`: `fix-boot-depth0-chunk 2ce571770 (fork PR 5's head, on upstream main 5677a3830)` (fork:2ce57177095ff78a09ea61d8bab865167aa08d3c), tree 7a8cbe0fa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 570; each run's in runs.tsv.

