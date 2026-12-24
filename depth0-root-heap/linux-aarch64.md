### The root heap at depth 0 (issue 115): upstream main against designs A, E and option 1

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-24 03:03 UTC, 192 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| loop, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| loop, procs 1, A (PR 23) | 1 right of 1 | 0.73 s | right, as MLton | yes |
| loop, procs 1, E (PR 34) | 1 right of 1 | 0.74 s | right, as MLton | yes |
| loop, procs 1, option 1 (PR 35) | 1 right of 1 | 0.73 s | right, as MLton | yes |
| loop, procs 1, peak memory (MB) | main over 2649 (stopped), A (PR 23) 3, E (PR 34) 3, option 1 (PR 35) 3; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 3596, the designs 3; macOS: main past the cap, the designs 4 | yes |
| live, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| live, procs 1, A (PR 23) | 1 right of 1 | 1.81 s | right, as MLton | yes |
| live, procs 1, E (PR 34) | 1 right of 1 | 1.85 s | right, as MLton | yes |
| live, procs 1, option 1 (PR 35) | 1 right of 1 | 1.85 s | right, as MLton | yes |
| live, procs 1, peak memory (MB) | main over 2671 (stopped), A (PR 23) 237, E (PR 34) 237, option 1 (PR 35) 237; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main stopped at 4 GB, the designs 236; macOS: main 4838, the designs 236 | yes |
| export, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| export, procs 1, A (PR 23) | 1 right of 1 | 8.01 s | right, as MLton | yes |
| export, procs 1, E (PR 34) | 1 right of 1 | 3.91 s | right, as MLton | yes |
| export, procs 1, option 1 (PR 35) | 1 right of 1 | 4.62 s | right, as MLton | yes |
| export, procs 1, peak memory (MB) | main over 2719 (stopped), A (PR 23) 5, E (PR 34) 3, option 1 (PR 35) 3; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main stopped at 4 GB, the designs 3-4; macOS: main past the cap, the designs 4-6 | yes |
| xheapa, procs 1, main | 1 right of 1 | 1.06 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| xheapa, procs 1, A (PR 23) | 1 right of 1 | 8.74 s | right, as MLton | yes |
| xheapa, procs 1, E (PR 34) | 1 right of 1 | 0.81 s | right, as MLton | yes |
| xheapa, procs 1, option 1 (PR 35) | 1 right of 1 | 0.84 s | right, as MLton | yes |
| xheapa, procs 1, peak memory (MB) | main 2179, A (PR 23) 27, E (PR 34) 27, option 1 (PR 35) 27; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 2179, the designs 26; macOS: main 1939, the designs 29 | yes |
| xheapb, procs 1, main | 1 right of 1 | 1.05 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| xheapb, procs 1, A (PR 23) | 1 right of 1 | 8.43 s | right, as MLton | yes |
| xheapb, procs 1, E (PR 34) | 1 right of 1 | 0.78 s | right, as MLton | yes |
| xheapb, procs 1, option 1 (PR 35) | 1 right of 1 | 0.65 s | right, as MLton | yes |
| xheapb, procs 1, peak memory (MB) | main 2234, A (PR 23) 27, E (PR 34) 25, option 1 (PR 35) 22; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 2234, the designs 21-26; macOS: main 1985, the designs 27-29 | yes |
| boot, procs 1, main | 1 right of 1 | 0.94 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| boot, procs 1, A (PR 23) | 1 right of 1 | 0.73 s | right, as main | yes |
| boot, procs 1, E (PR 34) | 1 right of 1 | 0.74 s | right, as main | yes |
| boot, procs 1, option 1 (PR 35) | 1 right of 1 | 0.75 s | right, as main | yes |
| boot, procs 1, peak memory (MB) | main 1634, A (PR 23) 110, E (PR 34) 110, option 1 (PR 35) 110; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115 | yes |
| boot, procs 4, main | 1 right of 1 | 0.94 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| boot, procs 4, A (PR 23) | 1 right of 1 | 0.75 s | right, as main | yes |
| boot, procs 4, E (PR 34) | 1 right of 1 | 0.76 s | right, as main | yes |
| boot, procs 4, option 1 (PR 35) | 1 right of 1 | 0.74 s | right, as main | yes |
| boot, procs 4, peak memory (MB) | main 1640, A (PR 23) 115, E (PR 34) 116, option 1 (PR 35) 116; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115 | yes |

Expectations (manifest.sh, finding): 28 of 28 rows match.

- Each case is compiled with each build and run at procs 1 (boot also at procs 4), 1 run(s) per row, under a cap of 2500 MB. Right: the output's last line is the reference's (`CASE.ok`: MLton 20241230's output; `boot.ok`: upstream main's, since boot needs the scheduler). The export cases are linked with export.c.

Builds:
- `d0-a`: `gc-depth0-before-scheduler (fork PR 23, design A)` (fork:a5113860bfb3de1cf3783a97f9d6fd3daf4222fa), tree 499e0ee2d, built by common/build.sh (fresh)
- `d0-e`: `gc-depth0-one-heap 21f186164 (fork PR 34, design E)` (fork:21f18616466fafe0a290d978c6c0c16e165ded60), tree 4d3b97614, built by common/build.sh (fresh)
- `d0-o1`: `gc-depth0-callbacks-in-caller dcb5323d6 (fork PR 35, option 1)` (fork:dcb5323d6baebe7bbf23da0b0f90ee9ded433299), tree b407a493f, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 2719; each run's in runs.tsv.

