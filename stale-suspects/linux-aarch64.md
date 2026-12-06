### Stale suspect entries (issues 260, 261): the base against weak cells, the parallel clear, heap placement, and wcspace

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-06 04:04 UTC, 970 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 2 right of 10; 8 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x3, SIGSEGV in Chunk_3 x5) | 7.75 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 7.45 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4 | 4 right of 10; 6 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x3, SIGSEGV in Chunk_3 x3) | 3.45 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4 | 10 right of 10 | 3.38 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4, frequent collections | 3 right of 10; 7 crashed (SIGSEGV x3, SIGSEGV in clear_suspect x2, SIGSEGV in CC_tryUnpinOrKeepPinned x2) | 7.93 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4, frequent collections | 10 right of 10 | 7.79 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 4.69 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 4.99 s | all right | yes |
| parallel clear: base, plain, procs 2 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 3.92 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 4.29 s | all right | yes |
| parallel clear: base, plain, procs 4 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 3.87 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 4 | 5 right of 5 | 4.29 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 4.74 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 5.05 s | all right | yes |
| parallel clear: base, half, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 4.03 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 4.39 s | all right | yes |
| parallel clear: base, tree, procs 4 | 5 right of 5 | 0.75 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, tree, procs 4 | 5 right of 5 | 0.87 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 4.72 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 4.72 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 2411181 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 7 right of 15; 8 crashed (SIGSEGV in Chunk_3 x4, SIGSEGV in CC_tryUnpinOrKeepPinned x4) | 3.46 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 3.43 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 0 right of 15; 15 crashed (SIGSEGV in Chunk_3 x8, SIGSEGV in saveNoForward, SIGSEGV in clear_suspect, SIGSEGV in CC_tryUnpinOrKeepPinned x3, SIGSEGV x2) | - | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 4 | 2 right of 5; 3 crashed (SIGSEGV in HM_foreachPublic x3) | 10.18 s | crashes in some runs; Linux: 18 of 30 (crashes mostly at 0x18 in HM_foreachPublic) right; macOS: wrong results too (bad N, Subscript), as on every build there | yes |
| wcspace: base, deep, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in forwardHHObjptr, SIGSEGV in CC) | 9.97 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: 9 of 10 right | - |
| wcspace: weak, deep, procs 4 | 5 right of 5 | 10.39 s | right, but for a rare crash (localFreeBlocks); Linux: 19 of 20 right | yes |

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

Peak memory per run (MB, from /usr/bin/time -v): largest 1925; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (60)</summary>

```
msvspots: base, procs 2 run 1: SIGSEGV, fault address 0xff9900a06030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 2: SIGSEGV, fault address 0xff192a9ab030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 4: SIGSEGV, fault address 0xffe4aec1f3f0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 2 run 5: SIGSEGV, fault address 0xffa5a5d40230, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
msvspots: base, procs 2 run 6: SIGSEGV, fault address 0xfff8a59c4030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 7: SIGSEGV, fault address 0xff6d992e26e0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
msvspots: base, procs 2 run 9: SIGSEGV, fault address 0xff37aacdda40, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
msvspots: base, procs 2 run 10: SIGSEGV, fault address 0xffd007f9bd00, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 4 run 1: SIGSEGV, fault address 0xff94a39e5030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 3: SIGSEGV, fault address 0xffa1aae47030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 5: SIGSEGV, fault address 0xff0b0ebdf618, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 4 run 6: SIGSEGV, fault address 0xff1b0deb5640, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 4 run 8: SIGSEGV, fault address 0xff6104aff920, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 4 run 9: SIGSEGV, fault address 0xff7c8049c030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 3: SIGSEGV, fault address 0xff241ca6b738, frames: none
msvspots: base, procs 4, frequent collections run 4: SIGSEGV, fault address 0xff5e81ffe168, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 5: SIGSEGV, fault address 0xff27b6aeae00, frames: none
msvspots: base, procs 4, frequent collections run 6: SIGSEGV, fault address 0xfff0b6f223e0, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 7: SIGSEGV, fault address 0xff508d1c1b10, frames: none
msvspots: base, procs 4, frequent collections run 8: SIGSEGV, fault address 0xff59b235e030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 10: SIGSEGV, fault address 0xff1401815030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
parallel clear: base, plain, procs 2 run 1: SIGSEGV, fault address 0xff0116271000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 2 run 2: SIGSEGV, fault address 0xfeff93987000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 2 run 3: SIGSEGV, fault address 0xffbea8a55000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 2 run 4: SIGSEGV, fault address 0xff2ba757b000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, plain, procs 4 run 1: SIGSEGV, fault address 0xffa7b733b000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 2: SIGSEGV, fault address 0xfff10b123000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 4: SIGSEGV, fault address 0xff5c16f10000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 5: SIGSEGV, fault address 0xffb5ae666000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, half, procs 2 run 2: SIGSEGV, fault address 0xffdcbf4a6000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 3: SIGSEGV, fault address 0xff08b59b6000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, half, procs 2 run 4: SIGSEGV, fault address 0xffb49504a000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x300002eb8950, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x3000040bda20, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: default run 3: SIGSEGV, fault address 0xff630695c948, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x3000019e1030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: default run 4: SIGSEGV, fault address 0xffa38dcd3a40, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x300001c8f9e0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x3000024e5920, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: default run 6: SIGSEGV, fault address 0xff0da9953030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x300002c24920, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: default run 7: SIGSEGV, fault address 0xfffa2543e830, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x3000025a4970, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: default run 8: SIGSEGV, fault address 0xffac3af23030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300000658030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x300004031628, frames: none
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 10: SIGSEGV, fault address 0x300000ee7118, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x30000372a030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x30000253b030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 13: SIGSEGV, fault address 0xff9c37714030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x3000042318f8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: default run 14: SIGSEGV, fault address 0xff5bb70fb030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x30000088f460, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: default run 15: SIGSEGV, fault address 0xff26914300a0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x300001a926a0, frames: none
wcspace: main, deep, procs 4 run 3: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: base, deep, procs 4 run 3: SIGSEGV, fault address 0xff3890aa8000, frames: forwardHHObjptr < HM_foreachPrivate < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
wcspace: base, deep, procs 4 run 4: SIGSEGV, fault address 0x240a800e3, frames: CC < collecting < pinned < pinned
wcspace: main, deep, procs 4 run 4: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 4 run 5: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
```
</details>

