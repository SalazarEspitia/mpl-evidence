### The parallel join clear (issue 261): main 8fc581924 against the maintainer's proposal, with a probe

Platform: `linux-x86_64` (Linux 7.0.0-1018-aws x86_64, 4 cores), 2026-12-14 18:06 UTC, 2430 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t3 plain, procs 1, early: main, procs 1 | 5 right of 5 | 3.73 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 1, early: main, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 1, early: route, procs 1 | 5 right of 5 | 3.74 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 2: main, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 2.69 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 2: main, procs 2 | 3 of 5 runs freed a chunk under a suspect entry (17028 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 plain, procs 2: route, procs 2 | 5 right of 5 | 2.65 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 4: main, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in Assignable_writeBarrier x5) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 4: main, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 4: route, procs 4 | 5 right of 5 | 2.84 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 1, early: main, procs 1 | 5 right of 5 | 3.77 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 1, early: main, procs 1 | 1 of 5 runs freed a chunk under a suspect entry (76 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 half, procs 1, early: route, procs 1 | 5 right of 5 | 3.78 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 2: main, procs 2 | 5 right of 5 | 2.71 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 2: main, procs 2 | 5 of 5 runs freed a chunk under a suspect entry (61747 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 half, procs 2: route, procs 2 | 5 right of 5 | 2.72 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 tree, procs 4: main, procs 4 | 5 right of 5 | 0.70 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 tree, procs 4: main, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 tree, procs 4: route, procs 4 | 5 right of 5 | 0.73 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 tree, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 big, procs 2: main, procs 2 | 5 right of 5 | 3.02 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 big, procs 2: main, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 big, procs 2: route, procs 2 | 5 right of 5 | 3.01 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 big, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 debug plain, procs 1, early: main, procs 1 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 42.03 s | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug plain, procs 1, early: route, procs 1 | 2 right of 2 | 43.39 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 1, early: main, procs 1 | 2 right of 2 | 46.16 s | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | no (soft): bad>=1 |
| t3 debug half, procs 1, early: route, procs 1 | 2 right of 2 | 45.92 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 2: main, procs 2 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 2: route, procs 2 | 0 right of 2; 2 hung | - | right (macOS: every run at procs 1 and half procs 2) | no (soft): right=all |

Expectations (manifest.sh, finding): 18 of 20 rows match; 2 don't (0 on a hard expectation).

- `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (stale-suspects' program), 5 runs per release row, 2 per debug row (limit 900 s), builds alternating; "early" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. Right: exit 0 and `bad 0`. main = upstream main 8fc581924 + the probe; route = the same + try-parclear-no-lgc (the thread's minimum local-collection depth raised above the clear set's depth from the take until the set is deleted).

Builds:
- `pcmain`: `probe-parclear-count (main 8fc581924 + probe)` (fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 5c5117be7, built by common/build.sh (fresh)
- `pcnolgc`: `try-parclear-no-lgc + probe-parclear-count` (fork:a4e8dce6586f2fa3c41b67c239ab237e2ee38ff8 + fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 70cec550b, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1117; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
t3 plain, procs 2: main, procs 2 run 1: SIGSEGV, fault address 0x79b729156000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 2: main, procs 2 run 5: SIGSEGV, fault address 0x7d93936d2000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 1: SIGSEGV, fault address 0x7e24a9c91000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 2: SIGSEGV, fault address 0x768e25e27000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 3: SIGSEGV, fault address 0x7098370cd000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 4: SIGSEGV, fault address 0x77c280796000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 4: main, procs 4 run 5: SIGSEGV, fault address 0x7724913d8000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
```
</details>

