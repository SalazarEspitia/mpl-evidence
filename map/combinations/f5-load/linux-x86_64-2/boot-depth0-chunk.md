### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 23:17 UTC, 118 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| load: host | 7.0.0-1020-azure; AMD EPYC 9V74 80-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor Microsoft; steal over the part 0.00% | - | - | - |
| load: quiet, fix, procs 4 | 40 right of 40; median 9 MB, largest 9 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 60 ms | - | - | - |
| load: quiet, fix, runs above 64 MB | no runs | - | - | - |
| load: quiet, fix, runs at most 64 MB | 40 runs; 60 ms, user 0.068 s, system 0.010 s, context switches 2366 voluntary and 1 involuntary, minor faults 2214; collection time over wall time 0.12; per collection 0.9 MB given, 12 us; lgc 2134-2334 (2208.1) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 6000-8000 (7000.0) ccmaxproc 138-180 (153.8) | - | - | - |
| load: quiet, fad, procs 4 | 40 right of 40; median 9 MB, largest 11 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 60 ms | - | - | - |
| load: quiet, fad, runs above 64 MB | no runs | - | - | - |
| load: quiet, fad, runs at most 64 MB | 40 runs; 60 ms, user 0.068 s, system 0.010 s, context switches 2357 voluntary and 2 involuntary, minor faults 2219; collection time over wall time 0.13; per collection 0.9 MB given, 14 us; lgc 2124-2306 (2196.5) cc 541-543 (543.0) ccMB 459-459 (459.0) ccus 6000-9000 (7775.0) ccmaxproc 140-182 (157.3) | - | - | - |
| load: quiet, fadn, procs 4 | 40 right of 40; median 9 MB, largest 14 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 60 ms | - | - | - |
| load: quiet, fadn, runs above 64 MB | no runs | - | - | - |
| load: quiet, fadn, runs at most 64 MB | 40 runs; 60 ms, user 0.068 s, system 0.009 s, context switches 2375 voluntary and 2 involuntary, minor faults 2244; collection time over wall time 0.12; per collection 0.9 MB given, 12 us; lgc 2141-2319 (2220.4) cc 532-543 (542.7) ccMB 459-459 (459.0) ccus 6000-9000 (7025.0) ccmaxproc 140-179 (155.9) | - | - | - |
| load: sampler, fix, procs 4 | 40 right of 40; median 17 MB, largest 55 MB, over 16 MB in 21, over 64 MB in 0 of 40; median 250 ms | - | - | - |
| load: sampler, fix, runs above 64 MB | no runs | - | - | - |
| load: sampler, fix, runs at most 64 MB | 40 runs; 250 ms, user 0.079 s, system 0.017 s, context switches 2603 voluntary and 72 involuntary, minor faults 4904; collection time over wall time 0.04; per collection 0.9 MB given, 20 us; lgc 2158-3250 (2454.8) cc 493-543 (529.4) ccMB 459-460 (459.4) ccus 7000-17000 (10600.0) ccmaxproc 133-177 (151.5) | - | - | - |
| load: sampler, fad, procs 4 | 40 right of 40; median 19 MB, largest 88 MB, over 16 MB in 28, over 64 MB in 3 of 40; median 251 ms | - | - | - |
| load: sampler, fad, runs above 64 MB | 3 runs; 251 ms, user 0.103 s, system 0.060 s, context switches 4128 voluntary and 83 involuntary, minor faults 21574; collection time over wall time 0.10; per collection 1.1 MB given, 56 us; lgc 3764-4005 (3861.7) cc 427-450 (440.3) ccMB 459-459 (459.0) ccus 24000-27000 (25000.0) ccmaxproc 129-157 (143.3) | - | - | - |
| load: sampler, fad, runs at most 64 MB | 37 runs; 251 ms, user 0.082 s, system 0.018 s, context switches 2699 voluntary and 77 involuntary, minor faults 5424; collection time over wall time 0.05; per collection 0.9 MB given, 23 us; lgc 2169-3068 (2533.9) cc 480-543 (525.1) ccMB 459-460 (459.4) ccus 8000-19000 (12405.4) ccmaxproc 132-184 (149.0) | - | - | - |
| load: sampler, fadn, procs 4 | 40 right of 40; median 15 MB, largest 54 MB, over 16 MB in 19, over 64 MB in 0 of 40; median 251 ms | - | - | - |
| load: sampler, fadn, runs above 64 MB | no runs | - | - | - |
| load: sampler, fadn, runs at most 64 MB | 40 runs; 251 ms, user 0.080 s, system 0.017 s, context switches 2614 voluntary and 76 involuntary, minor faults 4872; collection time over wall time 0.04; per collection 0.9 MB given, 19 us; lgc 2139-3145 (2455.8) cc 482-543 (530.2) ccMB 459-460 (459.4) ccus 7000-15000 (10100.0) ccmaxproc 137-173 (152.8) | - | - | - |
| load: load1, fad, procs 4 | 40 right of 40; median 9 MB, largest 28 MB, over 16 MB in 2, over 64 MB in 0 of 40; median 68 ms | - | - | - |
| load: load1, fad, runs above 64 MB | no runs | - | - | - |
| load: load1, fad, runs at most 64 MB | 40 runs; 69 ms, user 0.081 s, system 0.011 s, context switches 2622 voluntary and 75 involuntary, minor faults 2488; collection time over wall time 0.12; per collection 0.9 MB given, 15 us; lgc 2295-3062 (2495.2) cc 522-543 (541.7) ccMB 459-460 (459.1) ccus 7000-13000 (8400.0) ccmaxproc 143-178 (154.4) | - | - | - |
| load: load1, fadn, procs 4 | 40 right of 40; median 9 MB, largest 20 MB, over 16 MB in 2, over 64 MB in 0 of 40; median 68 ms | - | - | - |
| load: load1, fadn, runs above 64 MB | no runs | - | - | - |
| load: load1, fadn, runs at most 64 MB | 40 runs; 69 ms, user 0.081 s, system 0.009 s, context switches 2600 voluntary and 71 involuntary, minor faults 2541; collection time over wall time 0.11; per collection 0.9 MB given, 14 us; lgc 2308-2896 (2467.3) cc 528-543 (541.5) ccMB 459-460 (459.1) ccus 6000-10000 (7800.0) ccmaxproc 139-176 (153.9) | - | - | - |
| load: load2, fad, procs 4 | 40 right of 40; median 157 MB, largest 402 MB, over 16 MB in 33, over 64 MB in 29 of 40; median 215 ms | - | - | - |
| load: load2, fad, runs above 64 MB | 29 runs; 242 ms, user 0.180 s, system 0.155 s, context switches 7712 voluntary and 2232 involuntary, minor faults 49789; collection time over wall time 0.35; per collection 2.8 MB given, 632 us; lgc 3313-12574 (7321.7) cc 71-481 (198.2) ccMB 175-459 (384.6) ccus 22000-123000 (83517.2) ccmaxproc 25-136 (61.0) | - | - | - |
| load: load2, fad, runs at most 64 MB | 11 runs; 94 ms, user 0.094 s, system 0.018 s, context switches 2547 voluntary and 313 involuntary, minor faults 5517; collection time over wall time 0.15; per collection 0.9 MB given, 30 us; lgc 2153-3061 (2408.0) cc 437-543 (520.5) ccMB 458-460 (459.5) ccus 9000-39000 (15090.9) ccmaxproc 135-183 (151.5) | - | - | - |
| load: load2, fadn, procs 4 | 40 right of 40; median 123 MB, largest 246 MB, over 16 MB in 35, over 64 MB in 31 of 40; median 186 ms | - | - | - |
| load: load2, fadn, runs above 64 MB | 31 runs; 210 ms, user 0.162 s, system 0.123 s, context switches 6506 voluntary and 1854 involuntary, minor faults 38656; collection time over wall time 0.33; per collection 2.2 MB given, 346 us; lgc 3115-9135 (6134.9) cc 95-461 (233.9) ccMB 335-459 (422.0) ccus 25000-114000 (68193.5) ccmaxproc 30-143 (69.6) | - | - | - |
| load: load2, fadn, runs at most 64 MB | 9 runs; 91 ms, user 0.089 s, system 0.019 s, context switches 2497 voluntary and 250 involuntary, minor faults 5178; collection time over wall time 0.13; per collection 0.9 MB given, 22 us; lgc 2219-2651 (2362.9) cc 492-543 (526.4) ccMB 432-460 (456.2) ccus 8000-19000 (11888.9) ccmaxproc 139-163 (152.9) | - | - | - |
| load: top-ref, fad, procs 4, through ev_run | 40 right of 40 | 0.07 s | right (5050) | - |
| load: peak memory, fad, through ev_run | median 14 MB, largest 117 MB, over 16 MB in 13, over 64 MB in 3 of 40 | - | - | - |

- TEMPORARY (branch tmp-f5s-load): load: top-ref-stats 100000 at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; sampler = lib.sh's memory sampling loop beside it (ev_mem on the process tree every 0.2 s, as ev_exec does); load1, load2 = one or two busy shell loops beside it. Builds: fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278. The last rows are plain top-ref on fad through ev_run, as in the folder's earlier tables. Counters as in tmp-f5s-rate (cc, ccMB, ccus: concurrent collections finished, MB reclaimed, microseconds; lgc local collections; ccmaxproc the most collections by one processor).

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `fadn`: `fork PR 5 on ad125186b without upstream PR 278 (probe, temporary)` (fork:8304962e75fdc7776c717eacc07bd68022f7e580), tree 8ef3bc6c6, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 117; each run's in runs.tsv.

