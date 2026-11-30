### Stale suspect entries (issues 260, 261): the base against weak cells, the parallel clear, heap placement, and wcspace

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-11-30 01:11 UTC, 1002 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 4 right of 10; 6 crashed (SIGSEGV in Chunk_3 x2, SIGSEGV, SIGSEGV in CC_tryUnpinOrKeepPinned x3) | 6.03 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 5.89 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4 | 5 right of 10; 5 crashed (SIGSEGV in clear_suspect, SIGSEGV in Chunk_3, SIGSEGV in CC_tryUnpinOrKeepPinned x3) | 4.29 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4 | 10 right of 10 | 4.16 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4, frequent collections | 1 right of 10; 9 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x4, SIGSEGV in Chunk_3 x2, SIGSEGV in clear_suspect x2, SIGSEGV) | 9.43 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4, frequent collections | 10 right of 10 | 9.47 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 4.48 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 4.59 s | all right | yes |
| parallel clear: base, plain, procs 2 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 3.62 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 3.76 s | all right | yes |
| parallel clear: base, plain, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | 4.29 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 4 | 5 right of 5 | 4.37 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 4.55 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 4.66 s | all right | yes |
| parallel clear: base, half, procs 2 | 0 right of 5; 5 crashed (SIGSEGV in Assignable_writeBarrier x5) | - | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 3.77 s | all right | yes |
| parallel clear: base, tree, procs 4 | 5 right of 5 | 0.91 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, tree, procs 4 | 5 right of 5 | 0.95 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 4.40 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 4.35 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 3326432 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 7 right of 15; 8 crashed (SIGSEGV in saveNoForward, SIGSEGV in Chunk_3 x4, SIGSEGV in CC_tryUnpinOrKeepPinned x2, SIGSEGV in clear_suspect) | 4.36 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 4.34 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 1 right of 15; 14 crashed (SIGSEGV, SIGSEGV in CC_tryUnpinOrKeepPinned x8, SIGSEGV in Chunk_3 x4, SIGSEGV in clear_suspect) | 4.38 s | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in HM_foreachPublic, SIGSEGV in 3:) | 11.98 s | crashes in some runs; Linux: 18 of 30 (crashes mostly at 0x18 in HM_foreachPublic) right; macOS: wrong results too (bad N, Subscript), as on every build there | yes |
| wcspace: base, deep, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in 5:) | 11.39 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: 9 of 10 right | - |
| wcspace: weak, deep, procs 4 | 5 right of 5 | 11.44 s | right, but for a rare crash (localFreeBlocks); Linux: 19 of 20 right | yes |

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

Peak memory per run (MB, from /usr/bin/time -v): largest 3383; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (56)</summary>

```
msvspots: base, procs 2 run 1: SIGSEGV, fault address 0x71318fb6fc50, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
msvspots: base, procs 2 run 2: SIGSEGV, fault address 0x7573146f6190, frames: none
msvspots: base, procs 2 run 5: SIGSEGV, fault address 0x7bec0a1b2cb0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 2 run 8: SIGSEGV, fault address 0x7b27a1c99030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 9: SIGSEGV, fault address 0x7844b251d030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 2 run 10: SIGSEGV, fault address 0x732bb5c99030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 2: SIGSEGV, fault address 0x7d5f3e87c4b8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4 run 6: SIGSEGV, fault address 0x7269823f6148, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 4 run 8: SIGSEGV, fault address 0x7015b50b7030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 9: SIGSEGV, fault address 0x75da8b151030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 10: SIGSEGV, fault address 0x7a0f8893c030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 1: SIGSEGV, fault address 0x7c5bbf85a030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 3: SIGSEGV, fault address 0x7b882bccd030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 4: SIGSEGV, fault address 0x7521a4a4a030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 5: SIGSEGV, fault address 0x795c926cbd88, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
msvspots: base, procs 4, frequent collections run 6: SIGSEGV, fault address 0x7173a0d1baa0, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 7: SIGSEGV, fault address 0x7d82a9044a98, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 8: SIGSEGV, fault address 0x7080bde20a60, frames: none
msvspots: base, procs 4, frequent collections run 9: SIGSEGV, fault address 0x74941f864260, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
msvspots: base, procs 4, frequent collections run 10: SIGSEGV, fault address 0x74feb33e6030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
parallel clear: base, plain, procs 2 run 2: SIGSEGV, fault address 0x786d8f3c6000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 2 run 3: SIGSEGV, fault address 0x78fd0b2d2000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 2 run 4: SIGSEGV, fault address 0x7c3319f38000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, plain, procs 2 run 5: SIGSEGV, fault address 0x7bdb919f2000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 1: SIGSEGV, fault address 0x76e91a1c6000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 3: SIGSEGV, fault address 0x730ba1024000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 1: SIGSEGV, fault address 0x74d4251bd000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 2: SIGSEGV, fault address 0x7e1539c11000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, half, procs 2 run 3: SIGSEGV, fault address 0x7bbd21bc4000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 4: SIGSEGV, fault address 0x78f4877c8000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 5: SIGSEGV, fault address 0x7637388d5000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
heap placement: default run 1: SIGSEGV, fault address 0x77afbe602030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x3000039dd030, frames: none
heap placement: default run 2: SIGSEGV, fault address 0x7dd226708868, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x3000002b2030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 3: SIGSEGV, fault address 0x7bc72db1c2b0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x300003566030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x300000f09963, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x300000b57030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300001885030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 8: SIGSEGV, fault address 0x75be3d32c030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300001a45388, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: default run 9: SIGSEGV, fault address 0x70eca7d84770, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x300001322108, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 10: SIGSEGV, fault address 0x300006248030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 11: SIGSEGV, fault address 0x7f4d1d4d3f48, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300002110da0, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x3000037007c8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: default run 13: SIGSEGV, fault address 0x7e73091a7280, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x300002f02030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x300000ebb030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 15: SIGSEGV, fault address 0x7fca3b809030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x3000002ae030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
wcspace: main, deep, procs 4 run 1: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < allocateSmallSequence
wcspace: base, deep, procs 4 run 4: SIGSEGV, fault address 0x7bb0a9b08030, frames: 5: < 3: < 5: < 5:
wcspace: main, deep, procs 4 run 4: SIGSEGV, fault address 0x7080bf878030, frames: 3: < 3: < 3: < 3:
```
</details>

