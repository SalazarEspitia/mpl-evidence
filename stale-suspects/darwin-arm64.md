### Stale suspect entries (issues 260, 261): the base against weak cells, the parallel clear, heap placement, and wcspace

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-05 15:37 UTC, 1317 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 10 right of 10 | 5.59 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: weak, procs 2 | 10 right of 10 | 5.58 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 3 | 10 right of 10 | 4.16 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: weak, procs 3 | 10 right of 10 | 4.01 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 3, frequent collections | 10 right of 10 | 8.23 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: weak, procs 3, frequent collections | 10 right of 10 | 7.87 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 5.26 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 5.30 s | all right | yes |
| parallel clear: base, plain, procs 2 | 5 right of 5 | 4.45 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 4.58 s | all right | yes |
| parallel clear: base, plain, procs 3 | 5 right of 5 | 4.73 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 3 | 5 right of 5 | 5.23 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 4.95 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 5.52 s | all right | yes |
| parallel clear: base, half, procs 2 | 5 right of 5 | 4.90 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 5.04 s | all right | yes |
| parallel clear: base, tree, procs 3 | 5 right of 5 | 0.99 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, tree, procs 3 | 5 right of 5 | 1.08 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 7.41 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 7.05 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 3713646 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 15 right of 15 | 5.91 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 5.56 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 1 right of 15; 14 crashed (SIGSEGV in Parallel_run x3, SIGSEGV in CC_filterPinned x10, SIGSEGV in MLton_threadFunc) | 6.33 s | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 3 | 1 right of 5; 4 crashed (SIGSEGV in HM_foreachPublic x3, SIGSEGV in CC) | 20.25 s | crashes in some runs; Linux: not measured right; macOS: wrong results too (bad N, Subscript), as on every build there | - |
| wcspace: base, deep, procs 3 | 3 right of 5; 2 crashed (SIGBUS in allocateBlocksWithPurpose, SIGSEGV in allocateBlocksWithPurpose) | 26.58 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: not measured right | - |
| wcspace: weak, deep, procs 3 | 5 right of 5 | 26.12 s | right, but for a rare crash (localFreeBlocks); Linux: not measured right | - |

Expectations (manifest.sh, finding): 13 of 13 rows match.

- msvspots: `msvspots safe 2 3 0 20000 ewt`, 10 runs per row, the two builds alternating; "frequent collections" is `@mpl cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K`. A run is right when it exits with 0 and prints `bad 0`. The base's crashes land in several places (the suspect clear, the concurrent collector reading a changed pointer, program code): one cause, see the README.
- parallel clear: `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (see t3.sml), 5 runs per row, the two builds alternating; "early collections" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. The base's stray writes mostly land where nothing shows, so its rows are mostly right; the stale-entries row counts, in weak cells' own statistics (`@mpl gc-summary`), how often the situation arose.
- heap placement: `msvspots safe 2 3 0 20000 ewt` on the build `hint`, procs 3, 15 runs per row, alternating; only the environment variable differs. Runs in which the kernel did not honour the window ("HINT IGNORED" or "WINDOW FULL" on stderr): 0.
- wcspace: `wcspace small 20 200 2000 4 20000` with `@mpl max-cc-depth 6` (deep) or `wcspace small 200 40 4000 1 20000` (steady), runtime options `gc-summary log-level block-allocator:info cc-collection:info block-usage-sample-interval 200m`, 5 runs per row, the three builds alternating; main is upstream main dc5ddf163 (5677a3830's code outside docs/). Right: exit 0 and `bad 0`. The crashes are races: a row of 5 runs can miss them, so its expectations are soft. On Linux main's crashes are mostly SIGSEGV at 0x18 in `HM_foreachPublic` (crash family 2's A, which the base has the fix of), the base's in the local collector (`forwardHHObjptr`, `tryUnpinOrKeepPinned`), mostly at procs 8 and more; on macOS main shows the same crash in `HM_foreachPublic`, and the program also gives wrong results on every build, weak cells included (a separate finding).

Builds:
- `base`: `cc261-base` (fork:5336a5cc46110cb6523b87bb2c5856fd5165d7cc), tree 59cb3af8e, built by common/build.sh (reused)
- `hint`: `heapaddr-hint` (fork:757d675aa961e69ae45e163c7ab91a9ecdc3c926), tree 7735f378e, built by common/build.sh (reused)
- `up-dc5d`: `upstream main dc5ddf163 (PR 267's merge)` (up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42), tree fc31b9846, built by common/build.sh (reused)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 2664; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (20)</summary>

```
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x300001c5a5f0, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x30000375c030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x300005060030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x300001064030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x300000670030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300005a38030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300004b98030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x300004fa5d08, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 10: SIGSEGV, fault address 0x3000014f4030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300001394030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x300003a20030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x300000174030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x300005f2fbe8, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x3000007119f0, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
wcspace: main, deep, procs 3 run 1: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 3 run 2: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 3 run 3: SIGSEGV, fault address 0x18, frames: CC < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
wcspace: base, deep, procs 3 run 4: SIGBUS, fault address 0x1882800f3, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
wcspace: main, deep, procs 3 run 4: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: base, deep, procs 3 run 5: SIGSEGV, fault address 0xdd4000f3, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
```
</details>

