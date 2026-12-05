### F1: the compare-and-swap repair (fork PR 57), with and without a delay

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 18:52 UTC, 518 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| delay, release: d4352, procs 4 | 0 right of 3; 3 wrong | - | wrong (rounds with a swap reported done and not done) | yes |
| delay, release: dfold, procs 4 | 3 right of 3 | 3.22 s | right | yes |
| delay, debug runtime: dfold, procs 4 | 2 right of 2 | 17.25 s | right | yes |
| no delay, release: main, procs 4 | 0 right of 3; 3 wrong | - | wrong in round 1 only (the lost store of issue 285, which PR 43 fixes) | yes |
| no delay, release: f57, procs 4 | 3 right of 3 | 5.89 s | right | yes |
| issue 287's program, release: f57, procs 4 | 5 right of 5 | 16.56 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| issue 287's program, release: f57nts, procs 4 | 5 right of 5 | 16.24 s | right (f57 with -cc-opt -fno-tree-sink) | yes |
| issue 287's program, release: f57, procs 8 | 5 right of 5 | 17.27 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| issue 287's program, release: f57nts, procs 8 | 5 right of 5 | 17.58 s | right (f57 with -cc-opt -fno-tree-sink) | yes |

Expectations (manifest.sh, finding): 9 of 9 rows match.

- Builds: main = upstream ad125186b; f57 = fix-cas-forwarded 617a1228c (fork PR 57: PR 43 + PR 52 + two commits); d4352 = d296d4558 (PR 43 + PR 52, no repair) + probe-f1-delay 882eaddf8; dfold = 617a1228c + 882eaddf8. The delay probe is test only. The program's summary line ends in WRONG when any count is nonzero, and refused swaps (round 1, not F1) do that on every build, so the rows read only the claimed-lost and done-refused counts.
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `d4352`: `PR 43 + PR 52 (no repair) + probe-f1-delay (test only)` (fork:d296d45586ae6ab0cee59e28225dd7eb042dc70a + fork:882eaddf80b0312d3584b76a777c78a27aea971f), tree 6418d5896, built by common/build.sh (fresh)
- `dfold`: `fork PR 57 + probe-f1-delay (test only)` (fork:617a1228cfbda809b85cd33dbe40284683186b1c + fork:882eaddf80b0312d3584b76a777c78a27aea971f), tree dd72517fa, built by common/build.sh (fresh)
- `f57`: `combo-all in place of f57 (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 142; each run's in runs.tsv.

