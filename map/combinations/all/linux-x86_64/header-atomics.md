### Header atomics: issue 287's program on main, the branch, and the branch with fork PR 52

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:00 UTC, 980 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in HM_HH_rememberAtLevel x2) | 12.01 s | fails some runs (287's window) | yes |
| group A, release: hdr, procs 2 | 5 right of 5 | 12.37 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 2 | 5 right of 5 | 12.71 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 2 | 5 right of 5 | 12.14 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 2 crashed (SIGSEGV in Chunk_7, SIGSEGV in HM_HH_rememberAtLevel); 3 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 4 | 5 right of 5 | 12.40 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 4 | 5 right of 5 | 12.46 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 4 | 5 right of 5 | 12.49 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (exit 1, SIGSEGV in HM_HH_rememberAtLevel x2, SIGABRT); 1 wrong | - | fails some runs (287's window) | yes |
| group A, release: hdr, procs 8 | 5 right of 5 | 12.41 s | fails some runs, as main (the branch doesn't touch the window) | no (soft): bad>=1 |
| group A, release: hdr52, procs 8 | 5 right of 5 | 12.63 s | right (x86-64: some runs wrong, GCC's fast-path reordering) | yes |
| group A, release: hdr52nts, procs 8 | 5 right of 5 | 12.25 s | right (hdr52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 2 right of 2 | 9.73 s | right | yes |
| control (r in the parent's heap): hdr, procs 4 | 2 right of 2 | 10.58 s | right | yes |
| control (r in the parent's heap): hdr52, procs 4 | 2 right of 2 | 10.56 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 2 right of 2 | 10.89 s | right | yes |
| control (r in the parent's heap): hdr, procs 8 | 2 right of 2 | 11.68 s | right | yes |
| control (r in the parent's heap): hdr52, procs 8 | 2 right of 2 | 11.37 s | right | yes |
| group A, debug runtime: main, procs 2 | 0 right of 2; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed. x2) | - | stops at an assertion in some runs | - |
| group A, debug runtime: hdr, procs 2 | 2 right of 2 | 12.03 s | stops at an assertion in some runs | - |
| group A, debug runtime: hdr52, procs 2 | 2 right of 2 | 12.49 s | right (x86-64: a wrong run, as in release) | yes |

Expectations (manifest.sh, finding): 16 of 19 rows match; 3 don't (0 on a hard expectation).

- Builds: main = upstream ad125186b; hdr = fix-hdr-atomics 45d944582 (fork PR 54, seven commits on ad125186b); hdr52 = it merged with fork PR 52's head 26ac51fac. The program is ../src-acq/srcacq.sml.
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `hdr52`: `combo-all in place of hdr52 (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `hdr`: `combo-all in place of hdr (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 164; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (6)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x7f50c9baa9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
```
</details>

