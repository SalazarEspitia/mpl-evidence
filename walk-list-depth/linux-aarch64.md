### Walk bug 1: main against fork PR 55 (change (a))

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-24 03:07 UTC, 122 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| walkclear, release: main, procs 4 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 2 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, release: main, procs 8 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 8, rd 2 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 1 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, debug runtime: main, procs 4 | 0 right of 2; 2 wrong | - | wrong (writes lost), no assertion | yes |
| walkgap, debug runtime: main, procs 4, rd 2 | 0 right of 2; 2 wrong | - | wrong (writes lost), no assertion | yes |
| control (no walk): walkclear, main, procs 4 | 1 right of 1 | 0.20 s | right | yes |
| control (no walk): walkgap, main, procs 4 | 1 right of 1 | 0.20 s | right | yes |
| walkclear, release: w55, procs 4 | 3 right of 3 | 0.20 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 2 | 3 right of 3 | 0.20 s | right (0 lost) | yes |
| walkclear, release: w55, procs 8 | 3 right of 3 | 0.24 s | right (0 lost) | yes |
| walkgap, release: w55, procs 8, rd 2 | 3 right of 3 | 0.25 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 1 | 3 right of 3 | 0.20 s | right (0 lost) | yes |
| walkclear, debug runtime: w55, procs 4 | 2 right of 2 | 4.36 s | right, no assertion | yes |
| walkgap, debug runtime: w55, procs 4, rd 2 | 2 right of 2 | 4.59 s | right, no assertion | yes |
| control (no walk): walkclear, w55, procs 4 | 1 right of 1 | 0.20 s | right | yes |
| control (no walk): walkgap, w55, procs 4 | 1 right of 1 | 0.20 s | right | yes |

Expectations (manifest.sh, finding): 18 of 18 rows match.

- Builds: main = upstream 41dbc1ad9; w55 = fix-walk-list-depth 8575f56d7 (fork PR 55: one commit, main 41dbc1ad9 merged in). A run is right when the program's summary line says lost 0.

Builds:
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)
- `w55-8575`: `fix-walk-list-depth 8575f56d7 (fork PR 55, main 41dbc1ad9 merged in)` (fork:8575f56d75987cd5d44c2d21f7e0ea072f75250f), tree e8beb6058, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 31; each run's in runs.tsv.

