### Crash family 2 (upstream PRs 272, 273; issue 274): crashes by class, upstream main dc5ddf163 against each fix

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 18:50 UTC, 395 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| ccscope: main, procs 4 | 15 right of 20; 5 crashed (SIGSEGV in HM_foreachPublic x4, SIGSEGV in localFreeBlocks) | 2.28 s | Linux: 15 right of 20 at procs 4 (A 4, C 1), 9 of 20 at procs 8 (A 11); macOS rarely: A in 19 of 400 runs, B in 2 | - |
| classes: main, procs 4 | A 4, B 0, C 1, barrier 0, other 0 | - | Linux: 15 right of 20 at procs 4 (A 4, C 1), 9 of 20 at procs 8 (A 11); macOS rarely: A in 19 of 400 runs, B in 2 | yes |
| ccscope: a, procs 4 | 20 right of 20 | 2.35 s | no crash in class A (Linux 0 in 160 runs over procs 4-32; macOS 0 in 280); C and barrier can remain | - |
| classes: a, procs 4 | A 0, B 0, C 0, barrier 0, other 0 | - | no crash in class A (Linux 0 in 160 runs over procs 4-32; macOS 0 in 280); C and barrier can remain | yes |
| ccscope: b, procs 4 | 20 right of 20 | 2.35 s | no crash in class B (macOS 0 in 280; B was never seen on Linux); A remains (Linux procs 4: 3 of 20) | - |
| classes: b, procs 4 | A 0, B 0, C 0, barrier 0, other 0 | - | no crash in class B (macOS 0 in 280; B was never seen on Linux); A remains (Linux procs 4: 3 of 20) | no (soft): text~^A [1-9] |
| ccscope: ab, procs 4 | 20 right of 20 | 2.35 s | no crash in class A or B (Linux 20 of 20 right at procs 4 and 8; macOS A 0, B 0 in 400); C remains at higher procs | - |
| classes: ab, procs 4 | A 0, B 0, C 0, barrier 0, other 0 | - | no crash in class A or B (Linux 20 of 20 right at procs 4 and 8; macOS A 0, B 0 in 400); C remains at higher procs | yes |
| wcspace: main, deep, procs 4 | 1 right of 5; 4 crashed (SIGSEGV in pinned, SIGSEGV in HM_foreachPublic x2, SIGSEGV in CC) | 11.09 s | class A in some runs; Linux (procs 4, 8, 16): A in 7 of 30 runs (2, 3, 2), 10 of 30 right | - |
| wcspace classes: main, deep, procs 4 | A 2, B 0, C 0, barrier 0, other 2 | - | class A in some runs; Linux (procs 4, 8, 16): A in 7 of 30 runs (2, 3, 2), 10 of 30 right | yes |
| wcspace: a, deep, procs 4 | 4 right of 5; 1 crashed (SIGSEGV in CC_tryUnpinOrKeepPinned) | 10.89 s | no crash in class A (Linux 0 in 30 runs at procs 4-16); other crashes remain (16 of 30 right) | - |
| wcspace classes: a, deep, procs 4 | A 0, B 0, C 0, barrier 0, other 1 | - | no crash in class A (Linux 0 in 30 runs at procs 4-16); other crashes remain (16 of 30 right) | yes |
| wcspace: b, deep, procs 4 | 2 right of 5; 3 crashed (SIGSEGV in 3:, SIGSEGV in forwardHHObjptr, SIGSEGV in 5:) | 10.74 s | A remains (Linux: A in 4 of 30 runs at procs 4-16, 12 of 30 right) | - |
| wcspace classes: b, deep, procs 4 | A 0, B 0, C 0, barrier 0, other 3 | - | A remains (Linux: A in 4 of 30 runs at procs 4-16, 12 of 30 right) | - |
| wcspace: lgc, deep, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in 5:, SIGSEGV in HM_foreachPublic x3, SIGSEGV in CC) | - | A remains (Linux: crashes in HM_foreachPublic in 10 of 30 runs at procs 4-16, 8 of them class A; 11 of 30 right) | - |
| wcspace classes: lgc, deep, procs 4 | A 3, B 0, C 0, barrier 0, other 2 | - | A remains (Linux: crashes in HM_foreachPublic in 10 of 30 runs at procs 4-16, 8 of them class A; 11 of 30 right) | - |

