### The parallel join clear (issue 261): main 8fc581924 against the maintainer's proposal, with a probe

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-29 05:16 UTC, 2321 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t3 plain, procs 1, early: main, procs 1 | 5 right of 5 | 4.31 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 1, early: main, procs 1 | 1 of 5 runs freed a chunk under a suspect entry (76 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 1, early: route, procs 1 | 5 right of 5 | 4.31 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 2: main, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 3.90 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 2: main, procs 2 | 2 of 5 runs freed a chunk under a suspect entry (3949 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 plain, procs 2: route, procs 2 | 5 right of 5 | 3.91 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 plain, procs 4: main, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 3.89 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 plain, procs 4: main, procs 4 | 3 of 5 runs freed a chunk under a suspect entry (6139 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 plain, procs 4: route, procs 4 | 5 right of 5 | 3.86 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 plain, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 1, early: main, procs 1 | 5 right of 5 | 4.38 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 1, early: main, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 half, procs 1, early: route, procs 1 | 5 right of 5 | 4.37 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 1, early: route, procs 1 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 half, procs 2: main, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 3.95 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 half, procs 2: main, procs 2 | 3 of 5 runs freed a chunk under a suspect entry (11121 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | yes |
| t3 half, procs 2: route, procs 2 | 5 right of 5 | 3.92 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 half, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 tree, procs 4: main, procs 4 | 5 right of 5 | 0.73 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 tree, procs 4: main, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 tree, procs 4: route, procs 4 | 5 right of 5 | 0.73 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 tree, procs 4: route, procs 4 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 big, procs 2: main, procs 2 | 5 right of 5 | 3.89 s | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| probe t3 big, procs 2: main, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe fires in most plain and half cells (macOS: 6 of 9 cells) | - |
| t3 big, procs 2: route, procs 2 | 5 right of 5 | 3.86 s | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| probe t3 big, procs 2: route, procs 2 | 0 of 5 runs freed a chunk under a suspect entry (0 chunks) | - | right; the probe never fires (macOS: 0 of 90 runs) | yes |
| t3 debug plain, procs 1, early: main, procs 1 | 2 right of 2 | 54.23 s | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | no (soft): bad>=1 |
| t3 debug plain, procs 1, early: route, procs 1 | 2 right of 2 | 54.64 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 1, early: main, procs 1 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 1, early: route, procs 1 | 2 right of 2 | 55.40 s | right (macOS: every run at procs 1 and half procs 2) | - |
| t3 debug half, procs 2: main, procs 2 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | main fails 0 == chunk->numSuspects (HM_freeChunkWithInfo) (macOS: every run) | yes |
| t3 debug half, procs 2: route, procs 2 | 2 right of 2 | 530.98 s | right (macOS: every run at procs 1 and half procs 2) | yes |
| fork PR 87, t3 plain, procs 2: main45 | 6 right of 10; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 3.89 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 plain, procs 2: 87 | 10 right of 10 | 3.91 s | right | yes |
| fork PR 87, t3 plain, procs 4: main45 | 4 right of 10; 6 crashed (SIGSEGV in Assignable_writeBarrier x6) | 3.83 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 plain, procs 4: 87 | 10 right of 10 | 3.87 s | right | yes |
| fork PR 87, t3 half, procs 2: main45 | 4 right of 10; 6 crashed (SIGSEGV in Assignable_writeBarrier x6) | 3.91 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | yes |
| fork PR 87, t3 half, procs 2: 87 | 10 right of 10 | 3.96 s | right | yes |
| fork PR 87, writer and reader, procs 4: main45 | 50 right of 50 | 1.10 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | - |
| fork PR 87, writer and reader, procs 4: 87 | 50 right of 50 | 1.11 s | right | yes |
| fork PR 87, writer and reader, procs 8: main45 | 50 right of 50 | 1.31 s | Linux: crashes in some runs (writer and reader on aarch64: rarely) | - |
| fork PR 87, writer and reader, procs 8: 87 | 50 right of 50 | 1.37 s | right | yes |

Expectations (manifest.sh, finding): 27 of 28 rows match; 1 don't (0 on a hard expectation).

- `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (stale-suspects' program), 5 runs per release row, 2 per debug row (limit 900 s), builds alternating; "early" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. Right: exit 0 and `bad 0`. main = upstream main 8fc581924 + the probe; route = the same + try-parclear-no-lgc (the thread's minimum local-collection depth raised above the clear set's depth from the take until the set is deleted). The rows named fork PR 87 have no probe: main45 = upstream main 45d66a4e0; 87 = fix-parclear-no-lgc e8823b2b6 (fork PR 87, the same change on it).

Builds:
- `pcl-e882`: `fix-parclear-no-lgc e8823b2b6 (fork PR 87, one commit on main 45d66a4e0)` (fork:e8823b2b6e1787e0ec152a4481843911950d10bd), tree c58b7ead5, built by common/build.sh (fresh)
- `pcmain`: `probe-parclear-count (main 8fc581924 + probe)` (fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 5c5117be7, built by common/build.sh (fresh)
- `pcnolgc`: `try-parclear-no-lgc + probe-parclear-count` (fork:a4e8dce6586f2fa3c41b67c239ab237e2ee38ff8 + fork:12ed1188725bc9bfb20a0ed032fd45576a124fdd), tree 70cec550b, built by common/build.sh (fresh)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1007; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (23)</summary>

```
t3 plain, procs 2: main, procs 2 run 2: SIGSEGV, fault address 0xff56b98db000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 plain, procs 2: main, procs 2 run 3: SIGSEGV, fault address 0xff1e36d58000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 2: main, procs 2 run 5: SIGSEGV, fault address 0xff1114086000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 4: main, procs 4 run 1: SIGSEGV, fault address 0xfeffa1c5a000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
t3 plain, procs 4: main, procs 4 run 2: SIGSEGV, fault address 0xff57b665b000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 half, procs 2: main, procs 2 run 2: SIGSEGV, fault address 0xfeff91bdb000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
t3 half, procs 2: main, procs 2 run 5: SIGSEGV, fault address 0xffda26b0f000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 4: main45 run 1: SIGSEGV, fault address 0xffdeb88bb000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 1: SIGSEGV, fault address 0xff04a4459000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 2: SIGSEGV, fault address 0xffef39dd1000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 2: main45 run 3: SIGSEGV, fault address 0xff760bf9b000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 4: main45 run 3: SIGSEGV, fault address 0xff032ca31000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 half, procs 2: main45 run 3: SIGSEGV, fault address 0xff4ea0abf000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 4: SIGSEGV, fault address 0xffb42073a000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 4: main45 run 5: SIGSEGV, fault address 0xffbfbc945000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 2: main45 run 6: SIGSEGV, fault address 0xff0b0919f000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 6: SIGSEGV, fault address 0xff0c9cddb000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 plain, procs 4: main45 run 7: SIGSEGV, fault address 0xffeca2780000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 7: SIGSEGV, fault address 0xffef33477000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 2: main45 run 8: SIGSEGV, fault address 0xff1298ace000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 4: main45 run 8: SIGSEGV, fault address 0xff07b6362000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
fork PR 87, t3 plain, procs 4: main45 run 10: SIGSEGV, fault address 0xff4936bd3000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
fork PR 87, t3 half, procs 2: main45 run 10: SIGSEGV, fault address 0xff19993ef000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
```
</details>

