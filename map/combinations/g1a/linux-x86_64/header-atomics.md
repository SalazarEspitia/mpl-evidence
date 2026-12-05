### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:48 UTC, 2220 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 2 right of 5; 3 crashed (SIGSEGV in forwardHHObjptr x2, SIGSEGV in HM_HH_rememberAtLevel) | 29.94 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 31.48 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 30.43 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 31.75 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 3 crashed (SIGSEGV in HM_HH_rememberAtLevel, SIGSEGV x2); 2 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 5 right of 5 | 26.36 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 4 | 5 right of 5 | 28.90 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 27.04 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x3, SIGSEGV in make_entangled, SIGSEGV) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 5 right of 5 | 30.85 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 8 | 5 right of 5 | 32.14 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 31.23 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 21.44 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 22.07 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 21.94 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 26.30 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 26.46 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 26.44 s | right | yes |
| group A, debug runtime: main, procs 2 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed., SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed.) | - | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 48.78 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 48.77 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 16 of 19 rows match; 3 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.
- TEMPORARY (branch tmp-combo-g1a): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1a (426ace55e: fork PRs 38 43 45 46 50 52 54 55 56 57 58, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `combo-g1a in place of hdr52 (temporary)` (fork:426ace55e6ffe3006755c092d8a83a380df56596), tree 47e7ab2cd, built by common/build.sh (fresh)
- `hdr`: `combo-g1a in place of hdr (temporary)` (fork:426ace55e6ffe3006755c092d8a83a380df56596), tree 47e7ab2cd, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x1d9, frames: none
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x32, frames: none
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xba000001ac, frames: make_entangled < foreachObjptrInObject.constprop.0.isra.0 < make_entangled < manage_entangled
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x23f, frames: none
```
</details>

