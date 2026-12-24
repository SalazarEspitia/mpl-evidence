### A local collection drops a pinned object's remembered entry: main against fork PR 83

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-24 03:16 UTC, 884 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| stress, early, release: main | 150 right of 150 | 1.79 s | rarely wrong (a kept cell holds a newer allocation); a run here may show none | no (soft): bad>=1 |
| stress, early, release: 83 | 150 right of 150 | 1.78 s | right | yes |
| stress, early, release: 82 | 50 right of 50 | 1.78 s | rarely wrong or crashed, as main | yes |
| stress, early, release: 82 + 83 | 50 right of 50 | 1.77 s | right | yes |
| stress, early, debug runtime: main | 2 right of 2 | 19.27 s | right in these few runs, no assertion | yes |
| stress, early, debug runtime: 83 | 2 right of 2 | 22.93 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 5 of 6 rows match; 1 don't (0 on a hard expectation).

- Builds: main = upstream 41dbc1ad9; 83 = fix-lgc-tospace-entry e56dced85 (fork PR 83: one commit, main 41dbc1ad9 merged in); 82 = fix-cc-chain-suspect 83fbbe534 (fork PR 82, the same main merged in); 82 + 83 = the two merged. A run is right when the program's summary line says wrong 0. Release runs: 10 rounds; debug runs: 3 rounds, heartbeat-us 5000.

Builds:
- `s82-83fb`: `fix-cc-chain-suspect 83fbbe534 (fork PR 82, main 41dbc1ad9 merged in)` (fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d), tree e6ff5f679, built by common/build.sh (fresh)
- `s82t83-41db`: `fix-cc-chain-suspect + fix-lgc-tospace-entry (fork PRs 82 and 83, on main 41dbc1ad9)` (fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d + fork:e56dced85e8d37065569eae71733de101f4a9327), tree 0c500d0ce, built by common/build.sh (fresh)
- `t83-e56d`: `fix-lgc-tospace-entry e56dced85 (fork PR 83, main 41dbc1ad9 merged in)` (fork:e56dced85e8d37065569eae71733de101f4a9327), tree 38d978e26, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 487; each run's in runs.tsv.