Expectations (manifest.sh, finding): 5 of 6 rows match; 1 don't (0 on a hard expectation).

- `ccscope 2 6 1000 ewr` with `@mpl procs P cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5` (frequent local and concurrent collections), 20 runs per build, builds alternating one run at a time. Right: exit 0 and `bad 0`. A crash's class comes from its fault address and its first frames (segvbt.c's backtrace; on Linux the frames are named by addr2line).
- wcspace: `wcspace small 20 200 2000 4 20000` with `@mpl procs P gc-summary log-level block-allocator:info cc-collection:info block-usage-sample-interval 200m max-cc-depth 6`, 5 runs per build, builds alternating one run at a time; `lgc` is fork PR 19's head b3a633108 (issue 260's fix) on 5677a3830. Its crashes are classed as ccscope's. Only PR 272 removes the class-A crash; the other crashes (in the local collector, and C in the block allocator) stay on every one-fix build. On macOS the program also gives wrong results on every build (a separate finding).
- main is upstream main dc5ddf163, the base the PRs were measured on and are rebased onto (5677a3830 differs from it in docs/ only).
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `cf2-a`: `combo-all in place of cf2-a (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `cf2-ab`: `combo-all in place of cf2-ab (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `cf2-b`: `combo-all in place of cf2-b (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `lgc260`: `fix-lgc-stale-suspects (fork PR 19, issue 260's fix)` (fork:b3a633108b578192fcd696ebb8ea84f8caa7c111), tree 5423440ae, built by common/build.sh (fresh)
- `up-dc5d`: `upstream main dc5ddf163 (PR 267's merge)` (up:dc5ddf163d19dbf048b6fb3779fd957e9596ef42), tree fc31b9846, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 2697; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (18)</summary>

```
ccscope: main, procs 4 run 2: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: main, procs 4 run 5: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: main, procs 4 run 11: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
ccscope: main, procs 4 run 16: SIGSEGV, fault address 0x621c200e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList.part.0
ccscope: main, procs 4 run 19: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 4 run 1: SIGSEGV, fault address 0x18, frames: pinned < pinned < segvbtHandler < __kernel_rt_sigreturn
wcspace: a, deep, procs 4 run 1: SIGSEGV, fault address 0xff249c5e2030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
wcspace: b, deep, procs 4 run 1: SIGSEGV, fault address 0xffcdb2e25030, frames: 3: < 3: < 3: < 3:
wcspace: lgc, deep, procs 4 run 1: SIGSEGV, fault address 0xff3a3d9ba108, frames: 5: < 5: < 5: < 5:
wcspace: lgc, deep, procs 4 run 2: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 4 run 2: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: b, deep, procs 4 run 3: SIGSEGV, fault address 0xffb39f3c7000, frames: forwardHHObjptr < HM_foreachPrivate < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
wcspace: lgc, deep, procs 4 run 3: SIGSEGV, fault address 0x18, frames: CC < 3: < collecting < pinned
wcspace: lgc, deep, procs 4 run 4: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
wcspace: main, deep, procs 4 run 4: SIGSEGV, fault address 0x18, frames: CC < collecting < pinned < pinned
wcspace: main, deep, procs 4 run 5: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < allocateSmallSequence
wcspace: b, deep, procs 4 run 5: SIGSEGV, fault address 0xff40b8c1e030, frames: 5: < 5: < 5: < 5:
wcspace: lgc, deep, procs 4 run 5: SIGSEGV, fault address 0x18, frames: HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < allocateSmallSequence
```
</details>

