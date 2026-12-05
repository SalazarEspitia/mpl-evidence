### HM_HH_freeAllDependants always retires (issue 229): upstream main against fork PR 18

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:59 UTC, 459 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| deps N=200000 R=1, rel, procs 4, main | 2 right of 2 | 0.01 s | right (macOS: every configuration) | yes |
| deps N=200000 R=1, rel, procs 4, fix | 2 right of 2 | 0.01 s | right, the same sum as main | yes |
| deps N=200000 R=4, rel, procs 4, main | 2 right of 2 | 0.03 s | right (macOS: every configuration) | yes |
| deps N=200000 R=4, rel, procs 4, fix | 2 right of 2 | 0.03 s | right, the same sum as main | yes |
| deps N=200000 R=16, rel, procs 4, main | 2 right of 2 | 0.08 s | right (macOS: every configuration) | yes |
| deps N=200000 R=16, rel, procs 4, fix | 2 right of 2 | 0.08 s | right, the same sum as main | yes |
| deps N=200000 R=4, rel, procs 1, main | 2 right of 2 | 0.06 s | right (macOS: every configuration) | yes |
| deps N=200000 R=4, rel, procs 1, fix | 2 right of 2 | 0.06 s | right, the same sum as main | yes |
| deps N=50000 R=2, dbg, procs 1, main | 2 right of 2 | 0.20 s | right (macOS: every configuration) | yes |
| deps N=50000 R=2, dbg, procs 1, fix | 2 right of 2 | 0.19 s | right, the same sum as main | yes |
| deps N=50000 R=2, dbg, procs 4, main | 2 right of 2 | 0.09 s | right (macOS: every configuration) | yes |
| deps N=50000 R=2, dbg, procs 4, fix | 2 right of 2 | 0.08 s | right, the same sum as main | yes |
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, fix | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, main against the fix, run by run | identical, run by run (52 runs) | - | identical | yes |

Expectations (manifest.sh, finding): 15 of 15 rows match.

- deps: `deps N R`, R rounds of a parallel sum over N leaves; each promoted par's heap becomes a dependant of its parent's, freed by the next collection of that heap (HM_HH_freeAllDependants). Compiled with `-default-type int64 -default-type word64`; `dbg` adds `-debug-runtime true`. 2 runs per row and build, alternating. Right: exit 0 and the expected sum.
- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.
- TEMPORARY (branch tmp-combo-rest): the builds f5 cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd rr rr47 ebr are all the combination combo-rest (bfaa2be05: fork PRs 5 10 18 21 23 28 29 30 31 39 40 44 47 48 51 53, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `rd`: `combo-rest in place of rd (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 20; each run's in runs.tsv.

