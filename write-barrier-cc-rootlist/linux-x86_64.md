### The write barrier and a freed CC root list (issue 281): upstream main 300aaf276 + PRs 272, 273, against the same with fork PR 44

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 04:59 UTC, 513 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| ccscope 2 6 200 w: main, procs 8 | 20 right of 20 | 1.04 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 w: main, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 200 w: fix, procs 8 | 20 right of 20 | 1.02 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 w: fix, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 w: main41, procs 8 | 20 right of 20 | 1.03 s | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | - |
| classes 2 6 200 w: main41, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 w: pr79, procs 8 | 20 right of 20 | 1.04 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 200 w: pr79, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: main, procs 8 | 18 right of 20; 2 crashed (SIGSEGV in pthread_mutex_lock, SIGSEGV in localFreeBlocks) | 0.94 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 ewr: main, procs 8 | barrier 1, C 1, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 200 ewr: fix, procs 8 | 19 right of 20; 1 crashed (SIGSEGV in localFreeBlocks) | 0.92 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: fix, procs 8 | barrier 0, C 1, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: main41, procs 8 | 17 right of 20; 3 crashed (SIGSEGV in localFreeBlocks x2, SIGSEGV in freeChunk) | 0.93 s | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: main41, procs 8 | barrier 0, C 2, A 0, B 0, other 1 | - | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: pr79, procs 8 | 20 right of 20 | 0.93 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: pr79, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: main, procs 8 | 19 right of 20; 1 crashed (SIGSEGV in localFreeBlocks) | 3.85 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 1000 ewr: main, procs 8 | barrier 0, C 1, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 1000 ewr: fix, procs 8 | 16 right of 20; 4 crashed (SIGSEGV in localFreeBlocks x4) | 3.84 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: fix, procs 8 | barrier 0, C 4, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: main41, procs 8 | 18 right of 20; 2 crashed (SIGSEGV in localFreeBlocks x2) | 3.92 s | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: main41, procs 8 | barrier 0, C 2, A 0, B 0, other 0 | - | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: pr79, procs 8 | 15 right of 20; 5 crashed (SIGSEGV in tryAllocateAndAdjustSuperBlocks, SIGSEGV in localFreeBlocks x4) | 3.91 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: pr79, procs 8 | barrier 0, C 5, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |

Expectations (manifest.sh, finding): 10 of 12 rows match; 2 don't (0 on a hard expectation).

- `ccscope ARGS` with `@mpl procs P cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5` (frequent local and concurrent collections; `max-cc-depth 5` is needed: none of 100 runs crashed in the barrier with 2 or 3), 20 runs per build, builds alternating. Right: exit 0 and `bad 0`. main is upstream main 300aaf276 with upstream PRs 272 and 273 (fork PRs 30, 31) merged; fix is the same with fork PR 44 (upstream PR 292); main41 is upstream main 41dbc1ad9, which has all three; pr79 is fork PR 79's head 78a3ff44a on it (branch fix-cc-stack-lifetime). A crash's class comes from its fault address and first frames (segvbt.c; on Linux named by addr2line); the barrier's fault address is processor p's lock in a root list whose `stacks` array is NULL: 40 + 104 p on macOS arm64, 56 + 80 p on Linux x86-64.

Builds:
- `bfix-ab300`: `the same + fix-maybe-request-cc-merge-depth (fork PR 44)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2 + fork:787f695647eb83096a7f75431e68e911e64b8880), tree eb2667500, built by common/build.sh (fresh)
- `cf2-ab300`: `upstream main 300aaf276 + fork PRs 30 and 31 (upstream PRs 272, 273)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2), tree 3ee1a5524, built by common/build.sh (fresh)
- `p79-78a3`: `fix-cc-stack-lifetime 78a3ff44a (fork PR 79, main 41dbc1ad9 merged in)` (fork:78a3ff44a8603af47d87ad5615a1fe4ec46b7e27), tree 4adab76d3, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 80; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (18)</summary>

```
ccscope 2 6 200 ewr: main41, procs 8 run 3: SIGSEGV, fault address 0x7fc423a00085, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 200 ewr: fix, procs 8 run 5: SIGSEGV, fault address 0x7f02663de228, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 200 ewr: main41, procs 8 run 9: SIGSEGV, fault address 0x33fa8008f, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 200 ewr: main41, procs 8 run 10: SIGSEGV, fault address 0x41, frames: freeChunk < EBR_leaveQuiescentState < GC_collect < Chunk_53
ccscope 2 6 200 ewr: main, procs 8 run 12: SIGSEGV, fault address 0x218, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 19: SIGSEGV, fault address 0x7f730676c090, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main41, procs 8 run 1: SIGSEGV, fault address 0x7498c00f5, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: pr79, procs 8 run 2: SIGSEGV, fault address 0x11, frames: tryAllocateAndAdjustSuperBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_HH_extend
ccscope 2 6 1000 ewr: pr79, procs 8 run 4: SIGSEGV, fault address 0x5ce8600e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main41, procs 8 run 6: SIGSEGV, fault address 0x7f876cc69df8, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_HH_extend
ccscope 2 6 1000 ewr: pr79, procs 8 run 7: SIGSEGV, fault address 0x15bb800e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: pr79, procs 8 run 11: SIGSEGV, fault address 0x436ae00e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 11: SIGSEGV, fault address 0x6fcea00e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main, procs 8 run 15: SIGSEGV, fault address 0x7f9b83619148, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 15: SIGSEGV, fault address 0xa0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 17: SIGSEGV, fault address 0x7f0a7af012d8, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_HH_extend
ccscope 2 6 1000 ewr: pr79, procs 8 run 17: SIGSEGV, fault address 0x225dc00e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 18: SIGSEGV, fault address 0x7f4f6a047110, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
```
</details>

