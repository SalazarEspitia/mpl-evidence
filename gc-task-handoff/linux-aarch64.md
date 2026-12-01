### The GC task handed over without pinning (upstream PR 248, issue 236): before and after the merge, and main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-01 23:02 UTC, 263 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| gc-task-pins, before | 0 right of 2; 2 hung | - | right (prints ok) | - |
| gc-task-pins, before: pinned after the last collection | concurrent collections per run: 27086 26504; pinned after the last: 27085 26503 | - | one GC task left pinned per concurrent collection (Linux: 1,704-1,920 after the last; macOS: 7,150-14,077) | yes |
| gc-task-pins, after | 2 right of 2 | 1.27 s | right (prints ok) | yes |
| gc-task-pins, after: pinned after the last collection | concurrent collections per run: 2568 2556; pinned after the last: 0 0 | - | 0 pinned after every concurrent collection | yes |
| gc-task-pins, main | 2 right of 2 | 1.19 s | right (prints ok) | yes |
| gc-task-pins, main: pinned after the last collection | concurrent collections per run: 2384 2369; pinned after the last: 0 0 | - | 0 pinned after every concurrent collection | yes |

Expectations (manifest.sh, guard): 5 of 5 rows match.

- pins: `gc-task-pins 20000` at `@mpl procs 1 min-cc-size 512K log-level cc-collection:info`, 2 runs per side; the counts come from the log's `num pinned after filter` lines (one per concurrent collection). min-cc-size 512K because at the default 1M this program starts only a few concurrent collections and the leak barely shows (repro/run.sh's note).

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-1943`: `upstream main 194301ef5 (before PR 248)` (up:194301ef5260b7585e758707e1dec9a2cb865c15), tree eb3a2436f, built by common/build.sh (fresh)
- `up-f1d7`: `upstream main f1d78f463 (PR 248's merge; before PR 245)` (up:f1d78f463634d9fe9b0f11e43688e2ed31ccb24e), tree 6a89bec6a, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 121; each run's in runs.tsv.

