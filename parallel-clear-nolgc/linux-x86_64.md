### The parallel join clear (issue 261): main 8fc581924 against the maintainer's proposal, with a probe

Platform: `linux-x86_64` (Linux 7.0.0-1021-aws x86_64, 4 cores), 2026-12-29 05:42 UTC, 2839 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t3 plain, procs 1, early: main, procs 1 | 5 right of 5 | 3.73 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 1, early: main, procs 1 | 1 of 5 runs freed a chunk under a suspect entry (76 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 1, early: route, procs 1 | 5 right of 5 | 3.75 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 2: main, procs 2 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 2.77 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 2: main, procs 2 | 1 of 5 runs freed a chunk under a suspect entry (8231 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 plain, procs 2: route, procs 2 | 5 right of 5 | 2.67 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 4: main, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 2.83 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 4: main, procs 4 | 4 of 5 runs freed a chunk under a suspect entry (8490 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 4: route, procs 4 | 5 right of 5 | 2.84 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 1, early: main, procs 1 | 5 right of 5 | 3.76 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 1, early: main, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 half, procs 1, early: route, procs 1 | 5 right of 5 | 3.76 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 2: main, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 2.74 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 2: main, procs 2 | 2 of 5 runs freed a chunk under a suspect entry (38209 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 half, procs 2: route, procs 2 | 5 right of 5 | 2.73 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 tree, procs 4: main, procs 4 | 5 right of 5 | 0.70 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 tree, procs 4: main, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 tree, procs 4: route, procs 4 | 5 right of 5 | 0.70 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 tree, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 big, procs 2: main, procs 2 | 5 right of 5 | 3.02 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 big, procs 2: main, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 big, procs 2: route, procs 2 | 5 right of 5 | 2.98 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 big, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 debug plain, procs 1, early: main, procs 1 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 42.23 s | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug plain, procs 1, early: route, procs 1 | 2 right of 2 | 44.19 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 1, early: main, procs 1 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 1, early: route, procs 1 | 2 right of 2 | 43.97 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 2: main, procs 2 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 2: route, procs 2 | 0 right of 2; 2 hung | - | right (macOS: every run at procs 1 and half procs 2) | no (soft): right=all |
| fork PR 87, t3 plain, procs 2: main45 | 3 right of 10; 7 crashed (SIGSEGV in Assignable_writeBarrier x7) | 2.70 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 plain, procs 2: 87 | 10 right of 10 | 2.65 s | right | yes |
| fork PR 87, t3 plain, procs 4: main45 | 8 right of 10; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 2.84 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 plain, procs 4: 87 | 10 right of 10 | 2.84 s | right | yes |
| fork PR 87, t3 half, procs 2: main45 | 5 right of 10; 5 crashed (SIGSEGV in Assignable_writeBarrier x5) | 2.69 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 half, procs 2: 87 | 10 right of 10 | 2.67 s | right | yes |
| fork PR 87, writer and reader, procs 4: main45 | 34 right of 50; 16 crashed (SIGSEGV in freeUnionFind x16) | 0.96 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, writer and reader, procs 4: 87 | 50 right of 50 | 0.88 s | right | yes |
| fork PR 87, writer and reader, procs 8: main45 | 38 right of 50; 12 crashed (SIGSEGV in freeUnionFind x12) | 1.05 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, writer and reader, procs 8: 87 | 50 right of 50 | 1.02 s | right | yes |

Expectations (manifest.sh, finding): 29 of 30 rows match; 1 don't (0 on a hard expectation).

- `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (stale-suspects' program), 5 runs per release row, 2 per debug row (limit 900 s), builds alternating; "early" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. Right: exit 0 and `bad 0`. main = upstream main 8fc581924 + the probe; route = the same + try-parclear-no-lgc (the thread's minimum local-collection depth raised above the clear set's depth from the take until the set is deleted). The rows named fork PR 87 have no probe: main45 = upstream main 45d66a4e0; 87 = fix-parclear-no-lgc e8823b2b6 (fork PR 87, the same change on it).

Builds:
- `pcl-e882`: `fix-parclear-no-lgc e8823b2b6 (fork PR 87, one commit on main 45d66a4e0)` (fork:e8823b2b6e1787e0ec152a4481843911950d10bd), tree c58b7ead5, built by common/build.sh (fresh)
- `pcmain`: `probe-parclear-count (main 8fc581924 + probe)` (fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 5c5117be7, built by common/build.sh (fresh)
- `pcnolgc`: `try-parclear-no-lgc + probe-parclear-count` (fork:a4e8dce6586f2fa3c41b67c239ab237e2ee38ff8 + fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 70cec550b, built by common/build.sh (fresh)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1100; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (50)</summary>

```
t3 plain, procs 2: main, procs 2 run 1: SIGSEGV, fault address 0x7f85a15bf000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 2: main, procs 2 run 2: SIGSEGV, fault address 0x7f460bfe7000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 2: main, procs 2 run 3: SIGSEGV, fault address 0x7f0b01d36000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 2: main, procs 2 run 5: SIGSEGV, fault address 0x7f4f8674a000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 2: SIGSEGV, fault address 0x7f02a96e0000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 half, procs 2: main, procs 2 run 1: SIGSEGV, fault address 0x7f4610858000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 half, procs 2: main, procs 2 run 4: SIGSEGV, fault address 0x7ff5aa5dd000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 half, procs 2: main, procs 2 run 5: SIGSEGV, fault address 0x7f27977af000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 2: main45 run 2: SIGSEGV, fault address 0x7f67b5121000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 2: SIGSEGV, fault address 0x7f7194d8f000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 3: SIGSEGV, fault address 0x7fc290680000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 3: SIGSEGV, fault address 0x7f8928576000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 4: main45 run 4: SIGSEGV, fault address 0x7f1532ab4000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 4: SIGSEGV, fault address 0x7fe93bbc4000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 2: main45 run 5: SIGSEGV, fault address 0x7f5a3aacd000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 2: main45 run 6: SIGSEGV, fault address 0x7f61abaaf000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 2: main45 run 7: SIGSEGV, fault address 0x7f7b8a350000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 7: SIGSEGV, fault address 0x7f27300dd000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 4: main45 run 8: SIGSEGV, fault address 0x7f37ab7a5000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 2: main45 run 9: SIGSEGV, fault address 0x7f201cdc6000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 10: SIGSEGV, fault address 0x7f000bcce000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 10: SIGSEGV, fault address 0x7fe181f02000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, writer and reader, procs 8: main45 run 1: SIGSEGV, fault address 0x7f78135500e8, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 2: SIGSEGV, fault address 0x7f5f12580268, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 4: SIGSEGV, fault address 0x7f381ad70128, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 6: SIGSEGV, fault address 0x7fdc9fd801e8, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 8: main45 run 6: SIGSEGV, fault address 0x7f311eb68168, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 8: SIGSEGV, fault address 0x7fa3283700c8, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 8: main45 run 8: SIGSEGV, fault address 0x7f8eb2958128, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 9: SIGSEGV, fault address 0x7fbe9dd80228, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 10: SIGSEGV, fault address 0x7f2b8a380228, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 12: SIGSEGV, fault address 0x7f48087801c8, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 8: main45 run 14: SIGSEGV, fault address 0x7f40a5360128, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 15: SIGSEGV, fault address 0x7f94b8980268, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_3
fork PR 87, writer and reader, procs 8: main45 run 20: SIGSEGV, fault address 0x7f050cd68188, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 22: SIGSEGV, fault address 0x7fa00e370168, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_3
fork PR 87, writer and reader, procs 8: main45 run 24: SIGSEGV, fault address 0x7f5386b48128, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 26: SIGSEGV, fault address 0x7f5fabf80268, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 27: SIGSEGV, fault address 0x7f32b6d680e8, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 8: main45 run 29: SIGSEGV, fault address 0x7f8e17b780e8, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 30: SIGSEGV, fault address 0x7efc1cf80268, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 31: SIGSEGV, fault address 0x7f2894d70128, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_3
fork PR 87, writer and reader, procs 8: main45 run 33: SIGSEGV, fault address 0x7f3809558188, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 8: main45 run 37: SIGSEGV, fault address 0x7fdc1cf68108, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 8: main45 run 38: SIGSEGV, fault address 0x7f13ba360168, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 42: SIGSEGV, fault address 0x7fe89b178128, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 43: SIGSEGV, fault address 0x7fbd147801c8, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 45: SIGSEGV, fault address 0x7f092cb70148, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
fork PR 87, writer and reader, procs 8: main45 run 47: SIGSEGV, fault address 0x7f1600980348, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 8: main45 run 48: SIGSEGV, fault address 0x7f9a3a3700e8, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
```
</details>

