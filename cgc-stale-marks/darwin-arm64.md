### A concurrent collection unmarks exactly what it marked (upstream PR 246): before and after the merge, and main

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-05 14:06 UTC, 322 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| mutate, before, procs 3, cc-seq-threshold-ratio 2 | 0 right of 5; 5 crashed (SIGBUS in Chunk_1, SIGSEGV in Chunk_1 x4) | - | wrong or crashed in most runs (macOS procs 4: 2 of 8 right, and 0 of 6; Linux, PR 258's heads: 0 of 8 right) | yes |
| mutate, after, procs 3, cc-seq-threshold-ratio 2 | 5 right of 5 | 24.98 s | right in every run (macOS 8 of 8 at procs 4 and 2; Linux 8 of 8) | yes |
| mutate, main, procs 3, cc-seq-threshold-ratio 2 | 5 right of 5 | 23.98 s | right in every run (macOS 8 of 8 at procs 4 and 2; Linux 8 of 8) | yes |
| cgc-stale-marks, before, procs 3 | 0 right of 10; 10 crashed (SIGSEGV in Chunk_5 x7, SIGSEGV in Parallel_run x2, SIGSEGV in MLton_threadFunc) | - | crashes (macOS: 13 of 13, SIGSEGV; Linux, on the main before PR 258: 0, 4 and 1 of 5 right) | yes |
| cgc-stale-marks, after, procs 3 | 10 right of 10 | 0.22 s | right in every run | yes |
| cgc-stale-marks, main, procs 3 | 10 right of 10 | 0.22 s | right in every run | yes |

Expectations (manifest.sh, guard): 6 of 6 rows match.

- mutate: `mutate` (30,000,000 random updates of a 100,000-entry table of lists) at `@mpl procs 3 cc-seq-threshold-ratio 2`, 5 runs per side. Right: exit 0 and `procs 3 1099149`.
- cgc: `cgc-stale-marks` (300 rounds) at `@mpl procs 3`, 10 runs per side. Right: exit 0 and `cgc-stale-marks: ok` (the parallel result equals the sequential one).

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-6384`: `upstream main 6384f3815 (PR 246's merge; before PR 247)` (up:6384f3815806725f8a2683db253dc8264e9a0661), tree 228ec6b9c, built by common/build.sh (reused)
- `up-ddb5`: `upstream main ddb5b5c08 (PR 259's merge; before PR 246)` (up:ddb5b5c08ec0115eddc66a3bfe202469d19f9a5c), tree 8653a8057, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 285; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (15)</summary>

```
mutate, before, procs 3, cc-seq-threshold-ratio 2 run 1: SIGBUS, fault address 0x2100000009, frames: Chunk_1 < MLton_threadFunc < MLton_main < start
mutate, before, procs 3, cc-seq-threshold-ratio 2 run 2: SIGSEGV, fault address 0xcf, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
mutate, before, procs 3, cc-seq-threshold-ratio 2 run 3: SIGSEGV, fault address 0x1136723, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
mutate, before, procs 3, cc-seq-threshold-ratio 2 run 4: SIGSEGV, fault address 0x10193442e, frames: Chunk_1 < MLton_threadFunc < MLton_main < start
mutate, before, procs 3, cc-seq-threshold-ratio 2 run 5: SIGSEGV, fault address 0xcf, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
cgc-stale-marks, before, procs 3 run 1: SIGSEGV, fault address 0xc9, frames: Chunk_5 < MLton_threadFunc < MLton_main < start
cgc-stale-marks, before, procs 3 run 2: SIGSEGV, fault address 0xd5, frames: Chunk_5 < Parallel_run < MLton_threadFunc < _pthread_start
cgc-stale-marks, before, procs 3 run 3: SIGSEGV, fault address 0x2d, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
cgc-stale-marks, before, procs 3 run 4: SIGSEGV, fault address 0x61, frames: Chunk_5 < Parallel_run < MLton_threadFunc < _pthread_start
cgc-stale-marks, before, procs 3 run 5: SIGSEGV, fault address 0xfffffffffffffff1, frames: MLton_threadFunc < MLton_threadFunc < MLton_main < start
cgc-stale-marks, before, procs 3 run 6: SIGSEGV, fault address 0x800000c9, frames: Chunk_5 < Parallel_run < MLton_threadFunc < _pthread_start
cgc-stale-marks, before, procs 3 run 7: SIGSEGV, fault address 0x1, frames: Chunk_5 < Parallel_run < MLton_threadFunc < _pthread_start
cgc-stale-marks, before, procs 3 run 8: SIGSEGV, fault address 0xfffffffffffffff0, frames: Parallel_run < Parallel_run < MLton_threadFunc < _pthread_start
cgc-stale-marks, before, procs 3 run 9: SIGSEGV, fault address 0xb, frames: Chunk_5 < MLton_threadFunc < MLton_main < start
cgc-stale-marks, before, procs 3 run 10: SIGSEGV, fault address 0xfffffffffffffff1, frames: Chunk_5 < MLton_threadFunc < MLton_main < start
```
</details>

