### Crash family 2 (upstream PRs 272, 273; issue 274): crashes by class, upstream main dc5ddf163 against each fix

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-01 23:04 UTC, 359 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| ccscope: main, procs 4 | 16 right of 20; 4 crashed (SIGSEGV in HM_foreachPublic x4) | 2.23 s | Linux: 15 right of 20 at procs 4 (A 4, C 1), 9 of 20 at procs 8 (A 11); macOS rarely: A in 19 of 400 runs, B in 2 | - |
| classes: main, procs 4 | A 4, B 0, C 0, barrier 0, other 0 | - | Linux: 15 right of 20 at procs 4 (A 4, C 1), 9 of 20 at procs 8 (A 11); macOS rarely: A in 19 of 400 runs, B in 2 | yes |
| ccscope: a, procs 4 | 18 right of 20; 2 crashed (SIGSEGV in pthread_mutex_lock, SIGSEGV in localFreeBlocks) | 2.22 s | no crash in class A (Linux 0 in 160 runs over procs 4-32; macOS 0 in 280); C and barrier can remain | - |
| classes: a, procs 4 | A 0, B 0, C 1, barrier 1, other 0 | - | no crash in class A (Linux 0 in 160 runs over procs 4-32; macOS 0 in 280); C and barrier can remain | yes |
| ccscope: b, procs 4 | 16 right of 20; 4 crashed (SIGSEGV in HM_foreachPublic x3, SIGSEGV in pthread_mutex_lock) | 2.23 s | no crash in class B (macOS 0 in 280; B was never seen on Linux); A remains (Linux procs 4: 3 of 20) | - |
| classes: b, procs 4 | A 3, B 0, C 0, barrier 1, other 0 | - | no crash in class B (macOS 0 in 280; B was never seen on Linux); A remains (Linux procs 4: 3 of 20) | yes |
| ccscope: ab, procs 4 | 20 right of 20 | 2.23 s | no crash in class A or B (Linux 20 of 20 right at procs 4 and 8; macOS A 0, B 0 in 400); C remains at higher procs | - |
| classes: ab, procs 4 | A 0, B 0, C 0, barrier 0, other 0 | - | no crash in class A or B (Linux 20 of 20 right at procs 4 and 8; macOS A 0, B 0 in 400); C remains at higher procs | yes |
| wcspace: main, deep, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in HM_foreachPublic x2, SIGSEGV in CC, SIGSEGV in localFreeBlocks, SIGSEGV in forwardHHObjptr) | - | class A in some runs; Linux (procs 4, 8, 16): A in 7 of 30 runs (2, 3, 2), 10 of 30 right | - |
| wcspace classes: main, deep, procs 4 | A 2, B 0, C 1, barrier 0, other 2 | - | class A in some runs; Linux (procs 4, 8, 16): A in 7 of 30 runs (2, 3, 2), 10 of 30 right | yes |
| wcspace: a, deep, procs 4 | 3 right of 5; 2 crashed (SIGSEGV in CC_collectWithRoots, SIGSEGV in localFreeBlocks) | 10.14 s | no crash in class A (Linux 0 in 30 runs at procs 4-16); other crashes remain (16 of 30 right) | - |
| wcspace classes: a, deep, procs 4 | A 0, B 0, C 1, barrier 0, other 1 | - | no crash in class A (Linux 0 in 30 runs at procs 4-16); other crashes remain (16 of 30 right) | yes |
| wcspace: b, deep, procs 4 | 1 right of 5; 4 crashed (SIGSEGV in localFreeBlocks, SIGSEGV in HM_foreachPublic x3) | 10.23 s | A remains (Linux: A in 4 of 30 runs at procs 4-16, 12 of 30 right) | - |
| wcspace classes: b, deep, procs 4 | A 3, B 0, C 1, barrier 0, other 0 | - | A remains (Linux: A in 4 of 30 runs at procs 4-16, 12 of 30 right) | - |
| wcspace: lgc, deep, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in HM_foreachPublic x4, SIGSEGV in -34.3%) | - | A remains (Linux: crashes in HM_foreachPublic in 10 of 30 runs at procs 4-16, 8 of them class A; 11 of 30 right) | - |
| wcspace classes: lgc, deep, procs 4 | A 4, B 0, C 0, barrier 0, other 1 | - | A remains (Linux: crashes in HM_foreachPublic in 10 of 30 runs at procs 4-16, 8 of them class A; 11 of 30 right) | - |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- `ccscope 2 6 1000 ewr` with `@mpl procs P cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5` (frequent local and concurrent collections), 20 runs per build, builds alternating one run at a time. Right: exit 0 and `bad 0`. A crash's class comes from its fault address and its first frames (segvbt.c's backtrace; on Linux the frames are named by addr2line).
- wcspace: `wcspace small 20 200 2000 4 20000` with `@mpl procs P gc-summary log-level block-allocator:info cc-collection:info block-usage-sample-interval 200m max-cc-depth 6`, 5 runs per build, builds alternating one run at a time; `lgc` is fork PR 19's head b3a633108 (issue 260's fix) on 5677a3830. Its crashes are classed as ccscope's. Only PR 272 removes the class-A crash; the other crashes (in the local collector, and C in the block allocator) stay on every one-fix build. On macOS the program also gives wrong results on every build (a separate finding).
- main is upstream main dc5ddf163, the base the PRs were measured on and are rebased onto (5677a3830 differs from it in docs/ only).

