### EBR false sharing: EBR's blocks from malloc against 128-byte aligned (wall time)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-06 03:53 UTC, 255 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main, procs 2 | malloc 6.24 s, aligned 6.26 s: aligned 0% slower (right runs: 2 and 3 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 3 | no right run to time (right runs: malloc 0 of 5, aligned 0 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 4 | no right run to time (right runs: malloc 0 of 5, aligned 1 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| weak cells, procs 2 | malloc 6.22 s, aligned 6.22 s: aligned 0% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 3 | malloc 4.22 s, aligned 3.90 s: aligned 8% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 4 | malloc 3.32 s, aligned 2.75 s: aligned 17% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |

Expectations (manifest.sh, finding): 3 of 3 rows match.

- Program: `msvspots safe 2 3 0 20000 ewt`, 5 runs per build and row, alternating; medians of wall time.
- Timing on a shared CI runner is noisy: read these numbers as an indication, and run it on a quiet machine with at least as many cores as processors for a measurement.

Builds:
- `ebr`: `gc-ebr-align (fork PR 39)` (fork:0ef5648c12f055a27adf7f0c2331268ee16b55fd), tree 6f0fe36d1, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `weak0`: `cc-suspects-weakcells~1` (fork:f57e866d8ae6ab2a5e02ea46c17a2ab25d4adc5e), tree 9dd8bc485, built by common/build.sh (fresh)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 106; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (24)</summary>

```
main, malloc, procs 2 run 1: SIGSEGV, fault address 0xffaa05cb9c48, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
main, malloc, procs 2 run 2: SIGSEGV, fault address 0xff59962a0030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 2 run 3: SIGSEGV, fault address 0xff0c9c5339f0, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
main, malloc, procs 2 run 4: SIGSEGV, fault address 0xff8e9fc87b00, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, aligned, procs 2 run 5: SIGSEGV, fault address 0xff53040cd030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 3 run 1: SIGSEGV, fault address 0xf0, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 1: SIGSEGV, fault address 0x78, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 3 run 2: SIGSEGV, fault address 0x3b6fffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 2: SIGSEGV, fault address 0x2a4fffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 3: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 3: SIGSEGV, fault address 0x3810000032c, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 3 run 4: SIGSEGV, fault address 0x2b0, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 4: SIGSEGV, fault address 0x2eefffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 5: SIGSEGV, fault address 0xfffffffffffffffc, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 5: SIGSEGV, fault address 0x1e4, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 1: SIGSEGV, fault address 0x94, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 4 run 1: SIGSEGV, fault address 0xff6f9a4167b8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, malloc, procs 4 run 2: SIGSEGV, fault address 0x120, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 2: SIGSEGV, fault address 0x3f2fffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 3: SIGSEGV, fault address 0x51c, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 4 run 4: SIGSEGV, fault address 0xff921ac1d030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 4 run 4: SIGSEGV, fault address 0x250, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 5: SIGSEGV, fault address 0xe8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 5: SIGSEGV, fault address 0x298fffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
```
</details>

