### The local collector and PIN_ANY objects make_entangled re-pinned (issue 282): upstream main 8fc581924 against fork PR 45

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-05 15:30 UTC, 67 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269s vvec1: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in Chunk_3 x3, exit 1, SIGSEGV in copyStackObject) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vvec1: fix, procs 8 | 5 right of 5 | 1.22 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vtup2: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in tryMarkAndAddToWorkList, SIGSEGV in makeInitialElem, SIGBUS in tryMarkAndAddToWorkList, SIGBUS in makeInitialElem, SIGABRT) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vtup2: fix, procs 8 | 5 right of 5 | 2.75 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vlist: main, procs 8 | 3 right of 5; 1 crashed (SIGSEGV in makeInitialElem); 1 wrong | 0.99 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vlist: fix, procs 8 | 5 right of 5 | 1.11 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- `t269s MODE 1500 N 10 0 l` (issue 269's racy list build, its cells holding vectors whose elements live in a deeper heap; N is 500 for vvec1, 2000 otherwise), 5 runs per row, builds alternating, procs 8, default runtime settings. Right: exit 0 and a first line ending ` ok`. main's failures: wrong results, `Fail: Sequence.length`, segfaults or bus errors, or `cannot handle tag N` from the concurrent collector. The race needs several processors: at procs 2 the rule never fired.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (reused)
- `pin`: `fix-lgc-drop-pin-any (fork PR 45, both commits, on 8fc581924)` (fork:929cfa14d7560d4c16cb4ea0925774216715244e), tree 2dd9ffb37, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 1014; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (9)</summary>

```
t269s vvec1: main, procs 8 run 1: SIGSEGV, fault address 0x1000001b0, frames: Chunk_3 < Parallel_run < MLton_threadFunc < _pthread_start
t269s vvec1: main, procs 8 run 3: SIGSEGV, fault address 0x302000cb, frames: Chunk_3 < MLton_threadFunc < MLton_main < start
t269s vvec1: main, procs 8 run 4: SIGSEGV, fault address 0x10000006c, frames: Chunk_3 < Parallel_run < MLton_threadFunc < _pthread_start
t269s vvec1: main, procs 8 run 5: SIGSEGV, fault address 0x3020012d, frames: copyStackObject < relocateObject < markAndAdd < phaseLoop
t269s vtup2: main, procs 8 run 1: SIGSEGV, fault address 0x30, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
t269s vtup2: main, procs 8 run 2: SIGSEGV, fault address 0x94d23a0b0, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vtup2: main, procs 8 run 3: SIGBUS, fault address 0x100b10bde, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
t269s vtup2: main, procs 8 run 4: SIGBUS, fault address 0x1d596c2bf0, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vlist: main, procs 8 run 4: SIGSEGV, fault address 0xf90e57410, frames: makeInitialElem < CC_workList_push < markAndAdd < phaseLoop
```
</details>

