### F1: the compare-and-swap repair (fork PR 57), with and without a delay

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-24 03:27 UTC, 488 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| delay, release: d52, procs 4 | 0 right of 3; 3 wrong | - | wrong (rounds with a swap reported done and not done) | yes |
| delay, release: dfold, procs 4 | 3 right of 3 | 3.41 s | right | yes |
| delay, debug runtime: dfold, procs 4 | 2 right of 2 | 20.53 s | right | yes |
| no delay, release: main, procs 4 | 3 right of 3 | 5.99 s | right in most runs: the window is narrow (before upstream PRs 291 and 297: wrong in round 1, issue 285's lost store) | - |
| no delay, release: f57, procs 4 | 3 right of 3 | 6.18 s | right | yes |
| issue 287's program, release: f57, procs 4 | 5 right of 5 | 15.86 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | - |
| issue 287's program, release: f57nts, procs 4 | 5 right of 5 | 15.65 s | right (f57 with -cc-opt -fno-tree-sink) | yes |
| issue 287's program, release: f57, procs 8 | 2 right of 5; 3 wrong | 17.14 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | - |
| issue 287's program, release: f57nts, procs 8 | 5 right of 5 | 17.67 s | right (f57 with -cc-opt -fno-tree-sink) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- Builds: main = upstream 41dbc1ad9 (up-41db); f57 = fix-cas-forwarded bec5c25b3 (f57-bec5: fork PR 57, two commits on fork PR 52 a925ba3fe); d52 = fork PR 52 a925ba3fe, without the repair, + the delay (d52-a925, 39f519021); dfold = fork PR 57 + the same delay (dfold-bec5, 50ff9c540). The delay is test only. The program's summary line ends in WRONG when any count is nonzero, and refused swaps (round 1, not F1) do that on every build, so the rows read only the claimed-lost and done-refused counts.

Builds:
- `d52-a925`: `fork PR 52 a925ba3fe + a delay before each write-back of a moved address (probe41-delay-52, test only)` (fork:39f5190216cc57837184eb8d21dd69c9a6c8f65f), tree 123176307, built by common/build.sh (fresh)
- `dfold-bec5`: `fork PR 57 bec5c25b3 + the same delay (probe41-delay-57, test only)` (fork:50ff9c540e9603d9042c2aa422a506b07aa27bf6), tree da79bc1c2, built by common/build.sh (fresh)
- `f57-bec5`: `fix-cas-forwarded bec5c25b3 (fork PR 57: two commits on fork PR 52 a925ba3fe)` (fork:bec5c25b393bb824bc2c49e2ade9af66fad94a7a), tree e197f4c09, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 125; each run's in runs.tsv.

