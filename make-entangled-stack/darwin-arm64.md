### make_entangled's recursion and the C stack (issue 269): upstream main against fork PR 38

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-05 04:11 UTC, 44 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269, main, procs 3, n 20000 | 2 right of 3; 1 crashed (SIGILL) | 0.02 s | right (Linux 5 of 5 at procs 4; macOS 20 of 20) | - |
| t269, fix, procs 3, n 20000 | 3 right of 3 | 0.02 s | all right (Linux 5 of 5 in every cell up to procs 16; macOS 10 of 10) | yes |
| t269, main, procs 3, n 100000 | 0 right of 3; 3 crashed (SIGILL x2, SIGSEGV) | - | right on Linux at procs 4 (9 of 10; it crashes at procs 16); on macOS's 512 KiB worker stacks some runs overflow (procs 8: 4 of 10 right) | - |
| t269, fix, procs 3, n 100000 | 3 right of 3 | 0.03 s | all right (Linux 5 of 5 in every cell up to procs 16; macOS 10 of 10) | yes |
| t269, main, procs 3, n 500000 | 0 right of 3; 3 crashed (SIGILL x2, SIGSEGV) | - | crashes on Linux (procs 4: 0 of 5, SIGSEGV, the stack guard); macOS procs 8: 1 of 10 right (SIGBUS) | yes |
| t269, fix, procs 3, n 500000 | 3 right of 3 | 0.09 s | all right (Linux 5 of 5 in every cell up to procs 16; macOS 10 of 10) | yes |
| t269 debug runtime, fix, procs 3, n 20000 | 2 right of 2 | 4.80 s | all right, no assertion (Linux 3 of 3 at procs 4; macOS 5 of 5) | yes |
| wide vlist, main, procs 3 | 0 right of 2; 2 crashed (SIGILL x2) | - | macOS: about half the runs overflow the C stack (procs 4); Linux (8 MiB stacks): not run at this size | yes |
| wide vlist, fix, procs 3 | 2 right of 2 | 0.09 s | all right (macOS: 51 of 51 over every layout and both patterns, procs 4 and 8) | yes |
| wide vtup2, main, procs 3 | 0 right of 2; 2 crashed (SIGILL x2) | - | macOS: about half the runs overflow the C stack (procs 4); Linux (8 MiB stacks): not run at this size | yes |
| wide vtup2, fix, procs 3 | 2 right of 2 | 0.15 s | all right (macOS: 51 of 51 over every layout and both patterns, procs 4 and 8) | yes |
| wide vvec1, main, procs 3 | 0 right of 2; 2 crashed (SIGILL x2) | - | macOS: about half the runs overflow the C stack (procs 4); Linux (8 MiB stacks): not run at this size | yes |
| wide vvec1, fix, procs 3 | 2 right of 2 | 0.25 s | all right (macOS: 51 of 51 over every layout and both patterns, procs 4 and 8) | yes |

Expectations (manifest.sh, finding): 11 of 11 rows match.

- t269: `t269 N` (the program of issue 269), compiled with `-detect-entanglement true`; 3 runs per row, main and the fix alternating, procs 3. Right: exit 0 and two numbers. A crash on main is the worker's C stack overflowing in make_entangled's recursion: SIGSEGV on Linux; on macOS SIGBUS, which shows here as SIGILL: the backtrace handler linked in (segvbt.c) can't run on the overflowed stack, and macOS then kills the program with SIGILL.
- debug: the fix compiled with `-debug true` (its traverseAndCheck uses the same explicit stack), 2 runs.
- wide: `t269s MODE 20000 16 100 0 l` (issue 269's race with a vector of 16 elements in each list cell: lists only, a tuple with two pointers, nested vectors), 2 runs per row, alternating. Right: exit 0 and `ok` (every payload reached is intact). This reaches the fix's sequence branch, which t269's lists never do.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `mes`: `fix-make-entangled-worklist (fork PR 38)` (fork:9d284b36d68724d2a603dcc291cbc5d5e1487d14), tree 25bb16487, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 334; each run's in runs.tsv.

