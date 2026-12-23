### F1: the compare-and-swap repair (fork PR 57), with and without a delay

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-23 01:32 UTC, 1254 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| delay, release: d4352, procs 4 | 0 right of 3; 3 wrong | - | wrong (rounds with a swap reported done and not done) | yes |
| delay, release: dfold, procs 4 | 3 right of 3 | 3.52 s | right | yes |
| delay, debug runtime: dfold, procs 4 | 0 right of 2; 2 hung | - | right | no: right=all |
| no delay, release: main, procs 4 | 0 right of 3; 3 wrong | - | wrong in round 1 only (the lost store of issue 285, which PR 43 fixes) | yes |
| no delay, release: f57, procs 4 | 3 right of 3 | 6.50 s | right | yes |
| issue 287's program, release: f57, procs 4 | 5 right of 5 | 25.55 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | - |
| issue 287's program, release: f57nts, procs 4 | 5 right of 5 | 25.37 s | right (f57 with -cc-opt -fno-tree-sink) | yes |
| issue 287's program, release: f57, procs 8 | 3 right of 5; 2 wrong | 27.11 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | - |
| issue 287's program, release: f57nts, procs 8 | 5 right of 5 | 27.21 s | right (f57 with -cc-opt -fno-tree-sink) | yes |

Expectations (manifest.sh, finding): 6 of 7 rows match; 1 don't (1 on a hard expectation).

- Builds: main = upstream 1928961be (up-1928); f57 = fix-cas-forwarded 4253ecfdc (f57-4253: fork PR 57, PR 43 + PR 52 with its one try + the repair, on 1928961be); d4352 = d296d4558 (PR 43 + PR 52 before the one try, no repair, on ad125186b) + probe-f1-delay 882eaddf8; dfold = 4253ecfdc + 882eaddf8 (dfold-4253). The delay probe is test only. The program's summary line ends in WRONG when any count is nonzero, and refused swaps (round 1, not F1) do that on every build, so the rows read only the claimed-lost and done-refused counts.

Builds:
- `d4352`: `PR 43 + PR 52 (no repair) + probe-f1-delay (test only)` (fork:d296d45586ae6ab0cee59e28225dd7eb042dc70a + fork:882eaddf80b0312d3584b76a777c78a27aea971f), tree 6418d5896, built by common/build.sh (fresh)
- `dfold-4253`: `fork PR 57 4253ecfdc + probe-f1-delay (test only)` (fork:4253ecfdc8c6c58492747448aa353a54992e9266 + fork:882eaddf80b0312d3584b76a777c78a27aea971f), tree c0ae41331, built by common/build.sh (fresh)
- `f57-4253`: `fix-cas-forwarded 4253ecfdc (fork PR 57, on upstream main 1928961be)` (fork:4253ecfdc8c6c58492747448aa353a54992e9266), tree 570550f26, built by common/build.sh (fresh)
- `up-1928`: `upstream main 1928961be` (up:1928961be293dae5ab22f3c00dd9f38a3a93d07c), tree 8d4de033b, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 145; each run's in runs.tsv.

