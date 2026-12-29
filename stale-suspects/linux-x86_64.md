### Stale suspect entries (issues 260, 261): the base and upstream main against weak cells, the parallel clear, heap placement, and wcspace

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 05:18 UTC, 1519 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 3 right of 10; 7 crashed (SIGSEGV in Chunk_3 x5, SIGSEGV in CC_tryUnpinOrKeepPinned x2) | 8.18 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 2 | 10 right of 10 | 8.14 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 8.00 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4 | 6 right of 10; 4 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned, SIGSEGV in Chunk_3 x3) | 5.13 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 4 | 10 right of 10 | 5.02 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 4 | 10 right of 10 | 4.37 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4, frequent collections | 4 right of 10; 6 crashed (SIGSEGV in Chunk_3 x3, SIGSEGV in CC_tryUnpinOrKeepPinned, SIGSEGV x2) | 10.59 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 4, frequent collections | 10 right of 10 | 10.89 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 4, frequent collections | 10 right of 10 | 10.18 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 5.56 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 1, early collections | 5 right of 5 | 5.46 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 5.64 s | all right | yes |
| parallel clear: base, plain, procs 2 | 5 right of 5 | 4.72 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 4.02 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 4.11 s | all right | yes |
| parallel clear: base, plain, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 5.06 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 4.70 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 4 | 5 right of 5 | 4.87 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 5.63 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, half, procs 1, early collections | 5 right of 5 | 5.54 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 5.71 s | all right | yes |
| parallel clear: base, half, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 5.62 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, half, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 4.07 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 4.20 s | all right | yes |
| parallel clear: base, tree, procs 4 | 5 right of 5 | 0.91 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, tree, procs 4 | 5 right of 5 | 0.96 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, tree, procs 4 | 5 right of 5 | 1.03 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 4.02 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, big, procs 2 | 5 right of 5 | 4.33 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 3.98 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 2369188 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 8 right of 15; 7 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x3, SIGSEGV in Chunk_3 x2, SIGSEGV in saveNoForward x2) | 5.10 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 5.00 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 1 right of 15; 14 crashed (SIGSEGV, SIGSEGV in CC_tryUnpinOrKeepPinned x6, SIGSEGV in Chunk_3 x5, SIGSEGV in clear_suspect x2) | 5.10 s | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in localFreeBlocks, SIGSEGV in 3:) | 11.11 s | 41dbc1ad9: not run before 2026-12-21; it has upstream PR 272, the fix of most crashes seen here. Linux, main dc5ddf163: 18 of 30 (crashes mostly at 0x18 in HM_foreachPublic) right; macOS: wrong results too (bad N, Subscript), as on every build there | - |
| wcspace: base, deep, procs 4 | 5 right of 5 | 11.02 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: 9 of 10 right | - |
| wcspace: weak, deep, procs 4 | 5 right of 5 | 10.96 s | right, but for a rare crash (localFreeBlocks); Linux: 19 of 20 right | yes |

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

Peak memory per run (MB, from /usr/bin/time -v): largest 2556; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (50)</summary>

```
msvspots: base, procs 2 run 1: SIGSEGV, fault address 0x7f6408667418, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 2 run 2: SIGSEGV, fault address 0x7fdd1218d793, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 2 run 3: SIGSEGV, fault address 0x7fa5ab9fc688, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 2 run 4: SIGSEGV, fault address 0x7f2c3843c030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 5: SIGSEGV, fault address 0x7faa1ae5e3e0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 2 run 8: SIGSEGV, fault address 0x7f14a4e5fda8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 2 run 10: SIGSEGV, fault address 0x7f6d2f05d030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 1: SIGSEGV, fault address 0x7fe1b468b030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 4: SIGSEGV, fault address 0x7fb70d40e650, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4 run 5: SIGSEGV, fault address 0x7fde8b14c9a3, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4 run 10: SIGSEGV, fault address 0x7f7cbfea36c0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4, frequent collections run 1: SIGSEGV, fault address 0x7f0180999f63, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4, frequent collections run 3: SIGSEGV, fault address 0x7f7d80232030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 4: SIGSEGV, fault address 0x7f8a23c9cd58, frames: none
msvspots: base, procs 4, frequent collections run 5: SIGSEGV, fault address 0x7f4d9bc6b900, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4, frequent collections run 6: SIGSEGV, fault address 0x7fe83bf71348, frames: none
msvspots: base, procs 4, frequent collections run 7: SIGSEGV, fault address 0x7fdc327a3900, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
parallel clear: main, plain, procs 2 run 1: SIGSEGV, fault address 0x7ff625690000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 2 run 4: SIGSEGV, fault address 0x7fc83933b000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, plain, procs 4 run 1: SIGSEGV, fault address 0x7fe4ad7e2000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 3: SIGSEGV, fault address 0x7f3310cab000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 4 run 4: SIGSEGV, fault address 0x7fc1b0b57000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 4 run 5: SIGSEGV, fault address 0x7f65287e5000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, half, procs 2 run 1: SIGSEGV, fault address 0x7f85afb42000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 2: SIGSEGV, fault address 0x7f061effe000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, half, procs 2 run 2: SIGSEGV, fault address 0x7ffa90b5c000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: main, half, procs 2 run 5: SIGSEGV, fault address 0x7f19b19d9000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x30000350a5cb, frames: none
heap placement: default run 2: SIGSEGV, fault address 0x7f3dacc22030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x300004268030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 3: SIGSEGV, fault address 0x7f5e91924030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x300001274c40, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: default run 4: SIGSEGV, fault address 0x7fbe801bd500, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x300007172030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x300001a37030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x300001253278, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300001d6f030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300006a9c9c8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x300002275080, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 10: SIGSEGV, fault address 0x30000280a030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300002e598e8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: default run 12: SIGSEGV, fault address 0x7ff0a7b75030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x300005107153, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: default run 13: SIGSEGV, fault address 0x7f669e9d7030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x30000156f610, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: default run 14: SIGSEGV, fault address 0x7fe53545d850, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: default run 15: SIGSEGV, fault address 0x7fa603fbc030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x30000307c030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
wcspace: main, deep, procs 4 run 1: SIGSEGV, fault address 0x6021600e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
wcspace: main, deep, procs 4 run 3: SIGSEGV, fault address 0x7ff3be3d1030, frames: 3: < 3: < 3: < 3:
```
</details>

