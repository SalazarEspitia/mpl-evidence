### Path compression's stale store, forced by a probe: fork PR 71 without and with its CAS

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-14 18:20 UTC, 112 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| race: plain | 0 right of 3; 3 wrong | - | wrong: RESULT STALE (the store put back a retired node); the program ends | yes |
| probe lines, race, plain | of 3: STALE 3, OK 0, no result 0; node freed DANGLING 3, ok 0; both checks ok 3; timeouts 0; end 3 | - | plain: STALE in every run; cas: OK in every run, no timeouts | - |
| race: cas | 3 right of 3 | 0.00 s | all right: RESULT OK, the program ends, both checks ok | yes |
| probe lines, race, cas | of 3: STALE 0, OK 3, no result 0; node freed DANGLING 0, ok 3; both checks ok 3; timeouts 0; end 3 | - | plain: STALE in every run; cas: OK in every run, no timeouts | - |
| race: plain-dbg | 0 right of 3; 3 crashed (SIGABRT: Assertion __atomic_load_n(&(chunkCursor->levelHead), __ATOMIC_RELAXED) == HM_HH_getUFNode( x3) | - | crashes: RESULT STALE, then the assertion at hierarchical-heap-collection.c:799 | yes |
| probe lines, race, plain-dbg | of 3: STALE 3, OK 0, no result 0; node freed DANGLING 0, ok 0; both checks ok 0; timeouts 0; end 0 | - | plain: STALE in every run; cas: OK in every run, no timeouts | - |
| race: cas-dbg | 3 right of 3 | 0.01 s | all right: RESULT OK, the program ends, both checks ok | yes |
| probe lines, race, cas-dbg | of 3: STALE 0, OK 3, no result 0; node freed DANGLING 0, ok 3; both checks ok 3; timeouts 0; end 3 | - | plain: STALE in every run; cas: OK in every run, no timeouts | - |
| uaf: plain | 0 right of 2; 2 wrong | - | wrong: RESULT STALE (the store put back a retired node); the program ends | yes |
| probe lines, uaf, plain | of 2: STALE 2, OK 0, no result 0; node freed DANGLING 2, ok 0; both checks ok 2; timeouts 0; end 2 | - | plain: STALE in every run; cas: OK in every run, no timeouts | - |
| uaf: cas | 2 right of 2 | 0.02 s | all right: RESULT OK, the program ends, both checks ok | yes |
| probe lines, uaf, cas | of 2: STALE 0, OK 2, no result 0; node freed DANGLING 0, ok 2; both checks ok 2; timeouts 0; end 2 | - | plain: STALE in every run; cas: OK in every run, no timeouts | - |
| uaf: cas-dbg | 2 right of 2 | 0.03 s | all right: RESULT OK, the program ends, both checks ok | yes |
| probe lines, uaf, cas-dbg | of 2: STALE 0, OK 2, no result 0; node freed DANGLING 0, ok 2; both checks ok 2; timeouts 0; end 2 | - | plain: STALE in every run; cas: OK in every run, no timeouts | - |

Expectations (manifest.sh, finding): 7 of 7 rows match.

- `lhrace MODE 300` with `MPL_LH_RACE=1` and `@mpl procs 2 max-cc-depth 0 min-collection-size 1G --`, 3 runs per build in race and 2 in uaf, builds alternating; killed at 120 s. Right: exit 0 and `lh-race: RESULT OK` (the probe's verdict); the probe-lines rows count the rest. plain is the probe on bb9f43dbe (fork PR 71 before its CAS); cas is fork PR 71's head a0504130c with the probe; -dbg is the debug runtime.

Builds:
- `lh-cas`: `fix-levelhead-depth-atomics (fork PR 71) + probe-lh-race (test only)` (fork:a0504130c2d9db39b8e9062ac925690670b0b954 + fork:fe9104409642f6add51b0c4e1f15c8dc34e1c50b), tree f13242174, built by common/build.sh (fresh)
- `lh-plain`: `probe-lh-race on bb9f43dbe (fork PR 71 before its CAS; test only)` (fork:fe9104409642f6add51b0c4e1f15c8dc34e1c50b), tree 95f5199d8, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 65; each run's in runs.tsv.

