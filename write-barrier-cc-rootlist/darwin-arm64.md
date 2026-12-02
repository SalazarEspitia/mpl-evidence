### The write barrier and a freed CC root list (issue 281): upstream main 300aaf276 + PRs 272, 273, against the same with fork PR 44

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-02 01:02 UTC, 242 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| ccscope 2 6 200 w: main, procs 8 | 16 right of 20; 4 crashed (SIGSEGV in CC_stack_data_push x4) | 0.85 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 w: main, procs 8 | barrier 4, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 200 w: fix, procs 8 | 20 right of 20 | 0.85 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 w: fix, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: main, procs 8 | 15 right of 20; 5 crashed (SIGSEGV in CC_stack_data_push x4, SIGBUS in allocateBlocksWithPurpose) | 0.82 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 ewr: main, procs 8 | barrier 4, C 1, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 200 ewr: fix, procs 8 | 18 right of 20; 2 crashed (SIGBUS in allocateBlocksWithPurpose x2) | 0.90 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: fix, procs 8 | barrier 0, C 2, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: main, procs 8 | 17 right of 20; 3 crashed (SIGBUS in allocateBlocksWithPurpose, SIGSEGV in allocateBlocksWithPurpose, SIGSEGV in CC_stack_data_push) | 3.16 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 1000 ewr: main, procs 8 | barrier 1, C 2, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | yes |
| ccscope 2 6 1000 ewr: fix, procs 8 | 14 right of 20; 6 crashed (SIGBUS in allocateBlocksWithPurpose x4, SIGSEGV in allocateBlocksWithPurpose x2) | 3.23 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: fix, procs 8 | barrier 0, C 6, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- `ccscope ARGS` with `@mpl procs P cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5` (frequent local and concurrent collections; `max-cc-depth 5` is needed: none of 100 runs crashed in the barrier with 2 or 3), 20 runs per build, builds alternating. Right: exit 0 and `bad 0`. main is upstream main 300aaf276 with upstream PRs 272 and 273 (fork PRs 30, 31) merged; fix is the same with fork PR 44. A crash's class comes from its fault address and first frames (segvbt.c; on Linux named by addr2line); the barrier's fault address is processor p's lock in a root list whose `stacks` array is NULL: 40 + 104 p on macOS arm64, 56 + 80 p on Linux x86-64.

Builds:
- `bfix-ab300`: `the same + fix-maybe-request-cc-merge-depth (fork PR 44)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2 + fork:787f695647eb83096a7f75431e68e911e64b8880), tree eb2667500, built by common/build.sh (reused)
- `cf2-ab300`: `upstream main 300aaf276 + fork PRs 30 and 31 (upstream PRs 272, 273)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2), tree 3ee1a5524, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 145; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (20)</summary>

```
ccscope 2 6 200 w: main, procs 8 run 1: SIGSEGV, fault address 0x230, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 w: main, procs 8 run 11: SIGSEGV, fault address 0xf8, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 w: main, procs 8 run 14: SIGSEGV, fault address 0x28, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 w: main, procs 8 run 17: SIGSEGV, fault address 0x300, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: fix, procs 8 run 2: SIGBUS, fault address 0x2b6f6c0f8, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 200 ewr: main, procs 8 run 6: SIGSEGV, fault address 0x160, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 8: SIGSEGV, fault address 0x28, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 12: SIGSEGV, fault address 0x28, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: main, procs 8 run 13: SIGBUS, fault address 0x293380055, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 200 ewr: main, procs 8 run 16: SIGSEGV, fault address 0x90, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
ccscope 2 6 200 ewr: fix, procs 8 run 18: SIGBUS, fault address 0x252e4d508, frames: allocateBlocksWithPurpose < CC_workList_init < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
ccscope 2 6 1000 ewr: fix, procs 8 run 4: SIGBUS, fault address 0x209c80105, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 1000 ewr: fix, procs 8 run 5: SIGBUS, fault address 0x23f508e50, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 1000 ewr: fix, procs 8 run 6: SIGBUS, fault address 0x1fddbce08, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 1000 ewr: main, procs 8 run 6: SIGBUS, fault address 0x2644a80c8, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 1000 ewr: main, procs 8 run 8: SIGSEGV, fault address 0xabaddf15, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 1000 ewr: fix, procs 8 run 10: SIGBUS, fault address 0x19f6800f3, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 1000 ewr: fix, procs 8 run 14: SIGSEGV, fault address 0xa1, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 1000 ewr: fix, procs 8 run 16: SIGSEGV, fault address 0x1752000f3, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
ccscope 2 6 1000 ewr: main, procs 8 run 18: SIGSEGV, fault address 0x298, frames: CC_stack_data_push < CC_stack_data_push < Assignable_writeBarrier < Chunk_4
```
</details>

