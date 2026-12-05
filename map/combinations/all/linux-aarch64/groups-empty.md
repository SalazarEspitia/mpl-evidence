### restrictAllocInBlock and big static transfers: upstream main against fork PR 21

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 18:45 UTC, 38 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| shift 24191 bits, main | 1 right of 1 | 0.01 s | compiles and prints 24191 | yes |
| shift 24191 bits, fix | 1 right of 1 | 0.00 s | compiles and prints 24191 | yes |
| shift 24192 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 24192 bits, fix | 1 right of 1 | 0.01 s | compiles and prints 24192 | yes |
| shift 24223 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 24223 bits, fix | 1 right of 1 | 0.01 s | compiles and prints 24223 | yes |
| shift 25600 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 25600 bits, fix | 1 right of 1 | 0.01 s | compiles and prints 25600 | yes |
| regression test int-inf.const-shift, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: groups empty | yes |
| regression test int-inf.const-shift, fix | 1 right of 1 | 0.01 s | compiles and prints its .ok (24223) | yes |

Expectations (manifest.sh, finding): 10 of 10 rows match.

- Each program is compiled with the basis, then run once. Right: it compiles, exits 0 and prints the expected value. A failed compile is counted as crashed, with the compiler's error.
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ge`: `combo-all in place of ge (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 675; each run's in runs.tsv.

