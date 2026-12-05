### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 23:18 UTC, 93 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| load: host | 7.0.0-1020-azure; Neoverse-V3; 4 CPUs (4 cores, up to 1 thread(s) each); hypervisor ; steal over the part 0.00% | - | - | - |
| load: quiet, fix, procs 4 | 40 right of 40; median 9 MB, largest 9 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 50 ms | - | - | - |
| load: quiet, fix, runs above 64 MB | no runs | - | - | - |
| load: quiet, fix, runs at most 64 MB | 40 runs; 50 ms, user 0.073 s, system 0.002 s, context switches 2079 voluntary and 3 involuntary, minor faults 1777; collection time over wall time 0.14; per collection 0.9 MB given, 12 us; lgc 1894-2011 (1944.7) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 5000-8000 (6900.0) ccmaxproc 142-195 (161.1) | - | - | - |
| load: quiet, fad, procs 4 | 40 right of 40; median 9 MB, largest 9 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 51 ms | - | - | - |
| load: quiet, fad, runs above 64 MB | no runs | - | - | - |
| load: quiet, fad, runs at most 64 MB | 40 runs; 50 ms, user 0.075 s, system 0.003 s, context switches 2056 voluntary and 1 involuntary, minor faults 1780; collection time over wall time 0.15; per collection 0.9 MB given, 13 us; lgc 1884-2010 (1937.6) cc 543-543 (543.0) ccMB 459-459 (459.0) ccus 6000-9000 (7550.0) ccmaxproc 142-181 (156.0) | - | - | - |
| load: quiet, fadn, procs 4 | 40 right of 40; median 9 MB, largest 25 MB, over 16 MB in 1, over 64 MB in 0 of 40; median 50 ms | - | - | - |
| load: quiet, fadn, runs above 64 MB | no runs | - | - | - |
| load: quiet, fadn, runs at most 64 MB | 40 runs; 50 ms, user 0.073 s, system 0.001 s, context switches 2075 voluntary and 3 involuntary, minor faults 1877; collection time over wall time 0.14; per collection 0.9 MB given, 12 us; lgc 1877-2013 (1939.3) cc 526-543 (542.6) ccMB 459-459 (459.0) ccus 5000-10000 (6950.0) ccmaxproc 139-173 (154.8) | - | - | - |
| load: sampler, fix, procs 4 | 40 right of 40; median 30 MB, largest 78 MB, over 16 MB in 23, over 64 MB in 5 of 40; median 222 ms | - | - | - |
| load: sampler, fix, runs above 64 MB | 5 runs; 222 ms, user 0.086 s, system 0.018 s, context switches 2507 voluntary and 43 involuntary, minor faults 17921; collection time over wall time 0.08; per collection 1.0 MB given, 37 us; lgc 2265-2384 (2314.8) cc 465-481 (472.8) ccMB 459-459 (459.0) ccus 16000-19000 (17600.0) ccmaxproc 126-148 (138.0) | - | - | - |
| load: sampler, fix, runs at most 64 MB | 35 runs; 222 ms, user 0.082 s, system 0.005 s, context switches 2197 voluntary and 44 involuntary, minor faults 6459; collection time over wall time 0.05; per collection 0.9 MB given, 20 us; lgc 1787-2380 (2025.3) cc 476-543 (521.7) ccMB 459-460 (459.1) ccus 6000-19000 (10342.9) ccmaxproc 123-181 (155.1) | - | - | - |
| load: sampler, fad, procs 4 | 40 right of 40; median 34 MB, largest 78 MB, over 16 MB in 29, over 64 MB in 6 of 40; median 222 ms | - | - | - |
| load: sampler, fad, runs above 64 MB | 6 runs; 222 ms, user 0.092 s, system 0.015 s, context switches 2545 voluntary and 93 involuntary, minor faults 17700; collection time over wall time 0.09; per collection 1.0 MB given, 40 us; lgc 2250-2416 (2345.8) cc 465-479 (473.3) ccMB 459-459 (459.0) ccus 17000-21000 (19000.0) ccmaxproc 137-154 (144.2) | - | - | - |
| load: sampler, fad, runs at most 64 MB | 34 runs; 221 ms, user 0.084 s, system 0.004 s, context switches 2190 voluntary and 43 involuntary, minor faults 7057; collection time over wall time 0.05; per collection 0.9 MB given, 22 us; lgc 1801-2270 (2023.6) cc 476-543 (519.7) ccMB 459-460 (459.3) ccus 7000-18000 (11588.2) ccmaxproc 137-182 (156.9) | - | - | - |
| load: sampler, fadn, procs 4 | 40 right of 40; median 29 MB, largest 115 MB, over 16 MB in 29, over 64 MB in 12 of 40; median 222 ms | - | - | - |
| load: sampler, fadn, runs above 64 MB | 12 runs; 223 ms, user 0.092 s, system 0.020 s, context switches 2540 voluntary and 72 involuntary, minor faults 19373; collection time over wall time 0.09; per collection 1.0 MB given, 42 us; lgc 2193-2631 (2331.9) cc 396-482 (462.8) ccMB 459-459 (459.0) ccus 15000-26000 (19416.7) ccmaxproc 130-163 (148.1) | - | - | - |
| load: sampler, fadn, runs at most 64 MB | 28 runs; 222 ms, user 0.082 s, system 0.004 s, context switches 2156 voluntary and 38 involuntary, minor faults 6129; collection time over wall time 0.04; per collection 0.9 MB given, 19 us; lgc 1720-2282 (1990.1) cc 480-543 (524.7) ccMB 459-460 (459.6) ccus 6000-15000 (9928.6) ccmaxproc 137-185 (154.5) | - | - | - |
| load: load1, fad, procs 4 | 40 right of 40; median 106 MB, largest 256 MB, over 16 MB in 40, over 64 MB in 31 of 40; median 84 ms | - | - | - |
| load: load1, fad, runs above 64 MB | 31 runs; 90 ms, user 0.116 s, system 0.032 s, context switches 2896 voluntary and 232 involuntary, minor faults 33549; collection time over wall time 0.42; per collection 1.6 MB given, 143 us; lgc 2203-3769 (2695.4) cc 185-460 (317.7) ccMB 310-459 (437.0) ccus 19000-58000 (39096.8) ccmaxproc 56-130 (90.4) | - | - | - |
| load: load1, fad, runs at most 64 MB | 9 runs; 64 ms, user 0.090 s, system 0.006 s, context switches 2262 voluntary and 69 involuntary, minor faults 8819; collection time over wall time 0.22; per collection 0.9 MB given, 27 us; lgc 1791-2403 (2107.0) cc 477-523 (502.2) ccMB 440-459 (454.9) ccus 10000-20000 (13888.9) ccmaxproc 123-158 (138.3) | - | - | - |
| load: load1, fadn, procs 4 | 40 right of 40; median 96 MB, largest 192 MB, over 16 MB in 38, over 64 MB in 30 of 40; median 81 ms | - | - | - |
| load: load1, fadn, runs above 64 MB | 30 runs; 87 ms, user 0.112 s, system 0.030 s, context switches 2846 voluntary and 227 involuntary, minor faults 31239; collection time over wall time 0.41; per collection 1.6 MB given, 133 us; lgc 2200-3182 (2635.9) cc 174-481 (333.1) ccMB 416-459 (449.1) ccus 16000-64000 (36933.3) ccmaxproc 48-138 (94.3) | - | - | - |
| load: load1, fadn, runs at most 64 MB | 10 runs; 64 ms, user 0.090 s, system 0.005 s, context switches 2369 voluntary and 66 involuntary, minor faults 8411; collection time over wall time 0.18; per collection 0.9 MB given, 22 us; lgc 2087-2351 (2222.1) cc 490-543 (510.2) ccMB 453-460 (457.8) ccus 6000-15000 (11600.0) ccmaxproc 129-161 (139.4) | - | - | - |
| load: load2, fad, procs 4 | 40 right of 40; median 162 MB, largest 339 MB, over 16 MB in 40, over 64 MB in 36 of 40; median 112 ms | - | - | - |
| load: load2, fad, runs above 64 MB | 36 runs; 118 ms, user 0.136 s, system 0.043 s, context switches 3188 voluntary and 1294 involuntary, minor faults 46465; collection time over wall time 0.51; per collection 2.6 MB given, 408 us; lgc 1770-4744 (2966.3) cc 74-452 (222.0) ccMB 194-452 (401.0) ccus 27000-96000 (61222.2) ccmaxproc 23-126 (64.7) | - | - | - |
| load: load2, fad, runs at most 64 MB | 4 runs; 65 ms, user 0.083 s, system 0.005 s, context switches 1543 voluntary and 227 involuntary, minor faults 10227; collection time over wall time 0.25; per collection 0.9 MB given, 33 us; lgc 1331-1624 (1461.8) cc 464-509 (491.2) ccMB 428-459 (439.5) ccus 13000-23000 (16250.0) ccmaxproc 135-143 (137.0) | - | - | - |
| load: load2, fadn, procs 4 | 40 right of 40; median 171 MB, largest 424 MB, over 16 MB in 39, over 64 MB in 31 of 40; median 114 ms | - | - | - |
| load: load2, fadn, runs above 64 MB | 31 runs; 122 ms, user 0.136 s, system 0.047 s, context switches 3395 voluntary and 1276 involuntary, minor faults 51172; collection time over wall time 0.48; per collection 2.3 MB given, 382 us; lgc 1702-5970 (3160.6) cc 72-473 (227.7) ccMB 111-459 (379.8) ccus 21000-96000 (59451.6) ccmaxproc 23-131 (67.4) | - | - | - |
| load: load2, fadn, runs at most 64 MB | 9 runs; 61 ms, user 0.076 s, system 0.004 s, context switches 1464 voluntary and 153 involuntary, minor faults 7011; collection time over wall time 0.20; per collection 0.9 MB given, 23 us; lgc 1211-1534 (1383.9) cc 482-540 (517.0) ccMB 411-460 (452.2) ccus 9000-20000 (12222.2) ccmaxproc 132-169 (151.9) | - | - | - |
| load: top-ref, fad, procs 4, through ev_run | 40 right of 40 | 0.06 s | right (5050) | - |
| load: peak memory, fad, through ev_run | median 21 MB, largest 75 MB, over 16 MB in 23, over 64 MB in 8 of 40 | - | - | - |

- TEMPORARY (branch tmp-f5s-load): load: top-ref-stats 100000 at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; sampler = lib.sh's memory sampling loop beside it (ev_mem on the process tree every 0.2 s, as ev_exec does); load1, load2 = one or two busy shell loops beside it. Builds: fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278. The last rows are plain top-ref on fad through ev_run, as in the folder's earlier tables. Counters as in tmp-f5s-rate (cc, ccMB, ccus: concurrent collections finished, MB reclaimed, microseconds; lgc local collections; ccmaxproc the most collections by one processor).

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `fadn`: `fork PR 5 on ad125186b without upstream PR 278 (probe, temporary)` (fork:8304962e75fdc7776c717eacc07bd68022f7e580), tree 8ef3bc6c6, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 75; each run's in runs.tsv.

