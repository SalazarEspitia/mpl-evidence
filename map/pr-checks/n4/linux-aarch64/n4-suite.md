### the atomics version test (fix-atomics-version-test) on 10112587c: header choice, MPL's examples and the regression suite against main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-09 00:26 UTC, 2488 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| atomics header, gcc 13.3.0 | main=lt48 fix=gte48 | - | main=lt48 fix=gte48 | yes |
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, fix | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, main against the fix, run by run | identical, run by run (52 runs) | - | identical | yes |
| regression suite, main | 211 PASS of 255 tests; not PASS: 10 RAN(no .ok) exit0; 11 RAN(no .ok) exit0; 12 RAN(no .ok) exit0; 13 RAN(no .ok) exit0; 14 RAN(no .ok) exit0; 23 BUILT(nonterm); 3 RAN(no .ok) exit0; 4 RAN(no .ok) exit0; 5 RAN(no .ok) exit0; 6 RAN(no .ok) exit0; 7 RAN(no .ok) exit0; 8 RAN(no .ok) exit0; 9 RAN(no .ok) exit0; abcde BUILT(nonterm); all-overloads RAN(no .ok) exit0; basis-sharing RAN(no .ok) exit0; char0 RAN(no .ok) exit0; cobol RAN(no .ok) exit0; comment-end RAN(no .ok) exit0; cycle BUILT(nonterm); dead BUILT(nonterm); default-overloads RAN(no .ok) exit0; eqtype RAN(no .ok) exit0; ex BUILT(nonterm); exn2 RAN(no .ok) exit0; expansive-valbind RAN(no .ok) exit0; ffi-opaque RAN(no .ok) exit0; filesys DIFF exit0; format RAN(no .ok) exit0; lib RAN(no .ok) exit0; modules RAN(no .ok) exit0; msort RAN(no .ok) exit0; only-one-exception BUILT(nonterm); posix-procenv RAN(no .ok) exit0; pseudokit RAN(no .ok) exit0; real DIFF exit0; same-fringe DIFF exit1; serialize SKIP(upstream); sigs RAN(no .ok) exit0; taut RAN(no .ok) exit0; thread-switch DIFF exit1; thread0 DIFF exit1; thread1 DIFF exit1; type-check RAN(no .ok) exit0 | - | - | - |
| regression suite, fix | 211 PASS of 255 tests; not PASS: 10 RAN(no .ok) exit0; 11 RAN(no .ok) exit0; 12 RAN(no .ok) exit0; 13 RAN(no .ok) exit0; 14 RAN(no .ok) exit0; 23 BUILT(nonterm); 3 RAN(no .ok) exit0; 4 RAN(no .ok) exit0; 5 RAN(no .ok) exit0; 6 RAN(no .ok) exit0; 7 RAN(no .ok) exit0; 8 RAN(no .ok) exit0; 9 RAN(no .ok) exit0; abcde BUILT(nonterm); all-overloads RAN(no .ok) exit0; basis-sharing RAN(no .ok) exit0; char0 RAN(no .ok) exit0; cobol RAN(no .ok) exit0; comment-end RAN(no .ok) exit0; cycle BUILT(nonterm); dead BUILT(nonterm); default-overloads RAN(no .ok) exit0; eqtype RAN(no .ok) exit0; ex BUILT(nonterm); exn2 RAN(no .ok) exit0; expansive-valbind RAN(no .ok) exit0; ffi-opaque RAN(no .ok) exit0; filesys DIFF exit0; format RAN(no .ok) exit0; lib RAN(no .ok) exit0; modules RAN(no .ok) exit0; msort RAN(no .ok) exit0; only-one-exception BUILT(nonterm); posix-procenv RAN(no .ok) exit0; pseudokit RAN(no .ok) exit0; real DIFF exit0; same-fringe DIFF exit1; serialize SKIP(upstream); sigs RAN(no .ok) exit0; taut RAN(no .ok) exit0; thread-switch DIFF exit1; thread0 DIFF exit1; thread1 DIFF exit1; type-check RAN(no .ok) exit0 | - | - | - |
| regression suite, main against the fix | identical, test by test (255 tests) | - | identical | yes |

Expectations (manifest.sh, finding): 5 of 5 rows match.

- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.
- suite: MLton's regression suite (common/regsuite.sh pair up-1011 n4, flags -type-check true); each side's results.txt and the comparison in out/runs/suite/.
- Builds (TEMPORARY, branch tmp-n4): main = upstream 10112587c (up-1011); fix = fix-atomics-version-test bc0f96c37 (n4), one commit on 10112587c.

Builds:

Peak memory per run (MB, from /usr/bin/time -v): largest 8; each run's in runs.tsv.

