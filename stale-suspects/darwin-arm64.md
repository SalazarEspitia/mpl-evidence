### Stale suspect entries (issues 260, 261): the base against weak cells, the parallel clear, heap placement, and wcspace

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-23 04:13 UTC, 1165 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 10 right of 10 | 5.58 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: weak, procs 2 | 10 right of 10 | 5.57 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 3 | 10 right of 10 | 4.62 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: weak, procs 3 | 10 right of 10 | 4.44 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 3, frequent collections | 10 right of 10 | 10.26 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: weak, procs 3, frequent collections | 10 right of 10 | 10.41 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 4.35 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 4.68 s | all right | yes |
| parallel clear: base, plain, procs 2 | 5 right of 5 | 4.27 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 4.51 s | all right | yes |
| parallel clear: base, plain, procs 3 | 5 right of 5 | 4.55 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, plain, procs 3 | 5 right of 5 | 4.90 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 4.55 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 4.62 s | all right | yes |
| parallel clear: base, half, procs 2 | 5 right of 5 | 4.22 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 4.41 s | all right | yes |
| parallel clear: base, tree, procs 3 | 5 right of 5 | 0.79 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, tree, procs 3 | 5 right of 5 | 0.83 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 3.96 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 3.77 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 3644656 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 15 right of 15 | 3.63 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 3.57 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 2 right of 15; 13 crashed (SIGSEGV in CC_filterPinned x7, SIGSEGV in Parallel_run x2, SIGSEGV in MLton_threadFunc x4) | 3.68 s | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 3 | 3 right of 5; 2 crashed (SIGSEGV in HM_foreachPublic x2) | 17.72 s | crashes in some runs; Linux: not measured right; macOS: wrong results too (bad N, Subscript), as on every build there | - |
| wcspace: base, deep, procs 3 | 5 right of 5 | 19.33 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: not measured right | - |
| wcspace: weak, deep, procs 3 | 4 right of 5; 1 crashed (SIGBUS in allocateBlocksWithPurpose) | 19.28 s | right, but for a rare crash (localFreeBlocks); Linux: not measured right | - |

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

Peak memory per run (MB, from /usr/bin/time -l): largest 3259; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (16)</summary>

```
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 1: SIGSEGV, fault address 0x300002534030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x3000016c4030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x30000590a140, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x300001d72318, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x3000003dd6a0, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300001a84030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x300001159170, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x300008b6ac00, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300000154030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x300000080030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x300001efd5c0, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x300000470030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x300005f5c030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
wcspace: weak, deep, procs 3 run 1: SIGBUS, fault address 0x1b90000f3, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
wcspace: main, deep, procs 3 run 2: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 3 run 4: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
```
</details>

