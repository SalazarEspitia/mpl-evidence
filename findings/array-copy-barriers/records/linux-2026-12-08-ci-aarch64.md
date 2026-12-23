### Array.copy through the barriers (fork PR 60): MPL's examples and the regression suite against main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-08 00:24 UTC, 2432 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, fix | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, main against the fix, run by run | identical, run by run (52 runs) | - | identical | yes |
| regression suite, main | 211 PASS of 256 tests; not PASS: 10 RAN(no .ok) exit0; 11 RAN(no .ok) exit0; 12 RAN(no .ok) exit0; 13 RAN(no .ok) exit0; 14 RAN(no .ok) exit0; 23 BUILT(nonterm); 3 RAN(no .ok) exit0; 4 RAN(no .ok) exit0; 5 RAN(no .ok) exit0; 6 RAN(no .ok) exit0; 7 RAN(no .ok) exit0; 8 RAN(no .ok) exit0; 9 RAN(no .ok) exit0; abcde BUILT(nonterm); all-overloads RAN(no .ok) exit0; array-copy-par DIFF signal-SIGABRT; basis-sharing RAN(no .ok) exit0; char0 RAN(no .ok) exit0; cobol RAN(no .ok) exit0; comment-end RAN(no .ok) exit0; cycle BUILT(nonterm); dead BUILT(nonterm); default-overloads RAN(no .ok) exit0; eqtype RAN(no .ok) exit0; ex BUILT(nonterm); exn2 RAN(no .ok) exit0; expansive-valbind RAN(no .ok) exit0; ffi-opaque RAN(no .ok) exit0; filesys DIFF exit0; format RAN(no .ok) exit0; lib RAN(no .ok) exit0; modules RAN(no .ok) exit0; msort RAN(no .ok) exit0; only-one-exception BUILT(nonterm); posix-procenv RAN(no .ok) exit0; pseudokit RAN(no .ok) exit0; real DIFF exit0; same-fringe DIFF exit1; serialize SKIP(upstream); sigs RAN(no .ok) exit0; taut RAN(no .ok) exit0; thread-switch DIFF exit1; thread0 DIFF exit1; thread1 DIFF exit1; type-check RAN(no .ok) exit0 | - | - | - |
| array-copy-par, main | DIFF signal-SIGABRT | - | DIFF (a crash) | yes |
| regression suite, fix | 212 PASS of 256 tests; not PASS: 10 RAN(no .ok) exit0; 11 RAN(no .ok) exit0; 12 RAN(no .ok) exit0; 13 RAN(no .ok) exit0; 14 RAN(no .ok) exit0; 23 BUILT(nonterm); 3 RAN(no .ok) exit0; 4 RAN(no .ok) exit0; 5 RAN(no .ok) exit0; 6 RAN(no .ok) exit0; 7 RAN(no .ok) exit0; 8 RAN(no .ok) exit0; 9 RAN(no .ok) exit0; abcde BUILT(nonterm); all-overloads RAN(no .ok) exit0; basis-sharing RAN(no .ok) exit0; char0 RAN(no .ok) exit0; cobol RAN(no .ok) exit0; comment-end RAN(no .ok) exit0; cycle BUILT(nonterm); dead BUILT(nonterm); default-overloads RAN(no .ok) exit0; eqtype RAN(no .ok) exit0; ex BUILT(nonterm); exn2 RAN(no .ok) exit0; expansive-valbind RAN(no .ok) exit0; ffi-opaque RAN(no .ok) exit0; filesys DIFF exit0; format RAN(no .ok) exit0; lib RAN(no .ok) exit0; modules RAN(no .ok) exit0; msort RAN(no .ok) exit0; only-one-exception BUILT(nonterm); posix-procenv RAN(no .ok) exit0; pseudokit RAN(no .ok) exit0; real DIFF exit0; same-fringe DIFF exit1; serialize SKIP(upstream); sigs RAN(no .ok) exit0; taut RAN(no .ok) exit0; thread-switch DIFF exit1; thread0 DIFF exit1; thread1 DIFF exit1; type-check RAN(no .ok) exit0 | - | - | - |
| array-copy-par, fix | PASS | - | PASS | yes |
| regression suite, main against the fix | different: 1 tests: array-copy-par: A DIFF, B PASS | - | different: 1 tests: array-copy-par | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.
- suite: MLton's regression suite from the fix's regression/ folder on both builds (common/regsuite.sh run, flags -type-check true); each side's results.txt and the comparison in out/runs/suite/.
- Builds (TEMPORARY, branch tmp-seqcopy): main = upstream 3c6935eb2 (m3c); the fix = fix-seqcopy-barrier be0a84d49 (sqc, fork PR 60), on 3c6935eb2.

Builds:

Peak memory per run (MB, from /usr/bin/time -v): largest 9; each run's in runs.tsv.

