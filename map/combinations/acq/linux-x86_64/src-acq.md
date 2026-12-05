### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:31 UTC, 896 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 3 right of 5; 2 crashed (SIGSEGV in forwardHHObjptr, SIGSEGV in HM_HH_rememberAtLevel) | 12.35 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 5 right of 5 | 12.55 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 2 | 5 right of 5 | 12.88 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 4 crashed (SIGSEGV in Chunk_7 x3, SIGSEGV); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 12.12 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 4 | 5 right of 5 | 12.36 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 3 crashed (SIGSEGV in HM_HH_rememberAtLevel x2, exit 1); 1 wrong; 1 hung | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 14.01 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 8 | 5 right of 5 | 14.14 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 13.96 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 14.66 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 15.30 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 16.63 s | right | yes |
| group A, debug runtime: main, procs 2 | 3 right of 3 | 12.42 s | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | no (soft): bad>=1 |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 12.26 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 14 of 15 rows match; 1 don't (0 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 8fc581924 (issue 287 was reported on it); p52 = fix-src-acq-window 26ac51fac (fork PR 52, on upstream main ad125186b). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does.
- TEMPORARY (branch tmp-combo-acq): the builds lcw p52 hdr hdr52 f57 rbf p52rbf are all the combination combo-acq (47e00d9a9: fork PRs 51 52 54 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `p52`: `combo-acq in place of p52 (temporary)` (fork:47e00d9a9e47d309ee31380b01408535091d1d19), tree a332ad9d5, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 161; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x7de747586a28, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x147, frames: none
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x7f6146f9b9e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
group A, release: main, procs 2 run 5: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x76cdff5969e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
```
</details>

