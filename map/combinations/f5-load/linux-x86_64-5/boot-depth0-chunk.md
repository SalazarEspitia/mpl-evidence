### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 23:18 UTC, 129 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| load: host | 7.0.0-1020-azure; AMD EPYC 9V74 80-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor Microsoft; steal over the part 0.00% | - | - | - |
| load: quiet, fix, procs 4 | 40 right of 40; median 9 MB, largest 22 MB, over 16 MB in 1, over 64 MB in 0 of 40; median 66 ms | - | - | - |
| load: quiet, fix, runs above 64 MB | no runs | - | - | - |
| load: quiet, fix, runs at most 64 MB | 40 runs; 66 ms, user 0.073 s, system 0.013 s, context switches 2604 voluntary and 1 involuntary, minor faults 2284; collection time over wall time 0.10; per collection 0.9 MB given, 12 us; lgc 2311-2758 (2430.6) cc 530-543 (542.7) ccMB 459-460 (459.0) ccus 6000-9000 (6925.0) ccmaxproc 136-177 (154.7) | - | - | - |
| load: quiet, fad, procs 4 | 40 right of 40; median 9 MB, largest 14 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 65 ms | - | - | - |
| load: quiet, fad, runs above 64 MB | no runs | - | - | - |
| load: quiet, fad, runs at most 64 MB | 40 runs; 65 ms, user 0.073 s, system 0.011 s, context switches 2553 voluntary and 4 involuntary, minor faults 2240; collection time over wall time 0.12; per collection 0.9 MB given, 14 us; lgc 2251-2897 (2381.2) cc 538-543 (542.8) ccMB 459-460 (459.0) ccus 6000-10000 (7725.0) ccmaxproc 139-181 (154.2) | - | - | - |
| load: quiet, fadn, procs 4 | 40 right of 40; median 9 MB, largest 34 MB, over 16 MB in 1, over 64 MB in 0 of 40; median 65 ms | - | - | - |
| load: quiet, fadn, runs above 64 MB | no runs | - | - | - |
| load: quiet, fadn, runs at most 64 MB | 40 runs; 65 ms, user 0.071 s, system 0.015 s, context switches 2597 voluntary and 2 involuntary, minor faults 2364; collection time over wall time 0.11; per collection 0.9 MB given, 12 us; lgc 2240-2931 (2433.4) cc 518-543 (542.4) ccMB 459-460 (459.0) ccus 6000-12000 (6975.0) ccmaxproc 137-169 (150.7) | - | - | - |
| load: sampler, fix, procs 4 | 40 right of 40; median 19 MB, largest 53 MB, over 16 MB in 25, over 64 MB in 0 of 40; median 255 ms | - | - | - |
| load: sampler, fix, runs above 64 MB | no runs | - | - | - |
| load: sampler, fix, runs at most 64 MB | 40 runs; 254 ms, user 0.086 s, system 0.020 s, context switches 2869 voluntary and 77 involuntary, minor faults 5806; collection time over wall time 0.04; per collection 0.9 MB given, 21 us; lgc 2373-3207 (2707.5) cc 491-543 (526.4) ccMB 459-460 (459.2) ccus 7000-18000 (11075.0) ccmaxproc 134-163 (146.8) | - | - | - |
| load: sampler, fad, procs 4 | 40 right of 40; median 17 MB, largest 87 MB, over 16 MB in 21, over 64 MB in 2 of 40; median 255 ms | - | - | - |
| load: sampler, fad, runs above 64 MB | 2 runs; 257 ms, user 0.105 s, system 0.060 s, context switches 3927 voluntary and 102 involuntary, minor faults 19755; collection time over wall time 0.10; per collection 1.1 MB given, 58 us; lgc 3569-3818 (3693.5) cc 434-468 (451.0) ccMB 459-459 (459.0) ccus 26000-27000 (26500.0) ccmaxproc 122-139 (130.5) | - | - | - |
| load: sampler, fad, runs at most 64 MB | 38 runs; 255 ms, user 0.089 s, system 0.018 s, context switches 2854 voluntary and 81 involuntary, minor faults 5334; collection time over wall time 0.05; per collection 0.9 MB given, 22 us; lgc 2350-3350 (2696.0) cc 487-543 (528.4) ccMB 459-460 (459.3) ccus 7000-22000 (11894.7) ccmaxproc 133-186 (151.9) | - | - | - |
| load: sampler, fadn, procs 4 | 40 right of 40; median 19 MB, largest 75 MB, over 16 MB in 23, over 64 MB in 2 of 40; median 255 ms | - | - | - |
| load: sampler, fadn, runs above 64 MB | 2 runs; 254 ms, user 0.110 s, system 0.050 s, context switches 4067 voluntary and 78 involuntary, minor faults 18315; collection time over wall time 0.09; per collection 1.1 MB given, 48 us; lgc 3764-3910 (3837.0) cc 451-453 (452.0) ccMB 459-459 (459.0) ccus 21000-23000 (22000.0) ccmaxproc 117-143 (130.0) | - | - | - |
| load: sampler, fadn, runs at most 64 MB | 38 runs; 255 ms, user 0.087 s, system 0.020 s, context switches 2921 voluntary and 85 involuntary, minor faults 5891; collection time over wall time 0.04; per collection 0.9 MB given, 21 us; lgc 2377-3484 (2756.7) cc 468-543 (525.3) ccMB 459-460 (459.3) ccus 7000-21000 (11052.6) ccmaxproc 122-170 (148.0) | - | - | - |
| load: load1, fad, procs 4 | 40 right of 40; median 9 MB, largest 33 MB, over 16 MB in 2, over 64 MB in 0 of 40; median 73 ms | - | - | - |
| load: load1, fad, runs above 64 MB | no runs | - | - | - |
| load: load1, fad, runs at most 64 MB | 40 runs; 74 ms, user 0.086 s, system 0.010 s, context switches 2774 voluntary and 80 involuntary, minor faults 2527; collection time over wall time 0.11; per collection 0.9 MB given, 15 us; lgc 2445-2983 (2628.3) cc 514-543 (541.6) ccMB 459-460 (459.1) ccus 7000-15000 (8400.0) ccmaxproc 137-167 (152.0) | - | - | - |
| load: load1, fadn, procs 4 | 40 right of 40; median 9 MB, largest 33 MB, over 16 MB in 2, over 64 MB in 0 of 40; median 75 ms | - | - | - |
| load: load1, fadn, runs above 64 MB | no runs | - | - | - |
| load: load1, fadn, runs at most 64 MB | 40 runs; 75 ms, user 0.089 s, system 0.012 s, context switches 2855 voluntary and 78 involuntary, minor faults 2593; collection time over wall time 0.10; per collection 0.9 MB given, 14 us; lgc 2465-3385 (2702.8) cc 518-543 (541.3) ccMB 459-460 (459.1) ccus 6000-12000 (7725.0) ccmaxproc 138-184 (156.1) | - | - | - |
| load: load2, fad, procs 4 | 40 right of 40; median 193 MB, largest 400 MB, over 16 MB in 31, over 64 MB in 28 of 40; median 261 ms | - | - | - |
| load: load2, fad, runs above 64 MB | 28 runs; 307 ms, user 0.231 s, system 0.198 s, context switches 9795 voluntary and 3089 involuntary, minor faults 61876; collection time over wall time 0.37; per collection 5.0 MB given, 1533 us; lgc 4349-13748 (9231.2) cc 22-226 (120.4) ccMB 156-456 (361.8) ccus 62000-163000 (112785.7) ccmaxproc 8-75 (39.7) | - | - | - |
| load: load2, fad, runs at most 64 MB | 12 runs; 100 ms, user 0.104 s, system 0.017 s, context switches 2472 voluntary and 227 involuntary, minor faults 3523; collection time over wall time 0.11; per collection 0.9 MB given, 21 us; lgc 2163-2498 (2334.9) cc 524-543 (535.6) ccMB 459-460 (459.3) ccus 8000-15000 (11416.7) ccmaxproc 142-172 (153.7) | - | - | - |
| load: load2, fadn, procs 4 | 40 right of 40; median 160 MB, largest 355 MB, over 16 MB in 38, over 64 MB in 32 of 40; median 232 ms | - | - | - |
| load: load2, fadn, runs above 64 MB | 32 runs; 263 ms, user 0.210 s, system 0.157 s, context switches 8181 voluntary and 2681 involuntary, minor faults 48949; collection time over wall time 0.36; per collection 3.7 MB given, 848 us; lgc 3604-12409 (7672.4) cc 26-449 (176.8) ccMB 232-459 (412.2) ccus 29000-143000 (92531.2) ccmaxproc 9-127 (60.0) | - | - | - |
| load: load2, fadn, runs at most 64 MB | 8 runs; 102 ms, user 0.106 s, system 0.019 s, context switches 2571 voluntary and 233 involuntary, minor faults 5291; collection time over wall time 0.11; per collection 0.9 MB given, 21 us; lgc 2239-2969 (2433.5) cc 500-543 (527.5) ccMB 459-460 (459.4) ccus 7000-18000 (11375.0) ccmaxproc 144-161 (151.1) | - | - | - |
| load: top-ref, fad, procs 4, through ev_run | 40 right of 40 | 0.08 s | right (5050) | - |
| load: peak memory, fad, through ev_run | median 14 MB, largest 132 MB, over 16 MB in 14, over 64 MB in 2 of 40 | - | - | - |

- TEMPORARY (branch tmp-f5s-load): load: top-ref-stats 100000 at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; sampler = lib.sh's memory sampling loop beside it (ev_mem on the process tree every 0.2 s, as ev_exec does); load1, load2 = one or two busy shell loops beside it. Builds: fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278. The last rows are plain top-ref on fad through ev_run, as in the folder's earlier tables. Counters as in tmp-f5s-rate (cc, ccMB, ccus: concurrent collections finished, MB reclaimed, microseconds; lgc local collections; ccmaxproc the most collections by one processor).

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `fadn`: `fork PR 5 on ad125186b without upstream PR 278 (probe, temporary)` (fork:8304962e75fdc7776c717eacc07bd68022f7e580), tree 8ef3bc6c6, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 132; each run's in runs.tsv.

