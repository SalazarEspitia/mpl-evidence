### Stale suspect entries (issues 260, 261): the base and upstream main against weak cells, the parallel clear, heap placement, and wcspace

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-24 03:42 UTC, 1305 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 5 right of 10; 5 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x2, SIGSEGV in Chunk_3 x3) | 6.36 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 2 | 10 right of 10 | 6.41 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 6.12 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4 | 3 right of 10; 7 crashed (SIGSEGV in saveNoForward x2, SIGSEGV in clear_suspect, SIGSEGV in CC_tryUnpinOrKeepPinned x4) | 4.29 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 4 | 10 right of 10 | 4.21 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 4 | 10 right of 10 | 4.00 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4, frequent collections | 4 right of 10; 6 crashed (SIGSEGV in clear_suspect x3, SIGSEGV in Chunk_3 x2, SIGSEGV in CC_tryUnpinOrKeepPinned) | 9.12 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 4, frequent collections | 10 right of 10 | 9.57 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 4, frequent collections | 10 right of 10 | 9.38 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 3.82 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 1, early collections | 5 right of 5 | 3.91 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 3.93 s | all right | yes |
| parallel clear: base, plain, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 2.79 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 2.51 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 2.59 s | all right | yes |
| parallel clear: base, plain, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 3.52 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 3.19 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 4 | 5 right of 5 | 3.21 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 3.75 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, half, procs 1, early collections | 5 right of 5 | 3.77 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 3.91 s | all right | yes |
| parallel clear: base, half, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 2.98 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, half, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 2.62 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 2.72 s | all right | yes |
| parallel clear: base, tree, procs 4 | 5 right of 5 | 0.86 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, tree, procs 4 | 5 right of 5 | 0.87 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, tree, procs 4 | 5 right of 5 | 0.90 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 3.61 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, big, procs 2 | 5 right of 5 | 3.41 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 3.39 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 3105195 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 7 right of 15; 8 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x6, SIGSEGV in Chunk_3 x2) | 4.28 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 4.62 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 0 right of 15; 15 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x5, SIGSEGV x3, SIGSEGV in clear_suspect, SIGSEGV in Chunk_3 x5, SIGSEGV in saveNoForward) | - | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 4 | 5 right of 5 | 11.20 s | 41dbc1ad9: not run before 2026-12-21; it has upstream PR 272, the fix of most crashes seen here. Linux, main dc5ddf163: 18 of 30 (crashes mostly at 0x18 in HM_foreachPublic) right; macOS: wrong results too (bad N, Subscript), as on every build there | - |
| wcspace: base, deep, procs 4 | 5 right of 5 | 10.78 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: 9 of 10 right | - |
| wcspace: weak, deep, procs 4 | 5 right of 5 | 11.15 s | right, but for a rare crash (localFreeBlocks); Linux: 19 of 20 right | yes |

Expectations (manifest.sh, finding): 20 of 20 rows match.

