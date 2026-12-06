### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-06 02:18 UTC, 229 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| upstream: host | 7.0.0-1020-azure; AMD EPYC 7763 64-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); the two CPUs used: 0,2; upstream main ad125186b | - | - | - |
| seq: procs 1 | 40 right of 40; median 9 MB, largest 10 MB, over 64 MB in 0 of 40; median 64 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 4, 4 CPUs | 40 right of 40; median 28 MB, largest 28 MB, over 64 MB in 0 of 40; median 87 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 4, 2 CPUs (taskset) | 40 right of 40; median 28 MB, largest 70 MB, over 64 MB in 1 of 40; median 83 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 2, 2 CPUs (taskset) | 40 right of 40; median 16 MB, largest 16 MB, over 64 MB in 0 of 40; median 66 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 8, 4 CPUs | 40 right of 40; median 52 MB, largest 53 MB, over 64 MB in 0 of 40; median 136 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 4, 4 CPUs, two busy loops | 40 right of 40; median 71 MB, largest 410 MB, over 64 MB in 26 of 40; median 162 ms; collections finished 81 (mean) | - | - | - |
| seq: plain program, procs 4, 4 CPUs | 40 right of 40; median 15 MB, largest 16 MB, over 64 MB in 0 of 40; median 78 ms | - | - | - |
| seq: plain program, procs 4, 2 CPUs (taskset) | 40 right of 40; median 16 MB, largest 50 MB, over 64 MB in 0 of 40; median 76 ms | - | - | - |
| seq: long, procs 1 | 20 right of 20; median 9 MB, largest 10 MB, over 64 MB in 0 of 20; median 550 ms; collections finished 979 (mean) | - | - | - |
| seq: long, procs 4, 4 CPUs | 20 right of 20; median 28 MB, largest 28 MB, over 64 MB in 0 of 20; median 632 ms; collections finished 979 (mean) | - | - | - |
| seq: long, procs 4, 2 CPUs (taskset) | 20 right of 20; median 28 MB, largest 1335 MB, over 64 MB in 5 of 20; median 539 ms; collections finished 945 (mean) | - | - | - |
| deep: depth 1000 (2000 times) | release 11 ms (walked 0); debug, default heartbeat: 16 ms (walked 820); debug, heartbeat-us 5000: 13 ms (walked 0); debug, heartbeat-us 50000: 15 ms (walked 0) | - | - | - |
| deep: depth 5000 (400 times) | release 12 ms (walked 0); debug, default heartbeat: 14 ms (walked 4589); debug, heartbeat-us 5000: 13 ms (walked 0); debug, heartbeat-us 50000: 13 ms (walked 0) | - | - | - |
| deep: depth 20000 (100 times) | release 11 ms (walked 0); debug, default heartbeat: not finished in 60 s; debug, heartbeat-us 5000: 13 ms (walked 0); debug, heartbeat-us 50000: 13 ms (walked 0) | - | - | - |
| deep: depth 100000 (20 times) | release 12 ms (walked 0); debug, default heartbeat: not finished in 60 s; debug, heartbeat-us 5000: 18 ms (walked 89506); debug, heartbeat-us 50000: 13 ms (walked 0) | - | - | - |

- TEMPORARY (branch tmp-f5s-upstream): seq: upstream main ad125186b alone. top-ref-late (a top-level ref created after a 100,000-element array, given a fresh 100-element list N times; only the last list is live) with MPL.GC's counters, compiled with -default-type int64, N = 100,000 (40 runs per setting) and N = 1,000,000 ('long', 20 runs); 'plain program' is the same without the counters, compiled with no option. Each run under GNU time -v with nothing beside it, except 'two busy loops'. 'taskset' confines the program to the two CPUs named in the host row. Every run's line: runs/upstream.tsv.
- TEMPORARY (branch tmp-f5s-upstream): deep: upstream main ad125186b alone, at procs 1. deep.sml calls a function that recurses DEPTH frames deep (not a tail call) 2,000,000 / DEPTH times, so every row makes the same 2,000,000 calls; then prints MPL.GC.maxStackFramesWalkedForHeartbeat, which the runtime only counts with assertions on ('walked'). One run per cell, limit 60 s. release = the default runtime; debug = -debug-runtime true, at the default heartbeat period (500 microseconds) and with @mpl heartbeat-us 5000 and 50000.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

