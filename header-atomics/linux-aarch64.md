### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-14 18:38 UTC, 1241 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (SIGBUS in forwardHHObjptr) | 14.62 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 15.10 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 14.87 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 15.27 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 1 right of 5; 1 crashed (SIGSEGV in Chunk_7); 3 wrong | 14.72 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGBUS in forwardHHObjptr, SIGSEGV, SIGSEGV in Chunk_7, SIGSEGV in make_entangled) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 15.36 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 15.63 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x2, SIGBUS, SIGSEGV, SIGSEGV in Chunk_7) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 4 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x3, exit 1); 1 wrong | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 5 right of 5 | 16.21 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 16.69 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 21.11 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 21.84 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 21.50 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 23.06 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 22.78 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 22.05 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 18.41 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 18.36 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 18.27 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 18 of 19 rows match; 1 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01 + fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 6de328e75, built by common/build.sh (fresh)
- `hdr`: `fix-hdr-atomics (fork PR 54, on ad125186b)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01), tree f15f152a0, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (12)</summary>

```
group A, release: hdr, procs 4 run 1: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 1: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 4 run 2: SIGBUS, fault address 0xb5, frames: forwardHHObjptr < __kernel_rt_sigreturn < foreachObjptrInObject.constprop.0.isra.0 < HM_HH_updateValues
group A, release: hdr, procs 8 run 2: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 3: SIGBUS, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: hdr, procs 4 run 3: SIGSEGV, fault address (nil), frames: none
group A, release: hdr, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 4 run 4: SIGSEGV, fault address 0xff9f49e699e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xdd, frames: none
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0xffb37ba4d9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
group A, release: hdr, procs 4 run 5: SIGSEGV, fault address (nil), frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0xffed6ded09e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
```
</details>

