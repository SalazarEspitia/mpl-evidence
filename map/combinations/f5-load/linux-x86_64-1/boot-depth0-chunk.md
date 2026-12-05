### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 23:17 UTC, 109 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| load: host | 7.0.0-1020-azure; AMD EPYC 9V45 96-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor Microsoft; steal over the part 0.00% | - | - | - |
| load: quiet, fix, procs 4 | 40 right of 40; median 9 MB, largest 14 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 50 ms | - | - | - |
| load: quiet, fix, runs above 64 MB | no runs | - | - | - |
| load: quiet, fix, runs at most 64 MB | 40 runs; 51 ms, user 0.054 s, system 0.010 s, context switches 1987 voluntary and 1 involuntary, minor faults 2255; collection time over wall time 0.10; per collection 0.9 MB given, 9 us; lgc 1774-1958 (1840.6) cc 538-543 (542.9) ccMB 459-460 (459.0) ccus 4000-7000 (5150.0) ccmaxproc 152-295 (199.3) | - | - | - |
| load: quiet, fad, procs 4 | 40 right of 40; median 9 MB, largest 10 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 51 ms | - | - | - |
| load: quiet, fad, runs above 64 MB | no runs | - | - | - |
| load: quiet, fad, runs at most 64 MB | 40 runs; 50 ms, user 0.057 s, system 0.005 s, context switches 1984 voluntary and 1 involuntary, minor faults 2234; collection time over wall time 0.11; per collection 0.9 MB given, 10 us; lgc 1776-1923 (1836.4) cc 541-543 (543.0) ccMB 459-459 (459.0) ccus 5000-7000 (5600.0) ccmaxproc 147-245 (193.7) | - | - | - |
| load: quiet, fadn, procs 4 | 40 right of 40; median 9 MB, largest 14 MB, over 16 MB in 0, over 64 MB in 0 of 40; median 50 ms | - | - | - |
| load: quiet, fadn, runs above 64 MB | no runs | - | - | - |
| load: quiet, fadn, runs at most 64 MB | 40 runs; 51 ms, user 0.057 s, system 0.005 s, context switches 1975 voluntary and 1 involuntary, minor faults 2257; collection time over wall time 0.10; per collection 0.9 MB given, 9 us; lgc 1672-1957 (1823.3) cc 538-543 (542.9) ccMB 459-460 (459.0) ccus 4000-8000 (5200.0) ccmaxproc 152-275 (195.9) | - | - | - |
| load: sampler, fix, procs 4 | 40 right of 40; median 14 MB, largest 75 MB, over 16 MB in 13, over 64 MB in 2 of 40; median 247 ms | - | - | - |
| load: sampler, fix, runs above 64 MB | 2 runs; 248 ms, user 0.075 s, system 0.040 s, context switches 2906 voluntary and 58 involuntary, minor faults 18026; collection time over wall time 0.07; per collection 1.0 MB given, 38 us; lgc 2743-2761 (2752.0) cc 463-475 (469.0) ccMB 459-459 (459.0) ccus 17000-19000 (18000.0) ccmaxproc 127-165 (146.0) | - | - | - |
| load: sampler, fix, runs at most 64 MB | 38 runs; 246 ms, user 0.062 s, system 0.008 s, context switches 2061 voluntary and 59 involuntary, minor faults 4107; collection time over wall time 0.03; per collection 0.9 MB given, 13 us; lgc 1720-2427 (1949.8) cc 501-543 (534.2) ccMB 459-460 (459.4) ccus 4000-14000 (7289.5) ccmaxproc 140-189 (159.4) | - | - | - |
| load: sampler, fad, procs 4 | 40 right of 40; median 16 MB, largest 99 MB, over 16 MB in 20, over 64 MB in 6 of 40; median 248 ms | - | - | - |
| load: sampler, fad, runs above 64 MB | 6 runs; 249 ms, user 0.085 s, system 0.047 s, context switches 3188 voluntary and 65 involuntary, minor faults 21825; collection time over wall time 0.10; per collection 1.1 MB given, 54 us; lgc 2694-3323 (3032.8) cc 413-474 (437.5) ccMB 459-459 (459.0) ccus 16000-28000 (23833.3) ccmaxproc 118-185 (145.0) | - | - | - |
| load: sampler, fad, runs at most 64 MB | 34 runs; 248 ms, user 0.064 s, system 0.010 s, context switches 2095 voluntary and 69 involuntary, minor faults 4450; collection time over wall time 0.03; per collection 0.9 MB given, 15 us; lgc 1775-2391 (1979.9) cc 504-543 (532.6) ccMB 459-460 (459.4) ccus 5000-12000 (8382.4) ccmaxproc 140-189 (155.9) | - | - | - |
| load: sampler, fadn, procs 4 | 40 right of 40; median 15 MB, largest 83 MB, over 16 MB in 20, over 64 MB in 2 of 40; median 247 ms | - | - | - |
| load: sampler, fadn, runs above 64 MB | 2 runs; 246 ms, user 0.080 s, system 0.040 s, context switches 3031 voluntary and 111 involuntary, minor faults 20100; collection time over wall time 0.09; per collection 1.1 MB given, 50 us; lgc 2849-2902 (2875.5) cc 427-465 (446.0) ccMB 459-459 (459.0) ccus 21000-24000 (22500.0) ccmaxproc 140-146 (143.0) | - | - | - |
| load: sampler, fadn, runs at most 64 MB | 38 runs; 247 ms, user 0.066 s, system 0.010 s, context switches 2138 voluntary and 62 involuntary, minor faults 5438; collection time over wall time 0.03; per collection 0.9 MB given, 14 us; lgc 1690-2624 (2021.6) cc 488-543 (528.6) ccMB 459-460 (459.3) ccus 5000-13000 (7815.8) ccmaxproc 145-201 (163.2) | - | - | - |
| load: load1, fad, procs 4 | 40 right of 40; median 9 MB, largest 29 MB, over 16 MB in 3, over 64 MB in 0 of 40; median 56 ms | - | - | - |
| load: load1, fad, runs above 64 MB | no runs | - | - | - |
| load: load1, fad, runs at most 64 MB | 40 runs; 57 ms, user 0.063 s, system 0.007 s, context switches 2058 voluntary and 48 involuntary, minor faults 2680; collection time over wall time 0.12; per collection 0.9 MB given, 12 us; lgc 1855-2351 (1964.7) cc 522-543 (541.0) ccMB 459-460 (459.1) ccus 5000-10000 (6675.0) ccmaxproc 142-175 (154.8) | - | - | - |
| load: load1, fadn, procs 4 | 40 right of 40; median 9 MB, largest 114 MB, over 16 MB in 6, over 64 MB in 1 of 40; median 55 ms | - | - | - |
| load: load1, fadn, runs above 64 MB | 1 runs; 115 ms, user 0.100 s, system 0.060 s, context switches 4022 voluntary and 143 involuntary, minor faults 28925; collection time over wall time 0.23; per collection 1.2 MB given, 64 us; lgc 3779-3779 (3779.0) cc 403-403 (403.0) ccMB 459-459 (459.0) ccus 26000-26000 (26000.0) ccmaxproc 110-110 (110.0) | - | - | - |
| load: load1, fadn, runs at most 64 MB | 39 runs; 57 ms, user 0.062 s, system 0.008 s, context switches 2109 voluntary and 47 involuntary, minor faults 3099; collection time over wall time 0.10; per collection 0.9 MB given, 10 us; lgc 1799-2613 (2008.4) cc 504-543 (539.3) ccMB 459-460 (459.2) ccus 4000-12000 (5692.3) ccmaxproc 136-195 (157.7) | - | - | - |
| load: load2, fad, procs 4 | 40 right of 40; median 191 MB, largest 424 MB, over 16 MB in 37, over 64 MB in 31 of 40; median 217 ms | - | - | - |
| load: load2, fad, runs above 64 MB | 31 runs; 228 ms, user 0.173 s, system 0.140 s, context switches 7086 voluntary and 2565 involuntary, minor faults 56374; collection time over wall time 0.36; per collection 4.7 MB given, 992 us; lgc 2366-12685 (6746.5) cc 31-464 (155.5) ccMB 298-459 (391.7) ccus 21000-115000 (82548.4) ccmaxproc 14-142 (49.3) | - | - | - |
| load: load2, fad, runs at most 64 MB | 9 runs; 75 ms, user 0.072 s, system 0.013 s, context switches 1745 voluntary and 118 involuntary, minor faults 6001; collection time over wall time 0.15; per collection 0.9 MB given, 21 us; lgc 1321-2293 (1650.7) cc 461-540 (520.0) ccMB 459-460 (459.3) ccus 7000-21000 (11222.2) ccmaxproc 134-154 (144.0) | - | - | - |
| load: load2, fadn, procs 4 | 40 right of 40; median 155 MB, largest 407 MB, over 16 MB in 39, over 64 MB in 35 of 40; median 180 ms | - | - | - |
| load: load2, fadn, runs above 64 MB | 35 runs; 192 ms, user 0.157 s, system 0.107 s, context switches 5608 voluntary and 1700 involuntary, minor faults 45333; collection time over wall time 0.38; per collection 2.7 MB given, 515 us; lgc 2805-10145 (5347.9) cc 43-440 (209.8) ccMB 156-459 (398.0) ccus 23000-117000 (71657.1) ccmaxproc 15-118 (62.5) | - | - | - |
| load: load2, fadn, runs at most 64 MB | 5 runs; 79 ms, user 0.074 s, system 0.018 s, context switches 1855 voluntary and 163 involuntary, minor faults 8690; collection time over wall time 0.17; per collection 0.9 MB given, 30 us; lgc 1283-2241 (1754.0) cc 430-543 (495.0) ccMB 427-459 (452.6) ccus 5000-23000 (14600.0) ccmaxproc 125-160 (142.8) | - | - | - |
| load: top-ref, fad, procs 4, through ev_run | 40 right of 40 | 0.06 s | right (5050) | - |
| load: peak memory, fad, through ev_run | median 14 MB, largest 78 MB, over 16 MB in 11, over 64 MB in 2 of 40 | - | - | - |

- TEMPORARY (branch tmp-f5s-load): load: top-ref-stats 100000 at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv; the host's lscpu in runs/host.txt). Modes: quiet = nothing beside the program; sampler = lib.sh's memory sampling loop beside it (ev_mem on the process tree every 0.2 s, as ev_exec does); load1, load2 = one or two busy shell loops beside it. Builds: fix = fork PR 5 (on 5677a3830); fad = fork PR 5 on ad125186b; fadn = the same without upstream PR 278. The last rows are plain top-ref on fad through ev_run, as in the folder's earlier tables. Counters as in tmp-f5s-rate (cc, ccMB, ccus: concurrent collections finished, MB reclaimed, microseconds; lgc local collections; ccmaxproc the most collections by one processor).

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `fadn`: `fork PR 5 on ad125186b without upstream PR 278 (probe, temporary)` (fork:8304962e75fdc7776c717eacc07bd68022f7e580), tree 8ef3bc6c6, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 78; each run's in runs.tsv.

