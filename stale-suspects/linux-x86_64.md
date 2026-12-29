### Stale suspect entries (issues 260, 261): the base and upstream main against weak cells, the parallel clear, heap placement, and wcspace

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 06:43 UTC, 1575 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 7 right of 10; 3 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x2, SIGSEGV in Chunk_3) | 6.51 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 2 | 10 right of 10 | 6.45 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 6.32 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4 | 5 right of 10; 5 crashed (SIGSEGV in Chunk_3 x3, SIGSEGV in clear_suspect, SIGSEGV in CC_tryUnpinOrKeepPinned) | 5.15 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 4 | 10 right of 10 | 5.10 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 4 | 10 right of 10 | 4.79 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4, frequent collections | 6 right of 10; 4 crashed (SIGSEGV in Chunk_3 x3, SIGSEGV in CC_tryUnpinOrKeepPinned) | 11.72 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: main, procs 4, frequent collections | 10 right of 10 | 11.90 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 4, frequent collections | 10 right of 10 | 11.64 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 5.23 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 1, early collections | 5 right of 5 | 4.93 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 5.59 s | all right | yes |
| parallel clear: base, plain, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 3.98 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 2 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 4.01 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 3.77 s | all right | yes |
| parallel clear: base, plain, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 5.38 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 4 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 5.51 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 4 | 5 right of 5 | 5.12 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 5.31 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, half, procs 1, early collections | 5 right of 5 | 5.33 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 5.13 s | all right | yes |
| parallel clear: base, half, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 4.01 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, half, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 3.73 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 3.78 s | all right | yes |
| parallel clear: base, tree, procs 4 | 5 right of 5 | 1.02 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, tree, procs 4 | 5 right of 5 | 0.98 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, tree, procs 4 | 5 right of 5 | 1.01 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 4.75 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, big, procs 2 | 5 right of 5 | 4.66 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 4.75 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 2681100 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 8 right of 15; 7 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x4, SIGSEGV in Chunk_3 x2, SIGSEGV in clear_suspect) | 5.10 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 5.14 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 1 right of 15; 14 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x6, SIGSEGV in Chunk_3 x5, SIGSEGV in saveNoForward, SIGSEGV in clear_suspect x2) | 5.12 s | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 4 | 5 right of 5 | 13.07 s | 41dbc1ad9: not run before 2026-12-21; it has upstream PR 272, the fix of most crashes seen here. Linux, main dc5ddf163: 18 of 30 (crashes mostly at 0x18 in HM_foreachPublic) right; macOS: wrong results too (bad N, Subscript), as on every build there | - |
| wcspace: base, deep, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in pinned) | 13.04 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: 9 of 10 right | - |
| wcspace: weak, deep, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in CC) | 13.40 s | right, but for a rare crash (localFreeBlocks); Linux: 19 of 20 right | yes |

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

Peak memory per run (MB, from /usr/bin/time -v): largest 3114; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (50)</summary>

```
msvspots: base, procs 2 run 3: SIGSEGV, fault address 0x7fef8039c030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 7: SIGSEGV, fault address 0x7f7faf93bb00, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 2 run 9: SIGSEGV, fault address 0x7eff3193b030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 1: SIGSEGV, fault address 0x7ff78be7f0b8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 4 run 5: SIGSEGV, fault address 0x7f528fac7590, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4 run 7: SIGSEGV, fault address 0x7fd83fd5f030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 9: SIGSEGV, fault address 0x7fc9041ee718, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4 run 10: SIGSEGV, fault address 0x7f531c3fa2c8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 4, frequent collections run 4: SIGSEGV, fault address 0x7f3b03be2730, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4, frequent collections run 6: SIGSEGV, fault address 0x7fabb7bd4030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 8: SIGSEGV, fault address 0x7fc89f3acfe8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
msvspots: base, procs 4, frequent collections run 10: SIGSEGV, fault address 0x7f5e003c5250, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
parallel clear: main, plain, procs 2 run 1: SIGSEGV, fault address 0x7f36ba9ce000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 2 run 2: SIGSEGV, fault address 0x7f1da588c000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 2 run 3: SIGSEGV, fault address 0x7f7a012cf000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 2 run 4: SIGSEGV, fault address 0x7f9c377f8000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, plain, procs 2 run 5: SIGSEGV, fault address 0x7f6224dae000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: main, plain, procs 4 run 1: SIGSEGV, fault address 0x7fed27097000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 4 run 2: SIGSEGV, fault address 0x7fa100297000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 3: SIGSEGV, fault address 0x7f7789320000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 4 run 3: SIGSEGV, fault address 0x7ff1b7cd7000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, plain, procs 4 run 5: SIGSEGV, fault address 0x7f603f5e2000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, half, procs 2 run 3: SIGSEGV, fault address 0x7fb31f475000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: main, half, procs 2 run 3: SIGSEGV, fault address 0x7fce88918000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, half, procs 2 run 4: SIGSEGV, fault address 0x7f2911bb5000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: main, half, procs 2 run 4: SIGSEGV, fault address 0x7fa63ddfa000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 5: SIGSEGV, fault address 0x7fd58785d000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
heap placement: default run 1: SIGSEGV, fault address 0x7fa02c571030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x3000008ef030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 2: SIGSEGV, fault address 0x7fdf92912a98, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x3000004f741b, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x300002c5a030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x3000011a8c50, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: default run 5: SIGSEGV, fault address 0x7f47b5f86030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x3000026fa030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x300001068a0b, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x3000010ea030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 8: SIGSEGV, fault address 0x7f2a96a6e320, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300000a51498, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x300002ea4c18, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 10: SIGSEGV, fault address 0x3000030f6df8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: default run 11: SIGSEGV, fault address 0x7f4a198c00f3, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300001b0d700, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: default run 12: SIGSEGV, fault address 0x7f0687468030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x3000060c1030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 13: SIGSEGV, fault address 0x7f65bc516030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x3000068a4030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x300002639030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
wcspace: base, deep, procs 4 run 1: SIGSEGV, fault address 0x2a55a00e3, frames: pinned < segvbtHandler < libc.so.6+0x47dd0 < localFreeBlocks
wcspace: weak, deep, procs 4 run 4: SIGSEGV, fault address 0x214600e3, frames: CC < collecting < pinned < pinned
```
</details>

