### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-14 19:13 UTC, 1324 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in forwardHHObjptr) | 16.43 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 2 right of 5; 2 crashed (SIGSEGV in HM_HH_rememberAtLevel, SIGSEGV); 1 wrong | 16.64 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 2 | 5 right of 5 | 16.12 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 16.21 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 3 crashed (SIGSEGV in Chunk_7 x3); 2 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 0 right of 5; 4 crashed (SIGSEGV in Chunk_7 x2, SIGSEGV, SIGSEGV in HM_HH_rememberAtLevel); 1 wrong | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 16.25 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 16.70 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in HM_HH_rememberAtLevel x2, exit 1 x2, SIGSEGV) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in HM_HH_rememberAtLevel x2, SIGSEGV, exit 1, SIGSEGV in Chunk_7) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 3 right of 5; 2 wrong | 17.96 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 18.19 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 19.50 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 20.32 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 20.97 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 21.80 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 23.15 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 23.28 s | right | yes |
| group A, debug runtime: main, procs 2 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 20.78 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 19.87 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 18 of 19 rows match; 1 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01 + fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 6de328e75, built by common/build.sh (fresh)
- `hdr`: `fix-hdr-atomics (fork PR 54, on ad125186b)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01), tree f15f152a0, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 139; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (15)</summary>

```
group A, release: hdr, procs 4 run 1: SIGSEGV, fault address 0x7d14d69a39e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x1800, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 2 run 2: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x7f51e81cc9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: hdr, procs 4 run 2: SIGSEGV, fault address 0x1d9, frames: none
group A, release: hdr, procs 8 run 2: SIGSEGV, fault address 0xdd, frames: none
group A, release: main, procs 2 run 3: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x71e37a94d9e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
group A, release: hdr, procs 4 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 4 run 4: SIGSEGV, fault address 0x7e026c8e09e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 4: SIGSEGV, fault address 0x7fcee10889e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x78d1f6a129e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
group A, release: hdr, procs 8 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
```
</details>

