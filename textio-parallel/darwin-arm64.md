### TextIO streams opened and closed by parallel tasks: crashes, lost output and memory on upstream main

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2027-01-01 06:57 UTC, 210 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| write, procs 4 | 0 right of 10; 10 crashed (SIGSEGV in Parallel_run, SIGBUS in GC_collect x2, SIGABRT, SIGBUS in HM_HHC_collectLocal, SIGSEGV in 43206, SIGSEGV in GC_collect, SIGBUS in phaseLoop, SIGSEGV in Chunk_1, SIGBUS in 58294) | - | crashes, or hangs until the time limit | yes |
| read, procs 4 | 0 right of 10; 10 crashed (SIGSEGV in Chunk_1 x2, SIGBUS in forwardHHObjptr, SIGSEGV in phaseLoop, SIGBUS in phaseLoop, SIGBUS in GC_collect x3, SIGSEGV in MLton_threadFunc, SIGSEGV in allocateBlocksWithPurpose) | - | crashes, or hangs until the time limit | yes |
| write, debug runtime, procs 4 | 0 right of 3; 3 crashed (SIGSEGV in Chunk_1 x2, SIGABRT: Assertion failed: (chunk->magic == CHUNK_MAGIC)) | - | a failed assertion or a crash | yes |
| read, debug runtime, procs 4 | 0 right of 3; 3 crashed (SIGSEGV in Chunk_1 x3) | - | a failed assertion or a crash | yes |
| write, procs 1 | 10 right of 10 | 0.71 s | right | yes |
| posix, procs 4 | 10 right of 10 | 0.52 s | right | yes |
| lock, procs 4 | 0 right of 10; 9 crashed (SIGSEGV in Chunk_1 x2, SIGSEGV in GC_collect, SIGSEGV in phaseLoop x5, SIGSEGV in 50260); 1 hung | - | crashes: a lock doesn't help | yes |
| outside, procs 4 | 10 right of 10 | 0.51 s | right | yes |
| forced order, procs 4 | 0 right of 10; 10 crashed (SIGBUS in tryMarkAndAddToWorkList x2, SIGSEGV in tryMarkAndAddToWorkList x8) | - | crashes in many runs | yes |
| forced order, control, procs 4 | 10 right of 10 | 0.17 s | right | yes |
| lost output, procs 4 | 3 right of 10; 7 wrong | 1.38 s | exit code 0 with empty files in some runs (it depends on timing) | yes |
| lost output, procs 1 | 10 right of 10 | 1.42 s | right | yes |
| addExnMessager's list, procs 4 | 0 right of 10; 10 wrong | - | writes are lost, with exit code 0 | yes |
| atExit's list, procs 4 | 0 right of 10; 10 wrong | - | writes are lost, with exit code 0 | yes |
| memory, out, procs 1 | 8 MB after 1,000 opens, 319 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: yes | - | grows | yes |
| memory, in, procs 1 | 13 MB after 1,000 opens, 633 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: yes | - | grows | yes |
| memory, posix, procs 1 | 3 MB after 1,000 opens, 4 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: no | - | doesn't grow | yes |

Expectations (manifest.sh, finding): 17 of 17 rows match.

- One build, upstream main 45d66a4e0. 10 runs per row (3 on the debug runtime). A run is right when the program exits with 0 and every file is as it should be (check.sh).

Builds:
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 105; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (43)</summary>

