### Stale suspect entries (issues 260, 261): the base against weak cells, the parallel clear, heap placement, and wcspace

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-17 07:28 UTC, 953 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 5 right of 10; 5 crashed (SIGSEGV in Chunk_3 x5) | 5.72 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 5.52 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4 | 8 right of 10; 2 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned, SIGSEGV in saveNoForward) | 4.07 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4 | 10 right of 10 | 3.88 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 4, frequent collections | 3 right of 10; 7 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x2, SIGSEGV in Chunk_3 x3, SIGSEGV, SIGSEGV in clear_suspect) | 8.91 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | yes |
| msvspots: weak, procs 4, frequent collections | 10 right of 10 | 8.92 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 4.40 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 4.53 s | all right | yes |
| parallel clear: base, plain, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 3.39 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 3.53 s | all right | yes |
| parallel clear: base, plain, procs 4 | 2 right of 5; 3 crashed (SIGSEGV in Assignable_writeBarrier x3) | 4.20 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 4 | 5 right of 5 | 4.26 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 4.47 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 4.58 s | all right | yes |
| parallel clear: base, half, procs 2 | 1 right of 5; 4 crashed (SIGSEGV in Assignable_writeBarrier x4) | 3.42 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 3.56 s | all right | yes |
| parallel clear: base, tree, procs 4 | 5 right of 5 | 0.83 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, tree, procs 4 | 5 right of 5 | 0.88 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 4.15 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 4.18 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 3230367 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 10 right of 15; 5 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x3, SIGSEGV in saveNoForward x2) | 4.05 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 4.03 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 0 right of 15; 15 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned x6, SIGSEGV in clear_suspect, SIGSEGV in Chunk_3 x6, SIGSEGV, SIGSEGV in saveNoForward) | - | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in HM_foreachPublic x2) | 10.50 s | crashes in some runs; Linux: 18 of 30 (crashes mostly at 0x18 in HM_foreachPublic) right; macOS: wrong results too (bad N, Subscript), as on every build there | yes |
| wcspace: base, deep, procs 4 | 5 right of 5 | 10.66 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: 9 of 10 right | - |
| wcspace: weak, deep, procs 4 | 5 right of 5 | 10.57 s | right, but for a rare crash (localFreeBlocks); Linux: 19 of 20 right | yes |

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

Peak memory per run (MB, from /usr/bin/time -v): largest 2480; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (46)</summary>

```
msvspots: base, procs 2 run 2: SIGSEGV, fault address 0x768837889d70, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
msvspots: base, procs 2 run 4: SIGSEGV, fault address 0x73f5b4bdb13b, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
msvspots: base, procs 2 run 6: SIGSEGV, fault address 0x76080fd7e978, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 2 run 9: SIGSEGV, fault address 0x790e05aa4f78, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
msvspots: base, procs 2 run 10: SIGSEGV, fault address 0x73f0a3a4fd93, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 4 run 3: SIGSEGV, fault address 0x7758be583030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4 run 10: SIGSEGV, fault address 0x7aa4291aa030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 1: SIGSEGV, fault address 0x7a253b6f8030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 2: SIGSEGV, fault address 0x72d5b2645d40, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
msvspots: base, procs 4, frequent collections run 3: SIGSEGV, fault address 0x7c343bdc3a48, frames: none
msvspots: base, procs 4, frequent collections run 6: SIGSEGV, fault address 0x77043dbeabb0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
msvspots: base, procs 4, frequent collections run 8: SIGSEGV, fault address 0x729533a51030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
msvspots: base, procs 4, frequent collections run 9: SIGSEGV, fault address 0x73c18393a350, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
msvspots: base, procs 4, frequent collections run 10: SIGSEGV, fault address 0x79099e955ec3, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
parallel clear: base, plain, procs 2 run 1: SIGSEGV, fault address 0x7b1b94fd0000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, plain, procs 2 run 2: SIGSEGV, fault address 0x77cf023a3000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, plain, procs 2 run 5: SIGSEGV, fault address 0x7bb9063ef000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 1: SIGSEGV, fault address 0x7b79b2c2a000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 2: SIGSEGV, fault address 0x72b6ab179000, frames: Assignable_writeBarrier < Chunk_2 < Parallel_run < MLton_threadFunc
parallel clear: base, plain, procs 4 run 3: SIGSEGV, fault address 0x7caa0892f000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 1: SIGSEGV, fault address 0x70030fdfd000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 2: SIGSEGV, fault address 0x7a831a1e3000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 4: SIGSEGV, fault address 0x72932ca7b000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
parallel clear: base, half, procs 2 run 5: SIGSEGV, fault address 0x786522dd5000, frames: Assignable_writeBarrier < Chunk_2 < MLton_threadFunc < MLton_main
heap placement: default run 1: SIGSEGV, fault address 0x7425a2614030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x300000181030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x300001a25030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: default run 3: SIGSEGV, fault address 0x719a2daf4030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x300001c4acf0, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x3000048b6030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x300001ad8238, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x300002b09030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300000554d30, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: default run 8: SIGSEGV, fault address 0x74cf85852030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300005c69508, frames: none
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x30000488805b, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
heap placement: default run 10: SIGSEGV, fault address 0x7ae815aee030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 10: SIGSEGV, fault address 0x3000023a7030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x3000010e2030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x3000040e6060, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x300003cc8130, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: default run 14: SIGSEGV, fault address 0x7967a7f82030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x300002ad7730, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x300000bc9030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
wcspace: main, deep, procs 4 run 1: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 4 run 3: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
```
</details>

