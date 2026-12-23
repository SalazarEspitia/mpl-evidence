### restrictAllocInBlock and big static transfers: upstream main against fork PR 21

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-23 01:29 UTC, 33 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| shift 24191 bits, main | 1 right of 1 | 0.00 s | compiles and prints 24191 | yes |
| shift 24191 bits, fix | 1 right of 1 | 0.00 s | compiles and prints 24191 | yes |
| shift 24192 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 24192 bits, fix | 1 right of 1 | 0.00 s | compiles and prints 24192 | yes |
| shift 24223 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 24223 bits, fix | 1 right of 1 | 0.00 s | compiles and prints 24223 | yes |
| shift 25600 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 25600 bits, fix | 1 right of 1 | 0.00 s | compiles and prints 25600 | yes |
| regression test int-inf.const-shift, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: groups empty | yes |
| regression test int-inf.const-shift, fix | 1 right of 1 | 0.00 s | compiles and prints its .ok (25600) | yes |

Expectations (manifest.sh, finding): 10 of 10 rows match.

- Each program is compiled with the basis, then run once. Right: it compiles, exits 0 and prints the expected value. A failed compile is counted as crashed, with the compiler's error.

Builds:
- `ge`: `fix-groups-empty a7548d9d4 (fork PR 21)` (fork:a7548d9d40b4d417e56892f87d8d4db0e97bb3cf), tree 99f591b82, built by common/build.sh (fresh)
- `up-e356`: `upstream main e356252d5` (up:e356252d528992b0f170fd05dd09487fa7ac805e), tree 4b562d689, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 675; each run's in runs.tsv.

