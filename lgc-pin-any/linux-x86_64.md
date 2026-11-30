### The local collector and PIN_ANY objects make_entangled re-pinned (issue 282): upstream main 300aaf276 against fork PR 45

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-11-30 16:41 UTC, 86 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269s vvec1: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in makeInitialElem, SIGSEGV in saveNoForward, SIGABRT, SIGSEGV in Chunk_1 x2) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vvec1: fix, procs 8 | 5 right of 5 | 0.93 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vtup2: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in tryMarkAndAddToWorkList, SIGSEGV in copyStackObject x2, SIGSEGV in markAndAdd x2) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vtup2: fix, procs 8 | 5 right of 5 | 1.71 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vlist: main, procs 8 | 1 right of 5; 4 crashed (SIGABRT x2, SIGSEGV in Chunk_1 x2) | 0.86 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vlist: fix, procs 8 | 5 right of 5 | 0.84 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- `t269s MODE 1500 N 10 0 l` (issue 269's racy list build, its cells holding vectors whose elements live in a deeper heap; N is 500 for vvec1, 2000 otherwise), 5 runs per row, builds alternating, procs 8, default runtime settings. Right: exit 0 and a first line ending ` ok`. main's failures: wrong results, `Fail: Sequence.length`, segfaults or bus errors, or `cannot handle tag N` from the concurrent collector. The race needs several processors: at procs 2 the rule never fired.

Builds:
- `pin`: `fix-lgc-drop-pin-any (fork PR 45)` (fork:aa12b62d21628e4c588b05c10a177ff93a3a39c7), tree 369b66a63, built by common/build.sh (fresh)
- `up-300a`: `upstream main 300aaf276 (PR 277's merge)` (up:300aaf2762305733959613e1591224802ce81bf7), tree 13a1215ec, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1039; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (11)</summary>

```
t269s vvec1: main, procs 8 run 1: SIGSEGV, fault address (nil), frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vvec1: main, procs 8 run 2: SIGSEGV, fault address 0x721900000030, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
t269s vvec1: main, procs 8 run 4: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
t269s vvec1: main, procs 8 run 5: SIGSEGV, fault address 0x135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
t269s vtup2: main, procs 8 run 1: SIGSEGV, fault address 0x63ec8767c530, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
t269s vtup2: main, procs 8 run 2: SIGSEGV, fault address 0x78378cdac345, frames: copyStackObject < relocateObject < markAndAdd < LGC_markAndScan
t269s vtup2: main, procs 8 run 3: SIGSEGV, fault address (nil), frames: markAndAdd < LGC_markAndScan < HM_foreachPrivate < HM_HHC_collectLocal
t269s vtup2: main, procs 8 run 4: SIGSEGV, fault address (nil), frames: markAndAdd < LGC_markAndScan < HM_foreachPrivate < HM_HHC_collectLocal
t269s vtup2: main, procs 8 run 5: SIGSEGV, fault address (nil), frames: copyStackObject < relocateObject < markAndAdd < LGC_markAndScan
t269s vlist: main, procs 8 run 3: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
t269s vlist: main, procs 8 run 4: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
```
</details>

