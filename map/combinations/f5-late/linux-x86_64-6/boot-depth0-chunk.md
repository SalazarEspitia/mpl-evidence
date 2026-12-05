### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 23:32 UTC, 102 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| late: host | 7.0.0-1020-azure; AMD EPYC 9V74 80-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor Microsoft; steal over the part 0.00% | - | - | - |
| late: quiet, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 75 ms | - | - | - |
| late: quiet, main, runs above 64 MB | no runs | - | - | - |
| late: quiet, main, runs at most 64 MB | 40 runs; 76 ms, user 0.075 s, system 0.027 s, context switches 3088 voluntary and 3 involuntary, minor faults 7061; collection time over wall time 0.05; per collection 5.4 MB given, 38 us; lgc 2634-3675 (2885.5) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-5000 (3775.0) ccmaxproc 26-47 (32.7) | - | - | - |
| late: quiet, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 75 ms | - | - | - |
| late: quiet, ad12, runs above 64 MB | no runs | - | - | - |
| late: quiet, ad12, runs at most 64 MB | 40 runs; 75 ms, user 0.077 s, system 0.024 s, context switches 3049 voluntary and 3 involuntary, minor faults 7062; collection time over wall time 0.06; per collection 5.4 MB given, 44 us; lgc 2613-3523 (2849.7) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-6000 (4400.0) ccmaxproc 26-47 (32.7) | - | - | - |
| late: quiet, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 76 ms | - | - | - |
| late: quiet, fad, runs above 64 MB | no runs | - | - | - |
| late: quiet, fad, runs at most 64 MB | 40 runs; 76 ms, user 0.078 s, system 0.025 s, context switches 3062 voluntary and 4 involuntary, minor faults 7061; collection time over wall time 0.06; per collection 5.4 MB given, 45 us; lgc 2637-3532 (2875.7) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-5000 (4450.0) ccmaxproc 26-39 (31.6) | - | - | - |
| late: sampler, main, procs 4 | 40 right of 40; median 28 MB, largest 70 MB, over 16 MB in 40, over 64 MB in 3 of 40; median 252 ms | - | - | - |
| late: sampler, main, runs above 64 MB | 3 runs; 251 ms, user 0.100 s, system 0.050 s, context switches 4162 voluntary and 116 involuntary, minor faults 17487; collection time over wall time 0.05; per collection 5.8 MB given, 139 us; lgc 3688-4242 (3911.3) cc 91-91 (91.0) ccMB 453-455 (454.3) ccus 11000-16000 (12666.7) ccmaxproc 26-35 (29.3) | - | - | - |
| late: sampler, main, runs at most 64 MB | 37 runs; 251 ms, user 0.088 s, system 0.023 s, context switches 3087 voluntary and 59 involuntary, minor faults 7061; collection time over wall time 0.02; per collection 5.4 MB given, 42 us; lgc 2665-3613 (2907.0) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-5000 (4135.1) ccmaxproc 26-39 (31.2) | - | - | - |
| late: sampler, ad12, procs 4 | 40 right of 40; median 28 MB, largest 81 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 251 ms | - | - | - |
| late: sampler, ad12, runs above 64 MB | 1 runs; 248 ms, user 0.110 s, system 0.050 s, context switches 4043 voluntary and 98 involuntary, minor faults 20690; collection time over wall time 0.07; per collection 6.5 MB given, 219 us; lgc 3878-3878 (3878.0) cc 82-82 (82.0) ccMB 454-454 (454.0) ccus 18000-18000 (18000.0) ccmaxproc 24-24 (24.0) | - | - | - |
| late: sampler, ad12, runs at most 64 MB | 39 runs; 251 ms, user 0.088 s, system 0.024 s, context switches 3099 voluntary and 52 involuntary, minor faults 7127; collection time over wall time 0.02; per collection 5.4 MB given, 49 us; lgc 2615-3525 (2932.2) cc 98-98 (98.0) ccMB 454-457 (454.2) ccus 3000-8000 (4846.2) ccmaxproc 26-39 (31.1) | - | - | - |
| late: sampler, fad, procs 4 | 40 right of 40; median 28 MB, largest 176 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 251 ms | - | - | - |
| late: sampler, fad, runs above 64 MB | 1 runs; 251 ms, user 0.160 s, system 0.130 s, context switches 6507 voluntary and 191 involuntary, minor faults 44852; collection time over wall time 0.20; per collection 12.3 MB given, 1162 us; lgc 6182-6182 (6182.0) cc 43-43 (43.0) ccMB 457-457 (457.0) ccus 50000-50000 (50000.0) ccmaxproc 14-14 (14.0) | - | - | - |
| late: sampler, fad, runs at most 64 MB | 39 runs; 251 ms, user 0.089 s, system 0.023 s, context switches 3103 voluntary and 62 involuntary, minor faults 7065; collection time over wall time 0.02; per collection 5.4 MB given, 49 us; lgc 2574-3430 (2918.5) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 4000-7000 (4871.8) ccmaxproc 26-41 (31.5) | - | - | - |
| late: load1, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 81 ms | - | - | - |
| late: load1, main, runs above 64 MB | no runs | - | - | - |
| late: load1, main, runs at most 64 MB | 40 runs; 82 ms, user 0.085 s, system 0.023 s, context switches 3105 voluntary and 42 involuntary, minor faults 7062; collection time over wall time 0.05; per collection 5.4 MB given, 39 us; lgc 2717-3432 (2955.2) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-5000 (3875.0) ccmaxproc 26-40 (32.0) | - | - | - |
| late: load1, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 83 ms | - | - | - |
| late: load1, ad12, runs above 64 MB | no runs | - | - | - |
| late: load1, ad12, runs at most 64 MB | 40 runs; 83 ms, user 0.087 s, system 0.023 s, context switches 3155 voluntary and 42 involuntary, minor faults 7061; collection time over wall time 0.06; per collection 5.4 MB given, 48 us; lgc 2721-3424 (3003.6) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-6000 (4725.0) ccmaxproc 25-39 (32.6) | - | - | - |
| late: load1, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 82 ms | - | - | - |
| late: load1, fad, runs above 64 MB | no runs | - | - | - |
| late: load1, fad, runs at most 64 MB | 40 runs; 83 ms, user 0.087 s, system 0.023 s, context switches 3150 voluntary and 44 involuntary, minor faults 7061; collection time over wall time 0.05; per collection 5.4 MB given, 46 us; lgc 2673-3317 (2995.0) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 3000-5000 (4550.0) ccmaxproc 27-42 (33.1) | - | - | - |
| late: load2, main, procs 4 | 40 right of 40; median 72 MB, largest 238 MB, over 16 MB in 40, over 64 MB in 25 of 40; median 137 ms | - | - | - |
| late: load2, main, runs above 64 MB | 25 runs; 171 ms, user 0.129 s, system 0.092 s, context switches 5371 voluntary and 1267 involuntary, minor faults 29476; collection time over wall time 0.22; per collection 7.0 MB given, 581 us; lgc 3282-8621 (5108.2) cc 38-91 (75.2) ccMB 303-457 (442.2) ccus 16000-97000 (38400.0) ccmaxproc 13-36 (24.6) | - | - | - |
| late: load2, main, runs at most 64 MB | 15 runs; 96 ms, user 0.085 s, system 0.024 s, context switches 2469 voluntary and 168 involuntary, minor faults 7703; collection time over wall time 0.07; per collection 5.4 MB given, 76 us; lgc 2061-3035 (2342.6) cc 93-98 (97.5) ccMB 454-457 (454.5) ccus 3000-24000 (7333.3) ccmaxproc 26-40 (32.0) | - | - | - |
| late: load2, ad12, procs 4 | 40 right of 40; median 83 MB, largest 410 MB, over 16 MB in 40, over 64 MB in 27 of 40; median 150 ms | - | - | - |
| late: load2, ad12, runs above 64 MB | 27 runs; 204 ms, user 0.142 s, system 0.123 s, context switches 6652 voluntary and 1679 involuntary, minor faults 37735; collection time over wall time 0.21; per collection 8.2 MB given, 1005 us; lgc 3252-15335 (6338.4) cc 21-90 (66.1) ccMB 129-458 (417.8) ccus 19000-113000 (44925.9) ccmaxproc 7-36 (20.9) | - | - | - |
| late: load2, ad12, runs at most 64 MB | 13 runs; 102 ms, user 0.090 s, system 0.029 s, context switches 2729 voluntary and 232 involuntary, minor faults 8667; collection time over wall time 0.10; per collection 5.5 MB given, 119 us; lgc 2121-3285 (2591.5) cc 91-98 (96.5) ccMB 454-457 (455.5) ccus 3000-31000 (11307.7) ccmaxproc 26-40 (31.1) | - | - | - |
| late: load2, fad, procs 4 | 40 right of 40; median 45 MB, largest 177 MB, over 16 MB in 40, over 64 MB in 19 of 40; median 120 ms | - | - | - |
| late: load2, fad, runs above 64 MB | 19 runs; 171 ms, user 0.128 s, system 0.092 s, context switches 5256 voluntary and 1179 involuntary, minor faults 29033; collection time over wall time 0.22; per collection 6.8 MB given, 564 us; lgc 3451-6824 (4980.4) cc 50-91 (76.0) ccMB 343-458 (434.9) ccus 13000-82000 (38842.1) ccmaxproc 16-36 (24.6) | - | - | - |
| late: load2, fad, runs at most 64 MB | 21 runs; 100 ms, user 0.089 s, system 0.027 s, context switches 2662 voluntary and 212 involuntary, minor faults 8164; collection time over wall time 0.09; per collection 5.5 MB given, 105 us; lgc 2123-3374 (2537.0) cc 92-98 (97.0) ccMB 453-457 (454.7) ccus 4000-31000 (10095.2) ccmaxproc 27-38 (30.0) | - | - | - |

- TEMPORARY (branch tmp-f5s-late): late: top-ref-late-stats 100000 (top-ref with the ref created after a 100,000-element array, then MPL.GC's counters) at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv). Modes as in tmp-f5s-load: quiet, sampler (lib.sh's memory sampling beside the program), load1 and load2 (one or two busy loops beside it). Builds: main = upstream 5677a3830; ad12 = upstream ad125186b; fad = fork PR 5 on ad125186b.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

