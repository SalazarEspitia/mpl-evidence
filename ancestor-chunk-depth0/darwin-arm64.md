### A local collection at depth 1 leaves the program allocating in the root heap: default settings against min-collection-depth 1

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2027-01-01 06:23 UTC, 15 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| default settings, procs 1 | 3 right of 3 | 0.08 s | right (5050) | yes |
| min-collection-depth 1, procs 1 | 3 right of 3 | 0.33 s | right (5050) | yes |
| peak memory, procs 1 | default 4-4 MB, min-collection-depth 1 537-537 MB; default at most 64 MB: yes; min-collection-depth 1 above 64 MB: yes; every default run below every other run: yes | - | a few MB against about 540 MB | yes |
| default settings, procs 3 | 3 right of 3 | 0.08 s | right (5050) | yes |
| min-collection-depth 1, procs 3 | 3 right of 3 | 0.35 s | right (5050) | yes |
| peak memory, procs 3 | default 7-7 MB, min-collection-depth 1 538-538 MB; default at most 64 MB: yes; min-collection-depth 1 above 64 MB: yes; every default run below every other run: yes | - | a few MB against about 540 MB | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- One build, upstream main 45d66a4e0, compiled with `-default-type int64`. 3 runs per row, alternating. Peak memory as lib.sh measures it.

Builds:
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 538; each run's in runs.tsv.

