### The local collector and PIN_ANY objects make_entangled re-pinned (issue 282): upstream main 8fc581924 against fork PR 45

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2027-01-01 06:21 UTC, 62 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269s vvec1: main, procs 8 | 2 right of 5; 3 crashed (SIGSEGV in Chunk_1 x2, exit 1) | 0.56 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vvec1: fix, procs 8 | 5 right of 5 | 0.55 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vtup2: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in makeInitialElem, SIGSEGV in copyStackObject x2, SIGABRT, SIGSEGV in tryMarkAndAddToWorkList) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vtup2: fix, procs 8 | 5 right of 5 | 0.96 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vlist: main, procs 8 | 1 right of 5; 4 crashed (SIGABRT, SIGSEGV in Chunk_1 x3) | 0.53 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vlist: fix, procs 8 | 5 right of 5 | 0.50 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- `t269s MODE 1500 N 10 0 l` (issue 269's racy list build, its cells holding vectors whose elements live in a deeper heap; N is 500 for vvec1, 2000 otherwise), 5 runs per row, builds alternating, procs 8, default runtime settings. Right: exit 0 and a first line ending ` ok`. main's failures: wrong results, `Fail: Sequence.length`, segfaults or bus errors, or `cannot handle tag N` from the concurrent collector. The race needs several processors: at procs 2 the rule never fired.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `pin`: `fix-lgc-drop-pin-any (fork PR 45, both commits, on 8fc581924)` (fork:929cfa14d7560d4c16cb4ea0925774216715244e), tree 2dd9ffb37, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1044; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (9)</summary>

```
t269s vvec1: main, procs 8 run 3: SIGSEGV, fault address 0x8, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
t269s vvec1: main, procs 8 run 4: SIGSEGV, fault address 0x7f56000000f5, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
t269s vtup2: main, procs 8 run 1: SIGSEGV, fault address 0x55ec3ff8b0c8, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vtup2: main, procs 8 run 2: SIGSEGV, fault address (nil), frames: copyStackObject < relocateObject < markAndAdd < LGC_markAndScan
t269s vtup2: main, procs 8 run 3: SIGSEGV, fault address (nil), frames: copyStackObject < relocateObject < markAndAdd < LGC_markAndScan
t269s vtup2: main, procs 8 run 5: SIGSEGV, fault address 0x561010cf87e0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
t269s vlist: main, procs 8 run 2: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
t269s vlist: main, procs 8 run 3: SIGSEGV, fault address 0x115, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
t269s vlist: main, procs 8 run 5: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabf2b
```
</details>

