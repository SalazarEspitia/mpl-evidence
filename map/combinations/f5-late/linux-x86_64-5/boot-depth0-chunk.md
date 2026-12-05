### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 23:33 UTC, 103 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| late: host | 7.0.0-1020-azure; AMD EPYC 9V74 80-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor Microsoft; steal over the part 0.00% | - | - | - |
| late: quiet, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 80 ms | - | - | - |
| late: quiet, main, runs above 64 MB | no runs | - | - | - |
| late: quiet, main, runs at most 64 MB | 40 runs; 81 ms, user 0.086 s, system 0.023 s, context switches 3327 voluntary and 2 involuntary, minor faults 7060; collection time over wall time 0.05; per collection 5.4 MB given, 40 us; lgc 2766-3656 (3104.8) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-5000 (3950.0) ccmaxproc 26-45 (32.7) | - | - | - |
| late: quiet, ad12, procs 4 | 40 right of 40; median 28 MB, largest 29 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 82 ms | - | - | - |
| late: quiet, ad12, runs above 64 MB | no runs | - | - | - |
| late: quiet, ad12, runs at most 64 MB | 40 runs; 82 ms, user 0.090 s, system 0.022 s, context switches 3360 voluntary and 2 involuntary, minor faults 7064; collection time over wall time 0.05; per collection 5.4 MB given, 45 us; lgc 2781-3689 (3135.2) cc 98-98 (98.0) ccMB 454-455 (454.0) ccus 4000-5000 (4425.0) ccmaxproc 26-41 (31.4) | - | - | - |
| late: quiet, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 81 ms | - | - | - |
| late: quiet, fad, runs above 64 MB | no runs | - | - | - |
| late: quiet, fad, runs at most 64 MB | 40 runs; 81 ms, user 0.089 s, system 0.022 s, context switches 3339 voluntary and 2 involuntary, minor faults 7061; collection time over wall time 0.06; per collection 5.4 MB given, 46 us; lgc 2769-3809 (3128.8) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-6000 (4525.0) ccmaxproc 26-45 (33.1) | - | - | - |
| late: sampler, main, procs 4 | 40 right of 40; median 28 MB, largest 182 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 253 ms | - | - | - |
| late: sampler, main, runs above 64 MB | 1 runs; 254 ms, user 0.140 s, system 0.140 s, context switches 6699 voluntary and 63 involuntary, minor faults 46535; collection time over wall time 0.13; per collection 8.4 MB given, 539 us; lgc 6247-6247 (6247.0) cc 63-63 (63.0) ccMB 457-457 (457.0) ccus 34000-34000 (34000.0) ccmaxproc 23-23 (23.0) | - | - | - |
| late: sampler, main, runs at most 64 MB | 39 runs; 252 ms, user 0.093 s, system 0.024 s, context switches 3374 voluntary and 56 involuntary, minor faults 7061; collection time over wall time 0.02; per collection 5.4 MB given, 42 us; lgc 2839-3741 (3182.0) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-5000 (4128.2) ccmaxproc 26-41 (31.1) | - | - | - |
| late: sampler, ad12, procs 4 | 40 right of 40; median 28 MB, largest 141 MB, over 16 MB in 40, over 64 MB in 2 of 40; median 252 ms | - | - | - |
| late: sampler, ad12, runs above 64 MB | 2 runs; 251 ms, user 0.120 s, system 0.075 s, context switches 4999 voluntary and 107 involuntary, minor faults 26528; collection time over wall time 0.09; per collection 6.5 MB given, 265 us; lgc 4113-5384 (4748.5) cc 78-85 (81.5) ccMB 457-457 (457.0) ccus 19000-24000 (21500.0) ccmaxproc 24-26 (25.0) | - | - | - |
| late: sampler, ad12, runs at most 64 MB | 38 runs; 252 ms, user 0.096 s, system 0.023 s, context switches 3403 voluntary and 57 involuntary, minor faults 7061; collection time over wall time 0.02; per collection 5.4 MB given, 48 us; lgc 2912-4046 (3208.6) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 4000-6000 (4710.5) ccmaxproc 26-40 (31.3) | - | - | - |
| late: sampler, fad, procs 4 | 40 right of 40; median 28 MB, largest 29 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 252 ms | - | - | - |
| late: sampler, fad, runs above 64 MB | no runs | - | - | - |
| late: sampler, fad, runs at most 64 MB | 40 runs; 252 ms, user 0.094 s, system 0.024 s, context switches 3338 voluntary and 53 involuntary, minor faults 7064; collection time over wall time 0.02; per collection 5.4 MB given, 48 us; lgc 2735-3573 (3136.7) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 4000-6000 (4725.0) ccmaxproc 27-44 (32.2) | - | - | - |
| late: load1, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 90 ms | - | - | - |
| late: load1, main, runs above 64 MB | no runs | - | - | - |
| late: load1, main, runs at most 64 MB | 40 runs; 90 ms, user 0.095 s, system 0.024 s, context switches 3482 voluntary and 50 involuntary, minor faults 7061; collection time over wall time 0.04; per collection 5.4 MB given, 40 us; lgc 2918-3780 (3308.1) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-5000 (4000.0) ccmaxproc 26-39 (31.9) | - | - | - |
| late: load1, ad12, procs 4 | 40 right of 40; median 28 MB, largest 81 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 90 ms | - | - | - |
| late: load1, ad12, runs above 64 MB | 1 runs; 124 ms, user 0.110 s, system 0.070 s, context switches 4832 voluntary and 74 involuntary, minor faults 20606; collection time over wall time 0.13; per collection 5.9 MB given, 179 us; lgc 4617-4617 (4617.0) cc 89-89 (89.0) ccMB 454-454 (454.0) ccus 16000-16000 (16000.0) ccmaxproc 30-30 (30.0) | - | - | - |
| late: load1, ad12, runs at most 64 MB | 39 runs; 89 ms, user 0.096 s, system 0.024 s, context switches 3492 voluntary and 52 involuntary, minor faults 7061; collection time over wall time 0.05; per collection 5.4 MB given, 46 us; lgc 2934-3757 (3309.2) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 4000-6000 (4512.8) ccmaxproc 26-41 (31.7) | - | - | - |
| late: load1, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 89 ms | - | - | - |
| late: load1, fad, runs above 64 MB | no runs | - | - | - |
| late: load1, fad, runs at most 64 MB | 40 runs; 89 ms, user 0.095 s, system 0.024 s, context switches 3464 voluntary and 49 involuntary, minor faults 7062; collection time over wall time 0.05; per collection 5.4 MB given, 47 us; lgc 2887-3634 (3281.3) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-6000 (4700.0) ccmaxproc 26-39 (31.7) | - | - | - |
| late: load2, main, procs 4 | 40 right of 40; median 105 MB, largest 431 MB, over 16 MB in 40, over 64 MB in 27 of 40; median 158 ms | - | - | - |
| late: load2, main, runs above 64 MB | 27 runs; 208 ms, user 0.149 s, system 0.126 s, context switches 6771 voluntary and 1594 involuntary, minor faults 38598; collection time over wall time 0.21; per collection 9.4 MB given, 1188 us; lgc 3604-13765 (6431.5) cc 12-91 (65.2) ccMB 234-457 (422.4) ccus 14000-104000 (45074.1) ccmaxproc 4-33 (20.4) | - | - | - |
| late: load2, main, runs at most 64 MB | 13 runs; 101 ms, user 0.090 s, system 0.027 s, context switches 2632 voluntary and 174 involuntary, minor faults 7240; collection time over wall time 0.05; per collection 5.4 MB given, 54 us; lgc 2141-2829 (2501.9) cc 97-98 (97.8) ccMB 452-455 (454.1) ccus 3000-12000 (5307.7) ccmaxproc 25-37 (30.6) | - | - | - |
| late: load2, ad12, procs 4 | 40 right of 40; median 72 MB, largest 324 MB, over 16 MB in 40, over 64 MB in 23 of 40; median 136 ms | - | - | - |
| late: load2, ad12, runs above 64 MB | 23 runs; 186 ms, user 0.143 s, system 0.103 s, context switches 5832 voluntary and 1347 involuntary, minor faults 31958; collection time over wall time 0.20; per collection 7.3 MB given, 616 us; lgc 3565-10006 (5531.9) cc 37-91 (71.9) ccMB 202-458 (431.8) ccus 17000-72000 (38130.4) ccmaxproc 11-33 (22.4) | - | - | - |
| late: load2, ad12, runs at most 64 MB | 17 runs; 105 ms, user 0.099 s, system 0.025 s, context switches 2763 voluntary and 200 involuntary, minor faults 7172; collection time over wall time 0.06; per collection 5.4 MB given, 63 us; lgc 2399-2949 (2625.4) cc 97-98 (97.9) ccMB 450-457 (454.1) ccus 4000-9000 (6176.5) ccmaxproc 27-34 (29.6) | - | - | - |
| late: load2, fad, procs 4 | 40 right of 40; median 29 MB, largest 207 MB, over 16 MB in 40, over 64 MB in 19 of 40; median 115 ms | - | - | - |
| late: load2, fad, runs above 64 MB | 19 runs; 190 ms, user 0.139 s, system 0.103 s, context switches 5929 voluntary and 1234 involuntary, minor faults 31695; collection time over wall time 0.18; per collection 7.2 MB given, 544 us; lgc 3479-10242 (5599.6) cc 40-91 (73.1) ccMB 392-457 (436.6) ccus 16000-76000 (35105.3) ccmaxproc 11-31 (22.2) | - | - | - |
| late: load2, fad, runs at most 64 MB | 21 runs; 104 ms, user 0.100 s, system 0.023 s, context switches 2755 voluntary and 230 involuntary, minor faults 7137; collection time over wall time 0.06; per collection 5.4 MB given, 67 us; lgc 1841-3170 (2611.9) cc 97-98 (98.0) ccMB 450-455 (454.0) ccus 4000-11000 (6619.0) ccmaxproc 26-33 (29.4) | - | - | - |

- TEMPORARY (branch tmp-f5s-late): late: top-ref-late-stats 100000 (top-ref with the ref created after a 100,000-element array, then MPL.GC's counters) at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv). Modes as in tmp-f5s-load: quiet, sampler (lib.sh's memory sampling beside the program), load1 and load2 (one or two busy loops beside it). Builds: main = upstream 5677a3830; ad12 = upstream ad125186b; fad = fork PR 5 on ad125186b.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

