### Walk bug 1: main against fork PR 55 (change (a))

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-24 03:19 UTC, 135 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| walkclear, release: main, procs 4 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 2 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, release: main, procs 8 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 8, rd 2 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 1 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, debug runtime: main, procs 4 | 0 right of 2; 2 wrong | - | wrong (writes lost), no assertion | yes |
| walkgap, debug runtime: main, procs 4, rd 2 | 0 right of 2; 1 crashed (SIGSEGV in Chunk_17); 1 wrong | - | wrong (writes lost), no assertion | yes |
| control (no walk): walkclear, main, procs 4 | 1 right of 1 | 0.17 s | right | yes |
| control (no walk): walkgap, main, procs 4 | 1 right of 1 | 0.14 s | right | yes |
| walkclear, release: w55, procs 4 | 3 right of 3 | 0.15 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 2 | 3 right of 3 | 0.14 s | right (0 lost) | yes |
| walkclear, release: w55, procs 8 | 3 right of 3 | 0.17 s | right (0 lost) | yes |
| walkgap, release: w55, procs 8, rd 2 | 3 right of 3 | 0.18 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 1 | 3 right of 3 | 0.14 s | right (0 lost) | yes |
| walkclear, debug runtime: w55, procs 4 | 2 right of 2 | 2.52 s | right, no assertion | yes |
| walkgap, debug runtime: w55, procs 4, rd 2 | 2 right of 2 | 2.57 s | right, no assertion | yes |
| control (no walk): walkclear, w55, procs 4 | 1 right of 1 | 0.15 s | right | yes |
| control (no walk): walkgap, w55, procs 4 | 1 right of 1 | 0.15 s | right | yes |

Expectations (manifest.sh, finding): 18 of 18 rows match.

- Builds: main = upstream 41dbc1ad9; w55 = fix-walk-list-depth 8575f56d7 (fork PR 55: one commit, main 41dbc1ad9 merged in). A run is right when the program's summary line says lost 0.

Builds:
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)
- `w55-8575`: `fix-walk-list-depth 8575f56d7 (fork PR 55, main 41dbc1ad9 merged in)` (fork:8575f56d75987cd5d44c2d21f7e0ea072f75250f), tree e8beb6058, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 31; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (1)</summary>

```
walkgap, debug runtime: main, procs 4, rd 2 run 1: SIGSEGV, fault address 0x5613c41f9a60, frames: Chunk_17 < MLton_trampoline < MLton_main < libc.so.6+0x2a8c1
```
</details>

