### The parallel join clear (issue 261): main 8fc581924 against the maintainer's proposal, with a probe

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 07:23 UTC, 3385 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t3 plain, procs 1, early: main, procs 1 | 5 right of 5 | 5.25 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 1, early: main, procs 1 | 2 of 5 runs freed a chunk under a suspect entry (100 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 1, early: route, procs 1 | 5 right of 5 | 5.56 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 2: main, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 3.96 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 2: main, procs 2 | 2 of 5 runs freed a chunk under a suspect entry (56368 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 plain, procs 2: route, procs 2 | 5 right of 5 | 4.34 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 4: main, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 4.63 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 4: main, procs 4 | 4 of 5 runs freed a chunk under a suspect entry (108941 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 4: route, procs 4 | 5 right of 5 | 4.94 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 1, early: main, procs 1 | 5 right of 5 | 5.28 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 1, early: main, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 half, procs 1, early: route, procs 1 | 5 right of 5 | 5.62 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 2: main, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 3.99 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 2: main, procs 2 | 3 of 5 runs freed a chunk under a suspect entry (142610 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 half, procs 2: route, procs 2 | 5 right of 5 | 4.37 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 tree, procs 4: main, procs 4 | 5 right of 5 | 0.95 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 tree, procs 4: main, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 tree, procs 4: route, procs 4 | 5 right of 5 | 0.99 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 tree, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 big, procs 2: main, procs 2 | 5 right of 5 | 3.82 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 big, procs 2: main, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 big, procs 2: route, procs 2 | 5 right of 5 | 3.84 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 big, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 debug plain, procs 1, early: main, procs 1 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug plain, procs 1, early: route, procs 1 | 2 right of 2 | 54.33 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 1, early: main, procs 1 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 1, early: route, procs 1 | 2 right of 2 | 56.30 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 2: main, procs 2 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 294.30 s | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 2: route, procs 2 | 0 right of 2; 2 hung | - | right (macOS: every run at procs 1 and half procs 2) | no (soft): right=all |
| fork PR 87, t3 plain, procs 2: main45 | 4 right of 10; 6 crashed (SIGSEGV in Assignable_writeBarrier x6) | 3.84 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 plain, procs 2: 87 | 10 right of 10 | 4.75 s | right | yes |
| fork PR 87, t3 plain, procs 4: main45 | 9 right of 10; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 4.57 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 plain, procs 4: 87 | 10 right of 10 | 5.61 s | right | yes |
| fork PR 87, t3 half, procs 2: main45 | 3 right of 10; 7 crashed (SIGSEGV in Assignable_writeBarrier x7) | 3.96 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 half, procs 2: 87 | 10 right of 10 | 4.79 s | right | yes |
| fork PR 87, writer and reader, procs 4: main45 | 49 right of 50; 1 crashed (SIGSEGV in freeUnionFind) | 1.12 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, writer and reader, procs 4: 87 | 50 right of 50 | 1.13 s | right | yes |
| fork PR 87, writer and reader, procs 8: main45 | 49 right of 50; 1 crashed (SIGSEGV in freeUnionFind) | 1.26 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, writer and reader, procs 8: 87 | 50 right of 50 | 1.27 s | right | yes |

Expectations (manifest.sh, finding): 29 of 30 rows match; 1 don't (0 on a hard expectation).

- `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (stale-suspects' program), 5 runs per release row, 2 per debug row (limit 900 s), builds alternating; "early" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. Right: exit 0 and `bad 0`. main = upstream main 8fc581924 + the probe; route = the same + try-parclear-no-lgc (the thread's minimum local-collection depth raised above the clear set's depth from the take until the set is deleted). The rows named fork PR 87 have no probe: main45 = upstream main 45d66a4e0; 87 = fix-parclear-no-lgc e8823b2b6 (fork PR 87, the same change on it).

Builds:
- `pcl-e882`: `fix-parclear-no-lgc e8823b2b6 (fork PR 87, one commit on main 45d66a4e0)` (fork:e8823b2b6e1787e0ec152a4481843911950d10bd), tree c58b7ead5, built by common/build.sh (fresh)
- `pcmain`: `probe-parclear-count (main 8fc581924 + probe)` (fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 5c5117be7, built by common/build.sh (fresh)
- `pcnolgc`: `try-parclear-no-lgc + probe-parclear-count` (fork:a4e8dce6586f2fa3c41b67c239ab237e2ee38ff8 + fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 70cec550b, built by common/build.sh (fresh)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1060; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (22)</summary>

```
t3 plain, procs 2: main, procs 2 run 1: SIGSEGV, fault address 0x7f058dfb6000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 2: main, procs 2 run 2: SIGSEGV, fault address 0x7fb41adb6000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 2: main, procs 2 run 3: SIGSEGV, fault address 0x7fa73f1b6000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 4: main, procs 4 run 2: SIGSEGV, fault address 0x7f908e423000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 half, procs 2: main, procs 2 run 2: SIGSEGV, fault address 0x7f7d9a9cb000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 half, procs 2: main, procs 2 run 3: SIGSEGV, fault address 0x7f33b446f000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 1: SIGSEGV, fault address 0x7fe43df78000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 2: SIGSEGV, fault address 0x7efc12ad1000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 4: main45 run 3: SIGSEGV, fault address 0x7f03008d9000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 3: SIGSEGV, fault address 0x7f8e9cedc000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 4: SIGSEGV, fault address 0x7ffb3c577000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 5: SIGSEGV, fault address 0x7fbf3c290000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 2: main45 run 6: SIGSEGV, fault address 0x7f5abd890000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 6: SIGSEGV, fault address 0x7f6b19a7b000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 7: SIGSEGV, fault address 0x7f4c1588c000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 7: SIGSEGV, fault address 0x7fa63bc7b000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 8: SIGSEGV, fault address 0x7ff70b890000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 8: SIGSEGV, fault address 0x7f39aa659000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 half, procs 2: main45 run 9: SIGSEGV, fault address 0x7fc785c7b000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 half, procs 2: main45 run 10: SIGSEGV, fault address 0x7f920295c000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, writer and reader, procs 8: main45 run 2: SIGSEGV, fault address 0x7f4534350108, frames: freeUnionFind < EBR_leaveQuiescentState < GC_sequenceAllocate < Chunk_1
fork PR 87, writer and reader, procs 4: main45 run 38: SIGSEGV, fault address 0x7fc9bcb56128, frames: freeUnionFind < EBR_leaveQuiescentState < GC_collect < Chunk_1
```
</details>

