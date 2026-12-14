### Stale suspect entries (issues 260, 261): the base against weak cells, the parallel clear, heap placement, and wcspace

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-14 18:21 UTC, 827 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 3 right of 10; 7 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x4, SIGSEGV in Chunk_3 x3) | 6.42 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 6.25 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4 | 0 right of 10; 10 crashed (SIGSEGV in Chunk_3 x2, SIGSEGV in CC_tryUnpinOrKeepPinned x5, SIGSEGV in saveNoForward x2, SIGSEGV in clear_suspect) | - | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4 | 10 right of 10 | 2.86 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4, frequent collections | 1 right of 10; 9 crashed (SIGSEGV in Chunk_3 x3, SIGSEGV in clear_suspect x3, SIGSEGV in CC_tryUnpinOrKeepPinned x2, SIGSEGV) | 6.83 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4, frequent collections | 10 right of 10 | 6.72 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 4.20 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 4.54 s | all right | yes |
| parallel clear: base, plain, procs 2 | 5 right of 5 | 3.66 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 3.95 s | all right | yes |
| parallel clear: base, plain, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 3.73 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 4 | 5 right of 5 | 4.03 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 4.28 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 4.59 s | all right | yes |
| parallel clear: base, half, procs 2 | 5 right of 5 | 3.80 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 4.34 s | all right | yes |
| parallel clear: base, tree, procs 4 | 5 right of 5 | 0.64 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, tree, procs 4 | 5 right of 5 | 0.77 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 3.96 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 3.99 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 1517063 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 7 right of 15; 8 crashed (SIGSEGV in Chunk_3 x3, SIGSEGV in CC_tryUnpinOrKeepPinned x5) | 2.86 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 2.90 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 1 right of 15; 14 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x7, SIGSEGV in Chunk_3 x6, SIGSEGV) | 2.96 s | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 4 | 2 right of 5; 2 crashed (SIGSEGV in HM_foreachPublic x2); 1 wrong | 8.38 s | crashes in some runs; Linux: 18 of 30 (crashes mostly at 0x18 in HM_foreachPublic) right; macOS: wrong results too (bad N, Subscript), as on every build there | yes |
| wcspace: base, deep, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in 5:) | 8.45 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: 9 of 10 right | - |
| wcspace: weak, deep, procs 4 | 5 right of 5 | 8.53 s | right, but for a rare crash (localFreeBlocks); Linux: 19 of 20 right | yes |

Expectations (manifest.sh, finding): 18 of 18 rows match.

