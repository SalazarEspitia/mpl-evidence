### combo-rest (fork PRs 5 10 18 21 23 28 29 30 31 39 40 44 47 48 51 53): MPL's examples and the regression suite against main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 20:04 UTC, 1627 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, combo | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, main against the combination, run by run | identical, run by run (52 runs) | - | identical | yes |
| regression suite, main | 209 PASS of 254 tests; not PASS: 10 RAN(no .ok) exit0; 11 RAN(no .ok) exit0; 12 RAN(no .ok) exit0; 13 RAN(no .ok) exit0; 14 RAN(no .ok) exit0; 23 BUILT(nonterm); 3 RAN(no .ok) exit0; 4 RAN(no .ok) exit0; 5 RAN(no .ok) exit0; 6 RAN(no .ok) exit0; 7 RAN(no .ok) exit0; 8 RAN(no .ok) exit0; 9 RAN(no .ok) exit0; abcde BUILT(nonterm); all-overloads RAN(no .ok) exit0; basis-sharing RAN(no .ok) exit0; char0 RAN(no .ok) exit0; cobol RAN(no .ok) exit0; comment-end RAN(no .ok) exit0; cycle BUILT(nonterm); dead BUILT(nonterm); default-overloads RAN(no .ok) exit0; eqtype RAN(no .ok) exit0; ex BUILT(nonterm); exn2 RAN(no .ok) exit0; expansive-valbind RAN(no .ok) exit0; ffi-opaque RAN(no .ok) exit0; filesys DIFF exit0; format RAN(no .ok) exit0; lib RAN(no .ok) exit0; modules RAN(no .ok) exit0; msort RAN(no .ok) exit0; only-one-exception BUILT(nonterm); posix-procenv RAN(no .ok) exit0; pseudokit RAN(no .ok) exit0; real DIFF exit0; ref-flatten-cas COMPILE-FAIL; same-fringe DIFF exit1; serialize SKIP(upstream); sigs RAN(no .ok) exit0; taut RAN(no .ok) exit0; thread-switch DIFF exit1; thread0 DIFF exit1; thread1 DIFF exit1; type-check RAN(no .ok) exit0 | - | - | - |
| regression suite, combo | 212 PASS of 256 tests; not PASS: 10 RAN(no .ok) exit0; 11 RAN(no .ok) exit0; 12 RAN(no .ok) exit0; 13 RAN(no .ok) exit0; 14 RAN(no .ok) exit0; 23 BUILT(nonterm); 3 RAN(no .ok) exit0; 4 RAN(no .ok) exit0; 5 RAN(no .ok) exit0; 6 RAN(no .ok) exit0; 7 RAN(no .ok) exit0; 8 RAN(no .ok) exit0; 9 RAN(no .ok) exit0; abcde BUILT(nonterm); all-overloads RAN(no .ok) exit0; basis-sharing RAN(no .ok) exit0; char0 RAN(no .ok) exit0; cobol RAN(no .ok) exit0; comment-end RAN(no .ok) exit0; cycle BUILT(nonterm); dead BUILT(nonterm); default-overloads RAN(no .ok) exit0; eqtype RAN(no .ok) exit0; ex BUILT(nonterm); exn2 RAN(no .ok) exit0; expansive-valbind RAN(no .ok) exit0; ffi-opaque RAN(no .ok) exit0; filesys DIFF exit0; format RAN(no .ok) exit0; lib RAN(no .ok) exit0; modules RAN(no .ok) exit0; msort RAN(no .ok) exit0; only-one-exception BUILT(nonterm); posix-procenv RAN(no .ok) exit0; pseudokit RAN(no .ok) exit0; real DIFF exit0; same-fringe DIFF exit1; serialize SKIP(upstream); sigs RAN(no .ok) exit0; taut RAN(no .ok) exit0; thread-switch DIFF exit1; thread0 DIFF exit1; thread1 DIFF exit1; type-check RAN(no .ok) exit0 | - | - | - |
| regression suite, main against the combination | different: 3 tests: int-inf.const-shift: A (none), B PASS; real-ref-cas: A (none), B PASS; ref-flatten-cas: A COMPILE-FAIL, B PASS | - | identical | no: text~^identical |

Expectations (manifest.sh, finding): 3 of 4 rows match; 1 don't (1 on a hard expectation).

- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.
- suite: MLton's regression suite (common/regsuite.sh pair ad12 combo, flags -type-check true); each side's results.txt and the comparison in out/runs/suite/.
- Builds (TEMPORARY, branch tmp-combo-rest): main = upstream ad125186b (ad12); combo = combo-rest bfaa2be05 (fork PRs 5 10 18 21 23 28 29 30 31 39 40 44 47 48 51 53, merged onto ad125186b by repro/combo-merge.py).
- TEMPORARY (branch tmp-combo-rest): the builds f5 cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd rr rr47 ebr are all the combination combo-rest (bfaa2be05: fork PRs 5 10 18 21 23 28 29 30 31 39 40 44 47 48 51 53, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:

Peak memory per run (MB, from /usr/bin/time -v): largest 10; each run's in runs.tsv.

