### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-x86_64` (Linux 7.0.0-1021-aws x86_64, 4 cores), 2026-12-17 07:35 UTC, 1512 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 0 right of 5; 5 crashed (SIGSEGV x4, SIGSEGV in isObjptrInToSpace) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 4 right of 5; 1 wrong | 25.82 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | no (soft): right=all |
| group A, release: p52nts, procs 2 | 5 right of 5 | 26.53 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 2 right of 5; 1 crashed (SIGSEGV in Chunk_7); 2 wrong | 21.71 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 20.61 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 4 | 5 right of 5 | 23.64 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (SIGSEGV in LGC_markAndScan, exit 1 x2, SIGSEGV in HM_HH_rememberAtLevel); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 4 right of 5; 1 wrong | 23.59 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | no (soft): right=all |
| group A, release: p52nts, procs 8 | 5 right of 5 | 23.59 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 17.97 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 18.58 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 21.22 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 21.95 s | right | yes |
| group A, debug runtime: main, procs 2 | 0 right of 3; 3 crashed (SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed., SIGABRT: Assertion !hasFwdPtr(objptrToPointer(new_ptr, NULL)) failed. x2) | - | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 53.16 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 13 of 15 rows match; 2 don't (0 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 8fc581924 (issue 287 was reported on it); p52 = fix-src-acq-window 26ac51fac (fork PR 52, on upstream main ad125186b). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `p52`: `fix-src-acq-window (fork PR 52, on ad125186b)` (fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 944a80b0c, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0x11, frames: none
group A, release: main, procs 8 run 1: SIGSEGV, fault address (nil), frames: LGC_markAndScan < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 2 run 2: SIGSEGV, fault address 0xdd, frames: none
group A, release: main, procs 8 run 3: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 4: SIGSEGV, fault address 0xdd, frames: none
group A, release: main, procs 2 run 5: SIGSEGV, fault address (nil), frames: isObjptrInToSpace < tryUnpinOrKeepPinned < HM_foreachPublic < HM_HHC_collectLocal
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0x7f6f4a0a39e0, frames: Chunk_7 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
```
</details>

