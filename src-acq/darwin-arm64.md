### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-23 03:53 UTC, 1461 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 1 right of 5; 4 crashed (SIGSEGV in make_entangled x3, SIGSEGV in HM_foreachPublic) | 17.47 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 5 right of 5 | 19.23 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: main, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in make_entangled x3, SIGSEGV in LGC_markAndScan, exit 1) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 21.08 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in make_entangled x4, SIGSEGV in HM_HHC_collectLocal) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 33.62 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 3; 1 crashed (SIGBUS in allocateBlocksWithPurpose) | 34.52 s | right (Linux 20 of 20, macOS 6 of 6) | no: right=all |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 42.12 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 102.28 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 2 right of 3; 1 hung | 102.40 s | right | no: right=all |
| group A, debug runtime: main, procs 2 | 0 right of 3; 3 crashed (SIGABRT: Assertion failed: (chunk->magic == CHUNK_MAGIC), SIGABRT: Assertion failed: (pinType(header) == PIN_ANY), SIGABRT: Assertion failed: (isPinned(new_ptr))) | - | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 32.28 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 10 of 12 rows match; 2 don't (2 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 8fc581924 (issue 287 was reported on it); p52 = fix-src-acq-window 26ac51fac (fork PR 52, on upstream main ad125186b). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (reused)
- `p52`: `fix-src-acq-window (fork PR 52, on ad125186b)` (fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 944a80b0c, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 565; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (14)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0xc00, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x40000000, frames: HM_HHC_collectLocal < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
group A, release: main, procs 2 run 3: SIGSEGV, fault address 0x0, frames: HM_foreachPublic < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x8, frames: LGC_markAndScan < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x800, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
control (r in the parent's heap): main, procs 4 run 3: SIGBUS, fault address 0x21cc000f5, frames: allocateBlocksWithPurpose < HM_HH_extend < HM_ensureHierarchicalHeapAssurances < GC_collect
```
</details>

