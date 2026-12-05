### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:12 UTC, 1131 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 3 right of 5; 1 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0); 1 wrong | 12.43 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 15.78 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 15.89 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 16.29 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 3 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x2, SIGSEGV in Chunk_7); 2 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 5 right of 5 | 15.57 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 4 | 5 right of 5 | 15.86 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 15.73 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x2, SIGSEGV in Chunk_7, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGSEGV in make_entangled) | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 5 right of 5 | 16.52 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 8 | 5 right of 5 | 16.89 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 16.88 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 14.49 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 14.80 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 14.68 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 15.20 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 15.69 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 15.83 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 2 | 11.48 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 11.51 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 11.39 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 16 of 19 rows match; 3 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `combo-all in place of hdr52 (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `hdr`: `combo-all in place of hdr (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 168; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x1800, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xff6a73ea99e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0xff38d33409e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xfffffffffffffff8, frames: make_entangled < manage_entangled < Chunk_7 < Parallel_run
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
```
</details>

