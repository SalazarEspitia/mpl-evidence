### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1018-aws x86_64, 4 cores), 2026-12-05 23:33 UTC, 88 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| late: host | 7.0.0-1018-aws; Intel(R) Xeon(R) 6975P-C; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor KVM; steal over the part 0.00% | - | - | - |
| late: quiet, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 59 ms | - | - | - |
| late: quiet, main, runs above 64 MB | no runs | - | - | - |
| late: quiet, main, runs at most 64 MB | 40 runs; 59 ms, user 0.080 s, system 0.010 s, context switches 2165 voluntary and 3 involuntary, minor faults 7059; collection time over wall time 0.17; per collection 5.4 MB given, 101 us; lgc 1959-2126 (2034.3) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 9000-11000 (9900.0) ccmaxproc 27-38 (30.4) | - | - | - |
| late: quiet, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 60 ms | - | - | - |
| late: quiet, ad12, runs above 64 MB | no runs | - | - | - |
| late: quiet, ad12, runs at most 64 MB | 40 runs; 59 ms, user 0.085 s, system 0.011 s, context switches 2145 voluntary and 3 involuntary, minor faults 7058; collection time over wall time 0.23; per collection 5.4 MB given, 137 us; lgc 1857-2099 (2012.2) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 12000-15000 (13500.0) ccmaxproc 26-43 (31.3) | - | - | - |
| late: quiet, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 59 ms | - | - | - |
| late: quiet, fad, runs above 64 MB | no runs | - | - | - |
| late: quiet, fad, runs at most 64 MB | 40 runs; 59 ms, user 0.081 s, system 0.011 s, context switches 2131 voluntary and 1 involuntary, minor faults 7059; collection time over wall time 0.23; per collection 5.4 MB given, 136 us; lgc 1952-2096 (2001.0) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 12000-14000 (13350.0) ccmaxproc 26-39 (30.8) | - | - | - |
| late: sampler, main, procs 4 | 40 right of 40; median 28 MB, largest 349 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 228 ms | - | - | - |
| late: sampler, main, runs above 64 MB | 1 runs; 231 ms, user 0.230 s, system 0.110 s, context switches 5965 voluntary and 59 involuntary, minor faults 89185; collection time over wall time 0.27; per collection 15.1 MB given, 3315 us; lgc 5510-5510 (5510.0) cc 19-19 (19.0) ccMB 228-228 (228.0) ccus 63000-63000 (63000.0) ccmaxproc 6-6 (6.0) | - | - | - |
| late: sampler, main, runs at most 64 MB | 39 runs; 228 ms, user 0.086 s, system 0.009 s, context switches 2201 voluntary and 28 involuntary, minor faults 7059; collection time over wall time 0.04; per collection 5.4 MB given, 102 us; lgc 1906-2158 (2039.4) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 9000-11000 (10000.0) ccmaxproc 27-39 (31.8) | - | - | - |
| late: sampler, ad12, procs 4 | 40 right of 40; median 28 MB, largest 29 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 227 ms | - | - | - |
| late: sampler, ad12, runs above 64 MB | no runs | - | - | - |
| late: sampler, ad12, runs at most 64 MB | 40 runs; 227 ms, user 0.089 s, system 0.010 s, context switches 2204 voluntary and 23 involuntary, minor faults 7065; collection time over wall time 0.06; per collection 5.4 MB given, 138 us; lgc 1934-2135 (2037.8) cc 98-98 (98.0) ccMB 454-455 (454.0) ccus 12000-15000 (13575.0) ccmaxproc 25-40 (32.0) | - | - | - |
| late: sampler, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 227 ms | - | - | - |
| late: sampler, fad, runs above 64 MB | no runs | - | - | - |
| late: sampler, fad, runs at most 64 MB | 40 runs; 226 ms, user 0.090 s, system 0.009 s, context switches 2203 voluntary and 26 involuntary, minor faults 7058; collection time over wall time 0.06; per collection 5.4 MB given, 138 us; lgc 1843-2150 (2042.8) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 13000-14000 (13525.0) ccmaxproc 26-39 (32.2) | - | - | - |
| late: load1, main, procs 4 | 40 right of 40; median 28 MB, largest 35 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 67 ms | - | - | - |
| late: load1, main, runs above 64 MB | no runs | - | - | - |
| late: load1, main, runs at most 64 MB | 40 runs; 67 ms, user 0.091 s, system 0.010 s, context switches 2468 voluntary and 47 involuntary, minor faults 7102; collection time over wall time 0.15; per collection 5.4 MB given, 101 us; lgc 2239-2473 (2355.3) cc 97-98 (98.0) ccMB 454-455 (454.0) ccus 9000-14000 (9975.0) ccmaxproc 27-37 (31.0) | - | - | - |
| late: load1, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 66 ms | - | - | - |
| late: load1, ad12, runs above 64 MB | no runs | - | - | - |
| late: load1, ad12, runs at most 64 MB | 40 runs; 66 ms, user 0.093 s, system 0.009 s, context switches 2363 voluntary and 49 involuntary, minor faults 7059; collection time over wall time 0.20; per collection 5.4 MB given, 136 us; lgc 2128-2387 (2246.8) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 12000-15000 (13425.0) ccmaxproc 26-38 (30.4) | - | - | - |
| late: load1, fad, procs 4 | 40 right of 40; median 28 MB, largest 34 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 66 ms | - | - | - |
| late: load1, fad, runs above 64 MB | no runs | - | - | - |
| late: load1, fad, runs at most 64 MB | 40 runs; 65 ms, user 0.092 s, system 0.009 s, context switches 2365 voluntary and 49 involuntary, minor faults 7098; collection time over wall time 0.20; per collection 5.4 MB given, 136 us; lgc 2141-2361 (2248.4) cc 97-98 (98.0) ccMB 454-455 (454.0) ccus 12000-16000 (13375.0) ccmaxproc 26-35 (29.7) | - | - | - |
| late: load2, main, procs 4 | 40 right of 40; median 42 MB, largest 409 MB, over 16 MB in 40, over 64 MB in 19 of 40; median 89 ms | - | - | - |
| late: load2, main, runs above 64 MB | 19 runs; 189 ms, user 0.171 s, system 0.113 s, context switches 5960 voluntary and 2131 involuntary, minor faults 59960; collection time over wall time 0.36; per collection 10.8 MB given, 2560 us; lgc 3068-9128 (5650.5) cc 13-85 (50.2) ccMB 133-455 (340.1) ccus 25000-129000 (70263.2) ccmaxproc 4-28 (16.5) | - | - | - |
| late: load2, main, runs at most 64 MB | 21 runs; 80 ms, user 0.093 s, system 0.010 s, context switches 2084 voluntary and 189 involuntary, minor faults 7756; collection time over wall time 0.15; per collection 5.4 MB given, 123 us; lgc 1792-2256 (1954.6) cc 86-98 (97.0) ccMB 437-457 (453.0) ccus 9000-25000 (11857.1) ccmaxproc 25-35 (29.4) | - | - | - |
| late: load2, ad12, procs 4 | 40 right of 40; median 153 MB, largest 457 MB, over 16 MB in 40, over 64 MB in 26 of 40; median 134 ms | - | - | - |
| late: load2, ad12, runs above 64 MB | 26 runs; 181 ms, user 0.179 s, system 0.098 s, context switches 5485 voluntary and 1775 involuntary, minor faults 58790; collection time over wall time 0.41; per collection 9.9 MB given, 2325 us; lgc 2544-8591 (5164.2) cc 13-89 (49.5) ccMB 117-454 (340.0) ccus 20000-147000 (77576.9) ccmaxproc 4-33 (15.8) | - | - | - |
| late: load2, ad12, runs at most 64 MB | 14 runs; 82 ms, user 0.099 s, system 0.011 s, context switches 2073 voluntary and 239 involuntary, minor faults 7927; collection time over wall time 0.18; per collection 5.4 MB given, 156 us; lgc 1724-2272 (1945.6) cc 92-98 (97.4) ccMB 421-454 (451.5) ccus 13000-23000 (15142.9) ccmaxproc 28-35 (29.9) | - | - | - |
| late: load2, fad, procs 4 | 40 right of 40; median 124 MB, largest 380 MB, over 16 MB in 40, over 64 MB in 27 of 40; median 132 ms | - | - | - |
| late: load2, fad, runs above 64 MB | 27 runs; 165 ms, user 0.166 s, system 0.087 s, context switches 4910 voluntary and 1576 involuntary, minor faults 50511; collection time over wall time 0.38; per collection 8.2 MB given, 1566 us; lgc 2578-8905 (4650.7) cc 26-90 (57.4) ccMB 155-457 (354.0) ccus 20000-115000 (66185.2) ccmaxproc 7-33 (18.7) | - | - | - |
| late: load2, fad, runs at most 64 MB | 13 runs; 82 ms, user 0.099 s, system 0.010 s, context switches 2073 voluntary and 232 involuntary, minor faults 7799; collection time over wall time 0.18; per collection 5.4 MB given, 153 us; lgc 1770-2289 (1945.5) cc 94-98 (97.5) ccMB 431-455 (452.2) ccus 12000-24000 (14923.1) ccmaxproc 26-31 (29.0) | - | - | - |

- TEMPORARY (branch tmp-f5s-late): late: top-ref-late-stats 100000 (top-ref with the ref created after a 100,000-element array, then MPL.GC's counters) at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv). Modes as in tmp-f5s-load: quiet, sampler (lib.sh's memory sampling beside the program), load1 and load2 (one or two busy loops beside it). Builds: main = upstream 5677a3830; ad12 = upstream ad125186b; fad = fork PR 5 on ad125186b.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

