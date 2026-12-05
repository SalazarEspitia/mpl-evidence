### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:16 UTC, 1716 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 4 right of 5; 1 crashed (exit 1) | 18.00 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 19.52 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 19.57 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 19.86 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 2 crashed (SIGBUS, SIGSEGV); 3 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 5 right of 5 | 19.70 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 4 | 5 right of 5 | 19.73 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 19.80 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x2, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGSEGV in Chunk_7 x2) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 5 right of 5 | 21.29 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 8 | 5 right of 5 | 21.47 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 22.03 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 27.91 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 27.65 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 27.84 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 29.88 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 30.67 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 30.89 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 32.55 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 33.40 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 31.68 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 16 of 19 rows match; 3 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.
- TEMPORARY (branch tmp-combo-acq): the builds lcw p52 hdr hdr52 f57 rbf p52rbf are all the combination combo-acq (47e00d9a9: fork PRs 51 52 54 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `combo-acq in place of hdr52 (temporary)` (fork:47e00d9a9e47d309ee31380b01408535091d1d19), tree a332ad9d5, built by common/build.sh (fresh)
- `hdr`: `combo-acq in place of hdr (temporary)` (fork:47e00d9a9e47d309ee31380b01408535091d1d19), tree a332ad9d5, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 147; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (5)</summary>

```
group A, release: main, procs 4 run 3: SIGBUS, fault address 0xff8b0000022b, frames: none
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x23, frames: none
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xff0fced549e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0xff7e73f2f9e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
```
</details>

