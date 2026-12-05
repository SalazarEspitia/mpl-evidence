### The local collector and PIN_ANY objects make_entangled re-pinned (issue 282): upstream main 8fc581924 against fork PR 45

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 18:48 UTC, 78 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269s vvec1: main, procs 8 | 1 right of 5; 4 crashed (SIGSEGV in Chunk_1, SIGSEGV in tryMarkAndAddToWorkList, SIGSEGV in advanceOneField, SIGSEGV in saveNoForward) | 0.75 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vvec1: fix, procs 8 | 5 right of 5 | 0.77 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vtup2: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in copyStackObject, SIGABRT x2, SIGSEGV in saveNoForward, SIGSEGV in makeInitialElem) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vtup2: fix, procs 8 | 5 right of 5 | 1.29 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vlist: main, procs 8 | 3 right of 5; 2 crashed (SIGSEGV in Chunk_1 x2) | 0.73 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vlist: fix, procs 8 | 5 right of 5 | 0.72 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- `t269s MODE 1500 N 10 0 l` (issue 269's racy list build, its cells holding vectors whose elements live in a deeper heap; N is 500 for vvec1, 2000 otherwise), 5 runs per row, builds alternating, procs 8, default runtime settings. Right: exit 0 and a first line ending ` ok`. main's failures: wrong results, `Fail: Sequence.length`, segfaults or bus errors, or `cannot handle tag N` from the concurrent collector. The race needs several processors: at procs 2 the rule never fired.
- TEMPORARY (branch tmp-combo-g1a): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1a (426ace55e: fork PRs 38 43 45 46 50 52 54 55 56 57 58, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `pin`: `combo-g1a in place of pin (temporary)` (fork:426ace55e6ffe3006755c092d8a83a380df56596), tree 47e7ab2cd, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1009; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (9)</summary>

```
t269s vvec1: main, procs 8 run 1: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
t269s vvec1: main, procs 8 run 3: SIGSEGV, fault address 0x5d0fcc1b8110, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
t269s vvec1: main, procs 8 run 4: SIGSEGV, fault address 0x562693a6e668, frames: advanceOneField < CC_workList_pop < markLoop < CC_collectWithRoots
t269s vvec1: main, procs 8 run 5: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < forwardPinned < HM_foreachPrivate
t269s vtup2: main, procs 8 run 1: SIGSEGV, fault address (nil), frames: copyStackObject < relocateObject < markAndAdd < LGC_markAndScan
t269s vtup2: main, procs 8 run 4: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
t269s vtup2: main, procs 8 run 5: SIGSEGV, fault address 0x7ab8123ca1ed, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vlist: main, procs 8 run 2: SIGSEGV, fault address 0x135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
t269s vlist: main, procs 8 run 3: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
```
</details>

