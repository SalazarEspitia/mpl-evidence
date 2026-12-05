### The real-ref CAS fix on Linux with the runner's gcc

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 13:56 UTC, 100 s.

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
| realcas, rr | 0 right of 1; 1 crashed (compile fails: 6 error(s), at ArrayR32_cas x3, ArrayR64_cas x3; first: error: passing argument 1 of ‘ArrayR64_cas’ from incompatible pointer type ) | - | x86-64 (GCC 15): compile fails (ArrayR64_cas, ArrayR32_cas: fork PR 47's case); aarch64 (GCC 13): right | yes |
| realref, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realref32, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| real-ref-cas, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realrefpar, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |
| realcas, rr47 | 3 right of 3 | 0.01 s | right: compiles and prints its .ok | yes |

Expectations (manifest.sh, finding): 15 of 15 rows match.

- C compiler: gcc (gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0), MPL's default flags (`-w` included). Each program is compiled once per build, then run 3 times at procs 4. Right: exit 0 and the output equal to the program's .ok. A failed compile is counted as crashed, with the number of errors, the CAS functions they name, and the first error.
- Builds: ad12 = upstream main ad125186b; rr = the fix, branch fix-realref-cas 1c608c498 (fork PR 53, on ad125186b); rr47 = 1c608c498 merged with fork PR 47's head de7013cb7.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `rr47`: `fix-realref-cas + fix-refp-cas-gcc14 (fork PRs 53 and 47)` (fork:1c608c49844ff90b69bafe0242eb38afc7a4df5b + fork:de7013cb7f74e019f1a4194181d15ab57683addd), tree 49b136e38, built by common/build.sh (fresh)
- `rr`: `fix-realref-cas (fork PR 53, on ad125186b)` (fork:1c608c49844ff90b69bafe0242eb38afc7a4df5b), tree e6bdc9aea, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1011; each run's in runs.tsv.

