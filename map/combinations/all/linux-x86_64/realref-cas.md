### The real-ref CAS fix on Linux with the runner's gcc

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:49 UTC, 101 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| realref, ad12 | 0 right of 1; 1 crashed (compile fails: 1 error(s); first: error: operand type ‘Real64 *’ {aka ‘double *’} is incompatible with argument 1 of ‘__sync_val_compare_and_swap’) | - | compile fails (RefR64_cas or RefR32_cas: __sync_val_compare_and_swap on a real pointer) | yes |
| realref32, ad12 | 0 right of 1; 1 crashed (compile fails: 1 error(s); first: error: operand type ‘Real32 *’ {aka ‘float *’} is incompatible with argument 1 of ‘__sync_val_compare_and_swap’) | - | compile fails (RefR64_cas or RefR32_cas: __sync_val_compare_and_swap on a real pointer) | yes |
| real-ref-cas, ad12 | 0 right of 1; 1 crashed (compile fails: 14 error(s); first: error: operand type ‘Real64 *’ {aka ‘double *’} is incompatible with argument 1 of ‘__sync_val_compare_and_swap’) | - | compile fails (RefR64_cas or RefR32_cas: __sync_val_compare_and_swap on a real pointer) | yes |
| realrefpar, ad12 | 0 right of 1; 1 crashed (compile fails: 2 error(s); first: error: operand type ‘Real64 *’ {aka ‘double *’} is incompatible with argument 1 of ‘__sync_val_compare_and_swap’) | - | compile fails (RefR64_cas or RefR32_cas: __sync_val_compare_and_swap on a real pointer) | yes |
| realcas, ad12 | 0 right of 1; 1 crashed (compile fails: 6 error(s), at ArrayR32_cas x3, ArrayR64_cas x3; first: error: passing argument 1 of ‘ArrayR64_cas’ from incompatible pointer type ) | - | x86-64 (GCC 15): compile fails (ArrayR64_cas, ArrayR32_cas: fork PR 47's case); aarch64 (GCC 13): right | yes |
| realref, rr | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realref32, rr | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| real-ref-cas, rr | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realrefpar, rr | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realcas, rr | 3 right of 3 | 0.01 s | x86-64 (GCC 15): compile fails (ArrayR64_cas, ArrayR32_cas: fork PR 47's case); aarch64 (GCC 13): right | no: right=0 |
| realref, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realref32, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| real-ref-cas, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realrefpar, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realcas, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |

Expectations (manifest.sh, finding): 14 of 15 rows match; 1 don't (1 on a hard expectation).

- C compiler: gcc (gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0), MPL's default flags (`-w` included). Each program is compiled once per build, then run 3 times at procs 4. Right: exit 0 and the output equal to the program's .ok. A failed compile is counted as crashed, with the number of errors, the CAS functions they name, and the first error.
- Builds: ad12 = upstream main ad125186b; rr = the fix, branch fix-realref-cas 1c608c498 (fork PR 53, on ad125186b); rr47 = 1c608c498 merged with fork PR 47's head de7013cb7.
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `rr47`: `combo-all in place of rr47 (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `rr`: `combo-all in place of rr (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1011; each run's in runs.tsv.

