### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-29 06:36 UTC, 1240 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 5 right of 5 | 16.11 s | fails some runs (287's window) | no (soft): bad>=1 |
| group A, release: hdr, procs 2 | 5 right of 5 | 16.32 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 16.12 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 16.20 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 5 crashed (exit 1 x3, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGSEGV in Chunk_7) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 0 right of 5; 2 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGSEGV in Chunk_7); 3 wrong | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 16.62 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 16.48 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGBUS, SIGSEGV in Chunk_7, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x3) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGSEGV, SIGSEGV in Chunk_7, exit 1, SIGBUS) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 5 right of 5 | 17.13 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 17.26 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 22.84 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 23.18 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 22.84 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 23.93 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 23.75 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 23.86 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 18.69 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 18.18 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 18.13 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 17 of 19 rows match; 2 don't (0 on a hard expectation).

- Builds: main = upstream 41dbc1ad9; hdr = fix-hdr-atomics 74b860c55 (fork PR 54, eight commits on 41dbc1ad9); hdr52 = it merged with fork PR 52's head 16033e420. The program is ../src-acq/srcacq.sml.

Builds:
- `hdr-74b8`: `fix-hdr-atomics 74b860c55 (fork PR 54, rebased onto main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87), tree 2362126c5, built by common/build.sh (fresh)
- `hdr52-1603`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52, on main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87 + fork:16033e4205be0d3e269068fa00f3031da5c55451), tree b31a24e49, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 145; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (12)</summary>

```
group A, release: main, procs 8 run 1: SIGBUS, fault address 0x16a0000016a, frames: none
group A, release: hdr, procs 8 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 4 run 2: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xff7aefa7d9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: hdr, procs 8 run 2: SIGSEGV, fault address 0x17, frames: none
group A, release: hdr, procs 4 run 3: SIGSEGV, fault address 0xffdbfa56a9e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 3: SIGSEGV, fault address 0xffe7fcaae9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x1800, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0xffb4cf93f9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
```
</details>

