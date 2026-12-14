### The parallel join clear (issue 261): main 8fc581924 against the maintainer's proposal, with a probe

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-14 18:23 UTC, 1880 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t3 plain, procs 1, early: main, procs 1 | 5 right of 5 | 4.20 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 1, early: main, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 1, early: route, procs 1 | 5 right of 5 | 4.46 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 2: main, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 3.54 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 2: main, procs 2 | 2 of 5 runs freed a chunk under a suspect entry (55469 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 plain, procs 2: route, procs 2 | 5 right of 5 | 3.58 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 4: main, procs 4 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 4.07 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 4: main, procs 4 | 1 of 5 runs freed a chunk under a suspect entry (27922 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 4: route, procs 4 | 5 right of 5 | 4.36 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 1, early: main, procs 1 | 5 right of 5 | 4.33 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 1, early: main, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 half, procs 1, early: route, procs 1 | 5 right of 5 | 4.71 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 2: main, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 3.46 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 2: main, procs 2 | 3 of 5 runs freed a chunk under a suspect entry (140363 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 half, procs 2: route, procs 2 | 5 right of 5 | 3.69 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 tree, procs 4: main, procs 4 | 5 right of 5 | 0.88 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 tree, procs 4: main, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 tree, procs 4: route, procs 4 | 5 right of 5 | 0.92 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 tree, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 big, procs 2: main, procs 2 | 5 right of 5 | 4.05 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 big, procs 2: main, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 big, procs 2: route, procs 2 | 5 right of 5 | 4.02 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 big, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 debug plain, procs 1, early: main, procs 1 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug plain, procs 1, early: route, procs 1 | 2 right of 2 | 50.53 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 1, early: main, procs 1 | 2 right of 2 | 50.78 s | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | no (soft): bad>=1 |
| t3 debug half, procs 1, early: route, procs 1 | 2 right of 2 | 50.46 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 2: main, procs 2 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 2: route, procs 2 | 1 right of 2; 1 hung | 137.56 s | right (macOS: every run at procs 1 and half procs 2) | no (soft): right=all |

Expectations (manifest.sh, finding): 18 of 20 rows match; 2 don't (0 on a hard expectation).

- `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (stale-suspects' program), 5 runs per release row, 2 per debug row (limit 900 s), builds alternating; "early" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. Right: exit 0 and `bad 0`. main = upstream main 8fc581924 + the probe; route = the same + try-parclear-no-lgc (the thread's minimum local-collection depth raised above the clear set's depth from the take until the set is deleted).

Builds:
- `pcmain`: `probe-parclear-count (main 8fc581924 + probe)` (fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 5c5117be7, built by common/build.sh (fresh)
- `pcnolgc`: `try-parclear-no-lgc + probe-parclear-count` (fork:a4e8dce6586f2fa3c41b67c239ab237e2ee38ff8 + fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 70cec550b, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 970; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (9)</summary>

```
t3 plain, procs 2: main, procs 2 run 1: SIGSEGV, fault address 0x78a21cb3a000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 2: main, procs 2 run 3: SIGSEGV, fault address 0x7e7f0d8c9000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 2: main, procs 2 run 4: SIGSEGV, fault address 0x78d284fc4000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 1: SIGSEGV, fault address 0x70ef8b555000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 2: SIGSEGV, fault address 0x7f0b29ba1000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 3: SIGSEGV, fault address 0x7716b321d000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 5: SIGSEGV, fault address 0x7148a38d6000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 half, procs 2: main, procs 2 run 1: SIGSEGV, fault address 0x77da0494d000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 half, procs 2: main, procs 2 run 3: SIGSEGV, fault address 0x763cb656a000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
```
</details>

