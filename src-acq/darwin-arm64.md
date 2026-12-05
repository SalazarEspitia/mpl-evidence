### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-05 04:43 UTC, 465 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 0 right of 5; 5 crashed (SIGSEGV, SIGSEGV in make_entangled x4) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: main, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in make_entangled x3, SIGSEGV in HM_foreachPublic, exit 1) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1, SIGSEGV in make_entangled x4) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 30.25 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 75.81 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| group A, debug runtime: main, procs 2 | 0 right of 3; 3 crashed (SIGABRT: Assertion failed: (chunk->magic == CHUNK_MAGIC) x2, SIGABRT: Assertion failed: (isPinned(new_ptr))) | - | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 565; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (13)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0x100000074, frames: none
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x1000, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 3: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x0, frames: HM_foreachPublic < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 4: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0xc00, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x0, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
```
</details>

