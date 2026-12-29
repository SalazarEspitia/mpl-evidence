### The local collector and PIN_ANY objects make_entangled re-pinned (issue 282): upstream main 8fc581924 against fork PR 45

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 06:16 UTC, 60 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269s vvec1: main, procs 8 | 1 right of 5; 4 crashed (exit 1, SIGSEGV in Chunk_1 x2, SIGSEGV) | 0.65 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vvec1: fix, procs 8 | 5 right of 5 | 0.56 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vtup2: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in tryMarkAndAddToWorkList x2, SIGSEGV in markAndAdd, SIGSEGV in makeInitialElem x2) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vtup2: fix, procs 8 | 5 right of 5 | 0.94 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vlist: main, procs 8 | 1 right of 5; 3 crashed (SIGSEGV in Chunk_1 x2, SIGABRT); 1 wrong | 0.55 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vlist: fix, procs 8 | 5 right of 5 | 0.50 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- `t269s MODE 1500 N 10 0 l` (issue 269's racy list build, its cells holding vectors whose elements live in a deeper heap; N is 500 for vvec1, 2000 otherwise), 5 runs per row, builds alternating, procs 8, default runtime settings. Right: exit 0 and a first line ending ` ok`. main's failures: wrong results, `Fail: Sequence.length`, segfaults or bus errors, or `cannot handle tag N` from the concurrent collector. The race needs several processors: at procs 2 the rule never fired.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `pin`: `fix-lgc-drop-pin-any (fork PR 45, both commits, on 8fc581924)` (fork:929cfa14d7560d4c16cb4ea0925774216715244e), tree 2dd9ffb37, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1036; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (10)</summary>

```
t269s vvec1: main, procs 8 run 3: SIGSEGV, fault address 0x7f1200000008, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
t269s vvec1: main, procs 8 run 4: SIGSEGV, fault address 0x36000007fb0, frames: Chunk_1 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
t269s vvec1: main, procs 8 run 5: SIGSEGV, fault address 0x55618c46d9c8, frames: none
t269s vtup2: main, procs 8 run 1: SIGSEGV, fault address 0x55cbd80e2c00, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
t269s vtup2: main, procs 8 run 2: SIGSEGV, fault address 0x561d55708f0c, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
t269s vtup2: main, procs 8 run 3: SIGSEGV, fault address (nil), frames: markAndAdd < LGC_markAndScan < HM_foreachPrivate < HM_HHC_collectLocal
t269s vtup2: main, procs 8 run 4: SIGSEGV, fault address (nil), frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vtup2: main, procs 8 run 5: SIGSEGV, fault address 0x7fde6abb22dd, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vlist: main, procs 8 run 1: SIGSEGV, fault address 0x135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
t269s vlist: main, procs 8 run 2: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
```
</details>

