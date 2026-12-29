### F1: the compare-and-swap repair (fork PR 57), with and without a delay

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 05:02 UTC, 483 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| delay, release: d52, procs 4 | 0 right of 3; 3 wrong | - | wrong (rounds with a swap reported done and not done) | yes |
| delay, release: dfold, procs 4 | 3 right of 3 | 3.38 s | right | yes |
| delay, debug runtime: dfold, procs 4 | 2 right of 2 | 20.28 s | right | yes |
| no delay, release: main, procs 4 | 3 right of 3 | 5.91 s | right in most runs: the window is narrow (before upstream PRs 291 and 297: wrong in round 1, issue 285's lost store) | - |
| no delay, release: f57, procs 4 | 3 right of 3 | 6.20 s | right | yes |
| issue 287's program, release: f57, procs 4 | 4 right of 5; 1 wrong | 15.94 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | - |
| issue 287's program, release: f57nts, procs 4 | 5 right of 5 | 15.12 s | right (f57 with -cc-opt -fno-tree-sink) | yes |
| issue 287's program, release: f57, procs 8 | 3 right of 5; 2 wrong | 16.94 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | - |
| issue 287's program, release: f57nts, procs 8 | 5 right of 5 | 17.68 s | right (f57 with -cc-opt -fno-tree-sink) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- Builds: main = upstream 41dbc1ad9 (up-41db); f57 = fix-cas-forwarded b964d1d11 (f57-b964: fork PR 57, two commits on fork PR 52 16033e420); d52 = fork PR 52 16033e420, without the repair, + the delay (d52-1603, 39f519021); dfold = fork PR 57 + the same delay (dfold-b964, 50ff9c540). The delay is test only. The program's summary line ends in WRONG when any count is nonzero, and refused swaps (round 1, not F1) do that on every build, so the rows read only the claimed-lost and done-refused counts.

Builds:
- `d52-1603`: `fork PR 52 16033e420 + a delay before each write-back of a moved address (probe41-delay-52, test only)` (fork:16033e4205be0d3e269068fa00f3031da5c55451 + fork:39f5190216cc57837184eb8d21dd69c9a6c8f65f), tree 6156d712d, built by common/build.sh (fresh)
- `dfold-b964`: `fork PR 57 b964d1d11 + the same delay (probe41-delay-57, test only)` (fork:b964d1d1183a6f731968762bf2491ded233aec05 + fork:50ff9c540e9603d9042c2aa422a506b07aa27bf6), tree edc534474, built by common/build.sh (fresh)
- `f57-b964`: `fix-cas-forwarded b964d1d11 (fork PR 57: two commits on fork PR 52 16033e420)` (fork:b964d1d1183a6f731968762bf2491ded233aec05), tree 63f70afdd, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 162; each run's in runs.tsv.

