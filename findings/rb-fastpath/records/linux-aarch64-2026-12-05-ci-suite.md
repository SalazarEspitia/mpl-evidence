### The read barrier fast path's acquire field load: the regression suite and the examples on main and the branch

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 01:48 UTC, 2567 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, acq | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, main against acq, run by run | identical, run by run (52 runs) | - | identical | yes |
| regression suite, main against acq | identical, test by test | - | identical | yes |

Expectations (manifest.sh, finding): 4 of 4 rows match.

- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.
- suite: MLton's regression suite (common/regsuite.sh pair ad12 acq, flags -type-check true); each side's results.txt and the comparison in out/runs/suite/.
- Builds: main = upstream ad125186b; acq = fix-rb-fastpath-acquire faf05bc08 (on ad125186b).

Builds:

Peak memory per run (MB, from /usr/bin/time -v): largest 9; each run's in runs.tsv.