```
write, procs 4 run 1: SIGSEGV, fault address 0xf1, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
read, procs 4 run 1: SIGSEGV, fault address 0x100002621, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
lock, procs 4 run 1: SIGSEGV, fault address 0xdd, frames: Chunk_1 < MLton_threadFunc < MLton_main < start
forced order, procs 4 run 1: SIGBUS, fault address 0x102d5cf0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, procs 4 run 2: SIGBUS, fault address 0xe9, frames: GC_collect < GC_collect < Chunk_1 < Parallel_run
read, procs 4 run 2: SIGBUS, fault address 0xe9, frames: forwardHHObjptr < foreachObjptrInObject < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
lock, procs 4 run 2: SIGSEGV, fault address 0x0, frames: GC_collect < GC_collect < Chunk_1 < Parallel_run
forced order, procs 4 run 2: SIGSEGV, fault address 0x10450cf0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
read, procs 4 run 3: SIGSEGV, fault address 0x2e49, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
lock, procs 4 run 3: SIGSEGV, fault address 0xe5, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
forced order, procs 4 run 3: SIGBUS, fault address 0x102c70f0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, procs 4 run 4: SIGBUS, fault address 0x1a3b1abb0, frames: HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect < Chunk_1
read, procs 4 run 4: SIGSEGV, fault address 0x0, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
lock, procs 4 run 4: SIGSEGV, fault address 0x0, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
forced order, procs 4 run 4: SIGSEGV, fault address 0x10475cf0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, procs 4 run 5: SIGSEGV, fault address 0x0, frames: 43206
read, procs 4 run 5: SIGBUS, fault address 0x1eb, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
lock, procs 4 run 5: SIGSEGV, fault address 0x0, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
forced order, procs 4 run 5: SIGSEGV, fault address 0x101354f0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, procs 4 run 6: SIGBUS, fault address 0x100001bfd, frames: GC_collect < GC_collect < Chunk_1 < Parallel_run
read, procs 4 run 6: SIGBUS, fault address 0x42ff, frames: GC_collect < GC_collect < Chunk_1 < Parallel_run
lock, procs 4 run 6: SIGSEGV, fault address 0x0, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
forced order, procs 4 run 6: SIGSEGV, fault address 0x1011e0f0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, procs 4 run 7: SIGSEGV, fault address 0x0, frames: GC_collect < GC_collect < Chunk_1 < Parallel_run
read, procs 4 run 7: SIGBUS, fault address 0xe9, frames: GC_collect < GC_collect < Chunk_1 < Parallel_run
lock, procs 4 run 7: SIGSEGV, fault address 0x0, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
forced order, procs 4 run 7: SIGSEGV, fault address 0x1032e8f0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, procs 4 run 8: SIGBUS, fault address 0xe9, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
read, procs 4 run 8: SIGBUS, fault address 0x0, frames: GC_collect < GC_collect < Chunk_1 < Parallel_run
lock, procs 4 run 8: SIGSEGV, fault address 0xf94, frames: 50260
forced order, procs 4 run 8: SIGSEGV, fault address 0x102ab4f0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, procs 4 run 9: SIGSEGV, fault address 0xf1, frames: Chunk_1 < MLton_threadFunc < MLton_main < start
read, procs 4 run 9: SIGSEGV, fault address 0x101, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < 52208
forced order, procs 4 run 9: SIGSEGV, fault address 0x1030acf0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, procs 4 run 10: SIGBUS, fault address 0xe9, frames: 58294
read, procs 4 run 10: SIGSEGV, fault address 0x109924000, frames: allocateBlocksWithPurpose < HM_HH_extend < HM_ensureHierarchicalHeapAssurances < GC_collect
lock, procs 4 run 10: SIGSEGV, fault address 0x0, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
forced order, procs 4 run 10: SIGSEGV, fault address 0x104640f0e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
write, debug runtime, procs 4 run 1: SIGSEGV, fault address 0xbfbfbfbfbfbfbfc7, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
read, debug runtime, procs 4 run 1: SIGSEGV, fault address 0xbfbfbfbfbfbfbfd7, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
read, debug runtime, procs 4 run 2: SIGSEGV, fault address 0xbfbfbfbfbfbfbfd7, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
write, debug runtime, procs 4 run 3: SIGSEGV, fault address 0xbfbfbfbfbfbfbfc7, frames: Chunk_1 < MLton_threadFunc < MLton_main < start
read, debug runtime, procs 4 run 3: SIGSEGV, fault address 0xbfbfbfbfbfbfbfd7, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
```
</details>

