### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:52 UTC, 518 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| top-ref, main, procs 1 | 3 right of 3 | 0.66 s | right (5050) | yes |
| top-ref, fix, procs 1 | 3 right of 3 | 0.06 s | right (5050) | yes |
| top-ref peak memory, procs 1 | main largest 544 MB, fix largest 4 MB; fix at most 64 MB: yes; main above 64 MB: yes | - | main 543-546 MB, the fix 3-4 MB (Linux, macOS) | yes |
| top-ref, main, procs 4 | 3 right of 3 | 0.35 s | right (5050) | yes |
| top-ref, fix, procs 4 | 3 right of 3 | 0.09 s | right (5050) | yes |
| top-ref peak memory, procs 4 | main largest 569 MB, fix largest 289 MB; fix at most 64 MB: no; main above 64 MB: yes | - | procs 4: main 566-572 MB (Linux), 484-494 (macOS); the fix 7-8 MB | no: text~fix at most 64 MB: yes |
| remembered downptr 0->1 lines, n 2000, procs 1 | main 2000, fix 0 | - | main 2000, fix 0 (Linux, macOS) | yes |
| stress 300 rounds, main, procs 1 | 2 right of 2 | 0.93 s | the same as MLton (ref-300.txt) | yes |
| stress 300 rounds, fix, procs 1 | 2 right of 2 | 0.37 s | the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16) | yes |
| stress 300 rounds, main, procs 4 | 2 right of 2 | 0.33 s | the same as MLton (ref-300.txt) | yes |
| stress 300 rounds, fix, procs 4 | 2 right of 2 | 0.21 s | the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16) | yes |
| stress 200 rounds, fix, debug runtime, procs 1 | 0 right of 2; 2 hung | - | the same as MLton, no assertion (Linux: procs 1, 2, 4) | no: right=all |
| stress 200 rounds, fix, debug runtime, procs 2 | 0 right of 2; 2 hung | - | the same as MLton, no assertion (Linux: procs 1, 2, 4) | no: right=all |

Expectations (manifest.sh, finding): 10 of 13 rows match; 3 don't (3 on a hard expectation).

- peak: `top-ref 100000` (a top-level ref given a fresh 100-element list 100,000 times), compiled with `-default-type int64`, 3 runs per build and procs, alternating; peak memory as lib.sh measures it. The log lines: `@mpl procs 1 log-level hh-promotion:info -- 2000`.
- stress: the fork PR's stress test (a growing live structure at the top level, refs and arrays updated with fresh data, par phases reading it), `stress N`, against the reference output for N (ref-N.txt, MLton's, from the owner's repro/cases/fork5); 2 runs per row. A wrong result here would mean the fix lost an object it moved.
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `f5`: `combo-all in place of f5 (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 569; each run's in runs.tsv.

