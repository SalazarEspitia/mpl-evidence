### Array.copy of pointers without the barriers: upstream main against fork PR 60

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-24 03:02 UTC, 75 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| fmtblocks slice, main, procs 4 | 0 right of 3; 3 crashed (SIGSEGV in tryMarkAndAddToWorkList, SIGSEGV in makeInitialElem, SIGSEGV in saveNoForward) | - | crashes in the first round, in every run (macOS: SIGSEGV, SIGBUS or SIGABRT) | yes |
| fmtblocks update, main, procs 4 | 3 right of 3 | 4.02 s | all right (the control: the same lines through the write barrier) | yes |
| fmtblocks slice, fix, procs 4 | 3 right of 3 | 4.13 s | all right | yes |
| array-copy-par, main, procs 1 | 0 right of 3; 3 crashed (SIGABRT, SIGSEGV in tryMarkAndAddToWorkList x2) | - | crashes in every run (macOS: SIGSEGV, SIGBUS or SIGABRT; Linux: SIGABRT) | yes |
| array-copy-par, fix, procs 1 | 3 right of 3 | 5.04 s | all right: the .ok's output | yes |
| array-copy-par, main, procs 4 | 0 right of 3; 3 crashed (SIGSEGV in saveNoForward, SIGSEGV in tryMarkAndAddToWorkList x2) | - | crashes in every run (macOS: SIGSEGV, SIGBUS or SIGABRT; Linux: SIGABRT) | yes |
| array-copy-par, fix, procs 4 | 3 right of 3 | 3.92 s | all right: the .ok's output | yes |

Expectations (manifest.sh, finding): 7 of 7 rows match.

- `fmtblocks slice`: 3 rounds; each formats 1000000 lines, block by block (1000 lines), into one array with a parallel loop and an `ArraySlice.copy` per block, then checks every line. Right: exit 0 and a last line `end: ok`. `update` stores the same lines with an `Array.update` each. Nothing forces a collection.
- `array-copy-par`: the fork PR's `regression/array-copy-par.sml`. Right: exit 0 and exactly its `.ok`.
- 3 runs per row, sides alternating, default runtime settings. Whether main crashes depends on when the local collections run, so counts can differ between machines.

Builds:
- `seqcopy`: `fix-seqcopy-barrier 5e5780335 (fork PR 60)` (fork:5e5780335f90b315bf5676ae43e7ede799b4ed86), tree 27f985586, built by common/build.sh (fresh)
- `up-e356`: `upstream main e356252d5` (up:e356252d528992b0f170fd05dd09487fa7ac805e), tree 4b562d689, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1502; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
fmtblocks slice, main, procs 4 run 1: SIGSEGV, fault address 0xab0a61f140b0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
fmtblocks slice, main, procs 4 run 2: SIGSEGV, fault address 0x10087e17f012a, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
fmtblocks slice, main, procs 4 run 3: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
array-copy-par, main, procs 1 run 2: SIGSEGV, fault address 0xab2d549ea170, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
array-copy-par, main, procs 1 run 3: SIGSEGV, fault address 0xab9d879d3890, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
array-copy-par, main, procs 4 run 1: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
array-copy-par, main, procs 4 run 2: SIGSEGV, fault address 0xaad57bec5800, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
array-copy-par, main, procs 4 run 3: SIGSEGV, fault address 0xab2536564200, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
```
</details>

