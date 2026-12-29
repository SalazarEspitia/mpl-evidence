### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 05:17 UTC, 1000 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in forwardHHObjptr) | 12.39 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Chunk_7) | 13.04 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 2 | 5 right of 5 | 12.97 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 12.97 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 1 crashed (SIGSEGV); 4 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 0 right of 5; 2 crashed (SIGSEGV in HM_HH_rememberAtLevel x2); 3 wrong | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 13.04 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 13.51 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (exit 1 x2, SIGSEGV in HM_HH_rememberAtLevel x2); 1 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (exit 1 x4, SIGSEGV in HM_HH_rememberAtLevel) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 3 right of 5; 2 wrong | 14.06 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 14.08 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 12.37 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 12.08 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 12.62 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 13.43 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 14.17 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 14.66 s | right | yes |
| group A, debug runtime: main, procs 2 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 12.99 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 12.80 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 12.73 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 18 of 19 rows match; 1 don't (0 on a hard expectation).

- Builds: main = upstream 41dbc1ad9; hdr = fix-hdr-atomics 74b860c55 (fork PR 54, eight commits on 41dbc1ad9); hdr52 = it merged with fork PR 52's head 16033e420. The program is ../src-acq/srcacq.sml.

Builds:
- `hdr-74b8`: `fix-hdr-atomics 74b860c55 (fork PR 54, rebased onto main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87), tree 2362126c5, built by common/build.sh (fresh)
- `hdr52-1603`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52, on main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87 + fork:16033e4205be0d3e269068fa00f3031da5c55451), tree b31a24e49, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 163; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
group A, release: hdr, procs 2 run 1: SIGSEGV, fault address 0x7f2a7a3bf9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
group A, release: hdr, procs 4 run 1: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 4: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: hdr, procs 4 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0xb5, frames: none
```
</details>

