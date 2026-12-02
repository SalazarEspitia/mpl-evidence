### EBR false sharing: EBR's blocks from malloc against 128-byte aligned (wall time)

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-01 23:51 UTC, 235 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main, procs 2 | malloc 6.67 s, aligned 6.42 s: aligned 4% faster (right runs: 5 and 4 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| main, procs 3 | no right run to time (right runs: malloc 0 of 5, aligned 1 of 5) | - | not measured before with this program; few right runs expected (issue 260) | - |
| weak cells, procs 2 | malloc 6.05 s, aligned 5.48 s: aligned 9% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 3 | malloc 4.20 s, aligned 3.86 s: aligned 8% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |

Expectations (manifest.sh, finding): 2 of 2 rows match.

- Program: `msvspots safe 2 3 0 20000 ewt`, 5 runs per build and row, alternating; medians of wall time.
- Timing on a shared CI runner is noisy: read these numbers as an indication, and run it on a quiet machine with at least as many cores as processors for a measurement.

Builds:
- `ebr`: `gc-ebr-align (fork PR 39)` (fork:0ef5648c12f055a27adf7f0c2331268ee16b55fd), tree 6f0fe36d1, built by common/build.sh (reused)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (reused)
- `weak0`: `cc-suspects-weakcells~1` (fork:f57e866d8ae6ab2a5e02ea46c17a2ab25d4adc5e), tree 9dd8bc485, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 113; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (10)</summary>

```
main, aligned, procs 2 run 1: SIGSEGV, fault address 0x130, frames: ES_foreachSuspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 3 run 1: SIGSEGV, fault address 0xe0fffffff8, frames: ES_foreachSuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 1: SIGSEGV, fault address 0x224, frames: ES_foreachSuspect < ES_foreachSuspect < ES_clear < Chunk_10
main, malloc, procs 3 run 2: SIGSEGV, fault address 0x33c, frames: ES_foreachSuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 2: SIGSEGV, fault address 0xfffffffffffffff8, frames: ES_foreachSuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 3: SIGSEGV, fault address 0x1b0, frames: ES_foreachSuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, aligned, procs 3 run 3: SIGBUS, fault address 0x18fffffff8, frames: ES_foreachSuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 4: SIGSEGV, fault address 0xd4fffffff8, frames: ES_foreachSuspect < ES_foreachSuspect < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
main, malloc, procs 3 run 5: SIGSEGV, fault address 0xfffffffffffffff8, frames: ES_foreachSuspect < ES_foreachSuspect < ES_clear < Chunk_10
main, aligned, procs 3 run 5: SIGSEGV, fault address 0xfffffffffffffffc, frames: ES_foreachSuspect < ES_foreachSuspect < ES_clear < Chunk_10
```
</details>