Builds:
- `cf2-a`: `fix-foreach-public-appended (fork PR 30, upstream PR 272)` (fork:36ce2e291ad9bc91d63c6d9ea165353612377a03), tree a9d695e09, built by common/build.sh (fresh)
- `cf2-ab`: `upstream main dc5ddf163 + fork PRs 30 and 31` (up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2), tree 88d554578, built by common/build.sh (fresh)
- `cf2-b`: `fix-public-remset-publish (fork PR 31, upstream PR 273)` (fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2), tree 7f66e4099, built by common/build.sh (fresh)
- `lgc260`: `fix-lgc-stale-suspects (fork PR 19, issue 260's fix)` (fork:b3a633108b578192fcd696ebb8ea84f8caa7c111), tree 5423440ae, built by common/build.sh (fresh)
- `up-dc5d`: `upstream main dc5ddf163 (PR 267's merge)` (up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42), tree fc31b9846, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 2378; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (26)</summary>

```
ccscope: main, procs 4 run 3: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: a, procs 4 run 3: SIGSEGV, fault address 0x38, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope: b, procs 4 run 3: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: b, procs 4 run 6: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: b, procs 4 run 11: SIGSEGV, fault address 0x38, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope: main, procs 4 run 13: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: main, procs 4 run 14: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: main, procs 4 run 15: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: a, procs 4 run 19: SIGSEGV, fault address 0xf55c00f5, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_allocateChunkWithPurpose
ccscope: b, procs 4 run 20: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 4 run 1: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: b, deep, procs 4 run 1: SIGSEGV, fault address 0x6156800e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
wcspace: lgc, deep, procs 4 run 1: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: lgc, deep, procs 4 run 2: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < allocateSmallSequence
wcspace: main, deep, procs 4 run 2: SIGSEGV, fault address 0x18, frames: CC < collecting < pinned < segvbtHandler
wcspace: main, deep, procs 4 run 3: SIGSEGV, fault address 0x7881200e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList.part.0
wcspace: b, deep, procs 4 run 3: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: lgc, deep, procs 4 run 3: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: lgc, deep, procs 4 run 4: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: b, deep, procs 4 run 4: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: a, deep, procs 4 run 4: SIGSEGV, fault address 0xff1abc7ae860, frames: CC_collectWithRoots < CC_collectAtRoot < Chunk_11 < Parallel_run
wcspace: main, deep, procs 4 run 4: SIGSEGV, fault address 0xff88a53b2000, frames: forwardHHObjptr < HM_foreachPrivate < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
wcspace: main, deep, procs 4 run 5: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: a, deep, procs 4 run 5: SIGSEGV, fault address 0x40c800e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList.part.0
wcspace: b, deep, procs 4 run 5: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: lgc, deep, procs 4 run 5: SIGSEGV, fault address 0x18, frames: -34.3% <  < __kernel_rt_sigreturn < HM_foreachPublic
```
</details>

