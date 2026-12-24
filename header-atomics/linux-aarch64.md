### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-24 03:26 UTC, 1296 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (exit 1) | 16.56 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 16.59 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 16.80 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 16.61 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 2 right of 5; 1 crashed (SIGSEGV in pinObjectInfo); 2 wrong | 16.45 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 1 right of 5; 1 crashed (exit 1); 3 wrong | 17.43 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 16.54 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 16.71 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x2, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x2, SIGBUS) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (exit 1 x3, SIGSEGV in make_entangled, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 5 right of 5 | 17.27 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 17.57 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 23.20 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 23.27 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 22.98 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 23.94 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 24.83 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 24.48 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 17.96 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 18.12 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 17.81 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 18 of 19 rows match; 1 don't (0 on a hard expectation).

- Builds: main = upstream 41dbc1ad9; hdr = fix-hdr-atomics 74b860c55 (fork PR 54, eight commits on 41dbc1ad9); hdr52 = it merged with fork PR 52's head a925ba3fe. The program is ../src-acq/srcacq.sml.

Builds:
- `hdr-74b8`: `fix-hdr-atomics 74b860c55 (fork PR 54, rebased onto main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87), tree 2362126c5, built by common/build.sh (fresh)
- `hdr52-74b8`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52, on main 41dbc1ad9)` (fork:74b860c55917d58c88bfb944c33c04e0ebf5ae87 + fork:a925ba3fe24d1aea7a699d293d681a1b4a5da251), tree f94ee8440, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (6)</summary>

```
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0xabaa37893a90, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 3: SIGSEGV, fault address (nil), frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 4: SIGBUS, fault address 0xdd, frames: none
group A, release: hdr, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
```
</details>

