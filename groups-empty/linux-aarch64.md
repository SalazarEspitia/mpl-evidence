### restrictAllocInBlock and big static transfers: upstream main against fork PR 21

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-01 23:01 UTC, 36 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| shift 24191 bits, main | 1 right of 1 | 0.01 s | compiles and prints 24191 | yes |
| shift 24191 bits, fix | 1 right of 1 | 0.00 s | compiles and prints 24191 | yes |
| shift 24192 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 24192 bits, fix | 1 right of 1 | 0.01 s | compiles and prints 24192 | yes |
| shift 24223 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 24223 bits, fix | 1 right of 1 | 0.00 s | compiles and prints 24223 | yes |
| shift 25600 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 25600 bits, fix | 1 right of 1 | 0.00 s | compiles and prints 25600 | yes |
| regression test int-inf.const-shift, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: groups empty | yes |
| regression test int-inf.const-shift, fix | 1 right of 1 | 0.00 s | compiles and prints its .ok (24223) | yes |

Expectations (manifest.sh, finding): 10 of 10 rows match.

- Each program is compiled with the basis, then run once. Right: it compiles, exits 0 and prints the expected value. A failed compile is counted as crashed, with the compiler's error.

Builds:
- `ge`: `fix-groups-empty (fork PR 21)` (fork:f2a77a3ebc5e0b28a7476b1d65d0deb7c3604f59), tree f92f18121, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 675; each run's in runs.tsv.

