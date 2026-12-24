### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-24 03:17 UTC, 1102 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in markAndAdd, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0) | 16.38 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 5 right of 5 | 16.39 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 2 | 5 right of 5 | 16.29 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 3 crashed (SIGSEGV in Chunk_7 x3); 2 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 15.95 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 4 | 5 right of 5 | 16.97 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in pinObjectInfo x2, exit 1, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGSEGV in Chunk_7) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 17.46 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 8 | 5 right of 5 | 17.37 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 23.21 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 23.13 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 23.72 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 24.26 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 3; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 18.51 s | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 18.26 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 15 of 15 rows match.

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 41dbc1ad9; p52 = fix-src-acq-window a925ba3fe (fork PR 52, main 41dbc1ad9 merged in). ../header-atomics/ runs the same program on the same main.

Builds:
- `p52-a925`: `fix-src-acq-window a925ba3fe (fork PR 52, main 41dbc1ad9 merged in)` (fork:a925ba3fe24d1aea7a699d293d681a1b4a5da251), tree 0c5785df7, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (9)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0xffc001000008, frames: markAndAdd < LGC_markAndScan < HM_foreachPrivate < HM_HHC_collectLocal
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0xab0f2bcbba90, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0xff3d72dab9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xab8ea0b3ba90, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0xff4f4267e9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: main, procs 2 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0xff7c524f79e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0xffef6cf729e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
```
</details>

