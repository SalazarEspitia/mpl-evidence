### The write barrier and a freed CC root list (issue 281): upstream main 300aaf276 + PRs 272, 273, against the same with fork PR 44

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-17 07:17 UTC, 365 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| ccscope 2 6 200 w: main, procs 8 | 20 right of 20 | 0.71 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 w: main, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 200 w: fix, procs 8 | 20 right of 20 | 0.70 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 w: fix, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 w: main1928, procs 8 | 20 right of 20 | 0.70 s | barrier crashes in some runs (rare: more on aarch64 than x86-64 at procs 8); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 w: main1928, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs (rare: more on aarch64 than x86-64 at procs 8); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 200 w: pr79, procs 8 | 20 right of 20 | 0.70 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 200 w: pr79, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: main, procs 8 | 20 right of 20 | 0.64 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 ewr: main, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 200 ewr: fix, procs 8 | 18 right of 20; 2 crashed (SIGSEGV in localFreeBlocks x2) | 0.63 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: fix, procs 8 | barrier 0, C 2, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 200 ewr: main1928, procs 8 | 20 right of 20 | 0.63 s | barrier crashes in some runs (rare: more on aarch64 than x86-64 at procs 8); issue 274's crash (C) can end runs too | - |
| classes 2 6 200 ewr: main1928, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | barrier crashes in some runs (rare: more on aarch64 than x86-64 at procs 8); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 200 ewr: pr79, procs 8 | 20 right of 20 | 0.64 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 200 ewr: pr79, procs 8 | barrier 0, C 0, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: main, procs 8 | 17 right of 20; 3 crashed (SIGSEGV in localFreeBlocks x3) | 2.58 s | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | - |
| classes 2 6 1000 ewr: main, procs 8 | barrier 0, C 3, A 0, B 0, other 0 | - | barrier crashes in some runs: macOS procs 8, 13 of 40 (200 ewr) and 8 of 40 (1000 ewr); Linux x86-64 rarer (12 of 180 over procs 8-32, none at procs 8 with ewr); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 1000 ewr: fix, procs 8 | 19 right of 20; 1 crashed (SIGSEGV in localFreeBlocks) | 2.57 s | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: fix, procs 8 | barrier 0, C 1, A 0, B 0, other 0 | - | no barrier crash (macOS 0 of 120, Linux 0 of 180); issue 274's crash (C) can remain | yes |
| ccscope 2 6 1000 ewr: main1928, procs 8 | 18 right of 20; 2 crashed (SIGSEGV in localFreeBlocks x2) | 2.57 s | barrier crashes in some runs (rare: more on aarch64 than x86-64 at procs 8); issue 274's crash (C) can end runs too | - |
| classes 2 6 1000 ewr: main1928, procs 8 | barrier 0, C 2, A 0, B 0, other 0 | - | barrier crashes in some runs (rare: more on aarch64 than x86-64 at procs 8); issue 274's crash (C) can end runs too | no (soft): text~^barrier [1-9] |
| ccscope 2 6 1000 ewr: pr79, procs 8 | 19 right of 20; 1 crashed (SIGSEGV in localFreeBlocks) | 2.57 s | no barrier crash; issue 274's crash (C) can remain | - |
| classes 2 6 1000 ewr: pr79, procs 8 | barrier 0, C 1, A 0, B 0, other 0 | - | no barrier crash; issue 274's crash (C) can remain | yes |

Expectations (manifest.sh, finding): 6 of 12 rows match; 6 don't (0 on a hard expectation).

- `ccscope ARGS` with `@mpl procs P cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5` (frequent local and concurrent collections; `max-cc-depth 5` is needed: none of 100 runs crashed in the barrier with 2 or 3), 20 runs per build, builds alternating. Right: exit 0 and `bad 0`. main is upstream main 300aaf276 with upstream PRs 272 and 273 (fork PRs 30, 31) merged; fix is the same with fork PR 44; main1928 is upstream main 1928961be with the same two PRs; pr79 is that with fork PR 79 (branch fix-cc-stack-lifetime). A crash's class comes from its fault address and first frames (segvbt.c; on Linux named by addr2line); the barrier's fault address is processor p's lock in a root list whose `stacks` array is NULL: 40 + 104 p on macOS arm64, 56 + 80 p on Linux x86-64.

Builds:
- `bfix-ab300`: `the same + fix-maybe-request-cc-merge-depth (fork PR 44)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2 + fork:787f695647eb83096a7f75431e68e911e64b8880), tree eb2667500, built by common/build.sh (fresh)
- `ccsl-ab`: `the same + fix-cc-stack-lifetime (fork PR 79)` (up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:402c25392c9103765f193be5323bac07615c919d + fork:4c992a018b82254691c143fd32b56e6f615f69aa + fork:ae01cd0c9a34bcb88f1c71df421ed1e0f96caebf), tree eb49eaff1, built by common/build.sh (fresh)
- `cf2-ab300`: `upstream main 300aaf276 + fork PRs 30 and 31 (upstream PRs 272, 273)` (up:300aaf2762305733959613e1591224802ce81bf7 + fork:36ce2e291ad9bc91d63c6d9ea165353612377a03 + fork:ecef7ab9c48b19591fb3187fd6e40edc8f0501a2), tree 3ee1a5524, built by common/build.sh (fresh)
- `m1928-ab`: `upstream main 1928961be + upstream PRs 272, 273` (up:1928961be293dae5ab22f3c00dd9f38a3a93d07c + fork:402c25392c9103765f193be5323bac07615c919d + fork:4c992a018b82254691c143fd32b56e6f615f69aa), tree 161e7bc35, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 79; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (9)</summary>

```
ccscope 2 6 200 ewr: fix, procs 8 run 7: SIGSEGV, fault address 0x24ede00e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 200 ewr: fix, procs 8 run 19: SIGSEGV, fault address 0xa1, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main, procs 8 run 2: SIGSEGV, fault address 0x7a08a6ed1640, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main1928, procs 8 run 4: SIGSEGV, fault address 0x78cba00e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: pr79, procs 8 run 5: SIGSEGV, fault address 0x22ee00e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main, procs 8 run 7: SIGSEGV, fault address 0xa0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main, procs 8 run 9: SIGSEGV, fault address 0xa1, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: main1928, procs 8 run 11: SIGSEGV, fault address 0x1e4da00e3, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
ccscope 2 6 1000 ewr: fix, procs 8 run 14: SIGSEGV, fault address 0xa0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList
```
</details>

