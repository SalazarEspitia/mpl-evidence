### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:28 UTC, 1394 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 wrong | 14.60 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 18.12 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 17.94 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 15.89 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 4 crashed (SIGSEGV in Chunk_7, exit 1, SIGSEGV in isObjptrInToSpace, SIGSEGV in make_entangled); 1 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 5 right of 5 | 17.97 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 4 | 5 right of 5 | 18.16 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 15.56 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in pinObjectInfo x2, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, exit 1 x2) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 5 right of 5 | 18.91 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 8 | 5 right of 5 | 19.27 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 16.96 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 21.96 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 22.70 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 22.61 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 24.08 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 24.62 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 24.94 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 18.43 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 18.56 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 18.66 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 16 of 19 rows match; 3 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.
- TEMPORARY (branch tmp-combo-g1b): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1b (0867004d2: fork PRs 38 43 45 46 50 52 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `combo-g1b in place of hdr52 (temporary)` (fork:0867004d277e1aa04ae867d1774199b5cff1cebc), tree a04abcc30, built by common/build.sh (fresh)
- `hdr`: `combo-g1b in place of hdr (temporary)` (fork:0867004d277e1aa04ae867d1774199b5cff1cebc), tree a04abcc30, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 168; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (6)</summary>

```
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0xffaa54f909e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0xab0b0318f9f0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address (nil), frames: isObjptrInToSpace < tryUnpinOrKeepPinned < HM_foreachPublic < HM_HHC_collectLocal
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xaae8161419f0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address (nil), frames: make_entangled < manage_entangled < Chunk_7 < MLton_threadFunc
```
</details>

