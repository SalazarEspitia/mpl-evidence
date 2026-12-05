### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:13 UTC, 1102 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 3 right of 5; 1 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0); 1 wrong | 14.70 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 5 right of 5 | 18.34 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 2 | 5 right of 5 | 15.65 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 4 crashed (SIGSEGV in Chunk_7 x2, SIGSEGV x2); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 18.17 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 4 | 5 right of 5 | 15.77 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0, SIGSEGV in pinObjectInfo x2, SIGSEGV in Chunk_7) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 19.63 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 8 | 5 right of 5 | 16.94 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 21.69 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 22.96 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 22.99 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 24.73 s | right | yes |
| group A, debug runtime: main, procs 2 | 1 right of 3; 2 crashed (SIGABRT: Assertion 0 == chunk->numSuspects failed., SIGABRT: Assertion !hasFwdPtr(objptrToPointer(new_ptr, NULL)) failed.) | 19.32 s | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 18.21 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 15 of 15 rows match.

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 8fc581924 (issue 287 was reported on it); p52 = fix-src-acq-window 26ac51fac (fork PR 52, on upstream main ad125186b). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does.
- TEMPORARY (branch tmp-combo-g1b): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1b (0867004d2: fork PRs 38 43 45 46 50 52 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `p52`: `combo-g1b in place of p52 (temporary)` (fork:0867004d277e1aa04ae867d1774199b5cff1cebc), tree a04abcc30, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0xfffe6be6a9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x1800, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 3: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0x8, frames: none
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0xab7538af59e0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0xff08fcec19e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xff466e1649e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0xaaf6a93e39e0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
```
</details>

