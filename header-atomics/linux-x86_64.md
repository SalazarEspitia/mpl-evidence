### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-14 17:45 UTC, 950 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 5 right of 5 | 12.26 s | fails some runs (287's window) | no (soft): bad>=1 |
| group A, release: hdr, procs 2 | 3 right of 5; 1 crashed (exit 1); 1 wrong | 12.60 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 2 | 5 right of 5 | 12.56 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 12.26 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 1 right of 5; 1 crashed (SIGSEGV in Chunk_7); 3 wrong | 12.97 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 2 right of 5; 2 crashed (SIGSEGV in Chunk_7, SIGSEGV); 1 wrong | 13.00 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 12.24 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 11.92 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (SIGSEGV in Chunk_7 x2, SIGSEGV in HM_HH_rememberAtLevel, SIGSEGV in make_entangled); 1 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (exit 1 x4, SIGSEGV in HM_HH_rememberAtLevel) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 2 right of 5; 3 wrong | 12.93 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 12.77 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 14.09 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 14.62 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 15.05 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 15.08 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 15.81 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 16.36 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 12.97 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 13.03 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 1 right of 2; 1 crashed (exit 1) | 12.86 s | right (x86-64: a wrong run, as in release) | no (soft): right=all |

Expectations (manifest.sh, finding): 16 of 19 rows match; 3 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01 + fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 6de328e75, built by common/build.sh (fresh)
- `hdr`: `fix-hdr-atomics (fork PR 54, on ad125186b)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01), tree f15f152a0, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 145; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
group A, release: hdr, procs 4 run 1: SIGSEGV, fault address 0x7ca1ffc319e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x70a8c62e89e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x776de099c9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x12f8000001ac, frames: make_entangled < foreachObjptrInObject.constprop.0.isra.0 < make_entangled < manage_entangled
group A, release: hdr, procs 4 run 5: SIGSEGV, fault address 0x147, frames: none
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x150600000b2a, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: hdr, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
```
</details>

