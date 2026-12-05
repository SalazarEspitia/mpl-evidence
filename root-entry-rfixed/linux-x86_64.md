### Walk bug 2: main against fork PR 56 (RFixed)

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 15:19 UTC, 556 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| rootentry, release: main, procs 4 | 3 right of 3 | 0.04 s | macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused) | - |
| rootimm, release: main, procs 4 | 3 right of 3 | 0.04 s | macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused) | - |
| rootentry, release: main, procs 4, 100 rounds | 3 right of 3 | 0.26 s | macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused) | - |
| rootimm, release: main, procs 4, 100 rounds | 3 right of 3 | 0.26 s | macOS: damaged or crashed; Linux CI: right (the freed memory not yet reused) | - |
| rootentry, debug runtime: main, procs 4 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | stops at an assertion or wrong | yes |
| rootentry, release: r56, procs 4 | 3 right of 3 | 0.23 s | right | yes |
| rootentry, release: r56, procs 8 | 3 right of 3 | 0.29 s | right | yes |
| rootentry, release: r56, procs 4, small Y | 3 right of 3 | 0.10 s | right | yes |
| rootimm, release: r56, procs 4 | 3 right of 3 | 0.23 s | right | yes |
| rootentry, debug runtime: r56, procs 4 | 2 right of 2 | 4.64 s | right, no assertion | yes |
| rootentry, debug runtime: r56, procs 8 | 2 right of 2 | 6.62 s | right, no assertion | yes |
| rootimm, debug runtime: r56, procs 4 | 2 right of 2 | 4.47 s | right, no assertion | yes |
| control (no re-walk): rootentry, main, procs 4 | 1 right of 1 | 0.13 s | right | yes |
| control (no re-walk): rootimm, main, procs 4 | 1 right of 1 | 0.13 s | right | yes |
| control (no re-walk): rootentry, r56, procs 4 | 1 right of 1 | 0.13 s | right | yes |
| control (no re-walk): rootimm, r56, procs 4 | 1 right of 1 | 0.13 s | right | yes |
| stalesrc, debug runtime: main, procs 4 | 35 right of 40; 5 crashed (SIGABRT: Assertion HM_HH_getDepth(HM_getLevelHead(chunk)) != 1 failed. x5) | 0.13 s | right, but for a few stops at decheck.c, on both builds | - |
| stalesrc, debug runtime: r56, procs 4 | 35 right of 40; 4 crashed (SIGABRT: Assertion HM_HH_getDepth(HM_getLevelHead(chunk)) != 1 failed. x4); 1 hung | 0.13 s | right, but for a few stops at decheck.c, on both builds | - |

Expectations (manifest.sh, finding): 12 of 12 rows match.

- Builds: main = upstream ad125186b; r56 = fix-root-entry-rfixed 076b8f6c2 (fork PR 56, two commits on ad125186b). rootentry/rootimm are right when the summary line says damaged 0 invalid 0; stalesrc when it reaches its last line.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `r56`: `fix-root-entry-rfixed (fork PR 56, RFixed)` (fork:076b8f6c2d4d7e6dd0c6d4366edf7198bcb84698), tree acf1789ea, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 53; each run's in runs.tsv.

