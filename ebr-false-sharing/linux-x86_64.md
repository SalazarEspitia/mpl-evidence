### EBR false sharing: EBR's blocks from malloc against 128-byte aligned (wall time)

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 15:10 UTC, 378 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main, procs 2 | malloc 7.64 s, aligned 7.50 s: aligned 2% faster (right runs: 2 and 1 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 3 | no right run to time (right runs: malloc 0 of 5, aligned 1 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 4 | no right run to time (right runs: malloc 0 of 5, aligned 0 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| weak cells, procs 2 | malloc 7.55 s, aligned 7.59 s: aligned 0% slower (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | no (soft): text~aligned [0-9]+% faster |
| weak cells, procs 3 | malloc 6.32 s, aligned 6.11 s: aligned 3% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 4 | malloc 5.26 s, aligned 5.29 s: aligned 1% slower (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | no (soft): text~aligned [0-9]+% faster |

Expectations (manifest.sh, finding): 1 of 3 rows match; 2 don't (0 on a hard expectation).

- Program: `msvspots safe 2 3 0 20000 ewt`, 5 runs per build and row, alternating; medians of wall time.
- Timing on a shared CI runner is noisy: read these numbers as an indication, and run it on a quiet machine with at least as many cores as processors for a measurement.

Builds:
- `ebr`: `gc-ebr-align (fork PR 39)` (fork:0ef5648c12f055a27adf7f0c2331268ee16b55fd), tree 6f0fe36d1, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `weak0`: `cc-suspects-weakcells~1` (fork:f57e866d8ae6ab2a5e02ea46c17a2ab25d4adc5e), tree 9dd8bc485, built by common/build.sh (fresh)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 115; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (26)</summary>

```
main, aligned, procs 2 run 1: SIGSEGV, fault address 0x738a0e268030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 2 run 2: SIGSEGV, fault address 0x78b5bbfe9130, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
main, aligned, procs 2 run 2: SIGSEGV, fault address 0x70de2d587223, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
main, malloc, procs 2 run 3: SIGSEGV, fault address 0x7ff20c4a7030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 2 run 3: SIGSEGV, fault address 0x75d8a3da6d98, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
main, malloc, procs 2 run 4: SIGSEGV, fault address 0x7efd2cf9d410, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
main, aligned, procs 2 run 4: SIGSEGV, fault address 0x79833cf1b030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 3 run 1: SIGSEGV, fault address 0x7f8b803aadcb, frames: Chunk_3 < Parallel_run < MLton_threadFunc
main, aligned, procs 3 run 1: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 2: SIGSEGV, fault address 0x98, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 3: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 3: SIGSEGV, fault address 0x2c4fffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 4: SIGSEGV, fault address 0x165fffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 4: SIGSEGV, fault address 0x77412b2a6030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 3 run 5: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 5: SIGSEGV, fault address 0xa4, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 1: SIGSEGV, fault address 0x98, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 1: SIGSEGV, fault address 0x3e4, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 2: SIGSEGV, fault address 0x368, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 2: SIGSEGV, fault address 0x33c, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 3: SIGSEGV, fault address 0x1e8fffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 4 run 3: SIGSEGV, fault address 0x3a4fffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 4: SIGSEGV, fault address 0x3ac, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 4 run 4: SIGSEGV, fault address 0x2ec, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 5: SIGSEGV, fault address 0x14, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 5: SIGSEGV, fault address 0x1a8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
```
</details>

