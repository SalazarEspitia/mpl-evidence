### The root heap at depth 0 (issue 115): upstream main against designs A, E and option 1

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:37 UTC, 130 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| loop, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| loop, procs 1, A (PR 23) | 1 right of 1 | 0.58 s | right, as MLton | yes |
| loop, procs 1, E (PR 34) | 1 right of 1 | 0.58 s | right, as MLton | yes |
| loop, procs 1, option 1 (PR 35) | 1 right of 1 | 0.58 s | right, as MLton | yes |
| loop, procs 1, peak memory (MB) | main over 2656 (stopped), A (PR 23) 3, E (PR 34) 3, option 1 (PR 35) 3; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 3596, the designs 3; macOS: main past the cap, the designs 4 | yes |
| live, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| live, procs 1, A (PR 23) | 1 right of 1 | 1.47 s | right, as MLton | yes |
| live, procs 1, E (PR 34) | 1 right of 1 | 1.50 s | right, as MLton | yes |
| live, procs 1, option 1 (PR 35) | 1 right of 1 | 1.50 s | right, as MLton | yes |
| live, procs 1, peak memory (MB) | main over 2525 (stopped), A (PR 23) 237, E (PR 34) 237, option 1 (PR 35) 237; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main stopped at 4 GB, the designs 236; macOS: main 4838, the designs 236 | yes |
| export, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| export, procs 1, A (PR 23) | 1 right of 1 | 6.66 s | right, as MLton | yes |
| export, procs 1, E (PR 34) | 1 right of 1 | 3.33 s | right, as MLton | yes |
| export, procs 1, option 1 (PR 35) | 1 right of 1 | 4.07 s | right, as MLton | yes |
| export, procs 1, peak memory (MB) | main over 2758 (stopped), A (PR 23) 5, E (PR 34) 3, option 1 (PR 35) 3; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main stopped at 4 GB, the designs 3-4; macOS: main past the cap, the designs 4-6 | yes |
| xheapa, procs 1, main | 1 right of 1 | 0.78 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| xheapa, procs 1, A (PR 23) | 1 right of 1 | 6.76 s | right, as MLton | yes |
| xheapa, procs 1, E (PR 34) | 1 right of 1 | 0.63 s | right, as MLton | yes |
| xheapa, procs 1, option 1 (PR 35) | 1 right of 1 | 0.65 s | right, as MLton | yes |
| xheapa, procs 1, peak memory (MB) | main 2179, A (PR 23) 27, E (PR 34) 27, option 1 (PR 35) 27; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 2179, the designs 26; macOS: main 1939, the designs 29 | yes |
| xheapb, procs 1, main | 1 right of 1 | 0.81 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| xheapb, procs 1, A (PR 23) | 1 right of 1 | 6.54 s | right, as MLton | yes |
| xheapb, procs 1, E (PR 34) | 1 right of 1 | 0.60 s | right, as MLton | yes |
| xheapb, procs 1, option 1 (PR 35) | 1 right of 1 | 0.55 s | right, as MLton | yes |
| xheapb, procs 1, peak memory (MB) | main 2234, A (PR 23) 27, E (PR 34) 25, option 1 (PR 35) 21; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 2234, the designs 21-26; macOS: main 1985, the designs 27-29 | yes |
| boot, procs 1, main | 1 right of 1 | 0.72 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| boot, procs 1, A (PR 23) | 1 right of 1 | 0.63 s | right, as main | yes |
| boot, procs 1, E (PR 34) | 1 right of 1 | 0.64 s | right, as main | yes |
| boot, procs 1, option 1 (PR 35) | 1 right of 1 | 0.64 s | right, as main | yes |
| boot, procs 1, peak memory (MB) | main 1634, A (PR 23) 110, E (PR 34) 110, option 1 (PR 35) 110; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115 | yes |
| boot, procs 4, main | 1 right of 1 | 0.72 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| boot, procs 4, A (PR 23) | 1 right of 1 | 0.65 s | right, as main | yes |
| boot, procs 4, E (PR 34) | 1 right of 1 | 0.65 s | right, as main | yes |
| boot, procs 4, option 1 (PR 35) | 1 right of 1 | 0.66 s | right, as main | yes |
| boot, procs 4, peak memory (MB) | main 1640, A (PR 23) 116, E (PR 34) 116, option 1 (PR 35) 116; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115 | yes |

Expectations (manifest.sh, finding): 28 of 28 rows match.

- Each case is compiled with each build and run at procs 1 (boot also at procs 4), 1 run(s) per row, under a cap of 2500 MB. Right: the output's last line is the reference's (`CASE.ok`: MLton 20241230's output; `boot.ok`: upstream main's, since boot needs the scheduler). The export cases are linked with export.c.
- TEMPORARY (branch tmp-combo-rest): the builds f5 cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd rr rr47 ebr are all the combination combo-rest (bfaa2be05: fork PRs 5 10 18 21 23 28 29 30 31 39 40 44 47 48 51 53, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `d0-a`: `combo-rest in place of d0-a (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `d0-e`: `gc-depth0-one-heap (fork PR 34, design E)` (fork:561d10e6955bdc1f0bf18056e604681f4ead419c), tree 9988fe301, built by common/build.sh (fresh)
- `d0-o1`: `gc-depth0-callbacks-in-caller (fork PR 35, option 1)` (fork:3e1420b2adaad7cf0bc6b6334f1012cd0bc0b427), tree ef18397ce, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 2758; each run's in runs.tsv.

