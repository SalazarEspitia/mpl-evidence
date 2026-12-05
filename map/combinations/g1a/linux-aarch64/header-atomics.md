### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:55 UTC, 1268 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 2 right of 5; 2 crashed (SIGSEGV in isObjptrInToSpace, exit 1); 1 wrong | 14.23 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 16.07 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 15.35 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 15.63 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 1 right of 5; 4 crashed (SIGBUS in Assignable_writeBarrier, SIGBUS, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGBUS in forwardHHObjptr) | 14.81 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 5 right of 5 | 15.81 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 4 | 5 right of 5 | 15.87 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 16.16 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in pinObjectInfo x3, exit 1 x2) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 5 right of 5 | 17.18 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 8 | 5 right of 5 | 17.71 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 17.61 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 22.22 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 21.05 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 20.59 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 23.83 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 22.77 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 22.61 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 19.29 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 18.89 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 18.69 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 16 of 19 rows match; 3 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.
- TEMPORARY (branch tmp-combo-g1a): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1a (426ace55e: fork PRs 38 43 45 46 50 52 54 55 56 57 58, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `combo-g1a in place of hdr52 (temporary)` (fork:426ace55e6ffe3006755c092d8a83a380df56596), tree 47e7ab2cd, built by common/build.sh (fresh)
- `hdr`: `combo-g1a in place of hdr (temporary)` (fork:426ace55e6ffe3006755c092d8a83a380df56596), tree 47e7ab2cd, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address (nil), frames: isObjptrInToSpace < tryUnpinOrKeepPinned < HM_foreachPublic < HM_HHC_collectLocal
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0xaac2a6d6f9f0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 2: SIGBUS, fault address 0x18a, frames: Assignable_writeBarrier < Chunk_7 < Parallel_run < MLton_threadFunc
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xab00b8e439f0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0xaba8e0d859f0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGBUS, fault address 0x1be, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
```
</details>

