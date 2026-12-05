### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 23:18 UTC, 137 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| load: host | 7.0.0-1020-azure; AMD EPYC 7763 64-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor Microsoft; steal over the part 0.00% | - | - | - |
| load: quiet, fix, procs 4 | 40 right of 40; median 9 MB, largest 9 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 79 ms | - | - | - |
| load: quiet, fix, runs above 64 MB | no runs | - | - | - |
| load: quiet, fix, runs at most 64 MB | 40 runs; 79 ms, user 0.104 s, system 0.013 s, context switches 2995 voluntary and 5 involuntary, minor faults 2190; collection time over wall time 0.11; per collection 0.9 MB given, 16 us; lgc 2758-2956 (2851.6) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 8000-10000 (9075.0) ccmaxproc 141-194 (161.6) | - | - | - |
| load: quiet, fad, procs 4 | 40 right of 40; median 9 MB, largest 26 MB, over 16 MB in 1, over 64 MB in 0 of 40; median 80 ms | - | - | - |
| load: quiet, fad, runs above 64 MB | no runs | - | - | - |
| load: quiet, fad, runs at most 64 MB | 40 runs; 80 ms, user 0.104 s, system 0.016 s, context switches 3054 voluntary and 5 involuntary, minor faults 2301; collection time over wall time 0.12; per collection 0.9 MB given, 18 us; lgc 2756-3220 (2885.1) cc 524-543 (542.5) ccMB 459-459 (459.0) ccus 9000-15000 (10075.0) ccmaxproc 141-209 (168.1) | - | - | - |
| load: quiet, fadn, procs 4 | 40 right of 40; median 9 MB, largest 9 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 79 ms | - | - | - |
| load: quiet, fadn, runs above 64 MB | no runs | - | - | - |
| load: quiet, fadn, runs at most 64 MB | 40 runs; 79 ms, user 0.102 s, system 0.015 s, context switches 3009 voluntary and 4 involuntary, minor faults 2190; collection time over wall time 0.11; per collection 0.9 MB given, 16 us; lgc 2723-2999 (2847.6) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 8000-11000 (9050.0) ccmaxproc 142-213 (161.9) | - | - | - |
| load: sampler, fix, procs 4 | 40 right of 40; median 14 MB, largest 75 MB, over 16 MB in 20, over 64 MB in 2 of 40; median 261 ms | - | - | - |
| load: sampler, fix, runs above 64 MB | 2 runs; 268 ms, user 0.135 s, system 0.070 s, context switches 4406 voluntary and 212 involuntary, minor faults 17948; collection time over wall time 0.10; per collection 1.0 MB given, 56 us; lgc 3956-4404 (4180.0) cc 461-468 (464.5) ccMB 459-459 (459.0) ccus 21000-32000 (26500.0) ccmaxproc 124-134 (129.0) | - | - | - |
| load: sampler, fix, runs at most 64 MB | 38 runs; 260 ms, user 0.118 s, system 0.022 s, context switches 3259 voluntary and 97 involuntary, minor faults 4830; collection time over wall time 0.05; per collection 0.9 MB given, 24 us; lgc 2705-3641 (3083.1) cc 501-543 (530.5) ccMB 459-460 (459.4) ccus 9000-20000 (13131.6) ccmaxproc 141-193 (162.4) | - | - | - |
| load: sampler, fad, procs 4 | 40 right of 40; median 15 MB, largest 127 MB, over 16 MB in 16, over 64 MB in 2 of 40; median 261 ms | - | - | - |
| load: sampler, fad, runs above 64 MB | 2 runs; 261 ms, user 0.160 s, system 0.080 s, context switches 4888 voluntary and 123 involuntary, minor faults 24663; collection time over wall time 0.11; per collection 1.1 MB given, 67 us; lgc 4109-5347 (4728.0) cc 409-473 (441.0) ccMB 459-459 (459.0) ccus 25000-34000 (29500.0) ccmaxproc 122-133 (127.5) | - | - | - |
| load: sampler, fad, runs at most 64 MB | 38 runs; 261 ms, user 0.118 s, system 0.022 s, context switches 3241 voluntary and 114 involuntary, minor faults 4433; collection time over wall time 0.05; per collection 0.9 MB given, 26 us; lgc 2809-4169 (3068.5) cc 465-543 (532.5) ccMB 459-460 (459.3) ccus 10000-26000 (14052.6) ccmaxproc 122-188 (154.6) | - | - | - |
| load: sampler, fadn, procs 4 | 40 right of 40; median 14 MB, largest 88 MB, over 16 MB in 18, over 64 MB in 1 of 40; median 261 ms | - | - | - |
| load: sampler, fadn, runs above 64 MB | 1 runs; 257 ms, user 0.140 s, system 0.080 s, context switches 4827 voluntary and 95 involuntary, minor faults 22532; collection time over wall time 0.10; per collection 1.1 MB given, 58 us; lgc 4545-4545 (4545.0) cc 447-447 (447.0) ccMB 459-459 (459.0) ccus 26000-26000 (26000.0) ccmaxproc 132-132 (132.0) | - | - | - |
| load: sampler, fadn, runs at most 64 MB | 39 runs; 260 ms, user 0.117 s, system 0.023 s, context switches 3254 voluntary and 102 involuntary, minor faults 4766; collection time over wall time 0.05; per collection 0.9 MB given, 25 us; lgc 2759-3678 (3079.2) cc 496-543 (531.0) ccMB 459-460 (459.5) ccus 9000-23000 (13205.1) ccmaxproc 134-195 (156.7) | - | - | - |
| load: load1, fad, procs 4 | 40 right of 40; median 9 MB, largest 21 MB, over 16 MB in 2, over 64 MB in 0 of 40; median 91 ms | - | - | - |
| load: load1, fad, runs above 64 MB | no runs | - | - | - |
| load: load1, fad, runs at most 64 MB | 40 runs; 91 ms, user 0.119 s, system 0.015 s, context switches 3283 voluntary and 108 involuntary, minor faults 2422; collection time over wall time 0.12; per collection 0.9 MB given, 20 us; lgc 2721-3346 (3116.5) cc 529-543 (542.0) ccMB 459-460 (459.1) ccus 10000-14000 (11025.0) ccmaxproc 142-190 (156.4) | - | - | - |
| load: load1, fadn, procs 4 | 40 right of 40; median 9 MB, largest 120 MB, over 16 MB in 3, over 64 MB in 1 of 40; median 90 ms | - | - | - |
| load: load1, fadn, runs above 64 MB | 1 runs; 195 ms, user 0.170 s, system 0.110 s, context switches 5428 voluntary and 911 involuntary, minor faults 30598; collection time over wall time 0.25; per collection 1.5 MB given, 148 us; lgc 5117-5117 (5117.0) cc 330-330 (330.0) ccMB 459-459 (459.0) ccus 49000-49000 (49000.0) ccmaxproc 106-106 (106.0) | - | - | - |
| load: load1, fadn, runs at most 64 MB | 39 runs; 91 ms, user 0.119 s, system 0.014 s, context switches 3276 voluntary and 102 involuntary, minor faults 2402; collection time over wall time 0.11; per collection 0.9 MB given, 18 us; lgc 2925-3454 (3109.8) cc 526-543 (542.1) ccMB 459-460 (459.1) ccus 8000-15000 (10076.9) ccmaxproc 138-192 (162.1) | - | - | - |
| load: load2, fad, procs 4 | 40 right of 40; median 172 MB, largest 311 MB, over 16 MB in 32, over 64 MB in 32 of 40; median 290 ms | - | - | - |
| load: load2, fad, runs above 64 MB | 32 runs; 311 ms, user 0.261 s, system 0.184 s, context switches 9139 voluntary and 3231 involuntary, minor faults 49405; collection time over wall time 0.36; per collection 3.0 MB given, 806 us; lgc 4252-14109 (8702.0) cc 63-375 (169.1) ccMB 241-458 (386.9) ccus 55000-178000 (111156.2) ccmaxproc 19-112 (56.3) | - | - | - |
| load: load2, fad, runs at most 64 MB | 8 runs; 111 ms, user 0.128 s, system 0.016 s, context switches 2644 voluntary and 204 involuntary, minor faults 2628; collection time over wall time 0.11; per collection 0.9 MB given, 22 us; lgc 2403-2626 (2526.4) cc 538-543 (541.1) ccMB 458-460 (459.1) ccus 11000-15000 (12375.0) ccmaxproc 145-167 (157.2) | - | - | - |
| load: load2, fadn, procs 4 | 40 right of 40; median 136 MB, largest 301 MB, over 16 MB in 35, over 64 MB in 34 of 40; median 248 ms | - | - | - |
| load: load2, fadn, runs above 64 MB | 34 runs; 277 ms, user 0.235 s, system 0.151 s, context switches 7779 voluntary and 2581 involuntary, minor faults 40272; collection time over wall time 0.33; per collection 2.7 MB given, 627 us; lgc 3930-11622 (7385.9) cc 50-425 (221.2) ccMB 303-458 (423.0) ccus 39000-141000 (93411.8) ccmaxproc 15-178 (71.9) | - | - | - |
| load: load2, fadn, runs at most 64 MB | 6 runs; 115 ms, user 0.133 s, system 0.015 s, context switches 2710 voluntary and 197 involuntary, minor faults 3112; collection time over wall time 0.10; per collection 0.9 MB given, 22 us; lgc 2393-2860 (2590.3) cc 533-543 (539.3) ccMB 459-460 (459.3) ccus 9000-15000 (12000.0) ccmaxproc 141-164 (150.0) | - | - | - |
| load: top-ref, fad, procs 4, through ev_run | 40 right of 40 | 0.09 s | right (5050) | - |
| load: peak memory, fad, through ev_run | median 14 MB, largest 91 MB, over 16 MB in 17, over 64 MB in 1 of 40 | - | - | - |

- TEMPORARY (branch tmp-f5s-load): load: top-ref-stats 100000 at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; sampler = lib.sh's memory sampling loop beside it (ev_mem on the process tree every 0.2 s, as ev_exec does); load1, load2 = one or two busy shell loops beside it. Builds: fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278. The last rows are plain top-ref on fad through ev_run, as in the folder's earlier tables. Counters as in tmp-f5s-rate (cc, ccMB, ccus: concurrent collections finished, MB reclaimed, microseconds; lgc local collections; ccmaxproc the most collections by one processor).

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `fadn`: `fork PR 5 on ad125186b without upstream PR 278 (probe, temporary)` (fork:8304962e75fdc7776c717eacc07bd68022f7e580), tree 8ef3bc6c6, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 91; each run's in runs.tsv.

