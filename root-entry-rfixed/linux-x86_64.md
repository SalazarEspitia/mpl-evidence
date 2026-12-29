### Walk bug 2: main against fork PR 56 (RFixed)

Platform: `linux-x86_64` (Linux 7.0.0-1021-aws x86_64, 4 cores), 2026-12-29 06:46 UTC, 1350 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| rootentry, release: main, procs 4 | 3 right of 3 | 0.02 s | macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused) | - |
| rootimm, release: main, procs 4 | 3 right of 3 | 0.02 s | macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused) | - |
| rootentry, release: main, procs 4, 100 rounds | 3 right of 3 | 0.21 s | macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused) | - |
| rootimm, release: main, procs 4, 100 rounds | 3 right of 3 | 0.21 s | macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused) | - |
| rootentry, debug runtime: main, procs 4 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | stops at an assertion or wrong | yes |
| rootentry, release: r56, procs 4 | 3 right of 3 | 0.19 s | right | yes |
| rootentry, release: r56, procs 8 | 3 right of 3 | 0.25 s | right | yes |
| rootentry, release: r56, procs 4, small Y | 3 right of 3 | 0.07 s | right | yes |
| rootimm, release: r56, procs 4 | 3 right of 3 | 0.19 s | right | yes |
| rootentry, debug runtime: r56, procs 4 | 2 right of 2 | 7.99 s | right, no assertion | yes |
| rootentry, debug runtime: r56, procs 8 | 2 right of 2 | 8.87 s | right, no assertion | yes |
| rootimm, debug runtime: r56, procs 4 | 2 right of 2 | 8.33 s | right, no assertion | yes |
| control (no re-walk): rootentry, main, procs 4 | 1 right of 1 | 0.10 s | right | yes |
| control (no re-walk): rootimm, main, procs 4 | 1 right of 1 | 0.11 s | right | yes |
| control (no re-walk): rootentry, r56, procs 4 | 1 right of 1 | 0.10 s | right | yes |
| control (no re-walk): rootimm, r56, procs 4 | 1 right of 1 | 0.11 s | right | yes |
| stalesrc, debug runtime: main, procs 4 | 20 right of 40; 20 crashed (SIGABRT: Assertion HM_HH_getDepth(HM_getLevelHead(chunk)) != 1 failed. x20) | 0.12 s | right, but for a few stops at decheck.c, on both builds | - |
| stalesrc, debug runtime: r56, procs 4 | 24 right of 40; 16 crashed (SIGABRT: Assertion HM_HH_getDepth(HM_getLevelHead(chunk)) != 1 failed. x16) | 0.13 s | right, but for a few stops at decheck.c, on both builds | - |

Expectations (manifest.sh, finding): 12 of 12 rows match.

- Builds: main = upstream 41dbc1ad9; r56 = fix-root-entry-rfixed b9baf1ff8 (fork PR 56: two commits, main 41dbc1ad9 merged in). rootentry/rootimm are right when the summary line says damaged 0 invalid 0; stalesrc when it reaches its last line.

Builds:
- `r56-b9ba`: `fix-root-entry-rfixed b9baf1ff8 (fork PR 56, main 41dbc1ad9 merged in)` (fork:b9baf1ff80edbd74af6aa072bb764bbeb95d0c98), tree d7dddef4e, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 63; each run's in runs.tsv.

