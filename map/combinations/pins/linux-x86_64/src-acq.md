### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:31 UTC, 1079 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 2 right of 5; 2 crashed (SIGSEGV, SIGSEGV in forwardHHObjptr); 1 wrong | 17.12 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 2 | 4 right of 5; 1 wrong | 16.44 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | no (soft): right=all |
| group A, release: p52nts, procs 2 | 5 right of 5 | 16.64 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 4 crashed (SIGSEGV in HM_HH_rememberAtLevel x2, exit 1, SIGSEGV in LGC_markAndScan); 1 wrong | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 3 right of 5; 2 wrong | 16.21 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | no (soft): right=all |
| group A, release: p52nts, procs 4 | 5 right of 5 | 15.63 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in HM_HH_rememberAtLevel x3, exit 1 x2) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 3 right of 5; 2 wrong | 19.15 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | no (soft): right=all |
| group A, release: p52nts, procs 8 | 5 right of 5 | 18.23 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 19.82 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 19.56 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 23.43 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 22.66 s | right | yes |
| group A, debug runtime: main, procs 2 | 3 right of 3 | 22.57 s | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | no (soft): bad>=1 |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 23.09 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 11 of 15 rows match; 4 don't (0 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 8fc581924 (issue 287 was reported on it); p52 = fix-src-acq-window 26ac51fac (fork PR 52, on upstream main ad125186b). ../header-atomics/ runs the same program on main ad125186b, which fails as 8fc581924 does.
- TEMPORARY (branch tmp-combo-pins): the builds mes pin cap w286 p52 w55 r56 are all the combination combo-pins (bbbaabf5f: fork PRs 38 45 46 50 52 55 56, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `p52`: `combo-pins in place of p52 (temporary)` (fork:bbbaabf5f175c4d3bdf3c62f7400cd737447965a), tree 026366bd1, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 142; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
group A, release: main, procs 2 run 1: SIGSEGV, fault address 0xdd, frames: none
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x1800, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 2: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 4: SIGSEGV, fault address 0xdd, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 5: SIGSEGV, fault address (nil), frames: LGC_markAndScan < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel < make_entangled < manage_entangled < Chunk_7
```
</details>

