### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-01 23:07 UTC, 336 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 3 right of 5; 1 crashed (SIGSEGV in LGC_markAndScan); 1 wrong | 14.05 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: main, procs 4 | 0 right of 5; 5 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x2, SIGBUS in forwardHHObjptr, SIGSEGV in LGC_markAndScan, SIGSEGV in Chunk_7) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (exit 1 x3, SIGSEGV in pinObjectInfo, SIGBUS) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 21.73 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 23.00 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| group A, debug runtime: main, procs 2 | 2 right of 3; 1 crashed (SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed.) | 18.41 s | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 128; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
group A, release: main, procs 4 run 1: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 2: SIGBUS, fault address 0x3c9, frames: forwardHHObjptr < foreachObjptrInObject.constprop.0.isra.0 < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0xaad2bd1879e0, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 3: SIGSEGV, fault address (nil), frames: LGC_markAndScan < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 2 run 5: SIGSEGV, fault address (nil), frames: LGC_markAndScan < HM_foreachPublic < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
group A, release: main, procs 4 run 5: SIGSEGV, fault address 0xff07408449e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
```
</details>

