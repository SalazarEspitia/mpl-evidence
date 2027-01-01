### A local collection at depth 1 leaves the program allocating in the root heap: default settings against min-collection-depth 1

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2027-01-01 06:22 UTC, 12 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| default settings, procs 1 | 3 right of 3 | 0.05 s | right (5050) | yes |
| min-collection-depth 1, procs 1 | 3 right of 3 | 0.66 s | right (5050) | yes |
| peak memory, procs 1 | default 4-4 MB, min-collection-depth 1 605-605 MB; default at most 64 MB: yes; min-collection-depth 1 above 64 MB: yes; every default run below every other run: yes | - | a few MB against about 540 MB | yes |
| default settings, procs 4 | 3 right of 3 | 0.05 s | right (5050) | yes |
| min-collection-depth 1, procs 4 | 3 right of 3 | 0.68 s | right (5050) | yes |
| peak memory, procs 4 | default 9-9 MB, min-collection-depth 1 606-606 MB; default at most 64 MB: yes; min-collection-depth 1 above 64 MB: yes; every default run below every other run: yes | - | a few MB against about 540 MB | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- One build, upstream main 45d66a4e0, compiled with `-default-type int64`. 3 runs per row, alternating. Peak memory as lib.sh measures it.

Builds:
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 606; each run's in runs.tsv.

