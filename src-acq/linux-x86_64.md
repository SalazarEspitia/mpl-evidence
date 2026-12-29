### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-x86_64` (Linux 7.0.0-1021-aws x86_64, 4 cores), 2026-12-29 05:21 UTC, 1422 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in forwardHHObjptr, SIGSEGV in Assignable_writeBarrier, SIGSEGV in HM_HH_rememberAtLevel) | 22.81 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 5 right of 5 | 24.11 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 2 | 5 right of 5 | 24.33 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 1 right of 5; 3 crashed (SIGSEGV in forwardHHObjptr, exit 1, SIGSEGV in Chunk_7); 1 wrong | 21.95 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 22.07 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 4 | 5 right of 5 | 22.19 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (exit 1 x2, SIGSEGV in make_entangled, SIGSEGV in Chunk_7); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 22.09 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 8 | 5 right of 5 | 22.81 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 17.31 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 18.10 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 19.84 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 20.94 s | right | yes |
| group A, debug runtime: main, procs 2 | 0 right of 3; 3 crashed (SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed. x2, SIGABRT: Assertion !hasFwdPtr(objptrToPointer(new_ptr, NULL)) failed.) | - | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 46.92 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 15 of 15 rows match.

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 41dbc1ad9; p52 = fix-src-acq-window 16033e420 (fork PR 52, on main 41dbc1ad9). ../header-atomics/ runs the same program on the same main.

Builds:
- `p52-1603`: `fix-src-acq-window 16033e420 (fork PR 52, on main 41dbc1ad9)` (fork:16033e4205be0d3e269068fa00f3031da5c55451), tree 83838025b, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x3c9, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 2 run 3: SIGSEGV, fault address 0xdd, frames: Assignable_writeBarrier < Chunk_7 < Parallel_run < MLton_threadFunc
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x290000001ac, frames: make_entangled < foreachObjptrInObject.constprop.0.isra.0 < make_entangled < manage_entangled
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x7fa2f11ca9e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x7f45d9cf49e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
```
</details>

