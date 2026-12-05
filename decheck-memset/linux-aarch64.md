### The debug runtime's synch-depths table without a memset (upstream PR 245): before and after the merge, and main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 14:00 UTC, 22 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| trivial, debug runtime, before, procs 2 | 0 right of 3; 3 crashed (killed over 1000 MB x3) | - | killed over the cap: the start-up memset touches 8 GB (Linux: 2,025-2,093 MB when a 2 GB watchdog killed it) | yes |
| trivial, debug runtime, after, procs 2 | 3 right of 3 | 0.01 s | right, a few MB (Linux and macOS: about 3 MB) | yes |
| trivial, debug runtime, main, procs 2 | 3 right of 3 | 0.01 s | right, a few MB (Linux and macOS: about 3 MB) | yes |

Expectations (manifest.sh, guard): 3 of 3 rows match.

- before: peak memory per run (MB): 1004, 1297, 1248.
- after: peak memory per run (MB): 3, 3, 3.
- main: peak memory per run (MB): 3, 3, 3.
- `trivial a b` compiled with `-debug-runtime true`, run at `@mpl procs 2`, 3 runs per side, under a 1000 MB cap on the process tree (sampled every 0.05 s). Right: exit 0 and the arguments printed.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-f1d7`: `upstream main f1d78f463 (PR 248's merge; before PR 245)` (up:f1d78f463634d9fe9b0f11e43688e2ed31ccb24e), tree 6a89bec6a, built by common/build.sh (fresh)
- `up-f541`: `upstream main f541b82d5 (PR 245's merge; before PR 251)` (up:f541b82d53a2cd498288fcbd0f30a18d6acf3bc5), tree 2af54e920, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1297; each run's in runs.tsv.

