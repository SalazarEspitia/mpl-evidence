### Stale suspect entries (issues 260, 261): the base against weak cells, the parallel clear, heap placement, and wcspace

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-11-29 01:12 UTC, 1041 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 5 right of 10; 5 crashed (SIGSEGV in Chunk_3 x3, SIGSEGV in CC_tryUnpinOrKeepPinned x2) | 8.16 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 7.77 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4 | 4 right of 10; 6 crashed (SIGSEGV in saveNoForward, SIGSEGV in CC_tryUnpinOrKeepPinned x4, SIGSEGV in clear_suspect) | 3.65 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4 | 10 right of 10 | 3.62 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4, frequent collections | 6 right of 10; 4 crashed (SIGSEGV in clear_suspect x3, SIGSEGV) | 8.49 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4, frequent collections | 10 right of 10 | 8.21 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 4.72 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 5.00 s | all right | yes |
| parallel clear: base, plain, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 3.98 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 4.37 s | all right | yes |
| parallel clear: base, plain, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 3.95 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 4 | 5 right of 5 | 4.37 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 4.75 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 5.08 s | all right | yes |
| parallel clear: base, half, procs 2 | 5 right of 5 | 4.08 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 4.47 s | all right | yes |
| parallel clear: base, tree, procs 4 | 5 right of 5 | 0.82 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, tree, procs 4 | 5 right of 5 | 0.93 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 4.84 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 4.85 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 2584029 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 11 right of 15; 4 crashed (SIGSEGV, SIGSEGV in Chunk_3, SIGSEGV in clear_suspect, SIGSEGV in CC_tryUnpinOrKeepPinned) | 3.90 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 3.87 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 1 right of 15; 14 crashed (SIGSEGV x3, SIGSEGV in CC_tryUnpinOrKeepPinned x4, SIGSEGV in Chunk_3 x5, SIGSEGV in saveNoForward, SIGSEGV in clear_suspect) | 3.92 s | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in 4:, SIGSEGV in HM_foreachPublic x3, SIGSEGV in localFreeBlocks) | - | crashes in some runs; Linux: 18 of 30 (crashes mostly at 0x18 in HM_foreachPublic) right; macOS: wrong results too (bad N, Subscript), as on every build there | yes |
| wcspace: base, deep, procs 4 | 5 right of 5 | 10.82 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: 9 of 10 right | - |
| wcspace: weak, deep, procs 4 | 5 right of 5 | 10.94 s | right, but for a rare crash (localFreeBlocks); Linux: 19 of 20 right | yes |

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

Peak memory per run (MB, from /usr/bin/time -v): largest 2083; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (40)</summary>

```
msvspots: base, procs 2 run 2: SIGSEGV, fault address 0xffa43e83e338, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 2 run 3: SIGSEGV, fault address 0xff7c16399d30, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
msvspots: base, procs 2 run 5: SIGSEGV, fault address 0xffa58ee97bf0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
msvspots: base, procs 2 run 6: SIGSEGV, fault address 0xffb025d53030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 10: SIGSEGV, fault address 0xffc0b3c25030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 2: SIGSEGV, fault address 0xfff73b40c030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
msvspots: base, procs 4 run 5: SIGSEGV, fault address 0xff95b961a030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 6: SIGSEGV, fault address 0xff7404c83030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 7: SIGSEGV, fault address 0xffd7b1297030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 9: SIGSEGV, fault address 0xffd40cf42a58, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4 run 10: SIGSEGV, fault address 0xff602f00c030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 4: SIGSEGV, fault address 0xff5017085718, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 5: SIGSEGV, fault address 0xff523a04cfc8, frames: none
msvspots: base, procs 4, frequent collections run 6: SIGSEGV, fault address 0xff049258e418, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 9: SIGSEGV, fault address 0xfff6883f8160, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
parallel clear: base, plain, procs 2 run 3: SIGSEGV, fault address 0xffc287c77000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 2 run 5: SIGSEGV, fault address 0xfff308345000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, plain, procs 4 run 4: SIGSEGV, fault address 0xff1b1d309000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x300005dc45c0, frames: none
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x30000654e030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x300004cd7060, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: default run 5: SIGSEGV, fault address 0xff82a59ae460, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x300001d1c030, frames: none
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x3000024f2b28, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: default run 7: SIGSEGV, fault address 0xff6311075f30, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300002b91030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300001d11030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x3000014f1030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 10: SIGSEGV, fault address 0x300004660538, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300004760640, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x3000032b61b0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x30000238e958, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x30000634e030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 15: SIGSEGV, fault address 0xffb001cbd030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x3000038b29a8, frames: none
wcspace: main, deep, procs 4 run 1: SIGSEGV, fault address 0x18, frames: 4: < segvbtHandler < __kernel_rt_sigreturn < HM_foreachPublic
wcspace: main, deep, procs 4 run 2: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 4 run 3: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < newThread
wcspace: main, deep, procs 4 run 4: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 4 run 5: SIGSEGV, fault address 0xff73d11a4780, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList.part.0
```
</details>

