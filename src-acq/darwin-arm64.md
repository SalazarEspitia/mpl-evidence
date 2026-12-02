### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-02 00:33 UTC, 587 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 0 right of 5; 5 crashed (SIGSEGV in make_entangled x5) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: main, procs 4 | 0 right of 5; 4 crashed (SIGSEGV in make_entangled x4); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGBUS in foreachObjptrInObject, SIGSEGV in make_entangled x3, SIGSEGV in Chunk_7) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 35.05 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): main, procs 8 | 1 right of 3; 2 hung | 90.23 s | right (Linux 20 of 20, macOS 6 of 6) | no: right=all |
| group A, debug runtime: main, procs 2 | 0 right of 3; 3 crashed (SIGABRT: Assertion failed: (chunk->magic == CHUNK_MAGIC) x2, SIGABRT: Assertion failed: (0 == chunk->numSuspects)) | - | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |

Expectations (manifest.sh, finding): 5 of 6 rows match; 1 don't (1 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 482; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (14)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 1: SIGBUS, fault address 0x1b027474c0, frames: foreachObjptrInObject < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xc00, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 3: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 2 run 4: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x149e602c0, frames: Chunk_7 < MLton_threadFunc < MLton_main < start
```
</details>

