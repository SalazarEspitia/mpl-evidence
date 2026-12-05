### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1018-aws x86_64, 4 cores), 2026-12-05 23:17 UTC, 110 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| load: host | 7.0.0-1018-aws; Intel(R) Xeon(R) 6975P-C; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor KVM; steal over the part 0.00% | - | - | - |
| load: quiet, fix, procs 4 | 40 right of 40; median 9 MB, largest 9 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 53 ms | - | - | - |
| load: quiet, fix, runs above 64 MB | no runs | - | - | - |
| load: quiet, fix, runs at most 64 MB | 40 runs; 53 ms, user 0.075 s, system 0.002 s, context switches 2024 voluntary and 1 involuntary, minor faults 2207; collection time over wall time 0.16; per collection 0.9 MB given, 15 us; lgc 1847-1963 (1905.3) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 8000-10000 (8600.0) ccmaxproc 140-183 (155.6) | - | - | - |
| load: quiet, fad, procs 4 | 40 right of 40; median 9 MB, largest 9 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 55 ms | - | - | - |
| load: quiet, fad, runs above 64 MB | no runs | - | - | - |
| load: quiet, fad, runs at most 64 MB | 40 runs; 54 ms, user 0.078 s, system 0.002 s, context switches 2051 voluntary and 2 involuntary, minor faults 2220; collection time over wall time 0.17; per collection 0.9 MB given, 17 us; lgc 1888-1979 (1935.9) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 8000-10000 (9450.0) ccmaxproc 141-173 (154.7) | - | - | - |
| load: quiet, fadn, procs 4 | 40 right of 40; median 9 MB, largest 9 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 54 ms | - | - | - |
| load: quiet, fadn, runs above 64 MB | no runs | - | - | - |
| load: quiet, fadn, runs at most 64 MB | 40 runs; 53 ms, user 0.075 s, system 0.002 s, context switches 2028 voluntary and 1 involuntary, minor faults 2215; collection time over wall time 0.16; per collection 0.9 MB given, 15 us; lgc 1866-1959 (1911.7) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 8000-9000 (8675.0) ccmaxproc 141-189 (156.2) | - | - | - |
| load: sampler, fix, procs 4 | 40 right of 40; median 9 MB, largest 371 MB, over 16 MB in 14, over 64 MB in 9 of 40; median 229 ms | - | - | - |
| load: sampler, fix, runs above 64 MB | 9 runs; 229 ms, user 0.206 s, system 0.093 s, context switches 4952 voluntary and 31 involuntary, minor faults 72353; collection time over wall time 0.32; per collection 6.7 MB given, 1324 us; lgc 4204-5610 (4640.2) cc 29-176 (78.0) ccMB 179-396 (330.2) ccus 58000-86000 (73111.1) ccmaxproc 10-50 (23.3) | - | - | - |
| load: sampler, fix, runs at most 64 MB | 31 runs; 228 ms, user 0.083 s, system 0.003 s, context switches 2121 voluntary and 37 involuntary, minor faults 3211; collection time over wall time 0.04; per collection 0.9 MB given, 18 us; lgc 1818-2240 (1984.2) cc 496-543 (537.5) ccMB 459-460 (459.0) ccus 8000-19000 (10129.0) ccmaxproc 136-179 (151.2) | - | - | - |
| load: sampler, fad, procs 4 | 40 right of 40; median 278 MB, largest 419 MB, over 16 MB in 28, over 64 MB in 28 of 40; median 229 ms | - | - | - |
| load: sampler, fad, runs above 64 MB | 28 runs; 229 ms, user 0.210 s, system 0.109 s, context switches 5391 voluntary and 56 involuntary, minor faults 81453; collection time over wall time 0.34; per collection 8.5 MB given, 1804 us; lgc 4131-6161 (5032.3) cc 19-180 (66.0) ccMB 215-410 (326.9) ccus 54000-102000 (77642.9) ccmaxproc 6-48 (20.8) | - | - | - |
| load: sampler, fad, runs at most 64 MB | 12 runs; 229 ms, user 0.083 s, system 0.000 s, context switches 2100 voluntary and 45 involuntary, minor faults 2455; collection time over wall time 0.05; per collection 0.9 MB given, 19 us; lgc 1910-2046 (1951.2) cc 538-543 (542.2) ccMB 459-460 (459.2) ccus 9000-12000 (10416.7) ccmaxproc 143-179 (159.8) | - | - | - |
| load: sampler, fadn, procs 4 | 40 right of 40; median 205 MB, largest 355 MB, over 16 MB in 28, over 64 MB in 23 of 40; median 230 ms | - | - | - |
| load: sampler, fadn, runs above 64 MB | 23 runs; 229 ms, user 0.199 s, system 0.087 s, context switches 4753 voluntary and 45 involuntary, minor faults 67843; collection time over wall time 0.31; per collection 4.5 MB given, 848 us; lgc 3415-5517 (4388.1) cc 47-185 (99.4) ccMB 183-439 (334.8) ccus 53000-95000 (71478.3) ccmaxproc 15-59 (29.7) | - | - | - |
| load: sampler, fadn, runs at most 64 MB | 17 runs; 229 ms, user 0.085 s, system 0.005 s, context switches 2113 voluntary and 35 involuntary, minor faults 3439; collection time over wall time 0.05; per collection 0.9 MB given, 20 us; lgc 1877-2141 (1975.3) cc 493-543 (534.5) ccMB 459-459 (459.0) ccus 8000-19000 (10647.1) ccmaxproc 140-178 (154.6) | - | - | - |
| load: load1, fad, procs 4 | 40 right of 40; median 9 MB, largest 317 MB, over 16 MB in 15, over 64 MB in 13 of 40; median 64 ms | - | - | - |
| load: load1, fad, runs above 64 MB | 13 runs; 135 ms, user 0.164 s, system 0.076 s, context switches 4442 voluntary and 242 involuntary, minor faults 49269; collection time over wall time 0.42; per collection 2.6 MB given, 455 us; lgc 2709-5954 (4243.0) cc 47-407 (234.2) ccMB 283-452 (388.6) ccus 32000-107000 (58384.6) ccmaxproc 18-120 (69.8) | - | - | - |
| load: load1, fad, runs at most 64 MB | 27 runs; 63 ms, user 0.093 s, system 0.002 s, context switches 2366 voluntary and 91 involuntary, minor faults 2675; collection time over wall time 0.18; per collection 0.9 MB given, 21 us; lgc 2162-2559 (2253.9) cc 452-543 (539.2) ccMB 447-459 (458.2) ccus 10000-26000 (11555.6) ccmaxproc 122-167 (150.2) | - | - | - |
| load: load1, fadn, procs 4 | 40 right of 40; median 9 MB, largest 291 MB, over 16 MB in 11, over 64 MB in 8 of 40; median 63 ms | - | - | - |
| load: load1, fadn, runs above 64 MB | 8 runs; 123 ms, user 0.150 s, system 0.060 s, context switches 4040 voluntary and 217 involuntary, minor faults 42855; collection time over wall time 0.39; per collection 1.8 MB given, 244 us; lgc 2972-5225 (3850.6) cc 116-412 (281.0) ccMB 335-454 (402.9) ccus 29000-74000 (49250.0) ccmaxproc 33-116 (80.6) | - | - | - |
| load: load1, fadn, runs at most 64 MB | 32 runs; 63 ms, user 0.089 s, system 0.003 s, context switches 2362 voluntary and 92 involuntary, minor faults 2785; collection time over wall time 0.16; per collection 0.9 MB given, 18 us; lgc 2151-2474 (2247.6) cc 507-543 (540.1) ccMB 454-459 (458.8) ccus 8000-17000 (10093.8) ccmaxproc 141-177 (154.7) | - | - | - |
| load: load2, fad, procs 4 | 40 right of 40; median 313 MB, largest 444 MB, over 16 MB in 39, over 64 MB in 38 of 40; median 232 ms | - | - | - |
| load: load2, fad, runs above 64 MB | 38 runs; 231 ms, user 0.220 s, system 0.140 s, context switches 7181 voluntary and 2667 involuntary, minor faults 78765; collection time over wall time 0.48; per collection 7.6 MB given, 2324 us; lgc 2927-9541 (6744.9) cc 22-415 (85.7) ccMB 141-442 (328.1) ccus 40000-144000 (110526.3) ccmaxproc 7-112 (27.0) | - | - | - |
| load: load2, fad, runs at most 64 MB | 2 runs; 83 ms, user 0.100 s, system 0.010 s, context switches 2040 voluntary and 310 involuntary, minor faults 9370; collection time over wall time 0.33; per collection 1.0 MB given, 70 us; lgc 1668-2164 (1916.0) cc 392-531 (461.5) ccMB 434-459 (446.5) ccus 14000-45000 (29500.0) ccmaxproc 117-147 (132.0) | - | - | - |
| load: load2, fadn, procs 4 | 40 right of 40; median 299 MB, largest 409 MB, over 16 MB in 39, over 64 MB in 39 of 40; median 225 ms | - | - | - |
| load: load2, fadn, runs above 64 MB | 39 runs; 218 ms, user 0.211 s, system 0.130 s, context switches 6671 voluntary and 2432 involuntary, minor faults 73082; collection time over wall time 0.49; per collection 6.9 MB given, 1897 us; lgc 2579-9858 (6326.4) cc 30-373 (95.3) ccMB 129-458 (358.3) ccus 48000-148000 (106384.6) ccmaxproc 10-108 (30.1) | - | - | - |
| load: load2, fadn, runs at most 64 MB | 1 runs; 78 ms, user 0.100 s, system 0.000 s, context switches 2288 voluntary and 355 involuntary, minor faults 2222; collection time over wall time 0.15; per collection 0.9 MB given, 22 us; lgc 2146-2146 (2146.0) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 12000-12000 (12000.0) ccmaxproc 139-139 (139.0) | - | - | - |
| load: top-ref, fad, procs 4, through ev_run | 40 right of 40 | 0.14 s | right (5050) | - |
| load: peak memory, fad, through ev_run | median 220 MB, largest 410 MB, over 16 MB in 22, over 64 MB in 21 of 40 | - | - | - |

- TEMPORARY (branch tmp-f5s-load): load: top-ref-stats 100000 at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; sampler = lib.sh's memory sampling loop beside it (ev_mem on the process tree every 0.2 s, as ev_exec does); load1, load2 = one or two busy shell loops beside it. Builds: fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278. The last rows are plain top-ref on fad through ev_run, as in the folder's earlier tables. Counters as in tmp-f5s-rate (cc, ccMB, ccus: concurrent collections finished, MB reclaimed, microseconds; lgc local collections; ccmaxproc the most collections by one processor).

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `fadn`: `fork PR 5 on ad125186b without upstream PR 278 (probe, temporary)` (fork:8304962e75fdc7776c717eacc07bd68022f7e580), tree 8ef3bc6c6, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 410; each run's in runs.tsv.

