### Stale suspect entries (issues 260, 261): the base and upstream main against weak cells, the parallel clear, heap placement, and wcspace

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-29 09:47 UTC, 1877 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| msvspots: base, procs 2 | 10 right of 10 | 6.11 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: main, procs 2 | 10 right of 10 | 6.19 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 2 | 10 right of 10 | 5.83 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 3 | 10 right of 10 | 4.64 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: main, procs 3 | 10 right of 10 | 4.47 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 3 | 10 right of 10 | 4.29 s | all right (80 of 80 on that machine) | yes |
| msvspots: base, procs 3, frequent collections | 10 right of 10 | 10.24 s | Linux: crashes in most runs (32 of 80 right on our 16-core (32-thread) x86-64 machine); macOS: mostly right | - |
| msvspots: main, procs 3, frequent collections | 10 right of 10 | 9.76 s | all right (upstream PRs 277 and 278 are in) | yes |
| msvspots: weak, procs 3, frequent collections | 10 right of 10 | 10.28 s | all right (80 of 80 on that machine) | yes |
| parallel clear: base, plain, procs 1, early collections | 5 right of 5 | 4.53 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 1, early collections | 5 right of 5 | 5.14 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 1, early collections | 5 right of 5 | 5.93 s | all right | yes |
| parallel clear: base, plain, procs 2 | 5 right of 5 | 5.16 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 2 | 5 right of 5 | 4.89 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 2 | 5 right of 5 | 5.13 s | all right | yes |
| parallel clear: base, plain, procs 3 | 5 right of 5 | 4.78 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, plain, procs 3 | 5 right of 5 | 5.29 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, plain, procs 3 | 5 right of 5 | 5.66 s | all right | yes |
| parallel clear: base, half, procs 1, early collections | 5 right of 5 | 5.09 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, half, procs 1, early collections | 5 right of 5 | 5.14 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, half, procs 1, early collections | 5 right of 5 | 5.79 s | all right | yes |
| parallel clear: base, half, procs 2 | 5 right of 5 | 5.13 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, half, procs 2 | 5 right of 5 | 5.25 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, half, procs 2 | 5 right of 5 | 5.71 s | all right | yes |
| parallel clear: base, tree, procs 3 | 5 right of 5 | 1.28 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, tree, procs 3 | 5 right of 5 | 0.98 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, tree, procs 3 | 5 right of 5 | 1.35 s | all right | yes |
| parallel clear: base, big, procs 2 | 5 right of 5 | 8.06 s | mostly right; on Linux some crashes in the plain rows with 2 or more processors (2 of 6 on our 16-core (32-thread) machine) | - |
| parallel clear: main, big, procs 2 | 5 right of 5 | 6.42 s | as the base: the counts of upstream PR 278 don't cover this path (on our 16-core machine a build of it crashed in 4-5 of 10 plain runs at procs 2 and 4) | - |
| parallel clear: weak, big, procs 2 | 5 right of 5 | 6.59 s | all right | yes |
| parallel clear: stale entries weak cells met and dropped, all runs | 3478253 pointing into freed chunks, 0 at forwarded objects | - | above 0: each is a write the base makes into freed or moved memory (about 200,000 in one plain run at 2 processors) | yes |
| heap placement: default | 15 right of 15 | 5.60 s | Linux: in between (24 of 50 right on our 16-core (32-thread) x86-64 machine); macOS: right (5 of 5) | - |
| heap placement: bit 30 clear (MPL_HEAP_HINT=0x300000000000) | 15 right of 15 | 5.84 s | all right (Linux 50 of 50, macOS 5 of 5) | yes |
| heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) | 2 right of 15; 13 crashed (SIGSEGV in CC_filterPinned x4, SIGSEGV in MLton_threadFunc x4, SIGSEGV in Parallel_run x5) | 5.27 s | crashes in most runs (Linux 4 of 50 right, macOS 2 of 5) | yes |
| wcspace: main, deep, procs 3 | 5 right of 5 | 22.17 s | 41dbc1ad9: not run before 2026-12-21; it has upstream PR 272, the fix of most crashes seen here. Linux, main dc5ddf163: not measured right; macOS: wrong results too (bad N, Subscript), as on every build there | - |
| wcspace: base, deep, procs 3 | 4 right of 5; 1 crashed (SIGSEGV in allocateBlocksWithPurpose) | 22.95 s | mostly right at procs 4, crashes in some runs at 8 and more; Linux: not measured right | - |
| wcspace: weak, deep, procs 3 | 5 right of 5 | 22.46 s | right, but for a rare crash (localFreeBlocks); Linux: not measured right | - |

