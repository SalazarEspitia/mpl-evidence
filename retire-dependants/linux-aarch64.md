### HM_HH_freeAllDependants always retires (issue 229): upstream main against fork PR 18

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-06 03:59 UTC, 429 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| deps N=200000 R=1, rel, procs 4, main | 2 right of 2 | 0.01 s | right (macOS: every configuration) | yes |
| deps N=200000 R=1, rel, procs 4, fix | 2 right of 2 | 0.01 s | right, the same sum as main | yes |
| deps N=200000 R=4, rel, procs 4, main | 2 right of 2 | 0.02 s | right (macOS: every configuration) | yes |
| deps N=200000 R=4, rel, procs 4, fix | 2 right of 2 | 0.02 s | right, the same sum as main | yes |
| deps N=200000 R=16, rel, procs 4, main | 2 right of 2 | 0.07 s | right (macOS: every configuration) | yes |
| deps N=200000 R=16, rel, procs 4, fix | 2 right of 2 | 0.07 s | right, the same sum as main | yes |
| deps N=200000 R=4, rel, procs 1, main | 2 right of 2 | 0.05 s | right (macOS: every configuration) | yes |
| deps N=200000 R=4, rel, procs 1, fix | 2 right of 2 | 0.05 s | right, the same sum as main | yes |
| deps N=50000 R=2, dbg, procs 1, main | 2 right of 2 | 0.19 s | right (macOS: every configuration) | yes |
| deps N=50000 R=2, dbg, procs 1, fix | 2 right of 2 | 0.20 s | right, the same sum as main | yes |
| deps N=50000 R=2, dbg, procs 4, main | 2 right of 2 | 0.08 s | right (macOS: every configuration) | yes |
| deps N=50000 R=2, dbg, procs 4, fix | 2 right of 2 | 0.08 s | right, the same sum as main | yes |
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, fix | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, main against the fix, run by run | identical, run by run (52 runs) | - | identical | yes |

Expectations (manifest.sh, finding): 15 of 15 rows match.

- deps: `deps N R`, R rounds of a parallel sum over N leaves; each promoted par's heap becomes a dependant of its parent's, freed by the next collection of that heap (HM_HH_freeAllDependants). Compiled with `-default-type int64 -default-type word64`; `dbg` adds `-debug-runtime true`. 2 runs per row and build, alternating. Right: exit 0 and the expected sum.
- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `rd`: `hh-retire-dependants (fork PR 18)` (fork:e93f529c8e1b0e461367a725d76c2c68799bdba7), tree 274381e1e, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 18; each run's in runs.tsv.

