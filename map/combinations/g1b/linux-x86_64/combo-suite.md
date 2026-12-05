### combo-g1b (fork PRs 38 43 45 46 50 52 54 55 56 57 59): MPL's examples and the regression suite against main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:15 UTC, 1917 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, combo | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, main against the combination, run by run | identical, run by run (52 runs) | - | identical | yes |
| regression suite, main | 209 PASS of 254 tests; not PASS: 10 RAN(no .ok) exit0; 11 RAN(no .ok) exit0; 12 RAN(no .ok) exit0; 13 RAN(no .ok) exit0; 14 RAN(no .ok) exit0; 23 BUILT(nonterm); 3 RAN(no .ok) exit0; 4 RAN(no .ok) exit0; 5 RAN(no .ok) exit0; 6 RAN(no .ok) exit0; 7 RAN(no .ok) exit0; 8 RAN(no .ok) exit0; 9 RAN(no .ok) exit0; abcde BUILT(nonterm); all-overloads RAN(no .ok) exit0; basis-sharing RAN(no .ok) exit0; char0 RAN(no .ok) exit0; cobol RAN(no .ok) exit0; comment-end RAN(no .ok) exit0; cycle BUILT(nonterm); dead BUILT(nonterm); default-overloads RAN(no .ok) exit0; eqtype RAN(no .ok) exit0; ex BUILT(nonterm); exn2 RAN(no .ok) exit0; expansive-valbind RAN(no .ok) exit0; ffi-opaque RAN(no .ok) exit0; filesys DIFF exit0; format RAN(no .ok) exit0; lib RAN(no .ok) exit0; modules RAN(no .ok) exit0; msort RAN(no .ok) exit0; only-one-exception BUILT(nonterm); posix-procenv RAN(no .ok) exit0; pseudokit RAN(no .ok) exit0; real DIFF exit0; ref-flatten-cas COMPILE-FAIL; same-fringe DIFF exit1; serialize SKIP(upstream); sigs RAN(no .ok) exit0; taut RAN(no .ok) exit0; thread-switch DIFF exit1; thread0 DIFF exit1; thread1 DIFF exit1; type-check RAN(no .ok) exit0 | - | - | - |
| regression suite, combo | 209 PASS of 254 tests; not PASS: 10 RAN(no .ok) exit0; 11 RAN(no .ok) exit0; 12 RAN(no .ok) exit0; 13 RAN(no .ok) exit0; 14 RAN(no .ok) exit0; 23 BUILT(nonterm); 3 RAN(no .ok) exit0; 4 RAN(no .ok) exit0; 5 RAN(no .ok) exit0; 6 RAN(no .ok) exit0; 7 RAN(no .ok) exit0; 8 RAN(no .ok) exit0; 9 RAN(no .ok) exit0; abcde BUILT(nonterm); all-overloads RAN(no .ok) exit0; basis-sharing RAN(no .ok) exit0; char0 RAN(no .ok) exit0; cobol RAN(no .ok) exit0; comment-end RAN(no .ok) exit0; cycle BUILT(nonterm); dead BUILT(nonterm); default-overloads RAN(no .ok) exit0; eqtype RAN(no .ok) exit0; ex BUILT(nonterm); exn2 RAN(no .ok) exit0; expansive-valbind RAN(no .ok) exit0; ffi-opaque RAN(no .ok) exit0; filesys DIFF exit0; format RAN(no .ok) exit0; lib RAN(no .ok) exit0; modules RAN(no .ok) exit0; msort RAN(no .ok) exit0; only-one-exception BUILT(nonterm); posix-procenv RAN(no .ok) exit0; pseudokit RAN(no .ok) exit0; real DIFF exit0; ref-flatten-cas COMPILE-FAIL; same-fringe DIFF exit1; serialize SKIP(upstream); sigs RAN(no .ok) exit0; taut RAN(no .ok) exit0; thread-switch DIFF exit1; thread0 DIFF exit1; thread1 DIFF exit1; type-check RAN(no .ok) exit0 | - | - | - |
| regression suite, main against the combination | identical, test by test (254 tests) | - | identical | yes |

Expectations (manifest.sh, finding): 4 of 4 rows match.

- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.
- suite: MLton's regression suite (common/regsuite.sh pair ad12 combo, flags -type-check true); each side's results.txt and the comparison in out/runs/suite/.
- Builds (TEMPORARY, branch tmp-combo-g1b): main = upstream ad125186b (ad12); combo = combo-g1b 0867004d2 (fork PRs 38 43 45 46 50 52 54 55 56 57 59, merged onto ad125186b by repro/combo-merge.py).
- TEMPORARY (branch tmp-combo-g1b): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1b (0867004d2: fork PRs 38 43 45 46 50 52 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:

Peak memory per run (MB, from /usr/bin/time -v): largest 10; each run's in runs.tsv.

