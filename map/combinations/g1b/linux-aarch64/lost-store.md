### Stores lost to a local collection's write-back: upstream main against fork PR 43

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:14 UTC, 44 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| lost.sml, main, procs 4 | 0 right of 3; 3 wrong | - | wrong in every run: stores lost in most rounds (macOS procs 4: release 58 of 60 rounds, debug 60 of 60) | yes |
| lost.sml, fix, procs 4 | 3 right of 3 | 0.52 s | all right (macOS procs 4: 0 of 60 rounds lost stores, release and debug) | yes |
| lost.sml debug runtime, main, procs 4 | 0 right of 3; 3 wrong | - | wrong in every run: stores lost in most rounds (macOS procs 4: release 58 of 60 rounds, debug 60 of 60) | yes |
| lost.sml debug runtime, fix, procs 4 | 3 right of 3 | 1.88 s | all right (macOS procs 4: 0 of 60 rounds lost stores, release and debug) | yes |

Expectations (manifest.sh, finding): 4 of 4 rows match.

- `lost ROUNDS`: per round, task Y makes an array of 45,000 slots that all hold one element Y allocated and publishes it; task W stores a fresh ref into every slot while Y keeps allocating, so Y's local collections run during W's stores. A slot that doesn't hold W's ref afterwards lost its store. Right: exit 0 and a last line ending `ok` (no round lost a store); wrong: exit 0 and `WRONG`, with `round R: K stores lost` for each bad round. 3 runs per row (main fix only), procs 4, default runtime settings. The loss depends on timing, so counts differ between machines.
- TEMPORARY (branch tmp-combo-g1b): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1b (0867004d2: fork PRs 38 43 45 46 50 52 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `lcw`: `combo-g1b in place of lcw (temporary)` (fork:0867004d277e1aa04ae867d1774199b5cff1cebc), tree a04abcc30, built by common/build.sh (fresh)
- `up-300a`: `upstream main 300aaf276 (PR 277's merge)` (up:300aaf2762305733959613e1591224802ce81bf7), tree 13a1215ec, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 29; each run's in runs.tsv.

