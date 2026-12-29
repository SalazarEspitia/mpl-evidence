### The write barrier and a freed CC root list (issue 281): upstream main 300aaf276 + PRs 272, 273, against the same with fork PR 44

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-29 06:40 UTC, 314 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| ccscope 2 6 200 w: main, procs 8 | 18 right of 20; 2 crashed (SIGSEGV in pthread_mutex_lock x2) | 0.59 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 w: main, procs 8 | barrier 2, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 200 w: fix, procs 8 | 20 right of 20 | 0.59 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 w: fix, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 w: main41, procs 8 | 20 right of 20 | 0.60 s | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | - |
| classes 2 6 200 w: main41, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 w: pr79, procs 8 | 20 right of 20 | 0.60 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 200 w: pr79, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: main, procs 8 | 18 right of 20; 2 crashed (SIGSEGV in pthread_mutex_lock x2) | 0.55 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 ewr: main, procs 8 | barrier 2, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 200 ewr: fix, procs 8 | 17 right of 20; 3 crashed (SIGSEGV in localFreeBlocks x3) | 0.54 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: fix, procs 8 | barrier 0, C 3, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: main41, procs 8 | 20 right of 20 | 0.55 s | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: main41, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: pr79, procs 8 | 20 right of 20 | 0.55 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: pr79, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: main, procs 8 | 16 right of 20; 4 crashed (SIGSEGV in localFreeBlocks x3, SIGSEGV in pthread_mutex_lock) | 2.25 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 1000 ewr: main, procs 8 | barrier 1, C 3, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 1000 ewr: fix, procs 8 | 17 right of 20; 3 crashed (SIGSEGV in freeChunk, SIGSEGV in localFreeBlocks x2) | 2.24 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: fix, procs 8 | barrier 0, C 2, A 0, B 0, other 1 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: main41, procs 8 | 18 right of 20; 2 crashed (SIGSEGV in localFreeBlocks x2) | 2.30 s | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: main41, procs 8 | barrier 0, C 2, A 0, B 0, other 0 | - | no barrier crash: upstream PR 292 is in (this program doesn't reach the way in it leaves, ../cc-rootlist-entangled/); issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: pr79, procs 8 | 19 right of 20; 1 crashed (SIGSEGV in localFreeBlocks) | 2.33 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: pr79, procs 8 | barrier 0, C 1, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |

Expectations (manifest.sh, finding): 12 of 12 rows match.

- `ccscope ARGS` with `@mpl procs P cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5` (frequent local and concurrent collections; `max-cc-depth 5` is needed: none of 100 runs crashed in the barrier with 2 or 3), 20 runs per build, builds alternating. Right: exit 0 and `bad 0`. main is upstream main 300aaf276 with upstream PRs 272 and 273 (fork PRs 30, 31) merged; fix is the same with fork PR 44 (upstream PR 292); main41 is upstream main 41dbc1ad9, which has all three; pr79 is fork PR 79's head 78a3ff44a on it (branch fix-cc-stack-lifetime). A crash's class comes from its fault address and first frames (segvbt.c; on Linux named by addr2line); the barrier's fault address is processor p's lock in a root list whose `stacks` array is NULL: 40 + 104 p on macOS arm64, 56 + 80 p on Linux x86-64.

Builds:
- `bfix-ab300`: `the same + fix-maybe-request-cc-merge-depth (fork PR 44)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2 + fork:787f695647eb83096a7f75431e68e911e64b8880), tree eb2667500, built by common/build.sh (fresh)
- `cf2-ab300`: `upstream main 300aaf276 + fork PRs 30 and 31 (upstream PRs 272, 273)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2), tree 3ee1a5524, built by common/build.sh (fresh)
- `p79-78a3`: `fix-cc-stack-lifetime 78a3ff44a (fork PR 79, main 41dbc1ad9 merged in)` (fork:78a3ff44a8603af47d87ad5615a1fe4ec46b7e27), tree 4adab76d3, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 81; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (17)</summary>

```
ccscope 2 6 200 w: main, procs 8 run 4: SIGSEGV, fault address 0x1f0, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 w: main, procs 8 run 10: SIGSEGV, fault address 0x140, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: fix, procs 8 run 13: SIGSEGV, fault address 0x6c47000e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_allocateChunkWithPurpose
ccscope 2 6 200 ewr: fix, procs 8 run 16: SIGSEGV, fault address 0xffe4772c4288, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 200 ewr: main, procs 8 run 17: SIGSEGV, fault address 0x2a0, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 18: SIGSEGV, fault address 0x90, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: fix, procs 8 run 18: SIGSEGV, fault address 0xa0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main41, procs 8 run 1: SIGSEGV, fault address 0x3c44c00e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main, procs 8 run 1: SIGSEGV, fault address 0x2abe400e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main, procs 8 run 3: SIGSEGV, fault address 0xa0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 4: SIGSEGV, fault address 0x1, frames: freeChunk < EBR_leaveQuiescentState < GC_collect < Chunk_4
ccscope 2 6 1000 ewr: pr79, procs 8 run 8: SIGSEGV, fault address 0xff5316f110b8, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_allocateChunkWithPurpose
ccscope 2 6 1000 ewr: fix, procs 8 run 14: SIGSEGV, fault address 0xa1, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main, procs 8 run 15: SIGSEGV, fault address 0x2a0, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 1000 ewr: main41, procs 8 run 16: SIGSEGV, fault address 0xa0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main, procs 8 run 17: SIGSEGV, fault address 0x6773e0091, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 20: SIGSEGV, fault address 0x7800000e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
```
</details>

