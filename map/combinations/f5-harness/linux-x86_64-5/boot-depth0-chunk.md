### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-06 00:14 UTC, 160 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| top-ref, main, procs 1 | 3 right of 3 | 0.63 s | right (5050) | yes |
| top-ref, fix, procs 1 | 3 right of 3 | 0.06 s | right (5050) | yes |
| top-ref peak memory, procs 1 | main largest 544 MB, fix largest 4 MB; fix at most 64 MB: yes; main above 64 MB: yes | - | main 543-546 MB, the fix 3-4 MB (Linux, macOS) | yes |
| top-ref, main, procs 4 | 40 right of 40 | 0.42 s | right (5050) | yes |
| top-ref, fix, procs 4 | 40 right of 40 | 0.08 s | right (5050) | yes |
| top-ref peak memory, procs 4 | main 566-579 MB, fix median 9 MB, largest 9 MB, over 64 MB in 0 of 40; every fix run below every main run: yes; fix median at most 64 MB: yes | - | procs 4: main 558-582 MB (Linux CI), 484-494 (macOS); the fix 7-8 MB on the Mac and a 16-core Linux machine; on GitHub's 4-core runners a median of 14-43 MB on most hosts, but on AWS Intel hosts 40-60% of the runs keep 100-405 MB | yes |
| remembered downptr 0->1 lines, n 2000, procs 1 | main 2000, fix 0 | - | main 2000, fix 0 (Linux, macOS) | yes |
| harness: host | 7.0.0-1020-azure; AMD EPYC 7763 64-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); bash 5.3.9(1)-release; reads /proc with builtins: yes; waits without sleep: yes | - | - | - |
| harness: one look at a running program | old: 22.1 ms and about 13 processes started; new: 520 us and 0 processes (the new look reported 8532 KB in use for the sleeping process) | - | - | - |
| harness: ev_exec's self-test | true: exit rc 0, 2 MB (time); exit 3: exit rc 3, 2 MB (time); SIGSEGV: signal SIGSEGV rc 139, 10 MB (time); sleep 30 under a 1 s limit: hung rc 137, 13 MB (sampled), 1000 ms; 400 MB under a 100 MB cap: memory rc 137, 416 MB (sampled); the same in a child process: memory rc 137, 416 MB (sampled); 300 MB for 1 s: exit rc 0, 310 MB (time); the same without time: exit rc 0, 315 MB (sampled); test programs left running: 0 | - | - | - |
| harness: 100,000 updates, quiet | 40 right of 40; median 9 MB, largest 29 MB, over 16 MB in 1, over 64 MB in 0 of 40; collections finished 542, involuntary context switches 7 (means) | - | - | - |
| harness: 100,000 updates, old | 40 right of 40; median 17 MB, largest 107 MB, over 16 MB in 21, over 64 MB in 1 of 40; collections finished 521, involuntary context switches 131 (means) | - | - | - |
| harness: 100,000 updates, new | 40 right of 40; median 9 MB, largest 34 MB, over 16 MB in 2, over 64 MB in 0 of 40; collections finished 541, involuntary context switches 8 (means) | - | - | - |
| harness: top-ref-stats, fad, 100,000 updates, procs 4, through ev_run | 40 right of 40 | 0.08 s | right (5050) | - |
| harness: 100,000 updates, through ev_run (the changed harness) | 40 right of 40; median 9 MB, largest 11 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 79 ms | - | - | - |
| harness: 1,000,000 updates, quiet | 20 right of 20; median 9 MB, largest 22 MB, over 16 MB in 1, over 64 MB in 0 of 20; collections finished 5433, involuntary context switches 14 (means) | - | - | - |
| harness: 1,000,000 updates, old | 20 right of 20; median 25 MB, largest 432 MB, over 16 MB in 17, over 64 MB in 4 of 20; collections finished 5358, involuntary context switches 394 (means) | - | - | - |
| harness: 1,000,000 updates, new | 20 right of 20; median 9 MB, largest 154 MB, over 16 MB in 1, over 64 MB in 1 of 20; collections finished 5414, involuntary context switches 108 (means) | - | - | - |
| harness: top-ref-stats, fad, 1,000,000 updates, procs 4, through ev_run | 20 right of 20 | 0.70 s | right (5050) | - |
| harness: 1,000,000 updates, through ev_run (the changed harness) | 20 right of 20; median 9 MB, largest 23 MB, over 16 MB in 1, over 64 MB in 0 of 20; median 696 ms | - | - | - |

Expectations (manifest.sh, finding): 7 of 7 rows match.

- peak: `top-ref 100000` (a top-level ref given a fresh 100-element list 100,000 times), compiled with `-default-type int64`, 3 runs per build at procs 1 and 40 at procs 4, alternating; peak memory as lib.sh measures it. The log lines: `@mpl procs 1 log-level hh-promotion:info -- 2000`.
- TEMPORARY (branch tmp-f5s-harness): harness: top-ref-stats (top-ref with MPL.GC's counters at exit) on fad (fork PR 5 on upstream ad125186b) at procs 4, 40 runs of 100,000 updates and 20 of 1,000,000 per mode, interleaved, each under GNU time -v (runs/harness.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; old = the watch loop as it was before this branch's common/lib.sh (ev_mem over ev__tree, the clock and sleep, from the program's start); new = the new loop (ev__nap, then ev__look and ev__nap). The rows 'through ev_run' are the program run by ev_run, as any folder's rows. The peak rows above them are the folder's own, with 40 runs at procs 4.

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 579; each run's in runs.tsv.

