### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 23:33 UTC, 113 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| late: host | 7.0.0-1020-azure; AMD EPYC 7763 64-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor Microsoft; steal over the part 0.00% | - | - | - |
| late: quiet, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 87 ms | - | - | - |
| late: quiet, main, runs above 64 MB | no runs | - | - | - |
| late: quiet, main, runs at most 64 MB | 40 runs; 87 ms, user 0.101 s, system 0.030 s, context switches 3269 voluntary and 4 involuntary, minor faults 7058; collection time over wall time 0.06; per collection 5.4 MB given, 53 us; lgc 2994-3298 (3120.4) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 4000-6000 (5200.0) ccmaxproc 26-39 (31.0) | - | - | - |
| late: quiet, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 88 ms | - | - | - |
| late: quiet, ad12, runs above 64 MB | no runs | - | - | - |
| late: quiet, ad12, runs at most 64 MB | 40 runs; 88 ms, user 0.100 s, system 0.033 s, context switches 3280 voluntary and 3 involuntary, minor faults 7058; collection time over wall time 0.07; per collection 5.4 MB given, 63 us; lgc 3024-3281 (3126.0) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 5000-7000 (6225.0) ccmaxproc 26-41 (32.0) | - | - | - |
| late: quiet, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 87 ms | - | - | - |
| late: quiet, fad, runs above 64 MB | no runs | - | - | - |
| late: quiet, fad, runs at most 64 MB | 40 runs; 87 ms, user 0.102 s, system 0.030 s, context switches 3242 voluntary and 4 involuntary, minor faults 7057; collection time over wall time 0.07; per collection 5.4 MB given, 64 us; lgc 2941-3257 (3073.0) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 5000-8000 (6275.0) ccmaxproc 27-42 (33.0) | - | - | - |
| late: sampler, main, procs 4 | 40 right of 40; median 28 MB, largest 105 MB, over 16 MB in 40, over 64 MB in 2 of 40; median 265 ms | - | - | - |
| late: sampler, main, runs above 64 MB | 2 runs; 263 ms, user 0.145 s, system 0.065 s, context switches 4575 voluntary and 114 involuntary, minor faults 22981; collection time over wall time 0.09; per collection 6.4 MB given, 278 us; lgc 3894-4723 (4308.5) cc 78-90 (84.0) ccMB 456-456 (456.0) ccus 19000-27000 (23000.0) ccmaxproc 24-33 (28.5) | - | - | - |
| late: sampler, main, runs at most 64 MB | 38 runs; 265 ms, user 0.113 s, system 0.029 s, context switches 3243 voluntary and 74 involuntary, minor faults 7067; collection time over wall time 0.02; per collection 5.4 MB given, 60 us; lgc 2883-3246 (3074.3) cc 98-98 (98.0) ccMB 454-455 (454.1) ccus 5000-9000 (5894.7) ccmaxproc 27-38 (30.9) | - | - | - |
| late: sampler, ad12, procs 4 | 40 right of 40; median 28 MB, largest 72 MB, over 16 MB in 40, over 64 MB in 2 of 40; median 265 ms | - | - | - |
| late: sampler, ad12, runs above 64 MB | 2 runs; 265 ms, user 0.140 s, system 0.050 s, context switches 4240 voluntary and 96 involuntary, minor faults 17958; collection time over wall time 0.05; per collection 5.8 MB given, 159 us; lgc 3921-4134 (4027.5) cc 91-91 (91.0) ccMB 454-457 (455.5) ccus 14000-15000 (14500.0) ccmaxproc 27-29 (28.0) | - | - | - |
| late: sampler, ad12, runs at most 64 MB | 38 runs; 265 ms, user 0.113 s, system 0.031 s, context switches 3270 voluntary and 80 involuntary, minor faults 7057; collection time over wall time 0.03; per collection 5.4 MB given, 71 us; lgc 2813-3423 (3092.4) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 6000-9000 (6973.7) ccmaxproc 26-35 (30.3) | - | - | - |
| late: sampler, fad, procs 4 | 40 right of 40; median 28 MB, largest 182 MB, over 16 MB in 40, over 64 MB in 4 of 40; median 265 ms | - | - | - |
| late: sampler, fad, runs above 64 MB | 4 runs; 263 ms, user 0.177 s, system 0.107 s, context switches 5713 voluntary and 144 involuntary, minor faults 34298; collection time over wall time 0.16; per collection 10.2 MB given, 1105 us; lgc 3939-6361 (5363.8) cc 27-91 (61.5) ccMB 407-455 (436.2) ccus 15000-76000 (41250.0) ccmaxproc 8-27 (19.0) | - | - | - |
| late: sampler, fad, runs at most 64 MB | 36 runs; 265 ms, user 0.112 s, system 0.029 s, context switches 3240 voluntary and 85 involuntary, minor faults 7110; collection time over wall time 0.03; per collection 5.4 MB given, 72 us; lgc 2773-3363 (3067.3) cc 98-98 (98.0) ccMB 454-457 (454.2) ccus 5000-12000 (7111.1) ccmaxproc 26-38 (31.0) | - | - | - |
| late: load1, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 96 ms | - | - | - |
| late: load1, main, runs above 64 MB | no runs | - | - | - |
| late: load1, main, runs at most 64 MB | 40 runs; 97 ms, user 0.112 s, system 0.027 s, context switches 3343 voluntary and 53 involuntary, minor faults 7058; collection time over wall time 0.06; per collection 5.4 MB given, 55 us; lgc 2576-3562 (3181.2) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 5000-6000 (5450.0) ccmaxproc 26-37 (30.8) | - | - | - |
| late: load1, ad12, procs 4 | 40 right of 40; median 28 MB, largest 67 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 97 ms | - | - | - |
| late: load1, ad12, runs above 64 MB | 1 runs; 157 ms, user 0.130 s, system 0.070 s, context switches 4085 voluntary and 611 involuntary, minor faults 16986; collection time over wall time 0.10; per collection 5.8 MB given, 175 us; lgc 3885-3885 (3885.0) cc 91-91 (91.0) ccMB 453-453 (453.0) ccus 16000-16000 (16000.0) ccmaxproc 26-26 (26.0) | - | - | - |
| late: load1, ad12, runs at most 64 MB | 39 runs; 97 ms, user 0.115 s, system 0.027 s, context switches 3380 voluntary and 50 involuntary, minor faults 7058; collection time over wall time 0.06; per collection 5.4 MB given, 63 us; lgc 2904-3462 (3233.4) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 5000-8000 (6205.1) ccmaxproc 27-36 (31.0) | - | - | - |
| late: load1, fad, procs 4 | 40 right of 40; median 28 MB, largest 30 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 96 ms | - | - | - |
| late: load1, fad, runs above 64 MB | no runs | - | - | - |
| late: load1, fad, runs at most 64 MB | 40 runs; 96 ms, user 0.113 s, system 0.028 s, context switches 3383 voluntary and 62 involuntary, minor faults 7067; collection time over wall time 0.06; per collection 5.4 MB given, 63 us; lgc 3037-3562 (3207.5) cc 98-98 (98.0) ccMB 454-455 (454.0) ccus 5000-11000 (6225.0) ccmaxproc 27-41 (31.9) | - | - | - |
| late: load2, main, procs 4 | 40 right of 40; median 68 MB, largest 285 MB, over 16 MB in 40, over 64 MB in 25 of 40; median 160 ms | - | - | - |
| late: load2, main, runs above 64 MB | 25 runs; 203 ms, user 0.174 s, system 0.104 s, context switches 5816 voluntary and 1393 involuntary, minor faults 28283; collection time over wall time 0.18; per collection 6.7 MB given, 571 us; lgc 3611-9651 (5558.9) cc 45-91 (78.0) ccMB 263-458 (438.6) ccus 17000-95000 (39080.0) ccmaxproc 16-32 (23.9) | - | - | - |
| late: load2, main, runs at most 64 MB | 15 runs; 121 ms, user 0.126 s, system 0.029 s, context switches 2884 voluntary and 228 involuntary, minor faults 7649; collection time over wall time 0.06; per collection 5.4 MB given, 71 us; lgc 2389-3904 (2760.8) cc 92-98 (97.5) ccMB 424-454 (451.5) ccus 4000-21000 (6933.3) ccmaxproc 26-38 (30.6) | - | - | - |
| late: load2, ad12, procs 4 | 40 right of 40; median 31 MB, largest 267 MB, over 16 MB in 40, over 64 MB in 17 of 40; median 127 ms | - | - | - |
| late: load2, ad12, runs above 64 MB | 17 runs; 224 ms, user 0.186 s, system 0.124 s, context switches 6452 voluntary and 1562 involuntary, minor faults 34143; collection time over wall time 0.21; per collection 7.3 MB given, 937 us; lgc 3604-11303 (6149.7) cc 32-91 (72.8) ccMB 265-457 (415.5) ccus 18000-114000 (50117.6) ccmaxproc 11-35 (23.1) | - | - | - |
| late: load2, ad12, runs at most 64 MB | 23 runs; 121 ms, user 0.127 s, system 0.027 s, context switches 2883 voluntary and 256 involuntary, minor faults 7387; collection time over wall time 0.07; per collection 5.4 MB given, 85 us; lgc 2460-3463 (2758.5) cc 95-98 (97.8) ccMB 438-457 (453.7) ccus 5000-17000 (8391.3) ccmaxproc 25-32 (28.8) | - | - | - |
| late: load2, fad, procs 4 | 40 right of 40; median 29 MB, largest 318 MB, over 16 MB in 40, over 64 MB in 13 of 40; median 124 ms | - | - | - |
| late: load2, fad, runs above 64 MB | 13 runs; 231 ms, user 0.195 s, system 0.127 s, context switches 6762 voluntary and 1772 involuntary, minor faults 35539; collection time over wall time 0.20; per collection 7.3 MB given, 850 us; lgc 3668-11147 (6461.3) cc 31-91 (69.5) ccMB 211-457 (414.4) ccus 18000-97000 (47692.3) ccmaxproc 11-32 (21.8) | - | - | - |
| late: load2, fad, runs at most 64 MB | 27 runs; 122 ms, user 0.127 s, system 0.029 s, context switches 2879 voluntary and 251 involuntary, minor faults 7401; collection time over wall time 0.07; per collection 5.4 MB given, 86 us; lgc 2431-3201 (2759.1) cc 94-98 (97.6) ccMB 435-457 (452.9) ccus 5000-19000 (8370.4) ccmaxproc 26-35 (29.2) | - | - | - |

- TEMPORARY (branch tmp-f5s-late): late: top-ref-late-stats 100000 (top-ref with the ref created after a 100,000-element array, then MPL.GC's counters) at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv). Modes as in tmp-f5s-load: quiet, sampler (lib.sh's memory sampling beside the program), load1 and load2 (one or two busy loops beside it). Builds: main = upstream 5677a3830; ad12 = upstream ad125186b; fad = fork PR 5 on ad125186b.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

