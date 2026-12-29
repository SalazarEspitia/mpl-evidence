### The depth-0 hole through entanglement: upstream main 1928961be against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 06:36 UTC, 585 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| global: main | 0 right of 3; 3 crashed (SIGSEGV in tryAllocateAndAdjustSuperBlocks x2, SIGSEGV in forwardHHObjptr) | - | crashes (SIGSEGV) or loses cells in most runs | yes |
| global: pr5 | 3 right of 3 | 2.35 s | all right | yes |
| global: main-dbg | 0 right of 3; 3 crashed (SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed. x3) | - | fails a debug check (a freed chunk's magic) or loses cells in most runs | yes |
| global: pr5-dbg | 3 right of 3 | 35.53 s | all right | yes |
| local: main | 0 right of 3; 3 crashed (SIGSEGV in tryAllocateAndAdjustSuperBlocks, SIGSEGV in forwardHHObjptr x2) | - | crashes (SIGSEGV) or loses cells in most runs | yes |
| local: pr5 | 3 right of 3 | 2.12 s | all right | yes |
| local: main-dbg | 0 right of 3; 3 crashed (SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed. x3) | - | fails a debug check (a freed chunk's magic) or loses cells in most runs | yes |
| local: pr5-dbg | 3 right of 3 | 32.42 s | all right | yes |
| noread: main | 3 right of 3 | 0.87 s | all right | yes |
| noread: pr5 | 3 right of 3 | 0.92 s | all right | yes |
| noread: main-dbg | 3 right of 3 | 15.66 s | all right | yes |
| noread: pr5-dbg | 3 right of 3 | 15.46 s | all right | yes |
| cas: main, procs 4 | 0 right of 3; 3 wrong | - | refused swaps in round 1 of most runs | - |
| cas rounds refused, main | r1x3 | - | r1 in most runs | yes |
| cas: pr5, procs 4 | 2 right of 3; 1 wrong | 1.71 s | no refused swap in round 1 (a later round may refuse one: on x86-64, the fast-path skip) | - |
| cas rounds refused, pr5 | r12x1 | - | no r1 | yes |
| cas: pr43, procs 4 | 0 right of 3; 3 wrong | - | refused swaps in round 1 of most runs | - |
| cas rounds refused, pr43 | r1x3, r10x1 | - | r1 in most runs | yes |
| cas: pr43+pr5, procs 4 | 2 right of 3; 1 wrong | 1.74 s | no refused swap in round 1 (a later round may refuse one: on x86-64, the fast-path skip) | - |
| cas rounds refused, pr43+pr5 | r9x1 | - | no r1 | yes |
| cas: pr57, procs 4 | 0 right of 3; 3 wrong | - | refused swaps in round 1 of most runs | - |
| cas rounds refused, pr57 | r1x3 | - | r1 in most runs | yes |
| cas: pr57+pr5, procs 4 | 2 right of 3; 1 wrong | 1.80 s | no refused swap in round 1 (a later round may refuse one: on x86-64, the fast-path skip) | - |
| cas rounds refused, pr57+pr5 | r14x1 | - | no r1 | yes |

Expectations (manifest.sh, finding): 18 of 18 rows match.

- cas: `lostcas-stress 30 200000 10` with `@mpl procs 4`, 3 runs per build, builds alternating, killed at 300 s; a run is right when no swap is refused in any round (the summary's ` 0 with a refused swap`), and the rounds row lists the rounds that refused swaps over the runs (r1x3: round 1 in 3 runs). pr43 is main + fork PR 43 660467b59; pr57 is fork PR 57's head 4253ecfdc (on 1928961be); +pr5 adds fork PR 5's head 2ce571770.
- `ge MODE 2000 200000 5` with `@mpl procs 4`, 3 runs per build and mode, builds alternating; release runs killed at 120 s, debug at 360 s. Right: exit 0 and `rounds R exercised E wrong 0` with E at least 1 (B was stolen and took cells). main is upstream main 1928961be; pr5 is the same with fork PR 5 (fix-boot-depth0-chunk); -dbg is the debug runtime. A crash's frames come from segvbt.c.

Builds:
- `f5-1928`: `upstream main 1928961be + fix-boot-depth0-chunk (fork PR 5)` (up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c), tree 7aa6fd84e, built by common/build.sh (fresh)
- `f57-4253`: `fix-cas-forwarded 4253ecfdc (fork PR 57, on upstream main 1928961be)` (fork:4253ecfdc8c6c58492747448aa353a54992e9266), tree 570550f26, built by common/build.sh (fresh)
- `f57f5-4253`: `fork PR 57 4253ecfdc + fix-boot-depth0-chunk 2ce571770 (fork PR 5)` (fork:4253ecfdc8c6c58492747448aa353a54992e9266 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c), tree 6d01f2014, built by common/build.sh (fresh)
- `p43-1928`: `upstream main 1928961be + lgc-cas-writeback 660467b59 (fork PR 43)` (up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:660467b59bd2f468e959162186fc511b012771c9), tree b5734f574, built by common/build.sh (fresh)
- `p43f5-1928`: `upstream main 1928961be + fork PR 43 + fix-boot-depth0-chunk 2ce571770 (fork PR 5)` (up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:660467b59bd2f468e959162186fc511b012771c9 + fork:2ce57177095ff78a09ea61d8bab865167aa08d3c), tree c2f9e8ecf, built by common/build.sh (fresh)
- `up-1928`: `upstream main 1928961be` (up:1928961be293dae5ab22f3c00dd9f38a3a93d07c), tree 8d4de033b, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 72; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (6)</summary>

```
global: main run 1: SIGSEGV, fault address 0x7f6cb5e00000, frames: tryAllocateAndAdjustSuperBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_HH_extend
local: main run 1: SIGSEGV, fault address 0x7fafc0200000, frames: tryAllocateAndAdjustSuperBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_HH_extend
global: main run 2: SIGSEGV, fault address 0x400, frames: forwardHHObjptr < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
local: main run 2: SIGSEGV, fault address (nil), frames: forwardHHObjptr < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
global: main run 3: SIGSEGV, fault address 0x7ff3d8400000, frames: tryAllocateAndAdjustSuperBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_HH_extend
local: main run 3: SIGSEGV, fault address (nil), frames: forwardHHObjptr < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
```
</details>

