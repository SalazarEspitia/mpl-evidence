### Array.copy of pointers without the barriers: upstream main against fork PR 60

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-23 01:24 UTC, 93 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| fmtblocks slice, main, procs 4 | 0 right of 3; 3 crashed (SIGSEGV in tryMarkAndAddToWorkList x2, SIGSEGV in makeInitialElem) | - | crashes in the first round, in every run (macOS: SIGSEGV, SIGBUS or SIGABRT) | yes |
| fmtblocks update, main, procs 4 | 3 right of 3 | 4.91 s | all right (the control: the same lines through the write barrier) | yes |
| fmtblocks slice, fix, procs 4 | 3 right of 3 | 4.80 s | all right | yes |
| array-copy-par, main, procs 1 | 0 right of 3; 3 crashed (SIGSEGV in Chunk_1 x2, SIGABRT) | - | crashes in every run (macOS: SIGSEGV, SIGBUS or SIGABRT; Linux: SIGABRT) | yes |
| array-copy-par, fix, procs 1 | 3 right of 3 | 5.39 s | all right: the .ok's output | yes |
| array-copy-par, main, procs 4 | 0 right of 3; 3 crashed (SIGABRT, SIGSEGV in saveNoForward x2) | - | crashes in every run (macOS: SIGSEGV, SIGBUS or SIGABRT; Linux: SIGABRT) | yes |
| array-copy-par, fix, procs 4 | 3 right of 3 | 4.20 s | all right: the .ok's output | yes |

Expectations (manifest.sh, finding): 7 of 7 rows match.

- `fmtblocks slice`: 3 rounds; each formats 1000000 lines, block by block (1000 lines), into one array with a parallel loop and an `ArraySlice.copy` per block, then checks every line. Right: exit 0 and a last line `end: ok`. `update` stores the same lines with an `Array.update` each. Nothing forces a collection.
- `array-copy-par`: the fork PR's `regression/array-copy-par.sml`. Right: exit 0 and exactly its `.ok`.
- 3 runs per row, sides alternating, default runtime settings. Whether main crashes depends on when the local collections run, so counts can differ between machines.

Builds:
- `seqcopy`: `fix-seqcopy-barrier 5e5780335 (fork PR 60)` (fork:5e5780335f90b315bf5676ae43e7ede799b4ed86), tree 27f985586, built by common/build.sh (fresh)
- `up-e356`: `upstream main e356252d5` (up:e356252d528992b0f170fd05dd09487fa7ac805e), tree 4b562d689, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1514; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
fmtblocks slice, main, procs 4 run 1: SIGSEGV, fault address 0xab6117b3b4ec, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
fmtblocks slice, main, procs 4 run 2: SIGSEGV, fault address 0xab297af61310, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
fmtblocks slice, main, procs 4 run 3: SIGSEGV, fault address 0xaaefc2fd5f98, frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
array-copy-par, main, procs 1 run 1: SIGSEGV, fault address 0x8, frames: Chunk_1 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
array-copy-par, main, procs 1 run 2: SIGSEGV, fault address 0x8, frames: Chunk_1 < MLton_threadFunc < MLton_main < libc.so.6+0x284c4
array-copy-par, main, procs 4 run 2: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
array-copy-par, main, procs 4 run 3: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
```
</details>

