### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-29 09:15 UTC, 1500 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 0 right of 5; 4 crashed (SIGSEGV in make_entangled x2, SIGSEGV in Chunk_7, SIGBUS in allocateBlocksWithPurpose); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 5 right of 5 | 21.43 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: main, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in foreachObjptrInObject x2, SIGSEGV in Chunk_7, SIGSEGV in allocateBlocksWithPurpose, exit 1) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 23.56 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in make_entangled x4, SIGSEGV in foreachObjptrInObject) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 33.92 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 37.60 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 40.18 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 3; 1 crashed (SIGSEGV in allocateBlocksWithPurpose) | 107.18 s | right (Linux 20 of 20, macOS 6 of 6) | no: right=all |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 106.23 s | right | yes |
| group A, debug runtime: main, procs 2 | 0 right of 3; 3 crashed (SIGABRT: Assertion failed: (isPinned(new_ptr)), SIGABRT: Assertion failed: (!hasFwdPtr(objptrToPointer(new_ptr, NULL))), SIGABRT: Assertion failed: (chunk->magic == CHUNK_MAGIC)) | - | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 36.72 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 11 of 12 rows match; 1 don't (1 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 41dbc1ad9; p52 = fix-src-acq-window 16033e420 (fork PR 52, on main 41dbc1ad9). ../header-atomics/ runs the same program on the same main.

Builds:
- `p52-1603`: `fix-src-acq-window 16033e420 (fork PR 52, on main 41dbc1ad9)` (fork:16033e4205be0d3e269068fa00f3031da5c55451), tree 83838025b, built by common/build.sh (reused)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 568; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (14)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x1db00000288, frames: foreachObjptrInObject < foreachObjptrInObject < make_entangled < manage_entangled
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0x146e542c0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < _pthread_start
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x1531542c0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < _pthread_start
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0xc35800f5, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 4: SIGBUS, fault address 0x2e6a30340, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x66700000288, frames: foreachObjptrInObject < foreachObjptrInObject < make_entangled < manage_entangled
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0xf7139e100, frames: foreachObjptrInObject < make_entangled < manage_entangled < Chunk_7
control (r in the parent's heap): main, procs 8 run 2: SIGSEGV, fault address 0xa0, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
```
</details>

