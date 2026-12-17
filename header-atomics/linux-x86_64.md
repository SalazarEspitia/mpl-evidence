### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-17 07:23 UTC, 911 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in forwardHHObjptr x2) | 11.76 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in HM_HH_rememberAtLevel) | 12.39 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 2 | 5 right of 5 | 12.87 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 13.08 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 2 crashed (SIGSEGV x2); 3 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 1 right of 5; 2 crashed (SIGSEGV in Chunk_7 x2); 2 wrong | 12.00 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 12.47 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 12.22 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in Chunk_7, SIGSEGV in HM_HH_rememberAtLevel x3, SIGSEGV in make_entangled) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in foreachObjptrInObject.constprop.0.isra.0, exit 1 x2, SIGSEGV in HM_HH_rememberAtLevel x2) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 3 right of 5; 2 wrong | 12.26 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 11.91 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 9.89 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 10.00 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 10.36 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 11.38 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 10.92 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 11.90 s | right | yes |
| group A, debug runtime: main, procs 2 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 9.38 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 12.04 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 11.40 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 18 of 19 rows match; 1 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01 + fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 6de328e75, built by common/build.sh (fresh)
- `hdr`: `fix-hdr-atomics (fork PR 54, on ad125186b)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01), tree f15f152a0, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (15)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x79ee42b799e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: hdr, procs 8 run 1: SIGSEGV, fault address (nil), frames: foreachObjptrInObject.constprop.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: hdr, procs 4 run 2: SIGSEGV, fault address 0x79af7a1969e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x8, frames: none
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 2 run 4: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x7cc6000000ad, frames: none
group A, release: hdr, procs 4 run 4: SIGSEGV, fault address 0x7dd6f95a19e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x1e700000088, frames: make_entangled < foreachObjptrInObject.constprop.0.isra.0 < make_entangled < manage_entangled
group A, release: hdr, procs 8 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
```
</details>

