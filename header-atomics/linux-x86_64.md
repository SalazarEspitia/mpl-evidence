### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 06:34 UTC, 1217 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in forwardHHObjptr) | 16.38 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in HM_HH_rememberAtLevel) | 16.66 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 2 | 5 right of 5 | 16.79 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 16.57 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 3 crashed (SIGSEGV in Chunk_7, SIGSEGV in HM_HH_rememberAtLevel, SIGSEGV in forwardHHObjptr); 2 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in forwardHHObjptr, SIGSEGV in Chunk_7 x2, SIGSEGV x2) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 15.46 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 15.77 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x2, SIGSEGV in HM_HH_rememberAtLevel x3) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in Chunk_7 x3, SIGSEGV in HM_HH_rememberAtLevel x2) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 2 right of 5; 3 wrong | 17.11 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 17.18 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 20.91 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 20.11 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 21.12 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 22.40 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 23.05 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 24.27 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 19.75 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 19.45 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 17.84 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 18 of 19 rows match; 1 don't (0 on a hard expectation).

- Builds: main = upstream 41dbc1ad9; hdr = fix-hdr-atomics 74b860c55 (fork PR 54, eight commits on 41dbc1ad9); hdr52 = it merged with fork PR 52's head 16033e420. The program is ../src-acq/srcacq.sml.

Builds:
- `hdr-74b8`: `fix-hdr-atomics 74b860c55 (fork PR 54, rebased onto main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87), tree 2362126c5, built by common/build.sh (fresh)
- `hdr52-1603`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52, on main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87 + fork:16033e4205be0d3e269068fa00f3031da5c55451), tree b31a24e49, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 147; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (18)</summary>

```
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x7f80f91a19e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
group A, release: hdr, procs 4 run 1: SIGSEGV, fault address 0x147, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: hdr, procs 8 run 1: SIGSEGV, fault address 0x7f0f544e19e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
group A, release: hdr, procs 4 run 2: SIGSEGV, fault address 0x7ff3e53ae9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x1800, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 2: SIGSEGV, fault address 0x7f89f43869e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 4 run 3: SIGSEGV, fault address 0x7f0e00000243, frames: none
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 3: SIGSEGV, fault address 0x7fdfc27999e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
group A, release: hdr, procs 2 run 4: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 4 run 4: SIGSEGV, fault address 0x23, frames: none
group A, release: hdr, procs 8 run 4: SIGSEGV, fault address 0x1800, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x2e2, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: hdr, procs 4 run 5: SIGSEGV, fault address 0x7f594a9ac9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
```
</details>

