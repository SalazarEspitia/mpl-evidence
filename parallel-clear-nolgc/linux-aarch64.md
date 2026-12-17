### The parallel join clear (issue 261): main 8fc581924 against the maintainer's proposal, with a probe

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-17 07:50 UTC, 1348 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t3 plain, procs 1, early: main, procs 1 | 5 right of 5 | 4.77 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 1, early: main, procs 1 | 1 of 5 runs freed a chunk under a suspect entry (76 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 1, early: route, procs 1 | 5 right of 5 | 4.76 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 2: main, procs 2 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 3.85 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 2: main, procs 2 | 1 of 5 runs freed a chunk under a suspect entry (4817 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 plain, procs 2: route, procs 2 | 5 right of 5 | 3.84 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 4: main, procs 4 | 2 right of 5; 3 crashed (SIGSEGV in Chunk_2, SIGSEGV in Assignable_writeBarrier x2) | 3.81 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 4: main, procs 4 | 2 of 5 runs freed a chunk under a suspect entry (5422 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 4: route, procs 4 | 5 right of 5 | 3.80 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 1, early: main, procs 1 | 5 right of 5 | 4.84 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 1, early: main, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 half, procs 1, early: route, procs 1 | 5 right of 5 | 4.82 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 2: main, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 3.93 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 2: main, procs 2 | 2 of 5 runs freed a chunk under a suspect entry (12653 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 half, procs 2: route, procs 2 | 5 right of 5 | 3.90 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 tree, procs 4: main, procs 4 | 5 right of 5 | 0.84 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 tree, procs 4: main, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 tree, procs 4: route, procs 4 | 5 right of 5 | 0.84 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 tree, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 big, procs 2: main, procs 2 | 5 right of 5 | 4.58 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 big, procs 2: main, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 big, procs 2: route, procs 2 | 5 right of 5 | 4.56 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 big, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 debug plain, procs 1, early: main, procs 1 | 2 right of 2 | 66.95 s | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | no (soft): bad>=1 |
| t3 debug plain, procs 1, early: route, procs 1 | 2 right of 2 | 66.59 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 1, early: main, procs 1 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 67.95 s | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 1, early: route, procs 1 | 2 right of 2 | 67.32 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 2: main, procs 2 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 2: route, procs 2 | 2 right of 2 | 209.00 s | right (macOS: every run at procs 1 and half procs 2) | yes |

Expectations (manifest.sh, finding): 19 of 20 rows match; 1 don't (0 on a hard expectation).

- `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (stale-suspects' program), 5 runs per release row, 2 per debug row (limit 900 s), builds alternating; "early" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. Right: exit 0 and `bad 0`. main = upstream main 8fc581924 + the probe; route = the same + try-parclear-no-lgc (the thread's minimum local-collection depth raised above the clear set's depth from the take until the set is deleted).

Builds:
- `pcmain`: `probe-parclear-count (main 8fc581924 + probe)` (fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 5c5117be7, built by common/build.sh (fresh)
- `pcnolgc`: `try-parclear-no-lgc + probe-parclear-count` (fork:a4e8dce6586f2fa3c41b67c239ab237e2ee38ff8 + fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 70cec550b, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1026; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (10)</summary>

```
t3 plain, procs 2: main, procs 2 run 2: SIGSEGV, fault address 0xff77032d4000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 2: main, procs 2 run 3: SIGSEGV, fault address 0xffda83aac000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 2: main, procs 2 run 4: SIGSEGV, fault address 0xff6f39b6b000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 2: main, procs 2 run 5: SIGSEGV, fault address 0xff7a22bcf000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 4: main, procs 4 run 3: SIGSEGV, fault address 0xff64004bdb60, frames: Chunk_2 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
t3 plain, procs 4: main, procs 4 run 4: SIGSEGV, fault address 0xff47bf06c000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 4: main, procs 4 run 5: SIGSEGV, fault address 0xffe58e623000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 half, procs 2: main, procs 2 run 3: SIGSEGV, fault address 0xffb4ad26b000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 half, procs 2: main, procs 2 run 4: SIGSEGV, fault address 0xff069baf0000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 half, procs 2: main, procs 2 run 5: SIGSEGV, fault address 0xff9490ef8000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
```
</details>

