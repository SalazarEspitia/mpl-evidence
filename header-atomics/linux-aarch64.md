### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-29 05:01 UTC, 1671 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Chunk_7) | 19.96 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 20.71 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 21.76 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 21.30 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 2 crashed (SIGSEGV in Chunk_7, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0); 3 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 0 right of 5; 5 crashed (exit 1 x2, SIGSEGV in Chunk_7 x2, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 21.02 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 21.64 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x3, SIGSEGV in make_entangled, SIGSEGV in pinObjectInfo) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (exit 1 x2, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x3) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 5 right of 5 | 23.00 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 23.22 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 29.36 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 29.23 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 28.85 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 30.02 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 30.16 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 30.71 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 34.63 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 34.97 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 34.74 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 18 of 19 rows match; 1 don't (0 on a hard expectation).

- Builds: main = upstream 41dbc1ad9; hdr = fix-hdr-atomics 74b860c55 (fork PR 54, eight commits on 41dbc1ad9); hdr52 = it merged with fork PR 52's head 16033e420. The program is ../src-acq/srcacq.sml.

Builds:
- `hdr-74b8`: `fix-hdr-atomics 74b860c55 (fork PR 54, rebased onto main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87), tree 2362126c5, built by common/build.sh (fresh)
- `hdr52-1603`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52, on main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87 + fork:16033e4205be0d3e269068fa00f3031da5c55451), tree b31a24e49, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 164; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (11)</summary>

```
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0xff93700d99e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0xfffe624ff9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: hdr, procs 4 run 2: SIGSEGV, fault address 0xff40f51149e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xfa000001ac, frames: make_entangled < foreachObjptrInObject.constprop.0.isra.0 < make_entangled < manage_entangled
group A, release: hdr, procs 8 run 2: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 4 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 4 run 5: SIGSEGV, fault address 0xff2168b349e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0xab3145139a90, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
```
</details>

