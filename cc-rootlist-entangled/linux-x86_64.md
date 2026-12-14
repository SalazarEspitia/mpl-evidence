### An entangled push into a finished CC's root list against its free, forced by a probe: upstream main 1928961be against fork PR 79

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-14 20:45 UTC, 3706 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| off: main | 20 right of 20 | 0.05 s | all right | yes |
| off: pr79 | 20 right of 20 | 0.05 s | all right | yes |
| off: main-5w-dbg | 20 right of 20 | 0.70 s | all right | yes |
| off: pr79-5w-dbg | 20 right of 20 | 0.70 s | all right | yes |
| otheroff: main | 20 right of 20 | 0.06 s | all right | yes |
| otheroff: pr79 | 20 right of 20 | 0.06 s | all right | yes |
| otheroff: main-5w-dbg | 20 right of 20 | 0.91 s | all right | yes |
| otheroff: pr79-5w-dbg | 20 right of 20 | 0.90 s | all right | yes |
| same: main | 20 right of 20 | 0.08 s | all right | - |
| probe counts, same, main | path forced (counts printed) in 20 of 20 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: pr79 | 20 right of 20 | 0.08 s | all right | yes |
| probe counts, same, pr79 | path forced (counts printed) in 20 of 20 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: main-5w-dbg | 20 right of 20 | 12.46 s | all right | - |
| probe counts, same, main-5w-dbg | path forced (counts printed) in 20 of 20 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| same: pr79-5w-dbg | 20 right of 20 | 11.80 s | all right | yes |
| probe counts, same, pr79-5w-dbg | path forced (counts printed) in 20 of 20 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: main | 13 right of 20; 7 crashed (SIGSEGV in localFreeBlocks x2, SIGSEGV in HM_storeInChunkListWithPurpose x4, SIGSEGV in pthread_mutex_lock) | 0.08 s | crashes (SIGSEGV in the barrier's push) in most runs | yes |
| probe counts, other, main | path forced (counts printed) in 13 of 20 runs; not shown 7 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: pr79 | 20 right of 20 | 0.08 s | all right | yes |
| probe counts, other, pr79 | path forced (counts printed) in 20 of 20 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: main-5w-dbg | 3 right of 20; 17 crashed (SIGABRT: Assertion HM_getChunkStart(chunk) <= newFrontier failed. x17) | 1.76 s | crashes or fails a debug check in most runs (the push into the freed list) | - |
| probe counts, other, main-5w-dbg | path forced (counts printed) in 3 of 20 runs; not shown 17 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: pr79-5w-dbg | 20 right of 20 | 1.66 s | all right | yes |
| probe counts, other, pr79-5w-dbg | path forced (counts printed) in 20 of 20 runs; not shown 0 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: main-dbg | 0 right of 20; 20 crashed (SIGABRT: Assertion HM_getChunkStart(chunk) <= newFrontier failed. x18, SIGABRT: Assertion chunk->frontier <= chunk->limit failed. x2) | - | stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first | - |
| probe counts, other, main-dbg | path forced (counts printed) in 0 of 20 runs; not shown 20 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| other: pr79-dbg | 2 right of 20; 18 crashed (SIGABRT: Assertion pinType(header) == PIN_ANY failed. x18) | 1.76 s | stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first | - |
| probe counts, other, pr79-dbg | path forced (counts printed) in 2 of 20 runs; not shown 18 (a crash prints no counts) | - | the path forced in every run that prints its counts | - |
| uaf: main | 0 right of 20; 20 crashed (SIGSEGV in Assignable_writeBarrier x20) | - | crashes (SIGSEGV in the barrier's push) in most runs | yes |
| probe counts, uaf, main | the push resumed at the free in 20 of 20 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: pr79 | 20 right of 20 | 0.10 s | all right | yes |
| probe counts, uaf, pr79 | the push resumed at the free in 20 of 20 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: main-5w-dbg | 0 right of 20; 20 crashed (SIGSEGV in CC_stack_push x20) | - | crashes or fails a debug check in most runs (the push into the freed list) | - |
| probe counts, uaf, main-5w-dbg | the push resumed at the free in 20 of 20 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: pr79-5w-dbg | 20 right of 20 | 1.72 s | all right | yes |
| probe counts, uaf, pr79-5w-dbg | the push resumed at the free in 20 of 20 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: main-dbg | 0 right of 20; 20 crashed (SIGSEGV in CC_stack_push x20) | - | stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first | - |
| probe counts, uaf, main-dbg | the push resumed at the free in 20 of 20 runs | - | the push resumes at the free in every run that gets that far | - |
| uaf: pr79-dbg | 0 right of 20; 20 crashed (SIGABRT: Assertion pinType(header) == PIN_ANY failed. x20) | - | stops at the PIN_ANY assertion in traverseAndCheck (the depth-0 hole, fork PR 5) before the push matters; main's uaf runs may crash after the free first | - |
| probe counts, uaf, pr79-dbg | the push resumed at the free in 20 of 20 runs | - | the push resumes at the free in every run that gets that far | - |

Expectations (manifest.sh, finding): 16 of 16 rows match.

- `ccjoin MODE 1000 6 20000` with `@mpl procs 4` (`min-collection-depth 3` for other), 20 runs per build and mode, builds alternating; release runs killed at 60 s, debug at 180 s. Right: exit 0 and `wrong 0`. main is the probe on upstream main 1928961be; pr79 is the probe merged with fork PR 79; -5w adds fork PR 5 (the boot thread off its depth-0 chunk) and upstream PR 290 (the debug barrier's traverseAndCheck argument); -dbg is the debug runtime. A crash's frames come from segvbt.c.

Builds:
- `ccj-main-5w`: `probe-cc-join + fix-boot-depth0-chunk (fork PR 5) + fix-wb-traverse-null (upstream PR 290)` (fork:2956b8626e7588a839531b46aab30a04288c88a6 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c + fork:24cad887d94ee47a06453ab735598d7731e453f5), tree 2979f95ff, built by common/build.sh (fresh)
- `ccj-main`: `probe-cc-join on upstream main 1928961be` (fork:2956b8626e7588a839531b46aab30a04288c88a6), tree f01e9e0e4, built by common/build.sh (fresh)
- `ccj-pr79-5w`: `probe-cc-join-pr79 + fork PR 5 + upstream PR 290` (fork:ba233082d975254eae3ccb98299c0db33b6efe39 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c + fork:24cad887d94ee47a06453ab735598d7731e453f5), tree 9ed1f4db1, built by common/build.sh (fresh)
- `ccj-pr79`: `probe-cc-join-pr79: the probe merged with fix-cc-stack-lifetime (fork PR 79)` (fork:ba233082d975254eae3ccb98299c0db33b6efe39), tree 493cda86d, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 44; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (67)</summary>

```
uaf: main run 1: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 1: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 1: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 2: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 2: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 2: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
other: main run 3: SIGSEGV, fault address 0x42000000a0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_storeInChunkListWithPurpose
uaf: main run 3: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 3: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 3: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 4: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 4: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 4: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 5: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 5: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 5: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 6: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 6: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 6: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
other: main run 7: SIGSEGV, fault address 0x1e000000a0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_storeInChunkListWithPurpose
uaf: main run 7: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 7: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 7: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
other: main run 8: SIGSEGV, fault address 0x1, frames: HM_storeInChunkListWithPurpose < Assignable_writeBarrier < Chunk_21 < Parallel_run
uaf: main run 8: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 8: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 8: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
other: main run 9: SIGSEGV, fault address 0x1, frames: HM_storeInChunkListWithPurpose < Assignable_writeBarrier < Chunk_21 < Parallel_run
uaf: main run 9: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 9: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 9: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 10: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 10: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 10: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 11: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 11: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 11: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 12: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 12: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 12: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
other: main run 13: SIGSEGV, fault address 0x128, frames: pthread_mutex_lock < Assignable_writeBarrier < Chunk_21 < Parallel_run
uaf: main run 13: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 13: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 13: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 14: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 14: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 14: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 15: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 15: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 15: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main run 16: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 16: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 16: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
other: main run 17: SIGSEGV, fault address 0x1, frames: HM_storeInChunkListWithPurpose < Assignable_writeBarrier < Chunk_21 < Parallel_run
uaf: main run 17: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 17: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
uaf: main-dbg run 17: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
other: main run 18: SIGSEGV, fault address 0x1, frames: HM_storeInChunkListWithPurpose < Assignable_writeBarrier < Chunk_21 < Parallel_run
uaf: main run 18: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_21 < Parallel_run < MLton_threadFunc
uaf: main-5w-dbg run 18: SIGSEGV, fault address (nil), frames: CC_stack_push < CC_addToStack < HM_HH_addRootForCollector < Assignable_writeBarrier
```
</details>

