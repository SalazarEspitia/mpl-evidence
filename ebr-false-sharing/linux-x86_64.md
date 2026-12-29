### EBR false sharing: EBR's blocks from malloc against 128-byte aligned (wall time)

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 05:06 UTC, 387 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main, procs 2 | malloc 6.65 s, aligned 6.79 s: aligned 2% slower (right runs: 5 and 5 of 5) | - | Quiet 16-core (32-thread) x86-64 Linux: no difference at procs 4, aligned 24% faster at 6, 33% at 8 (procs 2 and 3 not measured); macOS arm64: 20% at procs 4, 14% at 6 | - |
| main, procs 3 | malloc 5.75 s, aligned 5.76 s: aligned 0% slower (right runs: 5 and 5 of 5) | - | Quiet 16-core (32-thread) x86-64 Linux: no difference at procs 4, aligned 24% faster at 6, 33% at 8 (procs 2 and 3 not measured); macOS arm64: 20% at procs 4, 14% at 6 | - |
| main, procs 4 | malloc 5.23 s, aligned 4.94 s: aligned 6% faster (right runs: 5 and 5 of 5) | - | Quiet 16-core (32-thread) x86-64 Linux: no difference at procs 4, aligned 24% faster at 6, 33% at 8 (procs 2 and 3 not measured); macOS arm64: 20% at procs 4, 14% at 6 | - |
| weak cells, procs 2 | malloc 6.46 s, aligned 6.53 s: aligned 1% slower (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | no (soft): text~aligned [0-9]+% faster |
| weak cells, procs 3 | malloc 5.87 s, aligned 5.65 s: aligned 4% faster (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | yes |
| weak cells, procs 4 | malloc 5.07 s, aligned 5.08 s: aligned 0% slower (right runs: 5 and 5 of 5) | - | aligned faster. Quiet 16-core (32-thread) x86-64 Linux: 23% at procs 3, 27% at procs 4 (procs 2 not measured); macOS arm64: about 14% at procs 4 | no (soft): text~aligned [0-9]+% faster |

Expectations (manifest.sh, finding): 1 of 3 rows match; 2 don't (0 on a hard expectation).

- Program: `msvspots safe 2 3 0 20000 ewt`, 5 runs per build and row, alternating; medians of wall time.
- Timing on a shared CI runner is noisy: read these numbers as an indication, and run it on a quiet machine with at least as many cores as processors for a measurement.

Builds:
- `ebr`: `gc-ebr-align 227c5c596 (fork PR 39)` (fork:227c5c596fb4b64c67efc1852200c76812cb766f), tree 682599758, built by common/build.sh (fresh)
- `up-1928`: `upstream main 1928961be` (up:1928961be293dae5ab22f3c00dd9f38a3a93d07c), tree 8d4de033b, built by common/build.sh (fresh)
- `weak0`: `cc-suspects-weakcells~1` (fork:f57e866d8ae6ab2a5e02ea46c17a2ab25d4adc5e), tree 9dd8bc485, built by common/build.sh (fresh)
- `weak`: `cc-suspects-weakcells` (fork:c08f29257f96ddf372c922937de3727da9dfad7d), tree e8ed21380, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 116; each run's in runs.tsv.

