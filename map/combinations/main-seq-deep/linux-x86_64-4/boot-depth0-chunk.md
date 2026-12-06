### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-06 02:17 UTC, 136 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| upstream: host | 7.0.0-1020-azure; AMD EPYC 9V45 96-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); the two CPUs used: 0,2; upstream main ad125186b | - | - | - |
| seq: procs 1 | 40 right of 40; median 9 MB, largest 10 MB, over 64 MB in 0 of 40; median 43 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 4, 4 CPUs | 40 right of 40; median 28 MB, largest 28 MB, over 64 MB in 0 of 40; median 59 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 4, 2 CPUs (taskset) | 40 right of 40; median 28 MB, largest 78 MB, over 64 MB in 3 of 40; median 63 ms; collections finished 97 (mean) | - | - | - |
| seq: procs 2, 2 CPUs (taskset) | 40 right of 40; median 16 MB, largest 16 MB, over 64 MB in 0 of 40; median 44 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 8, 4 CPUs | 40 right of 40; median 52 MB, largest 57 MB, over 64 MB in 0 of 40; median 98 ms; collections finished 98 (mean) | - | - | - |
| seq: procs 4, 4 CPUs, two busy loops | 40 right of 40; median 106 MB, largest 321 MB, over 64 MB in 31 of 40; median 128 ms; collections finished 73 (mean) | - | - | - |
| seq: plain program, procs 4, 4 CPUs | 40 right of 40; median 15 MB, largest 16 MB, over 64 MB in 0 of 40; median 50 ms | - | - | - |
| seq: plain program, procs 4, 2 CPUs (taskset) | 40 right of 40; median 16 MB, largest 66 MB, over 64 MB in 1 of 40; median 53 ms | - | - | - |
| seq: long, procs 1 | 20 right of 20; median 9 MB, largest 10 MB, over 64 MB in 0 of 20; median 342 ms; collections finished 979 (mean) | - | - | - |
| seq: long, procs 4, 4 CPUs | 20 right of 20; median 28 MB, largest 28 MB, over 64 MB in 0 of 20; median 431 ms; collections finished 979 (mean) | - | - | - |
| seq: long, procs 4, 2 CPUs (taskset) | 20 right of 20; median 34 MB, largest 110 MB, over 64 MB in 8 of 20; median 401 ms; collections finished 973 (mean) | - | - | - |
| deep: depth 1000 (2000 times) | release 8 ms (walked 0); debug, default heartbeat: 10 ms (walked 131); debug, heartbeat-us 5000: 9 ms (walked 0); debug, heartbeat-us 50000: 10 ms (walked 0) | - | - | - |
| deep: depth 5000 (400 times) | release 8 ms (walked 0); debug, default heartbeat: 10 ms (walked 2820); debug, heartbeat-us 5000: 10 ms (walked 0); debug, heartbeat-us 50000: 9 ms (walked 0) | - | - | - |
| deep: depth 20000 (100 times) | release 8 ms (walked 0); debug, default heartbeat: 26 ms (walked 19572); debug, heartbeat-us 5000: 10 ms (walked 0); debug, heartbeat-us 50000: 10 ms (walked 0) | - | - | - |
| deep: depth 100000 (20 times) | release 9 ms (walked 0); debug, default heartbeat: not finished in 60 s; debug, heartbeat-us 5000: 10 ms (walked 0); debug, heartbeat-us 50000: 10 ms (walked 0) | - | - | - |

- TEMPORARY (branch tmp-f5s-upstream): seq: upstream main ad125186b alone. top-ref-late (a top-level ref created after a 100,000-element array, given a fresh 100-element list N times; only the last list is live) with MPL.GC's counters, compiled with -default-type int64, N = 100,000 (40 runs per setting) and N = 1,000,000 ('long', 20 runs); 'plain program' is the same without the counters, compiled with no option. Each run under GNU time -v with nothing beside it, except 'two busy loops'. 'taskset' confines the program to the two CPUs named in the host row. Every run's line: runs/upstream.tsv.
- TEMPORARY (branch tmp-f5s-upstream): deep: upstream main ad125186b alone, at procs 1. deep.sml calls a function that recurses DEPTH frames deep (not a tail call) 2,000,000 / DEPTH times, so every row makes the same 2,000,000 calls; then prints MPL.GC.maxStackFramesWalkedForHeartbeat, which the runtime only counts with assertions on ('walked'). One run per cell, limit 60 s. release = the default runtime; debug = -debug-runtime true, at the default heartbeat period (500 microseconds) and with @mpl heartbeat-us 5000 and 50000.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

