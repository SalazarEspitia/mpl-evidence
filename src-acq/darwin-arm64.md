### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-17 10:02 UTC, 1887 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 0 right of 5; 5 crashed (SIGSEGV in make_entangled x3, SIGSEGV in foreachObjptrInObject, SIGSEGV in HM_foreachPublic) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 5 right of 5 | 27.74 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: main, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in make_entangled x3, exit 1 x2) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 28.16 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x2, SIGSEGV in make_entangled x3) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 36.44 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 3; 1 crashed (SIGSEGV in allocateBlocksWithPurpose) | 83.09 s | right (Linux 20 of 20, macOS 6 of 6) | no: right=all |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 68.07 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 0 right of 3; 3 hung | - | right (Linux 20 of 20, macOS 6 of 6) | no: right=all |
| control (r in the parent's heap): p52, procs 8 | 0 right of 3; 3 hung | - | right | no: right=all |
| group A, debug runtime: main, procs 2 | 0 right of 3; 3 crashed (SIGABRT: Assertion failed: (chunk->magic == CHUNK_MAGIC) x3) | - | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 45.68 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 9 of 12 rows match; 3 don't (3 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 8fc581924 (issue 287 was reported on it); p52 = fix-src-acq-window 26ac51fac (fork PR 52, on upstream main ad125186b). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (reused)
- `p52`: `fix-src-acq-window (fork PR 52, on ad125186b)` (fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 944a80b0c, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 490; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (12)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0x0, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 3: SIGSEGV, fault address 0xc00, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0xc00, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 4: SIGSEGV, fault address 0x5460000028c, frames: foreachObjptrInObject < foreachObjptrInObject < make_entangled < manage_entangled
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xc00, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x0, frames: HM_foreachPublic < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
control (r in the parent's heap): main, procs 4 run 2: SIGSEGV, fault address 0xa0, frames: allocateBlocksWithPurpose < allocateChunkInConcList < make_entangled < manage_entangled
```
</details>

