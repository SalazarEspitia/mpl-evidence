### EBR false sharing: EBR's blocks from malloc against 128-byte aligned (wall time)

Platform: `linux-x86_64` (Linux 7.0.0-1018-aws x86_64, 4 cores), 2026-12-14 17:36 UTC, 292 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main, procs 2 | malloc 7.23 s, aligned 7.08 s: aligned 2% faster (right runs: 1 and 1 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 3 | no right run to time (right runs: malloc 0 of 5, aligned 0 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 4 | no right run to time (right runs: malloc 0 of 5, aligned 0 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| weak cells, procs 2 | malloc 6.61 s, aligned 7.03 s: aligned 6% slower (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | no (soft): text~aligned [0-9]+% faster |
| weak cells, procs 3 | malloc 5.53 s, aligned 4.64 s: aligned 16% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 4 | malloc 3.51 s, aligned 3.53 s: aligned 1% slower (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | no (soft): text~aligned [0-9]+% faster |

Expectations (manifest.sh, finding): 1 of 3 rows match; 2 don't (0 on a hard expectation).

- Program: `msvspots safe 2 3 0 20000 ewt`, 5 runs per build and row, alternating; medians of wall time.
- Timing on a shared CI runner is noisy: read these numbers as an indication, and run it on a quiet machine with at least as many cores as processors for a measurement.

Builds:
- `ebr`: `gc-ebr-align (fork PR 39)` (fork:0ef5648c12f055a27adf7f0c2331268ee16b55fd), tree 6f0fe36d1, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `weak0`: `cc-suspects-weakcells~1` (fork:f57e866d8ae6ab2a5e02ea46c17a2ab25d4adc5e), tree 9dd8bc485, built by common/build.sh (fresh)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 111; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (28)</summary>

```
main, malloc, procs 2 run 1: SIGSEGV, fault address 0x721dbad24f68, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
main, aligned, procs 2 run 1: SIGSEGV, fault address 0x721eba01f030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 2 run 3: SIGSEGV, fault address 0x789f019ebe28, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
main, aligned, procs 2 run 3: SIGSEGV, fault address 0x782817f0bbeb, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
main, malloc, procs 2 run 4: SIGSEGV, fault address 0x78ba1b014030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 2 run 4: SIGSEGV, fault address 0x734eab46f030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 2 run 5: SIGSEGV, fault address 0x7ac13f69d030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 2 run 5: SIGSEGV, fault address 0x719a83b061d8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
main, malloc, procs 3 run 1: SIGSEGV, fault address 0x128, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 1: SIGSEGV, fault address 0x7a759bce4cc8, frames: Chunk_3 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
main, malloc, procs 3 run 2: SIGSEGV, fault address 0x348, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 2: SIGSEGV, fault address 0x15efffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 3: SIGSEGV, fault address 0xfc, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 3: SIGSEGV, fault address 0x7f7a80722030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, malloc, procs 3 run 4: SIGSEGV, fault address 0x3c8fffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 4: SIGSEGV, fault address 0x184fffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 5: SIGSEGV, fault address 0x79193b8e7030, frames: CC_tryUnpinOrKeepPinned < HM_foreachPrivate < CC_filterPinned < CC_collectWithRoots
main, aligned, procs 3 run 5: SIGSEGV, fault address 0x76621b63dcb8, frames: Chunk_3 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
main, malloc, procs 4 run 1: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 1: SIGSEGV, fault address 0x174, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 4 run 2: SIGSEGV, fault address 0xfffffffffffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 4 run 2: SIGSEGV, fault address 0xfffffffffffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 4 run 3: SIGSEGV, fault address 0x270, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 4 run 3: SIGSEGV, fault address 0xfffffffffffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 4 run 4: SIGSEGV, fault address 0x3ecfffffff8, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 4: SIGSEGV, fault address 0x44, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 4 run 5: SIGSEGV, fault address 0x398, frames: copySuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 4 run 5: SIGSEGV, fault address 0x70fcfffffff8, frames: clear_suspect < ES_foreachSuspect < ES_clear < Chunk_10
```
</details>

