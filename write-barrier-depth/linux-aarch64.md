### Write barrier: an unpin depth deeper than the writing thread (upstream main)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-11-29 00:59 UTC, 308 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| wb217, debug runtime | 0 right of 3; 3 crashed (SIGABRT: Assertion depth <= thread->currentDepth failed. x3) | - | every run stops on the assertion `depth <= thread->currentDepth` (macOS arm64: 3 of 3) | yes |
| wb217b nowrite, release (control) | 5 right of 5 | 1.67 s | all right (macOS arm64: 5 of 5) | yes |
| wb217b write, release | 0 right of 5; 3 crashed (SIGSEGV in Chunk_125 x3); 2 hung | - | crashes or hangs (macOS arm64: 5 of 5 SIGSEGV) | yes |
| lost work: forkleftgc, release (the left branch collects) | 0 right of 3; 3 hung | - | hangs (the join never comes) or crashes: macOS 13 of 13 (12 hung, 1 SIGSEGV), Linux 5 of 5 hung | yes |
| lost work: forkrightgc, release (the right branch collects) | 3 right of 3 | 1.63 s | all right (macOS 13 of 13, Linux 3 of 3) | yes |
| lost work: forkpure, release (no collection in the fork) | 3 right of 3 | 0.53 s | all right (macOS 13 of 13, Linux 3 of 3) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- procs 4. The programs need one particular steal (task W must run beside task T); runs that printed a timeout instead, so did not reach the situation: 0.
- lost work: phases 1-2 of wb217b with the write, then one fork whose branches spin 1.5 s with Time.now (it allocates, so that branch's processor collects) or count (no allocation); 3 runs each, limit 20 s. Right: the program reaches its end.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 45; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (3)</summary>

```
wb217b write, release run 1: SIGSEGV, fault address 0x8, frames: Chunk_125 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
wb217b write, release run 2: SIGSEGV, fault address 0x8, frames: Chunk_125 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
wb217b write, release run 3: SIGSEGV, fault address 0x8, frames: Chunk_125 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
```
</details>

