### The write barrier and a freed CC root list (issue 281): upstream main 300aaf276 + PRs 272, 273, against the same with fork PR 44

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:53 UTC, 133 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| ccscope 2 6 200 w: main, procs 8 | 18 right of 20; 2 crashed (SIGSEGV in pthread_mutex_lock x2) | 0.51 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 w: main, procs 8 | barrier 2, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 200 w: fix, procs 8 | 20 right of 20 | 0.50 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 w: fix, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: main, procs 8 | 15 right of 20; 5 crashed (SIGSEGV in pthread_mutex_lock x5) | 0.46 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 ewr: main, procs 8 | barrier 5, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 200 ewr: fix, procs 8 | 19 right of 20; 1 crashed (SIGSEGV in localFreeBlocks) | 0.46 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: fix, procs 8 | barrier 0, C 1, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: main, procs 8 | 17 right of 20; 3 crashed (SIGSEGV in localFreeBlocks x3) | 1.92 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 1000 ewr: main, procs 8 | barrier 0, C 3, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 1000 ewr: fix, procs 8 | 17 right of 20; 3 crashed (SIGSEGV in localFreeBlocks x3) | 1.92 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: fix, procs 8 | barrier 0, C 3, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |

Expectations (manifest.sh, finding): 5 of 6 rows match; 1 don't (0 on a hard expectation).

- `ccscope ARGS` with `@mpl procs P cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5` (frequent local and concurrent collections; `max-cc-depth 5` is needed: none of 100 runs crashed in the barrier with 2 or 3), 20 runs per build, builds alternating. Right: exit 0 and `bad 0`. main is upstream main 300aaf276 with upstream PRs 272 and 273 (fork PRs 30, 31) merged; fix is the same with fork PR 44. A crash's class comes from its fault address and first frames (segvbt.c; on Linux named by addr2line); the barrier's fault address is processor p's lock in a root list whose `stacks` array is NULL: 40 + 104 p on macOS arm64, 56 + 80 p on Linux x86-64.
- TEMPORARY (branch tmp-combo-rest): the builds f5 cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd rr rr47 ebr are all the combination combo-rest (bfaa2be05: fork PRs 5 10 18 21 23 28 29 30 31 39 40 44 47 48 51 53, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `bfix-ab300`: `combo-rest in place of bfix-ab300 (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `cf2-ab300`: `upstream main 300aaf276 + fork PRs 30 and 31 (upstream PRs 272, 273)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2), tree 3ee1a5524, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 80; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (14)</summary>

```
ccscope 2 6 200 w: main, procs 8 run 1: SIGSEGV, fault address 0xe8, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 w: main, procs 8 run 17: SIGSEGV, fault address 0x90, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 1: SIGSEGV, fault address 0x2a0, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 6: SIGSEGV, fault address 0x90, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 7: SIGSEGV, fault address 0x90, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 9: SIGSEGV, fault address 0x2a0, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: fix, procs 8 run 12: SIGSEGV, fault address 0x1964e0049, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 200 ewr: main, procs 8 run 19: SIGSEGV, fault address 0x2a0, frames: pthread_mutex_lock < CC_stack_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 1000 ewr: main, procs 8 run 5: SIGSEGV, fault address 0x4f57200e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 5: SIGSEGV, fault address 0xff751e600090, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_allocateChunkWithPurpose
ccscope 2 6 1000 ewr: main, procs 8 run 7: SIGSEGV, fault address 0xa0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 10: SIGSEGV, fault address 0xa9, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < HM_allocateChunkWithPurpose
ccscope 2 6 1000 ewr: main, procs 8 run 13: SIGSEGV, fault address 0x73c4400e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 14: SIGSEGV, fault address 0xff1973e80098, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
```
</details>