Expectations (manifest.sh, finding): 16 of 16 rows match.

- msvspots: `msvspots safe 2 3 0 20000 ewt`, 10 runs per row, the three builds alternating; "frequent collections" is `@mpl cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K`. A run is right when it exits with 0 and prints `bad 0`. The base's crashes land in several places (the suspect clear, the concurrent collector reading a changed pointer, program code): one cause, see the README.
- parallel clear: `t3 VARIANT N ROUNDS POST GRAIN SHAPE` (see t3.sml), 5 runs per row, the three builds alternating; "early collections" is `@mpl collection-threshold-ratio 2.0 min-collection-size 64K`. The base's stray writes mostly land where nothing shows, so its rows are mostly right; the stale-entries row counts, in weak cells' own statistics (`@mpl gc-summary`), how often the situation arose.
- heap placement: `msvspots safe 2 3 0 20000 ewt` on the build `hint`, procs 3, 15 runs per row, alternating; only the environment variable differs. Runs in which the kernel did not honour the window ("HINT IGNORED" or "WINDOW FULL" on stderr): 0.
- wcspace: `wcspace small 20 200 2000 4 20000` with `@mpl max-cc-depth 6` (deep) or `wcspace small 200 40 4000 1 20000` (steady), runtime options `gc-summary log-level block-allocator:info cc-collection:info block-usage-sample-interval 200m`, 5 runs per row, the three builds alternating; main is upstream main 41dbc1ad9 (dc5ddf163 until 2026-12-21). Right: exit 0 and `bad 0`. The crashes are races: a row of 5 runs can miss them, so its expectations are soft. On Linux dc5ddf163's crashes were mostly SIGSEGV at 0x18 in `HM_foreachPublic` (crash family 2's A; its fix, upstream PR 272, is in the base and in main now), the base's in the local collector (`forwardHHObjptr`, `tryUnpinOrKeepPinned`), mostly at procs 8 and more; on macOS dc5ddf163 showed the same crash in `HM_foreachPublic`, and the program also gives wrong results on every build, weak cells included (a separate finding).

Builds:
- `base`: `cc261-base` (fork:5336a5cc46110cb6523b87bb2c5856fd5165d7cc), tree 59cb3af8e, built by common/build.sh (reused)
- `hint`: `heapaddr-hint` (fork:757d675aa961e69ae45e163c7ab91a9ecdc3c926), tree 7735f378e, built by common/build.sh (reused)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (reused)
- `weak-80de`: `cc-suspects-weakcells 80de01a21 (fork PR 36, rebased onto main 41dbc1ad9)` (fork:80de01a21e7fd34f84167fb049615f20640034eb), tree 71eca3e95, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 2650; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (14)</summary>

```
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 2: SIGSEGV, fault address 0x3000017b8030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 3: SIGSEGV, fault address 0x300001694030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 4: SIGSEGV, fault address 0x3000037b7578, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 5: SIGSEGV, fault address 0x30000121c030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 6: SIGSEGV, fault address 0x3000023925d0, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 7: SIGSEGV, fault address 0x300001ef5858, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 8: SIGSEGV, fault address 0x30000504ed68, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 9: SIGSEGV, fault address 0x300000ec9b78, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 11: SIGSEGV, fault address 0x300000490978, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 12: SIGSEGV, fault address 0x3000013d8178, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 13: SIGSEGV, fault address 0x300001c089e8, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 14: SIGSEGV, fault address 0x300002dab5a8, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
heap placement: bit 30 set (MPL_HEAP_HINT=0x300040000000) run 15: SIGSEGV, fault address 0x300001bc8030, frames: CC_filterPinned < CC_collectWithRoots < CC_collectAtRoot < Chunk_10
wcspace: base, deep, procs 3 run 1: SIGSEGV, fault address 0xc12800f3, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
```
</details>

