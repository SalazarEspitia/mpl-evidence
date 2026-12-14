### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-14 15:35 UTC, 1590 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (SIGBUS in forwardHHObjptr) | 17.75 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 4 right of 5; 1 wrong | 18.96 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 2 | 5 right of 5 | 19.24 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 19.49 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 2 crashed (SIGSEGV, SIGSEGV in Chunk_7); 3 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 0 right of 5; 3 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x2, SIGBUS); 2 wrong | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 5 right of 5 | 19.35 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 19.45 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in pinObjectInfo x2, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x2, exit 1) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 5 crashed (exit 1, SIGBUS x2, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x2) | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 5 right of 5 | 20.74 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 20.77 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 26.77 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 27.27 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 28.25 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 28.23 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 29.42 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 29.27 s | right | yes |
| group A, debug runtime: main, procs 2 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 32.46 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 31.79 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 31.85 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 19 of 19 rows match.

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01 + fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 6de328e75, built by common/build.sh (fresh)
- `hdr`: `fix-hdr-atomics (fork PR 54, on ad125186b)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01), tree f15f152a0, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (13)</summary>

```
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0xff080000039c, frames: none
group A, release: hdr, procs 4 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0xab9ccf0159f0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 2: SIGBUS, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xaba1233979f0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 2: SIGBUS, fault address 0x24c, frames: none
group A, release: hdr, procs 4 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0xffec4961f9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
group A, release: hdr, procs 4 run 4: SIGBUS, fault address 0xff6600000199, frames: none
group A, release: hdr, procs 8 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
```
</details>

