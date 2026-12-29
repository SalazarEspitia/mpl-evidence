### Array.copy of pointers without the barriers: upstream main against fork PR 60

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 06:16 UTC, 88 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| fmtblocks slice, main, procs 4 | 0 right of 3; 3 crashed (SIGSEGV in saveNoForward, SIGSEGV in tryMarkAndAddToWorkList x2) | - | fails in the first round, in every run: a crash, rarely a wrong line | yes |
| fmtblocks update, main, procs 4 | 3 right of 3 | 4.72 s | all right (the control: the same lines through the write barrier) | yes |
| fmtblocks slice, fix, procs 4 | 3 right of 3 | 4.85 s | all right | yes |
| array-copy-par, main, procs 1 | 0 right of 3; 3 crashed (SIGABRT x2, SIGSEGV in tryMarkAndAddToWorkList) | - | crashes in every run | yes |
| array-copy-par, fix, procs 1 | 3 right of 3 | 3.84 s | all right: the .ok's output | yes |
| array-copy-par, main, procs 4 | 0 right of 3; 3 crashed (SIGSEGV in tryMarkAndAddToWorkList x2, SIGSEGV in saveNoForward) | - | crashes in every run | yes |
| array-copy-par, fix, procs 4 | 3 right of 3 | 3.19 s | all right: the .ok's output | yes |

Expectations (manifest.sh, finding): 7 of 7 rows match.

- `fmtblocks slice`: 3 rounds; each formats 1000000 lines, block by block (1000 lines), into one array with a parallel loop and an `ArraySlice.copy` per block, then checks every line. Right: exit 0 and a last line `end: ok`. `update` stores the same lines with an `Array.update` each. Nothing forces a collection.
- `array-copy-par`: `regression/array-copy-par.sml` from the fork PR's first version (5e5780335). Right: exit 0 and exactly its `.ok`.
- 3 runs per row, sides alternating, default runtime settings. Whether main crashes depends on when the local collections run, so counts can differ between machines.

Builds:
- `seqloop`: `fix-seqcopy-barrier 5f2400600 (fork PR 60, one commit on main 45d66a4e0)` (fork:5f2400600d8257251535b1129f8d9f0fbae07f18), tree 55aca6e7e, built by common/build.sh (fresh)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1277; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
fmtblocks slice, main, procs 4 run 1: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
fmtblocks slice, main, procs 4 run 2: SIGSEGV, fault address 0x55bf4caa3120, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
fmtblocks slice, main, procs 4 run 3: SIGSEGV, fault address 0x55dfe1f5c120, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
array-copy-par, main, procs 1 run 2: SIGSEGV, fault address 0x562b3892a5b0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
array-copy-par, main, procs 4 run 1: SIGSEGV, fault address 0x55f6738595b0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
array-copy-par, main, procs 4 run 2: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
array-copy-par, main, procs 4 run 3: SIGSEGV, fault address 0x562f667bc5b0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
```
</details>

