### gc-summary's live statistics and its JSON (upstream PR 255): before and after the merge, and main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-11-30 16:46 UTC, 22 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| gc-summary text, before | 1 right of 1 | 0.07 s | right | - |
| gc-summary text, before: counter lines | lines of live counters per run: 0; of always-0 counters: 6 | - | no live counter lines, 6 always-0 ones | yes |
| gc-summary json, before | 1 right of 1 | 0.07 s | right | - |
| gc-summary json, before: the JSON file | per run: doesn't parse (JSONDecodeError: Expecting property name enclosed in double quotes: li) | - | doesn't parse: it ends with ", }" | yes |
| gc-summary text, after | 1 right of 1 | 0.07 s | right | yes |
| gc-summary text, after: counter lines | lines of live counters per run: 4; of always-0 counters: 0 | - | live counter lines (4 per run on macOS and Linux), no always-0 ones | yes |
| gc-summary json, after | 1 right of 1 | 0.07 s | right | yes |
| gc-summary json, after: the JSON file | per run: parses | - | parses | yes |
| gc-summary text, main | 1 right of 1 | 0.07 s | right | yes |
| gc-summary text, main: counter lines | lines of live counters per run: 4; of always-0 counters: 0 | - | live counter lines (4 per run on macOS and Linux), no always-0 ones | yes |
| gc-summary json, main | 1 right of 1 | 0.07 s | right | yes |
| gc-summary json, main: the JSON file | per run: parses | - | parses | yes |

Expectations (manifest.sh, guard): 10 of 10 rows match.

- `gc-summary 10000000` at `@mpl procs 2 gc-summary` (text) and `... gc-summary-format json gc-summary-file F`, 1 run(s) of each per side. Live counter lines: those matching `local collections: bytes reclaimed|concurrent collections: wall time`; always-0 ones: `bytes scanned|max hierarchical heap LC` (MLton counters MPL doesn't update). The JSON file is read with python3's json module.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-18ad`: `upstream main 18add3dc5 (PR 255's merge; before PR 254)` (up:18add3dc562c07cd3eb7fe1e65a45f7c5a4ec79a), tree 05661c3d7, built by common/build.sh (fresh)
- `up-2543`: `upstream main 254325b59 (PR 251's merge; before PR 255)` (up:254325b5946f609f76458f0d9509a3206e0521cd), tree b577879ec, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 5; each run's in runs.tsv.

