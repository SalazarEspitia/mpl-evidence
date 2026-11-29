### EBR false sharing: EBR's blocks from malloc against 128-byte aligned (wall time)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-11-29 00:57 UTC, 314 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main, procs 2 | malloc 7.70 s, aligned 7.86 s: aligned 2% slower (right runs: 1 and 1 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 3 | no right run to time (right runs: malloc 0 of 5, aligned 0 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 4 | no right run to time (right runs: malloc 0 of 5, aligned 0 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| weak cells, procs 2 | malloc 7.78 s, aligned 7.51 s: aligned 3% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 3 | malloc 5.46 s, aligned 4.84 s: aligned 11% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 4 | malloc 4.13 s, aligned 3.58 s: aligned 13% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |

Expectations (manifest.sh, finding): 3 of 3 rows match.

- Program: `msvspots safe 2 3 0 20000 ewt`, 5 runs per build and row, alternating; medians of wall time.
- Timing on a shared CI runner is noisy: read these numbers as an indication, and run it on a quiet machine with at least as many cores as processors for a measurement.

Builds:
- `ebr`: `gc-ebr-align (fork PR 39)` (fork:0ef5648c12f055a27adf7f0c2331268ee16b55fd), tree 6f0fe36d1, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `weak0`: `cc-suspects-weakcells~1` (fork:f57e866d8ae6ab2a5e02ea46c17a2ab25d4adc5e), tree 9dd8bc485, built by common/build.sh (fresh)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 112; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (28)</summary>

```
main, malloc, procs 2 run 1: SIGSEGV, fault address 0xff013eea1030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 2 run 1: SIGSEGV, fault address 0xffcd34da7418, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, malloc, procs 2 run 2: SIGSEGV, fault address 0xffac1bdbf030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 2 run 2: SIGSEGV, fault address 0xffd6b5a44030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 2 run 3: SIGSEGV, fault address 0xff283c4c5610, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
main, aligned, procs 2 run 3: SIGSEGV, fault address 0xff9084a3acd0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, malloc, procs 2 run 5: SIGSEGV, fault address 0xff083a59c7c0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, aligned, procs 2 run 5: SIGSEGV, fault address 0xfff93f474030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
main, malloc, procs 3 run 1: SIGSEGV, fault address 0x334, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 1: SIGSEGV, fault address 0xfffffffffffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 3 run 2: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 2: SIGSEGV, fault address 0x14c, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 3: SIGSEGV, fault address 0x2f4, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 3: SIGSEGV, fault address 0xfffeaa865030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 3 run 4: SIGSEGV, fault address 0xfffffffffffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 4: SIGSEGV, fault address 0xff089f7c7310, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, malloc, procs 3 run 5: SIGSEGV, fault address 0xffb011c57d60, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main, aligned, procs 3 run 5: SIGSEGV, fault address 0x110, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 1: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 1: SIGSEGV, fault address 0xfffffffffffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 4 run 2: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 2: SIGSEGV, fault address 0x6f9000003a8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 3: SIGSEGV, fault address 0xff19000001b8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 3: SIGSEGV, fault address 0x28c, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 4: SIGSEGV, fault address 0x6c4, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 4: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 5: SIGSEGV, fault address 0xff6400000034, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 5: SIGSEGV, fault address 0xff64000001a0, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
```
</details>

