### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1018-aws x86_64, 4 cores), 2026-12-05 23:33 UTC, 92 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| late: host | 7.0.0-1018-aws; Intel(R) Xeon(R) 6975P-C; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor KVM; steal over the part 0.00% | - | - | - |
| late: quiet, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 62 ms | - | - | - |
| late: quiet, main, runs above 64 MB | no runs | - | - | - |
| late: quiet, main, runs at most 64 MB | 40 runs; 61 ms, user 0.081 s, system 0.012 s, context switches 2214 voluntary and 1 involuntary, minor faults 7058; collection time over wall time 0.16; per collection 5.4 MB given, 102 us; lgc 2026-2145 (2081.2) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 9000-11000 (10050.0) ccmaxproc 26-35 (29.6) | - | - | - |
| late: quiet, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 62 ms | - | - | - |
| late: quiet, ad12, runs above 64 MB | no runs | - | - | - |
| late: quiet, ad12, runs at most 64 MB | 40 runs; 62 ms, user 0.085 s, system 0.012 s, context switches 2195 voluntary and 1 involuntary, minor faults 7058; collection time over wall time 0.21; per collection 5.4 MB given, 135 us; lgc 1994-2135 (2061.4) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 12000-14000 (13325.0) ccmaxproc 26-42 (31.0) | - | - | - |
| late: quiet, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 62 ms | - | - | - |
| late: quiet, fad, runs above 64 MB | no runs | - | - | - |
| late: quiet, fad, runs at most 64 MB | 40 runs; 62 ms, user 0.087 s, system 0.010 s, context switches 2198 voluntary and 1 involuntary, minor faults 7058; collection time over wall time 0.22; per collection 5.4 MB given, 136 us; lgc 1988-2117 (2062.8) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 12000-14000 (13375.0) ccmaxproc 26-44 (31.4) | - | - | - |
| late: sampler, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 231 ms | - | - | - |
| late: sampler, main, runs above 64 MB | no runs | - | - | - |
| late: sampler, main, runs at most 64 MB | 40 runs; 230 ms, user 0.088 s, system 0.010 s, context switches 2260 voluntary and 23 involuntary, minor faults 7061; collection time over wall time 0.04; per collection 5.4 MB given, 104 us; lgc 1946-2216 (2103.6) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 9000-12000 (10250.0) ccmaxproc 26-37 (30.3) | - | - | - |
| late: sampler, ad12, procs 4 | 40 right of 40; median 28 MB, largest 363 MB, over 16 MB in 40, over 64 MB in 2 of 40; median 231 ms | - | - | - |
| late: sampler, ad12, runs above 64 MB | 2 runs; 229 ms, user 0.225 s, system 0.110 s, context switches 5709 voluntary and 97 involuntary, minor faults 86994; collection time over wall time 0.28; per collection 16.5 MB given, 3303 us; lgc 5264-5516 (5390.0) cc 15-27 (21.0) ccMB 252-276 (264.0) ccus 63000-65000 (64000.0) ccmaxproc 5-9 (7.0) | - | - | - |
| late: sampler, ad12, runs at most 64 MB | 38 runs; 231 ms, user 0.092 s, system 0.010 s, context switches 2277 voluntary and 35 involuntary, minor faults 7061; collection time over wall time 0.06; per collection 5.4 MB given, 142 us; lgc 2014-2244 (2121.4) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 13000-15000 (13947.4) ccmaxproc 25-38 (31.5) | - | - | - |
| late: sampler, fad, procs 4 | 40 right of 40; median 28 MB, largest 325 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 231 ms | - | - | - |
| late: sampler, fad, runs above 64 MB | 1 runs; 231 ms, user 0.210 s, system 0.120 s, context switches 5420 voluntary and 17 involuntary, minor faults 83122; collection time over wall time 0.38; per collection 31.6 MB given, 8700 us; lgc 5276-5276 (5276.0) cc 10-10 (10.0) ccMB 256-256 (256.0) ccus 87000-87000 (87000.0) ccmaxproc 4-4 (4.0) | - | - | - |
| late: sampler, fad, runs at most 64 MB | 39 runs; 231 ms, user 0.092 s, system 0.011 s, context switches 2279 voluntary and 30 involuntary, minor faults 7058; collection time over wall time 0.06; per collection 5.4 MB given, 142 us; lgc 2020-2222 (2119.5) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 13000-15000 (13974.4) ccmaxproc 25-42 (30.6) | - | - | - |
| late: load1, main, procs 4 | 40 right of 40; median 28 MB, largest 186 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 69 ms | - | - | - |
| late: load1, main, runs above 64 MB | 1 runs; 136 ms, user 0.150 s, system 0.070 s, context switches 4586 voluntary and 226 involuntary, minor faults 47515; collection time over wall time 0.32; per collection 8.1 MB given, 716 us; lgc 4317-4317 (4317.0) cc 60-60 (60.0) ccMB 416-416 (416.0) ccus 43000-43000 (43000.0) ccmaxproc 20-20 (20.0) | - | - | - |
| late: load1, main, runs at most 64 MB | 39 runs; 69 ms, user 0.092 s, system 0.010 s, context switches 2487 voluntary and 49 involuntary, minor faults 7124; collection time over wall time 0.15; per collection 5.4 MB given, 103 us; lgc 2262-2536 (2377.8) cc 95-98 (97.9) ccMB 440-454 (453.6) ccus 9000-11000 (10153.8) ccmaxproc 26-41 (30.1) | - | - | - |
| late: load1, ad12, procs 4 | 40 right of 40; median 28 MB, largest 29 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 69 ms | - | - | - |
| late: load1, ad12, runs above 64 MB | no runs | - | - | - |
| late: load1, ad12, runs at most 64 MB | 40 runs; 69 ms, user 0.096 s, system 0.009 s, context switches 2431 voluntary and 51 involuntary, minor faults 7062; collection time over wall time 0.19; per collection 5.4 MB given, 135 us; lgc 2214-2414 (2315.7) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 12000-15000 (13275.0) ccmaxproc 27-36 (30.5) | - | - | - |
| late: load1, fad, procs 4 | 40 right of 40; median 28 MB, largest 69 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 69 ms | - | - | - |
| late: load1, fad, runs above 64 MB | 1 runs; 86 ms, user 0.100 s, system 0.030 s, context switches 2895 voluntary and 60 involuntary, minor faults 17541; collection time over wall time 0.19; per collection 5.4 MB given, 179 us; lgc 2784-2784 (2784.0) cc 89-89 (89.0) ccMB 407-407 (407.0) ccus 16000-16000 (16000.0) ccmaxproc 25-25 (25.0) | - | - | - |
| late: load1, fad, runs at most 64 MB | 39 runs; 69 ms, user 0.095 s, system 0.010 s, context switches 2418 voluntary and 53 involuntary, minor faults 7059; collection time over wall time 0.19; per collection 5.4 MB given, 136 us; lgc 2172-2439 (2303.6) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 12000-14000 (13333.3) ccmaxproc 26-37 (30.0) | - | - | - |
| late: load2, main, procs 4 | 40 right of 40; median 49 MB, largest 461 MB, over 16 MB in 40, over 64 MB in 20 of 40; median 95 ms | - | - | - |
| late: load2, main, runs above 64 MB | 20 runs; 187 ms, user 0.180 s, system 0.097 s, context switches 5742 voluntary and 1852 involuntary, minor faults 54930; collection time over wall time 0.37; per collection 10.2 MB given, 2283 us; lgc 2377-9820 (5451.2) cc 10-88 (49.5) ccMB 120-430 (355.1) ccus 14000-128000 (71400.0) ccmaxproc 4-31 (16.2) | - | - | - |
| late: load2, main, runs at most 64 MB | 20 runs; 84 ms, user 0.095 s, system 0.013 s, context switches 2165 voluntary and 217 involuntary, minor faults 8061; collection time over wall time 0.15; per collection 5.4 MB given, 132 us; lgc 1679-2549 (2042.8) cc 93-98 (97.0) ccMB 444-457 (453.1) ccus 9000-23000 (12750.0) ccmaxproc 27-47 (32.0) | - | - | - |
| late: load2, ad12, procs 4 | 40 right of 40; median 73 MB, largest 387 MB, over 16 MB in 40, over 64 MB in 21 of 40; median 111 ms | - | - | - |
| late: load2, ad12, runs above 64 MB | 21 runs; 190 ms, user 0.185 s, system 0.103 s, context switches 5666 voluntary and 1960 involuntary, minor faults 58434; collection time over wall time 0.40; per collection 9.4 MB given, 2317 us; lgc 2690-7855 (5356.7) cc 19-87 (49.3) ccMB 184-441 (337.0) ccus 25000-157000 (80047.6) ccmaxproc 6-30 (16.4) | - | - | - |
| late: load2, ad12, runs at most 64 MB | 19 runs; 84 ms, user 0.099 s, system 0.012 s, context switches 2066 voluntary and 216 involuntary, minor faults 7746; collection time over wall time 0.18; per collection 5.4 MB given, 158 us; lgc 1724-2318 (1942.9) cc 90-98 (97.2) ccMB 443-457 (453.2) ccus 13000-29000 (15368.4) ccmaxproc 25-39 (29.3) | - | - | - |
| late: load2, fad, procs 4 | 40 right of 40; median 99 MB, largest 387 MB, over 16 MB in 40, over 64 MB in 24 of 40; median 126 ms | - | - | - |
| late: load2, fad, runs above 64 MB | 24 runs; 175 ms, user 0.170 s, system 0.089 s, context switches 5270 voluntary and 1873 involuntary, minor faults 49889; collection time over wall time 0.37; per collection 8.9 MB given, 1823 us; lgc 2776-9052 (4997.5) cc 14-87 (59.7) ccMB 171-439 (374.7) ccus 26000-165000 (68208.3) ccmaxproc 4-33 (19.2) | - | - | - |
| late: load2, fad, runs at most 64 MB | 16 runs; 83 ms, user 0.100 s, system 0.010 s, context switches 2063 voluntary and 217 involuntary, minor faults 7310; collection time over wall time 0.17; per collection 5.4 MB given, 145 us; lgc 1803-2120 (1944.2) cc 97-98 (97.8) ccMB 453-455 (453.9) ccus 12000-17000 (14250.0) ccmaxproc 28-37 (31.1) | - | - | - |

- TEMPORARY (branch tmp-f5s-late): late: top-ref-late-stats 100000 (top-ref with the ref created after a 100,000-element array, then MPL.GC's counters) at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv). Modes as in tmp-f5s-load: quiet, sampler (lib.sh's memory sampling beside the program), load1 and load2 (one or two busy loops beside it). Builds: main = upstream 5677a3830; ad12 = upstream ad125186b; fad = fork PR 5 on ad125186b.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

