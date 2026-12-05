### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 03:24 UTC, 324 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 2 right of 5; 1 crashed (SIGSEGV in Chunk_7); 2 wrong | 12.39 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: main, procs 4 | 0 right of 5; 4 crashed (SIGSEGV in make_entangled, SIGSEGV in Chunk_7, SIGSEGV, exit 1); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (SIGSEGV in Chunk_7, SIGSEGV in HM_HH_rememberAtLevel x3); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 14.62 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 16.17 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| group A, debug runtime: main, procs 2 | 1 right of 3; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | 13.91 s | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 128; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0x72785d9bf9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 4 run 1: SIGSEGV, fault address (nil), frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x7419d13f99e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x7d93d5f9a9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x17d, frames: none
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
```
</details>

