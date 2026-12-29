### Array.copy of pointers without the barriers: upstream main against fork PR 60

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-29 07:01 UTC, 90 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| fmtblocks slice, main, procs 3 | 0 right of 3; 3 crashed (SIGSEGV in tryMarkAndAddToWorkList x3) | - | fails in the first round, in every run: a crash, rarely a wrong line | yes |
| fmtblocks update, main, procs 3 | 3 right of 3 | 4.06 s | all right (the control: the same lines through the write barrier) | yes |
| fmtblocks slice, fix, procs 3 | 3 right of 3 | 5.13 s | all right | yes |
| array-copy-par, main, procs 1 | 0 right of 3; 3 crashed (SIGBUS in makeInitialElem, SIGSEGV in makeInitialElem x2) | - | crashes in every run | yes |
| array-copy-par, fix, procs 1 | 3 right of 3 | 4.21 s | all right: the .ok's output | yes |
| array-copy-par, main, procs 3 | 0 right of 3; 3 crashed (SIGSEGV in tryMarkAndAddToWorkList, SIGSEGV in Chunk_1 x2) | - | crashes in every run | yes |
| array-copy-par, fix, procs 3 | 3 right of 3 | 3.37 s | all right: the .ok's output | yes |

Expectations (manifest.sh, finding): 7 of 7 rows match.

- `fmtblocks slice`: 3 rounds; each formats 1000000 lines, block by block (1000 lines), into one array with a parallel loop and an `ArraySlice.copy` per block, then checks every line. Right: exit 0 and a last line `end: ok`. `update` stores the same lines with an `Array.update` each. Nothing forces a collection.
- `array-copy-par`: `regression/array-copy-par.sml` from the fork PR's first version (5e5780335). Right: exit 0 and exactly its `.ok`.
- 3 runs per row, sides alternating, default runtime settings. Whether main crashes depends on when the local collections run, so counts can differ between machines.

Builds:
- `seqloop`: `fix-seqcopy-barrier 5f2400600 (fork PR 60, one commit on main 45d66a4e0)` (fork:5f2400600d8257251535b1129f8d9f0fbae07f18), tree 55aca6e7e, built by common/build.sh (reused)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 1444; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (9)</summary>

```
fmtblocks slice, main, procs 3 run 1: SIGSEGV, fault address 0x1050f8e7a, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
fmtblocks slice, main, procs 3 run 2: SIGSEGV, fault address 0x102f99a2e, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
fmtblocks slice, main, procs 3 run 3: SIGSEGV, fault address 0x104ec6c7a, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
array-copy-par, main, procs 1 run 1: SIGBUS, fault address 0xd72f87a50, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
array-copy-par, main, procs 1 run 2: SIGSEGV, fault address 0x3e3cc0b70, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
array-copy-par, main, procs 1 run 3: SIGSEGV, fault address 0x124082e70, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
array-copy-par, main, procs 3 run 1: SIGSEGV, fault address 0x1030fd3b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
array-copy-par, main, procs 3 run 2: SIGSEGV, fault address 0x1f4, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
array-copy-par, main, procs 3 run 3: SIGSEGV, fault address 0xa00, frames: Chunk_1 < Parallel_run < MLton_threadFunc < _pthread_start
```
</details>