- msvspots: `msvspots safe 2 3 0 20000 ewt`, 10 runs per row, the two builds alternating; "frequent collections" is `@mpl cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K`. A run is right when it exits with 0 and prints `bad 0`. The base's crashes land in several places (the suspect clear, the concurrent collector reading a changed pointer, program code): one cause, see the README.
- parallel clear: `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (see t3.sml), 5 runs per row, the two builds alternating; "early collections" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. The base's stray writes mostly land where nothing shows, so its rows are mostly right; the stale-entries row counts, in weak cells' own statistics (`@mpl gc-summary`), how often the situation arose.
- heap placement: `msvspots safe 2 3 0 20000 ewt` on the build `hint`, procs 4, 15 runs per row, alternating; only the environment variable differs. Runs in which the kernel did not honour the window ("HINT IGNORED" or "WINDOW FULL" on stderr): 0.
- wcspace: `wcspace small 20 200 2000 4 20000` with `@mpl max-cc-depth 6` (deep) or `wcspace small 200 40 4000 1 20000` (steady), runtime options `gc-summary log-level block-allocator:info cc-collection:info block-usage-sample-interval 200m`, 5 runs per row, the three builds alternating; main is upstream main dc5ddf163 (5677a3830's code outside docs/). Right: exit 0 and `bad 0`. The crashes are races: a row of 5 runs can miss them, so its expectations are soft. On Linux main's crashes are mostly SIGSEGV at 0x18 in `HM_foreachPublic` (crash family 2's A, which the base has the fix of), the base's in the local collector (`forwardHHObjptr`, `tryUnpinOrKeepPinned`), mostly at procs 8 and more; on macOS main shows the same crash in `HM_foreachPublic`, and the program also gives wrong results on every build, weak cells included (a separate finding).

Builds:
- `base`: `cc261-base` (fork:5336a5cc46110cb6523b87bb2c5856fd5165d7cc), tree 59cb3af8e, built by common/build.sh (fresh)
- `hint`: `heapaddr-hint` (fork:757d675aa961e69ae45e163c7ab91a9ecdc3c926), tree 7735f378e, built by common/build.sh (fresh)
- `up-dc5d`: `upstream main dc5ddf163 (PR 267's merge)` (up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42), tree fc31b9846, built by common/build.sh (fresh)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1659; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (52)</summary>

```
msvspots: base, procs 2 run 1: SIGSEGV, fault address 0xffae28caf030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 3: SIGSEGV, fault address 0xff9215ccb030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 6: SIGSEGV, fault address 0xffcfbc079030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 7: SIGSEGV, fault address 0xff3a2cc9b880, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
msvspots: base, procs 2 run 8: SIGSEGV, fault address 0xff5f9d013448, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 2 run 9: SIGSEGV, fault address 0xffcdba9bb030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 10: SIGSEGV, fault address 0xffcc994bb208, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
msvspots: base, procs 4 run 1: SIGSEGV, fault address 0xffdf0c7b24a0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 4 run 2: SIGSEGV, fault address 0xffa1905a4030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 3: SIGSEGV, fault address 0xff813b050030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
msvspots: base, procs 4 run 4: SIGSEGV, fault address 0xffe8282e0030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 5: SIGSEGV, fault address 0xff470d273030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 6: SIGSEGV, fault address 0xfeffbfa76030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 7: SIGSEGV, fault address 0xff46b0360aa8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 4 run 8: SIGSEGV, fault address 0xffa385483030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 9: SIGSEGV, fault address 0xff1daba7c228, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4 run 10: SIGSEGV, fault address 0xff299e30e030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 1: SIGSEGV, fault address 0xff9a3bce0c90, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
msvspots: base, procs 4, frequent collections run 2: SIGSEGV, fault address 0xff7a16b51138, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 4: SIGSEGV, fault address 0xff520ca46b50, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 5: SIGSEGV, fault address 0xffec87bc1be0, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 6: SIGSEGV, fault address 0xff083b2f0498, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 4, frequent collections run 7: SIGSEGV, fault address 0xff5681586030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 8: SIGSEGV, fault address 0xffb6aaa566b0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 4, frequent collections run 9: SIGSEGV, fault address 0xffb01df04e40, frames: none
msvspots: base, procs 4, frequent collections run 10: SIGSEGV, fault address 0xff3d2102e030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
parallel clear: base, plain, procs 4 run 3: SIGSEGV, fault address 0xff2e9ab81000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
heap placement: default run 1: SIGSEGV, fault address 0xffbc13c8c9e0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x300006552030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 2: SIGSEGV, fault address 0xff6991485030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x3000018f2030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 3: SIGSEGV, fault address 0xffe390837030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x3000009f1078, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: default run 4: SIGSEGV, fault address 0xffc09fd2f030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x300001d73030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 5: SIGSEGV, fault address 0xff2bb5315030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x300004b0b030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x30000625c030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300003cec0d0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x3000032ef8e8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: default run 9: SIGSEGV, fault address 0xff1f086904a0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x30000166a7d0, frames: none
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300003796030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x300002074658, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: default run 13: SIGSEGV, fault address 0xff9e0f253528, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x3000004522c8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x300005c98030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 15: SIGSEGV, fault address 0xff4f12a5e030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x300000e97388, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
wcspace: main, deep, procs 4 run 1: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < allocateSmallSequence
wcspace: main, deep, procs 4 run 3: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: base, deep, procs 4 run 3: SIGSEGV, fault address 0xff0cbe6d8030, frames: 5: < 5: < 5: < 5:
```
</details>

