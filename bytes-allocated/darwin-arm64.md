### gc-summary's bytes allocated, with collection and without (upstream PR 254): before and after the merge, and main

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-06 03:32 UTC, 16 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| alloc-count, collection on, before | 1 right of 1 | 0.10 s | right | - |
| alloc-count, collection off, before | 1 right of 1 | 0.18 s | right | - |
| alloc-count, before: bytes allocated with collection / without | ratio 1.03 (787 / 762 MB, 710 local collections) | - | above 1 (Linux and macOS: 1.13): the collector's chunks counted | yes |
| alloc-count, collection on, after | 1 right of 1 | 0.09 s | right | yes |
| alloc-count, collection off, after | 1 right of 1 | 0.24 s | right | yes |
| alloc-count, after: bytes allocated with collection / without | ratio 1.00 (734 / 734 MB, 714 local collections) | - | 1.00 (within 2%) | yes |
| alloc-count, collection on, main | 1 right of 1 | 0.34 s | right | yes |
| alloc-count, collection off, main | 1 right of 1 | 0.27 s | right | yes |
| alloc-count, main: bytes allocated with collection / without | ratio 1.00 (734 / 734 MB, 19 local collections) | - | 1.00 (within 2%) | yes |

Expectations (manifest.sh, guard): 7 of 7 rows match.

- `alloc-count 10000` at `@mpl procs 1 gc-summary`, then with `collection-type none max-cc-depth 0` added, 1 run(s) of each per side. The ratio is gc-summary's "total bytes allocated" (summed over the processors) with collection over without; the local collections are those the summary counts with collection on.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-18ad`: `upstream main 18add3dc5 (PR 255's merge; before PR 254)` (up:18add3dc562c07cd3eb7fe1e65a45f7c5a4ec79a), tree 05661c3d7, built by common/build.sh (reused)
- `up-73c5`: `upstream main 73c55d122 (PR 254's merge; before PR 252)` (up:73c55d1225f1588e5ca9b94db03e2198f1491ba9), tree 31cb13e2f, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 735; each run's in runs.tsv.

