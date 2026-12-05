### splitTypes and compareAndSwap: upstream main against fork PR 10

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:51 UTC, 218 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| passes off (the reference), main | 15 right of 15 | 0.00 s | all 15 compile and run | yes |
| splitTypes on, main | 3 right of 15; 12 crashed (compile fails: TypeError (SSA) x5, compile fails: SplitTypes.transform.conTycon: dummy x3, compile fails: SplitTypes.TypeInfo.mergeFresh: Inconsistent tycons in val global x2, compile fails: Fail: st_0 has no RemoveUnused x2) | 0.00 s | 3 right of 15 (t4, t5, cas-int); the other 12 fail to compile: an SSA type error, SplitTypes' conTycon or mergeFresh, or RemoveUnused (macOS, 5677a3830; Linux on t1-t5: 2 of 5) | yes |
| passes off (the reference), fix | 15 right of 15 | 0.00 s | all 15 compile and run | yes |
| splitTypes on, fix | 15 right of 15 | 0.00 s | 15 right of 15: each compiles and prints what it prints with the passes off | yes |

Expectations (manifest.sh, finding): 4 of 4 rows match.

- main with splitTypes on: compiled splittypes-t4, splittypes-t5, cas-int; failed to compile splittypes-t1, splittypes-t2, splittypes-t3, ac-con, ac-bool, ac-case, rc-old-only, ac-old-only, cas-single, rc-discard, ac-discard, bool-discard.
- fix with splitTypes on: compiled splittypes-t1, splittypes-t2, splittypes-t3, splittypes-t4, splittypes-t5, ac-con, ac-bool, ac-case, rc-old-only, ac-old-only, cas-int, cas-single, rc-discard, ac-discard, bool-discard; failed to compile none.
- Each program is compiled twice on each build, with the passes off and with `-enable-pass splitTypes1 -enable-pass splitTypes2`, then run once each. Right: with the passes on it compiles, exits 0 and prints what the same build prints with them off. A failed compile is counted as crashed, with the compiler's error.
- TEMPORARY (branch tmp-combo-rest): the builds f5 cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd rr rr47 ebr are all the combination combo-rest (bfaa2be05: fork PRs 5 10 18 21 23 28 29 30 31 39 40 44 47 48 51 53, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `st`: `combo-rest in place of st (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 630; each run's in runs.tsv.

