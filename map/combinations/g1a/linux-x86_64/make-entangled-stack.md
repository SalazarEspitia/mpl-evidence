### make_entangled's recursion and the C stack (issue 269): upstream main against fork PR 38

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 18:45 UTC, 50 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269, main, procs 4, n 20000 | 3 right of 3 | 0.01 s | right (Linux 5 of 5 at procs 4; macOS 20 of 20) | - |
| t269, fix, procs 4, n 20000 | 3 right of 3 | 0.01 s | all right (Linux 5 of 5 in every cell up to procs 16; macOS 10 of 10) | yes |
| t269, main, procs 4, n 100000 | 3 right of 3 | 0.02 s | right on Linux at procs 4 (9 of 10; it crashes at procs 16); on macOS's 512 KiB worker stacks some runs overflow (procs 8: 4 of 10 right) | - |
| t269, fix, procs 4, n 100000 | 3 right of 3 | 0.02 s | all right (Linux 5 of 5 in every cell up to procs 16; macOS 10 of 10) | yes |
| t269, main, procs 4, n 500000 | 0 right of 3; 3 crashed (SIGSEGV x3) | - | crashes on Linux (procs 4: 0 of 5, SIGSEGV, the stack guard); macOS procs 8: 1 of 10 right (SIGBUS) | yes |
| t269, fix, procs 4, n 500000 | 3 right of 3 | 0.09 s | all right (Linux 5 of 5 in every cell up to procs 16; macOS 10 of 10) | yes |
| t269 debug runtime, fix, procs 4, n 20000 | 2 right of 2 | 5.81 s | all right, no assertion (Linux 3 of 3 at procs 4; macOS 5 of 5) | yes |
| wide vlist, main, procs 4 | 2 right of 2 | 0.10 s | macOS: about half the runs overflow the C stack (procs 4); Linux (8 MiB stacks): not run at this size | - |
| wide vlist, fix, procs 4 | 2 right of 2 | 0.12 s | all right (macOS: 51 of 51 over every layout and both patterns, procs 4 and 8) | yes |
| wide vtup2, main, procs 4 | 2 right of 2 | 0.15 s | macOS: about half the runs overflow the C stack (procs 4); Linux (8 MiB stacks): not run at this size | - |
| wide vtup2, fix, procs 4 | 2 right of 2 | 0.14 s | all right (macOS: 51 of 51 over every layout and both patterns, procs 4 and 8) | yes |
| wide vvec1, main, procs 4 | 1 right of 2; 1 crashed (SIGSEGV in make_entangled) | 0.28 s | macOS: about half the runs overflow the C stack (procs 4); Linux (8 MiB stacks): not run at this size | - |
| wide vvec1, fix, procs 4 | 2 right of 2 | 0.33 s | all right (macOS: 51 of 51 over every layout and both patterns, procs 4 and 8) | yes |

Expectations (manifest.sh, finding): 8 of 8 rows match.

- t269: `t269 N` (the program of issue 269), compiled with `-detect-entanglement true`; 3 runs per row, main and the fix alternating, procs 4. Right: exit 0 and two numbers. A crash on main is the worker's C stack overflowing in make_entangled's recursion: SIGSEGV on Linux; on macOS SIGBUS, which shows here as SIGILL: the backtrace handler linked in (segvbt.c) can't run on the overflowed stack, and macOS then kills the program with SIGILL.
- debug: the fix compiled with `-debug true` (its traverseAndCheck uses the same explicit stack), 2 runs.
- wide: `t269s MODE 20000 16 100 0 l` (issue 269's race with a vector of 16 elements in each list cell: lists only, a tuple with two pointers, nested vectors), 2 runs per row, alternating. Right: exit 0 and `ok` (every payload reached is intact). This reaches the fix's sequence branch, which t269's lists never do.
- TEMPORARY (branch tmp-combo-g1a): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1a (426ace55e: fork PRs 38 43 45 46 50 52 54 55 56 57 58, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `mes`: `combo-g1a in place of mes (temporary)` (fork:426ace55e6ffe3006755c092d8a83a380df56596), tree 47e7ab2cd, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 391; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (1)</summary>

```
wide vvec1, main, procs 4 run 1: SIGSEGV, fault address 0x761595e8cd08, frames: make_entangled < foreachObjptrInObject.constprop.0.isra.0 < make_entangled < foreachObjptrInObject.constprop.0.isra.0
```
</details>

