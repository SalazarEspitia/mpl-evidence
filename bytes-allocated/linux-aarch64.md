### gc-summary's bytes allocated, with collection and without (upstream PR 254): before and after the merge, and main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-11-30 16:41 UTC, 22 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| alloc-count, collection on, before | 1 right of 1 | 0.39 s | right | - |
| alloc-count, collection off, before | 1 right of 1 | 0.41 s | right | - |
| alloc-count, before: bytes allocated with collection / without | ratio 1.13 (973 / 858 MB, 15 local collections) | - | above 1 (Linux and macOS: 1.13): the collector's chunks counted | yes |
| alloc-count, collection on, after | 1 right of 1 | 0.39 s | right | yes |
| alloc-count, collection off, after | 1 right of 1 | 0.40 s | right | yes |
| alloc-count, after: bytes allocated with collection / without | ratio 1.00 (734 / 734 MB, 15 local collections) | - | 1.00 (within 2%) | yes |
| alloc-count, collection on, main | 1 right of 1 | 0.39 s | right | yes |
| alloc-count, collection off, main | 1 right of 1 | 0.41 s | right | yes |
| alloc-count, main: bytes allocated with collection / without | ratio 1.00 (734 / 734 MB, 15 local collections) | - | 1.00 (within 2%) | yes |

Expectations (manifest.sh, guard): 7 of 7 rows match.

- `alloc-count 10000` at `@mpl procs 1 gc-summary`, then with `collection-type none max-cc-depth 0` added, 1 run(s) of each per side. The ratio is gc-summary's "total bytes allocated" (summed over the processors) with collection over without; the local collections are those the summary counts with collection on.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-18ad`: `upstream main 18add3dc5 (PR 255's merge; before PR 254)` (up:18add3dc562c07cd3eb7fe1e65a45f7c5a4ec79a), tree 05661c3d7, built by common/build.sh (fresh)
- `up-73c5`: `upstream main 73c55d122 (PR 254's merge; before PR 252)` (up:73c55d1225f1588e5ca9b94db03e2198f1491ba9), tree 31cb13e2f, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 828; each run's in runs.tsv.

