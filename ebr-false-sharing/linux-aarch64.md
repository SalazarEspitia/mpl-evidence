### EBR false sharing: EBR's blocks from malloc against 128-byte aligned (wall time)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-11-30 01:16 UTC, 318 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main, procs 2 | malloc 7.64 s, aligned 7.44 s: aligned 3% faster (right runs: 4 and 1 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 3 | no right run to time (right runs: malloc 0 of 5, aligned 1 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 4 | no right run to time (right runs: malloc 0 of 5, aligned 0 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| weak cells, procs 2 | malloc 7.49 s, aligned 7.68 s: aligned 3% slower (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | no (soft): text~aligned [0-9]+% faster |
| weak cells, procs 3 | malloc 5.17 s, aligned 4.77 s: aligned 8% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 4 | malloc 3.97 s, aligned 3.51 s: aligned 12% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |

Expectations (manifest.sh, finding): 2 of 3 rows match; 1 don't (0 on a hard expectation).

- Program: `msvspots safe 2 3 0 20000 ewt`, 5 runs per build and row, alternating; medians of wall time.
- Timing on a shared CI runner is noisy: read these numbers as an indication, and run it on a quiet machine with at least as many cores as processors for a measurement.

Builds:
- `ebr`: `gc-ebr-align (fork PR 39)` (fork:0ef5648c12f055a27adf7f0c2331268ee16b55fd), tree 6f0fe36d1, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `weak0`: `cc-suspects-weakcells~1` (fork:f57e866d8ae6ab2a5e02ea46c17a2ab25d4adc5e), tree 9dd8bc485, built by common/build.sh (fresh)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 119; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (24)</summary>

```
main, malloc, procs 2 run 1: SIGSEGV, fault address 0xff429b035030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 2 run 2: SIGSEGV, fault address 0xff10b64b2030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 2 run 3: SIGSEGV, fault address 0xff5c11c13cb8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
main, aligned, procs 2 run 4: SIGSEGV, fault address 0xff0b96ef7c68, frames: none
main, aligned, procs 2 run 5: SIGSEGV, fault address 0xfffaacb16748, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, malloc, procs 3 run 1: SIGSEGV, fault address 0xff5207d53268, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
main, aligned, procs 3 run 1: SIGSEGV, fault address 0xff5418e01fb8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, malloc, procs 3 run 2: SIGSEGV, fault address 0x2a4, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 2: SIGSEGV, fault address 0xfffffffffffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 3 run 3: SIGSEGV, fault address 0x11c, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 3: SIGSEGV, fault address 0xff4822361030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 3 run 4: SIGSEGV, fault address 0x334, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 5: SIGSEGV, fault address 0x20afffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 5: SIGSEGV, fault address 0xff0b000002d0, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 1: SIGSEGV, fault address 0xd64, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 4 run 1: SIGSEGV, fault address 0x874, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 2: SIGSEGV, fault address 0xff121d539310, frames: none
main, aligned, procs 4 run 2: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 3: SIGSEGV, fault address 0x104, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 3: SIGSEGV, fault address 0xffbb82fc5030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 4 run 4: SIGSEGV, fault address 0xff3c238d8030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 4 run 4: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 5: SIGSEGV, fault address 0xfffffffffffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 4 run 5: SIGSEGV, fault address 0x118fffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
```
</details>

