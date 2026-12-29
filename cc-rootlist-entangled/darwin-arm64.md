### An entangled push into a finished CC's root list against its free, forced by a probe: upstream main 41dbc1ad9 against fork PR 79

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-29 07:06 UTC, 83 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| off: main | 5 right of 5 | 0.06 s | all right | yes |
| off: pr79 | 5 right of 5 | 0.06 s | all right | yes |
| off: main-dbg | 5 right of 5 | 0.20 s | all right | yes |
| off: pr79-dbg | 5 right of 5 | 0.19 s | all right | yes |
| otheroff: main | 5 right of 5 | 0.07 s | all right | yes |
| otheroff: pr79 | 5 right of 5 | 0.09 s | all right | yes |
| otheroff: main-dbg | 4 right of 5; 1 crashed (SIGSEGV in CC_stack_data_push) | 0.20 s | all right | no: right=all |
| otheroff: pr79-dbg | 5 right of 5 | 0.21 s | all right | yes |
| same: main | 5 right of 5 | 0.07 s | all right | - |
| probe counts, same, main | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: pr79 | 5 right of 5 | 0.07 s | all right | yes |
| probe counts, same, pr79 | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: main-dbg | 5 right of 5 | 1.16 s | all right | - |
| probe counts, same, main-dbg | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: pr79-dbg | 5 right of 5 | 1.14 s | all right | yes |
| probe counts, same, pr79-dbg | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: main | 5 right of 5 | 0.08 s | crashes (SIGSEGV in the barrier's push) in most runs | no (soft): crashed>=1 |
| probe counts, other, main | path forced (counts printed) in 4 of 5 runs; not shown 1 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: pr79 | 5 right of 5 | 0.07 s | all right | yes |
| probe counts, other, pr79 | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: main-dbg | 5 right of 5 | 0.27 s | crashes or fails a debug check in most runs (the push into the freed list) | - |
| probe counts, other, main-dbg | path forced (counts printed) in 1 of 5 runs; not shown 4 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: pr79-dbg | 5 right of 5 | 0.25 s | all right | yes |
| probe counts, other, pr79-dbg | path forced (counts printed) in 2 of 5 runs; not shown 3 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| uaf: main | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 0.07 s | crashes (SIGSEGV in the barrier's push) in most runs | yes |
| probe counts, uaf, main | the push resumed at the free in 4 of 5 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: pr79 | 5 right of 5 | 0.09 s | all right | yes |
| probe counts, uaf, pr79 | the push resumed at the free in 4 of 5 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: main-dbg | 2 right of 5; 3 crashed (SIGSEGV in CC_addToStack x3) | 0.30 s | crashes or fails a debug check in most runs (the push into the freed list) | - |
| probe counts, uaf, main-dbg | the push resumed at the free in 3 of 5 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: pr79-dbg | 5 right of 5 | 0.23 s | all right | yes |
| probe counts, uaf, pr79-dbg | the push resumed at the free in 4 of 5 runs | - | the push resumes at the free in every run that gets that far | - |

Expectations (manifest.sh, finding): 14 of 16 rows match; 2 don't (1 on a hard expectation).

- `ccjoin MODE 1000 6 20000` with `@mpl procs 4` (`min-collection-depth 3` for other), 5 runs per build and mode, builds alternating; release runs killed at 60 s, debug at 180 s. Right: exit 0 and `wrong 0`. main is the probe on upstream main 41dbc1ad9; pr79 is the probe merged with fork PR 79's head 78a3ff44a; -dbg is the debug runtime, run with heartbeat-us 5000. A crash's frames come from segvbt.c.

Builds:
- `ccj-main-41db`: `upstream main 41dbc1ad9 + probe-cc-join (test only)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202 + fork:2956b8626e7588a839531b46aab30a04288c88a6), tree 2c93ba6b0, built by common/build.sh (reused)
- `ccj-pr79-41db`: `fix-cc-stack-lifetime 78a3ff44a (fork PR 79) + probe-cc-join-pr79 (test only)` (fork:78a3ff44a8603af47d87ad5615a1fe4ec46b7e27 + fork:ba233082d975254eae3ccb98299c0db33b6efe39), tree a376dcf7a, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 36; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
otheroff: main-dbg run 1: SIGSEGV, fault address 0xf8, frames: CC_stack_data_push < CC_stack_data_push < CC_stack_push < CC_addToStack
uaf: main run 1: SIGSEGV, fault address 0x0, frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-dbg run 1: SIGSEGV, fault address 0x0, frames: CC_addToStack < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 2: SIGSEGV, fault address 0x0, frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main run 3: SIGSEGV, fault address 0x0, frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-dbg run 3: SIGSEGV, fault address 0x0, frames: CC_addToStack < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 5: SIGSEGV, fault address 0x0, frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-dbg run 5: SIGSEGV, fault address 0x0, frames: CC_addToStack < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
```
</details>

