### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 14:04 UTC, 954 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 5 right of 5 | 12.24 s | fails some runs (287's window) | no (soft): bad>=1 |
| group A, release: hdr, procs 2 | 3 right of 5; 1 crashed (exit 1); 1 wrong | 12.42 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 2 | 4 right of 5; 1 wrong | 12.90 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 12.69 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 2 crashed (SIGSEGV in HM_HH_rememberAtLevel x2); 3 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 1 right of 5; 2 crashed (exit 1 x2); 2 wrong | 13.32 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 3 right of 5; 2 wrong | 12.47 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 12.94 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (SIGSEGV in Chunk_7 x2, SIGSEGV in HM_HH_rememberAtLevel x2); 1 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (SIGSEGV x2, exit 1 x2, SIGSEGV in HM_HH_rememberAtLevel) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 2 right of 5; 3 wrong | 13.33 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 13.89 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 14.33 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 14.78 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 14.92 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 15.55 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 16.46 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 16.80 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 12.86 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 11.66 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 12.80 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 15 of 19 rows match; 4 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01 + fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 6de328e75, built by common/build.sh (fresh)
- `hdr`: `fix-hdr-atomics (fork PR 54, on ad125186b)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01), tree f15f152a0, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 168; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (9)</summary>

```
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x7f62d9ada9e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
group A, release: hdr, procs 8 run 1: SIGSEGV, fault address 0x175, frames: none
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 3: SIGSEGV, fault address 0x7faaa8200000, frames: none
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x800, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x7db761b979e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: hdr, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
```
</details>

