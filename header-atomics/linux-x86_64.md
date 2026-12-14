### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-14 15:07 UTC, 937 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in forwardHHObjptr) | 12.70 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in Chunk_7) | 12.72 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 2 | 5 right of 5 | 12.52 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 12.33 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 4 crashed (exit 1, SIGSEGV in Chunk_7, SIGSEGV x2); 1 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 2 right of 5; 1 crashed (SIGSEGV); 2 wrong | 12.56 s | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 4 | 4 right of 5; 1 wrong | 12.91 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 12.57 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (SIGSEGV in pinObjectInfo, exit 1, SIGSEGV in HM_HH_rememberAtLevel x2); 1 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 0 right of 5; 4 crashed (exit 1 x2, SIGSEGV in localFreeBlocks, SIGSEGV); 1 wrong | - | fails some runs, as main (the branch doesn't touch the window) | yes |
| group A, release: hdr52, procs 8 | 3 right of 5; 2 wrong | 12.63 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | no (soft): right=all |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 12.50 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 11.32 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 11.58 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 12.80 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 12.64 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 12.82 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 13.99 s | right | yes |
| group A, debug runtime: main, procs 2 | 1 right of 2; 1 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed.) | 13.20 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 13.40 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 13.18 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 17 of 19 rows match; 2 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `fix-hdr-atomics + fix-src-acq-window (fork PRs 54 and 52)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01 + fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 6de328e75, built by common/build.sh (fresh)
- `hdr`: `fix-hdr-atomics (fork PR 54, on ad125186b)` (fork:45d94458242f44d9d9625f16500e1cfeaafaab01), tree f15f152a0, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (11)</summary>

```
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x7110dcba19e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x5d89421622f0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 3: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: hdr, procs 2 run 3: SIGSEGV, fault address 0x7610e49c79e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x27a, frames: none
group A, release: hdr, procs 4 run 4: SIGSEGV, fault address 0x26b, frames: none
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 4: SIGSEGV, fault address 0xa0, frames: localFreeBlocks < allocateBlocksWithPurpose < HM_getFreeChunkWithPurpose < allocateChunkInConcList.part.0
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x32, frames: none
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: hdr, procs 8 run 5: SIGSEGV, fault address 0x32b, frames: none
```
</details>

