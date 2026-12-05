### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:34 UTC, 798 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 5 right of 5 | 10.59 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | no (soft): bad>=1 |
| group A, release: p52, procs 2 | 5 right of 5 | 11.08 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 2 | 5 right of 5 | 10.67 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 1 right of 5; 1 crashed (SIGSEGV in pinObjectInfo); 3 wrong | 10.85 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 10.65 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 4 | 5 right of 5 | 10.79 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 4 crashed (exit 1, SIGSEGV in pinObjectInfo x2, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0); 1 hung | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 11.34 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 8 | 5 right of 5 | 11.25 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 10.50 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 9.64 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 10.78 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 10.40 s | right | yes |
| group A, debug runtime: main, procs 2 | 2 right of 3; 1 crashed (SIGABRT: Assertion !hasFwdPtr(objptrToPointer(new_ptr, NULL)) failed.) | 11.05 s | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 11.17 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 14 of 15 rows match; 1 don't (0 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 8fc581924 (issue 287 was reported on it); p52 = fix-src-acq-window 26ac51fac (fork PR 52, on upstream main ad125186b). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does.
- TEMPORARY (branch tmp-combo-pins): the builds mes pin cap w286 p52 w55 r56 are all the combination combo-pins (bbbaabf5f: fork PRs 38 45 46 50 52 55 56, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `p52`: `combo-pins in place of p52 (temporary)` (fork:bbbaabf5f175c4d3bdf3c62f7400cd737447965a), tree 026366bd1, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (4)</summary>

```
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xab0f504059e0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xaad6a29959e0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0xab9e468739e0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
```
</details>

