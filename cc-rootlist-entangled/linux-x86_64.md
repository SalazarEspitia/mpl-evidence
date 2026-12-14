### An entangled push into a finished CC's root list against its free, forced by a probe: upstream main 1928961be against fork PR 79

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-14 17:39 UTC, 1119 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| off: main | 5 right of 5 | 0.04 s | all right | yes |
| off: pr79 | 5 right of 5 | 0.04 s | all right | yes |
| off: main-5w-dbg | 5 right of 5 | 0.53 s | all right | yes |
| off: pr79-5w-dbg | 5 right of 5 | 0.52 s | all right | yes |
| otheroff: main | 5 right of 5 | 0.04 s | all right | yes |
| otheroff: pr79 | 5 right of 5 | 0.04 s | all right | yes |
| otheroff: main-5w-dbg | 5 right of 5 | 0.66 s | all right | yes |
| otheroff: pr79-5w-dbg | 5 right of 5 | 0.67 s | all right | yes |
| same: main | 5 right of 5 | 0.06 s | all right | - |
| probe counts, same, main | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: pr79 | 5 right of 5 | 0.06 s | all right | yes |
| probe counts, same, pr79 | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: main-5w-dbg | 5 right of 5 | 10.47 s | all right | - |
| probe counts, same, main-5w-dbg | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: pr79-5w-dbg | 5 right of 5 | 10.44 s | all right | yes |
| probe counts, same, pr79-5w-dbg | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: main | 5 right of 5 | 0.06 s | crashes (SIGSEGV in the barrier's push) in most runs | no (soft): crashed>=1 |
| probe counts, other, main | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: pr79 | 5 right of 5 | 0.06 s | all right | yes |
| probe counts, other, pr79 | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: main-5w-dbg | 1 right of 5; 4 crashed (SIGABRT: Assertion HM_getChunkStart(chunk) <= newFrontier failed. x3, SIGABRT: Assertion newFrontier <= chunk->limit failed.) | 1.12 s | crashes or fails a debug check in most runs (the push into the freed list) | - |
| probe counts, other, main-5w-dbg | path forced (counts printed) in 1 of 5 runs; not shown 4 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: pr79-5w-dbg | 5 right of 5 | 1.18 s | all right | yes |
| probe counts, other, pr79-5w-dbg | path forced (counts printed) in 5 of 5 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: main-dbg | 1 right of 5; 4 crashed (SIGABRT: Assertion HM_getChunkStart(chunk) <= newFrontier failed. x4) | 1.15 s | stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first | - |
| probe counts, other, main-dbg | path forced (counts printed) in 1 of 5 runs; not shown 4 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: pr79-dbg | 1 right of 5; 4 crashed (SIGABRT: Assertion pinType(header) == PIN_ANY failed. x4) | 1.08 s | stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first | - |
| probe counts, other, pr79-dbg | path forced (counts printed) in 1 of 5 runs; not shown 4 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| uaf: main | 0 right of 5; 5 crashed (SIGSEGV in Assignable_writeBarrier x5) | - | crashes (SIGSEGV in the barrier's push) in most runs | yes |
| probe counts, uaf, main | the push resumed at the free in 5 of 5 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: pr79 | 5 right of 5 | 0.06 s | all right | yes |
| probe counts, uaf, pr79 | the push resumed at the free in 5 of 5 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: main-5w-dbg | 0 right of 5; 5 crashed (SIGSEGV in CC_stack_push x5) | - | crashes or fails a debug check in most runs (the push into the freed list) | - |
| probe counts, uaf, main-5w-dbg | the push resumed at the free in 5 of 5 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: pr79-5w-dbg | 5 right of 5 | 1.23 s | all right | yes |
| probe counts, uaf, pr79-5w-dbg | the push resumed at the free in 5 of 5 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: main-dbg | 0 right of 5; 5 crashed (SIGSEGV in CC_stack_push x5) | - | stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first | - |
| probe counts, uaf, main-dbg | the push resumed at the free in 5 of 5 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: pr79-dbg | 0 right of 5; 5 crashed (SIGABRT: Assertion pinType(header) == PIN_ANY failed. x5) | - | stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first | - |
| probe counts, uaf, pr79-dbg | the push resumed at the free in 5 of 5 runs | - | the push resumes at the free in every run that gets that far | - |

Expectations (manifest.sh, finding): 15 of 16 rows match; 1 don't (0 on a hard expectation).

- `ccjoin MODE 1000 6 20000` with `@mpl procs 4` (`min-collection-depth 3` for other), 5 runs per build and mode, builds alternating; release runs killed at 60 s, debug at 180 s. Right: exit 0 and `wrong 0`. main is the probe on upstream main 1928961be; pr79 is the probe merged with fork PR 79; -5w adds fork PR 5 (the boot thread off its depth-0 chunk) and upstream PR 290 (the debug barrier's traverseAndCheck argument); -dbg is the debug runtime. A crash's frames come from segvbt.c.

Builds:
- `ccj-main-5w`: `probe-cc-join + fix-boot-depth0-chunk (fork PR 5) + fix-wb-traverse-null (upstream PR 290)` (fork:2956b8626e7588a839531b46aab30a04288c88a6 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c + fork:24cad887d94ee47a06453ab735598d7731e453f5), tree 2979f95ff, built by common/build.sh (fresh)
- `ccj-main`: `probe-cc-join on upstream main 1928961be` (fork:2956b8626e7588a839531b46aab30a04288c88a6), tree f01e9e0e4, built by common/build.sh (fresh)
- `ccj-pr79-5w`: `probe-cc-join-pr79 + fork PR 5 + upstream PR 290` (fork:ba233082d975254eae3ccb98299c0db33b6efe39 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c + fork:24cad887d94ee47a06453ab735598d7731e453f5), tree 9ed1f4db1, built by common/build.sh (fresh)
- `ccj-pr79`: `probe-cc-join-pr79: the probe merged with fix-cc-stack-lifetime (fork PR 79)` (fork:ba233082d975254eae3ccb98299c0db33b6efe39), tree 493cda86d, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 39; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (15)</summary>

```
uaf: main run 1: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 1: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 1: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 2: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 2: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 2: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 3: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 3: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 3: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 4: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 4: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 4: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 5: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 5: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 5: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
```
</details>