- msvspots: `msvspots safe 2 3 0 20000 ewt`, 10 runs per row, the three builds alternating; "frequent collections" is `@mpl cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K`. A run is right when it exits with 0 and prints `bad 0`. The base's crashes land in several places (the suspect clear, the concurrent collector reading a changed pointer, program code): one cause, see the README.
- parallel clear: `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (see t3.sml), 5 runs per row, the three builds alternating; "early collections" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. The base's stray writes mostly land where nothing shows, so its rows are mostly right; the stale-entries row counts, in weak cells' own statistics (`@mpl gc-summary`), how often the situation arose.
- heap placement: `msvspots safe 2 3 0 20000 ewt` on the build `hint`, procs 4, 15 runs per row, alternating; only the environment variable differs. Runs in which the kernel did not honour the window ("HINT IGNORED" or "WINDOW FULL" on stderr): 0.
- wcspace: `wcspace small 20 200 2000 4 20000` with `@mpl max-cc-depth 6` (deep) or `wcspace small 200 40 4000 1 20000` (steady), runtime options `gc-summary log-level block-allocator:info cc-collection:info block-usage-sample-interval 200m`, 5 runs per row, the three builds alternating; main is upstream main 41dbc1ad9 (dc5ddf163 until 2026-12-21). Right: exit 0 and `bad 0`. The crashes are races: a row of 5 runs can miss them, so its expectations are soft. On Linux dc5ddf163's crashes were mostly SIGSEGV at 0x18 in `HM_foreachPublic` (crash family 2's A; its fix, upstream PR 272, is in the base and in main now), the base's in the local collector (`forwardHHObjptr`, `tryUnpinOrKeepPinned`), mostly at procs 8 and more; on macOS dc5ddf163 showed the same crash in `HM_foreachPublic`, and the program also gives wrong results on every build, weak cells included (a separate finding).

Builds:
- `base`: `cc261-base` (fork:5336a5cc46110cb6523b87bb2c5856fd5165d7cc), tree 59cb3af8e, built by common/build.sh (fresh)
- `hint`: `heapaddr-hint` (fork:757d675aa961e69ae45e163c7ab91a9ecdc3c926), tree 7735f378e, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)
- `weak-80de`: `cc-suspects-weakcells 80de01a21 (fork PR 36, rebased onto main 41dbc1ad9)` (fork:80de01a21e7fd34f84167fb049615f20640034eb), tree 71eca3e95, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 2533; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (49)</summary>

```
msvspots: base, procs 2 run 2: SIGSEGV, fault address 0x7f7f20e0a030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 5: SIGSEGV, fault address 0x7f593b585453, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 2 run 6: SIGSEGV, fault address 0x7f5c32a28030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 7: SIGSEGV, fault address 0x7faf185212b0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 2 run 9: SIGSEGV, fault address 0x7fe18c8b897b, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4 run 2: SIGSEGV, fault address 0x7f1e202dc030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
msvspots: base, procs 4 run 3: SIGSEGV, fault address 0x7f1c8187bd68, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4 run 4: SIGSEGV, fault address 0x7f380369a030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 6: SIGSEGV, fault address 0x7f7a3f43b030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
msvspots: base, procs 4 run 7: SIGSEGV, fault address 0x7f6a33718030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 8: SIGSEGV, fault address 0x7f4397bdc030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 9: SIGSEGV, fault address 0x7fea84bd2030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 1: SIGSEGV, fault address 0x7f553dc981a8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 3: SIGSEGV, fault address 0x7f76be503c50, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 4, frequent collections run 4: SIGSEGV, fault address 0x7f83b6005988, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 6: SIGSEGV, fault address 0x7efe3932f640, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4, frequent collections run 8: SIGSEGV, fault address 0x7f09bf1d56c0, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 10: SIGSEGV, fault address 0x7ffabd670030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
parallel clear: main, plain, procs 2 run 4: SIGSEGV, fault address 0x7f5835daa000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, plain, procs 2 run 5: SIGSEGV, fault address 0x7f42013e4000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 1: SIGSEGV, fault address 0x7efc874ef000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 2: SIGSEGV, fault address 0x7f64a90f4000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 4 run 3: SIGSEGV, fault address 0x7fd9332d2000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 4 run 5: SIGSEGV, fault address 0x7f16b29a2000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, half, procs 2 run 1: SIGSEGV, fault address 0x7f2d91690000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, half, procs 2 run 1: SIGSEGV, fault address 0x7f5db7789000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x300004d76030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x30000045dc70, frames: none
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x300003318178, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x3000040ef7a3, frames: none
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x300002874030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 6: SIGSEGV, fault address 0x7efe82e6a030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x300001503e20, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300001eb2030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 8: SIGSEGV, fault address 0x7f9b13ceb030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300001d1a2fb, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: default run 9: SIGSEGV, fault address 0x7f19b70f3030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x3000006e4030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 10: SIGSEGV, fault address 0x7f3019fcb030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 10: SIGSEGV, fault address 0x30000275491b, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: default run 11: SIGSEGV, fault address 0x7f4d1cf4b030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300001748c28, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x300005eab030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: default run 13: SIGSEGV, fault address 0x7f4501f89af8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x30000049e160, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: default run 14: SIGSEGV, fault address 0x7f973d08e030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x300006858030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 15: SIGSEGV, fault address 0x7f95b67c86eb, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x300001717398, frames: none
```
</details>

