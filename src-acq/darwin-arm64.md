### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-06 05:28 UTC, 1160 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in LGC_markAndScan, SIGSEGV in forwardHHObjptr, SIGSEGV in HM_foreachPublic) | 13.55 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 5 right of 5 | 13.77 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: main, procs 4 | 0 right of 5; 4 crashed (SIGSEGV in make_entangled, exit 1, SIGSEGV in phaseLoop, SIGBUS); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 16.55 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in make_entangled x3, SIGBUS in make_entangled, SIGSEGV in foreachObjptrInObject) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 37.08 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 25.01 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 27.56 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 64.60 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 78.31 s | right | yes |
| group A, debug runtime: main, procs 2 | 0 right of 3; 3 crashed (SIGABRT: Assertion failed: (!hasFwdPtr(objptrToPointer(new_ptr, NULL))), SIGABRT: Assertion failed: (chunk->magic == CHUNK_MAGIC) x2) | - | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 24.04 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 12 of 12 rows match.

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 8fc581924 (issue 287 was reported on it); p52 = fix-src-acq-window 26ac51fac (fork PR 52, on upstream main ad125186b). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (reused)
- `p52`: `fix-src-acq-window (fork PR 52, on ad125186b)` (fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 944a80b0c, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 565; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (11)</summary>

```
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0x0, frames: LGC_markAndScan < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x1400, frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xc00, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 3: SIGBUS, fault address 0x104f3d656, frames: make_entangled < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 4: SIGSEGV, fault address 0x2a7, frames: forwardHHObjptr < foreachObjptrInObject < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x8, frames: phaseLoop < phaseLoop < LGC_markAndScan < HM_HHC_collectLocal
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x2e600000288, frames: foreachObjptrInObject < foreachObjptrInObject < make_entangled < manage_entangled
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x0, frames: HM_foreachPublic < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 5: SIGBUS, fault address 0x6a0000006a, frames: none
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
```
</details>

