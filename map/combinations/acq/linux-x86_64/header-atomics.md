### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:41 UTC, 1358 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (SIGSEGV in forwardHHObjptr) | 16.02 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 17.03 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 15.96 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 16.49 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 5 crashed (SIGSEGV x3, SIGSEGV in HM_HH_rememberAtLevel x2) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 5 right of 5 | 16.12 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 4 | 5 right of 5 | 16.39 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 16.24 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in Chunk_7, exit 1 x3, SIGSEGV in HM_HH_rememberAtLevel) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 5 right of 5 | 18.69 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 8 | 5 right of 5 | 19.44 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 18.58 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 19.95 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 20.06 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 20.47 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 22.38 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 24.38 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 24.35 s | right | yes |
| group A, debug runtime: main, procs 2 | 1 right of 2; 1 crashed (SIGABRT: Assertion !hasFwdPtr(objptrToPointer(new_ptr, NULL)) failed.) | 21.61 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 21.27 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 20.98 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 16 of 19 rows match; 3 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.
- TEMPORARY (branch tmp-combo-acq): the builds lcw p52 hdr hdr52 f57 rbf p52rbf are all the combination combo-acq (47e00d9a9: fork PRs 51 52 54 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `combo-acq in place of hdr52 (temporary)` (fork:47e00d9a9e47d309ee31380b01408535091d1d19), tree a332ad9d5, built by common/build.sh (fresh)
- `hdr`: `combo-acq in place of hdr (temporary)` (fork:47e00d9a9e47d309ee31380b01408535091d1d19), tree a332ad9d5, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x253, frames: none
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x71eef92849e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x23, frames: none
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
```
</details>

