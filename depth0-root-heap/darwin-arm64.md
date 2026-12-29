### The root heap at depth 0 (issue 115): upstream main against designs A, E and option 1

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-29 07:26 UTC, 164 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| loop, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| loop, procs 1, A (PR 23) | 1 right of 1 | 0.67 s | right, as MLton | yes |
| loop, procs 1, E (PR 34) | 1 right of 1 | 0.65 s | right, as MLton | yes |
| loop, procs 1, option 1 (PR 35) | 1 right of 1 | 0.65 s | right, as MLton | yes |
| loop, procs 1, peak memory (MB) | main over 2645 (stopped), A (PR 23) 3, E (PR 34) 3, option 1 (PR 35) 3; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 3596, the designs 3; macOS: main past the cap, the designs 4 | yes |
| live, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| live, procs 1, A (PR 23) | 1 right of 1 | 1.78 s | right, as MLton | yes |
| live, procs 1, E (PR 34) | 1 right of 1 | 1.75 s | right, as MLton | yes |
| live, procs 1, option 1 (PR 35) | 1 right of 1 | 1.45 s | right, as MLton | yes |
| live, procs 1, peak memory (MB) | main over 2572 (stopped), A (PR 23) 236, E (PR 34) 236, option 1 (PR 35) 236; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main stopped at 4 GB, the designs 236; macOS: main 4838, the designs 236 | yes |
| export, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| export, procs 1, A (PR 23) | 1 right of 1 | 5.71 s | right, as MLton | yes |
| export, procs 1, E (PR 34) | 1 right of 1 | 1.70 s | right, as MLton | yes |
| export, procs 1, option 1 (PR 35) | 1 right of 1 | 2.11 s | right, as MLton | yes |
| export, procs 1, peak memory (MB) | main over 2643 (stopped), A (PR 23) 6, E (PR 34) 3, option 1 (PR 35) 3; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main stopped at 4 GB, the designs 3-4; macOS: main past the cap, the designs 4-6 | yes |
| xheapa, procs 1, main | 1 right of 1 | 1.69 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| xheapa, procs 1, A (PR 23) | 1 right of 1 | 6.72 s | right, as MLton | yes |
| xheapa, procs 1, E (PR 34) | 1 right of 1 | 0.47 s | right, as MLton | yes |
| xheapa, procs 1, option 1 (PR 35) | 1 right of 1 | 0.48 s | right, as MLton | yes |
| xheapa, procs 1, peak memory (MB) | main 1939, A (PR 23) 28, E (PR 34) 28, option 1 (PR 35) 28; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 2179, the designs 26; macOS: main 1939, the designs 29 | yes |
| xheapb, procs 1, main | 1 right of 1 | 1.01 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| xheapb, procs 1, A (PR 23) | 1 right of 1 | 6.42 s | right, as MLton | yes |
| xheapb, procs 1, E (PR 34) | 1 right of 1 | 0.40 s | right, as MLton | yes |
| xheapb, procs 1, option 1 (PR 35) | 1 right of 1 | 0.59 s | right, as MLton | yes |
| xheapb, procs 1, peak memory (MB) | main 1985, A (PR 23) 28, E (PR 34) 26, option 1 (PR 35) 26; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 2234, the designs 21-26; macOS: main 1985, the designs 27-29 | yes |
| boot, procs 1, main | 1 right of 1 | 1.27 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| boot, procs 1, A (PR 23) | 1 right of 1 | 0.55 s | right, as main | yes |
| boot, procs 1, E (PR 34) | 1 right of 1 | 0.54 s | right, as main | yes |
| boot, procs 1, option 1 (PR 35) | 1 right of 1 | 0.55 s | right, as main | yes |
| boot, procs 1, peak memory (MB) | main 1451, A (PR 23) 111, E (PR 34) 111, option 1 (PR 35) 111; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115 | yes |
| boot, procs 3, main | 1 right of 1 | 0.74 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| boot, procs 3, A (PR 23) | 1 right of 1 | 0.53 s | right, as main | yes |
| boot, procs 3, E (PR 34) | 1 right of 1 | 0.57 s | right, as main | yes |
| boot, procs 3, option 1 (PR 35) | 1 right of 1 | 0.64 s | right, as main | yes |
| boot, procs 3, peak memory (MB) | main 1454, A (PR 23) 118, E (PR 34) 114, option 1 (PR 35) 113; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115 | yes |

Expectations (manifest.sh, finding): 28 of 28 rows match.

- Each case is compiled with each build and run at procs 1 (boot also at procs 3), 1 run(s) per row, under a cap of 2500 MB. Right: the output's last line is the reference's (`CASE.ok`: MLton 20241230's output; `boot.ok`: upstream main's, since boot needs the scheduler). The export cases are linked with export.c.

Builds:
- `d0-a`: `gc-depth0-before-scheduler (fork PR 23, design A)` (fork:a5113860bfb3de1cf3783a97f9d6fd3daf4222fa), tree 499e0ee2d, built by common/build.sh (reused)
- `d0-e`: `gc-depth0-one-heap 21f186164 (fork PR 34, design E)` (fork:21f18616466fafe0a290d978c6c0c16e165ded60), tree 4d3b97614, built by common/build.sh (reused)
- `d0-o1`: `gc-depth0-callbacks-in-caller dcb5323d6 (fork PR 35, option 1)` (fork:dcb5323d6baebe7bbf23da0b0f90ee9ded433299), tree b407a493f, built by common/build.sh (reused)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 2645; each run's in runs.tsv.

