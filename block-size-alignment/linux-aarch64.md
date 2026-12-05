### Blocks aligned to the block size (upstream PR 251): before and after the merge, and main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 15:01 UTC, 20 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| block-size 32K, before, procs 1 | 1 right of 2; 1 crashed (SIGSEGV in Assignable_writeBarrier) | 0.00 s | right on Linux (5 of 5); macOS: most runs crash | - |
| block-size 32K, before, procs 4 | 0 right of 2; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | - | Linux x86-64: crashes (0 of 5 right at each size); macOS: most runs crash | - |
| block-size 64K, before, procs 1 | 0 right of 2; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | - | right on Linux (5 of 5); macOS: most runs crash | - |
| block-size 64K, before, procs 4 | 0 right of 2; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | - | Linux x86-64: crashes (0 of 5 right at each size); macOS: most runs crash | - |
| block-size 128K, before, procs 1 | 0 right of 2; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | - | right on Linux (5 of 5); macOS: most runs crash | - |
| block-size 128K, before, procs 4 | 0 right of 2; 2 crashed (SIGSEGV in Assignable_writeBarrier x2) | - | Linux x86-64: crashes (0 of 5 right at each size); macOS: most runs crash | - |
| block-size 48K, before | exit 134 (signal): alloc-chunk must be a multiple of the block-size (49152) | - | refused only by an unrelated check (alloc-blocks-min-size), or accepted | - |
| block-size 32K, after, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 32K, after, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 64K, after, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 64K, after, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 128K, after, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 128K, after, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 48K, after | refused as not a power of two (exit 134) | - | refused as not a power of two | yes |
| block-size 32K, main, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 32K, main, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 64K, main, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 64K, main, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 128K, main, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 128K, main, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 48K, main | refused as not a power of two (exit 134) | - | refused as not a power of two | yes |

Expectations (manifest.sh, guard): 14 of 14 rows match.

- `trivial x` at `@mpl procs P block-size B`, 2 runs per row. Right: exit 0 and the argument printed. 48K: one run per side; the row says how the runtime answered.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-2543`: `upstream main 254325b59 (PR 251's merge; before PR 255)` (up:254325b5946f609f76458f0d9509a3206e0521cd), tree b577879ec, built by common/build.sh (fresh)
- `up-f541`: `upstream main f541b82d5 (PR 245's merge; before PR 251)` (up:f541b82d53a2cd498288fcbd0f30a18d6acf3bc5), tree 2af54e920, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 3; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (11)</summary>

```
block-size 32K, before, procs 1 run 1: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 32K, before, procs 4 run 1: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 32K, before, procs 4 run 2: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 64K, before, procs 1 run 1: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 64K, before, procs 1 run 2: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 64K, before, procs 4 run 1: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 64K, before, procs 4 run 2: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 128K, before, procs 1 run 1: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 128K, before, procs 1 run 2: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 128K, before, procs 4 run 1: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
block-size 128K, before, procs 4 run 2: SIGSEGV, fault address (nil), frames: Assignable_writeBarrier < Chunk_51 < MLton_threadFunc < MLton_main
```
</details>

