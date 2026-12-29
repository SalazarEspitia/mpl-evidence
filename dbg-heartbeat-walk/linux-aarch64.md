### The debug runtime with a large live heap at the default heartbeat: main against fork PR 84

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-29 06:36 UTC, 368 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| 100 MB live, default heartbeat: main | 0 right of 3; 3 hung | - | hung | yes |
| 100 MB live, default heartbeat: 84 | 3 right of 3 | 8.45 s | right | yes |
| 10 MB live, default heartbeat: main | 3 right of 3 | 0.12 s | right | yes |
| 10 MB live, default heartbeat: 84 | 3 right of 3 | 0.11 s | right | yes |
| 100 MB live, heartbeat-us 5000: main | 3 right of 3 | 11.63 s | right | yes |
| 100 MB live, heartbeat-us 5000: 84 | 3 right of 3 | 7.96 s | right | - |

Expectations (manifest.sh, finding): 5 of 5 rows match.

- Builds: main = upstream 45d66a4e0; 84 = the same with fix-dbg-heartbeat-walk 80954c830 (fork PR 84) merged in; both with -debug-runtime true. The default heartbeat is 500 us. The limit is 90 s per run.

Builds:
- `dbghb-45d6`: `upstream main 45d66a4e0 + fix-dbg-heartbeat-walk 80954c830 (fork PR 84)` (up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:80954c8309fd40b28725988efa688af473f752fe), tree 35f560af4, built by common/build.sh (fresh)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 147; each run's in runs.tsv.

