### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 23:33 UTC, 82 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| late: host | 7.0.0-1020-azure; AMD EPYC 9V45 96-Core Processor; 4 CPUs (2 cores, up to 2 thread(s) each); hypervisor Microsoft; steal over the part 0.00% | - | - | - |
| late: quiet, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 53 ms | - | - | - |
| late: quiet, main, runs above 64 MB | no runs | - | - | - |
| late: quiet, main, runs at most 64 MB | 40 runs; 53 ms, user 0.051 s, system 0.014 s, context switches 2157 voluntary and 1 involuntary, minor faults 7061; collection time over wall time 0.03; per collection 5.4 MB given, 18 us; lgc 1880-2163 (2009.2) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 1000-3000 (1850.0) ccmaxproc 27-52 (34.6) | - | - | - |
| late: quiet, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 54 ms | - | - | - |
| late: quiet, ad12, runs above 64 MB | no runs | - | - | - |
| late: quiet, ad12, runs at most 64 MB | 40 runs; 54 ms, user 0.053 s, system 0.013 s, context switches 2158 voluntary and 2 involuntary, minor faults 7061; collection time over wall time 0.05; per collection 5.4 MB given, 27 us; lgc 1918-2146 (1998.0) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 1000-6000 (2650.0) ccmaxproc 27-47 (34.5) | - | - | - |
| late: quiet, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 53 ms | - | - | - |
| late: quiet, fad, runs above 64 MB | no runs | - | - | - |
| late: quiet, fad, runs at most 64 MB | 40 runs; 53 ms, user 0.051 s, system 0.013 s, context switches 2143 voluntary and 2 involuntary, minor faults 7061; collection time over wall time 0.05; per collection 5.4 MB given, 27 us; lgc 1919-2152 (2005.6) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 2000-4000 (2675.0) ccmaxproc 25-45 (32.3) | - | - | - |
| late: sampler, main, procs 4 | 40 right of 40; median 28 MB, largest 117 MB, over 16 MB in 40, over 64 MB in 4 of 40; median 242 ms | - | - | - |
| late: sampler, main, runs above 64 MB | 4 runs; 241 ms, user 0.070 s, system 0.045 s, context switches 3130 voluntary and 114 involuntary, minor faults 23264; collection time over wall time 0.04; per collection 6.1 MB given, 123 us; lgc 2618-3386 (2995.8) cc 82-91 (86.8) ccMB 453-456 (454.5) ccus 6000-14000 (10500.0) ccmaxproc 24-31 (28.2) | - | - | - |
| late: sampler, main, runs at most 64 MB | 36 runs; 242 ms, user 0.059 s, system 0.013 s, context switches 2239 voluntary and 53 involuntary, minor faults 7141; collection time over wall time 0.01; per collection 5.4 MB given, 25 us; lgc 1914-2300 (2129.1) cc 97-98 (97.9) ccMB 454-454 (454.0) ccus 1000-5000 (2500.0) ccmaxproc 26-41 (30.9) | - | - | - |
| late: sampler, ad12, procs 4 | 40 right of 40; median 28 MB, largest 111 MB, over 16 MB in 40, over 64 MB in 5 of 40; median 242 ms | - | - | - |
| late: sampler, ad12, runs above 64 MB | 5 runs; 241 ms, user 0.070 s, system 0.040 s, context switches 3007 voluntary and 81 involuntary, minor faults 19200; collection time over wall time 0.05; per collection 5.9 MB given, 128 us; lgc 2629-3402 (2842.6) cc 83-91 (89.4) ccMB 453-454 (453.4) ccus 10000-13000 (11400.0) ccmaxproc 26-33 (28.4) | - | - | - |
| late: sampler, ad12, runs at most 64 MB | 35 runs; 242 ms, user 0.059 s, system 0.013 s, context switches 2215 voluntary and 48 involuntary, minor faults 7068; collection time over wall time 0.01; per collection 5.4 MB given, 31 us; lgc 1927-2285 (2091.4) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 2000-4000 (3057.1) ccmaxproc 27-39 (32.6) | - | - | - |
| late: sampler, fad, procs 4 | 40 right of 40; median 28 MB, largest 137 MB, over 16 MB in 40, over 64 MB in 9 of 40; median 242 ms | - | - | - |
| late: sampler, fad, runs above 64 MB | 9 runs; 242 ms, user 0.069 s, system 0.038 s, context switches 3087 voluntary and 65 involuntary, minor faults 21058; collection time over wall time 0.04; per collection 6.0 MB given, 120 us; lgc 2693-3909 (2961.1) cc 79-91 (88.6) ccMB 453-457 (454.9) ccus 8000-19000 (10444.4) ccmaxproc 22-33 (27.6) | - | - | - |
| late: sampler, fad, runs at most 64 MB | 31 runs; 241 ms, user 0.060 s, system 0.013 s, context switches 2233 voluntary and 53 involuntary, minor faults 7285; collection time over wall time 0.02; per collection 5.4 MB given, 38 us; lgc 1995-2327 (2122.1) cc 97-98 (97.9) ccMB 453-457 (454.1) ccus 2000-9000 (3774.2) ccmaxproc 26-40 (30.5) | - | - | - |
| late: load1, main, procs 4 | 40 right of 40; median 28 MB, largest 66 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 58 ms | - | - | - |
| late: load1, main, runs above 64 MB | 1 runs; 75 ms, user 0.060 s, system 0.030 s, context switches 2826 voluntary and 95 involuntary, minor faults 16792; collection time over wall time 0.12; per collection 5.8 MB given, 98 us; lgc 2672-2672 (2672.0) cc 91-91 (91.0) ccMB 453-453 (453.0) ccus 9000-9000 (9000.0) ccmaxproc 30-30 (30.0) | - | - | - |
| late: load1, main, runs at most 64 MB | 39 runs; 58 ms, user 0.058 s, system 0.013 s, context switches 2247 voluntary and 39 involuntary, minor faults 7065; collection time over wall time 0.04; per collection 5.4 MB given, 21 us; lgc 2012-2323 (2139.7) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 1000-4000 (2128.2) ccmaxproc 26-39 (31.9) | - | - | - |
| late: load1, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 58 ms | - | - | - |
| late: load1, ad12, runs above 64 MB | no runs | - | - | - |
| late: load1, ad12, runs at most 64 MB | 40 runs; 59 ms, user 0.060 s, system 0.013 s, context switches 2265 voluntary and 31 involuntary, minor faults 7062; collection time over wall time 0.05; per collection 5.4 MB given, 29 us; lgc 2037-2269 (2160.9) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 2000-4000 (2925.0) ccmaxproc 26-40 (31.7) | - | - | - |
| late: load1, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 59 ms | - | - | - |
| late: load1, fad, runs above 64 MB | no runs | - | - | - |
| late: load1, fad, runs at most 64 MB | 40 runs; 58 ms, user 0.060 s, system 0.012 s, context switches 2298 voluntary and 32 involuntary, minor faults 7062; collection time over wall time 0.05; per collection 5.4 MB given, 29 us; lgc 2004-2392 (2189.7) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 1000-4000 (2900.0) ccmaxproc 26-40 (32.1) | - | - | - |
| late: load2, main, procs 4 | 40 right of 40; median 105 MB, largest 259 MB, over 16 MB in 40, over 64 MB in 32 of 40; median 114 ms | - | - | - |
| late: load2, main, runs above 64 MB | 32 runs; 134 ms, user 0.098 s, system 0.071 s, context switches 4091 voluntary and 905 involuntary, minor faults 33137; collection time over wall time 0.21; per collection 7.5 MB given, 520 us; lgc 2042-7269 (3891.2) cc 36-91 (70.5) ccMB 324-457 (429.4) ccus 9000-62000 (30093.8) ccmaxproc 12-34 (23.5) | - | - | - |
| late: load2, main, runs at most 64 MB | 8 runs; 68 ms, user 0.056 s, system 0.016 s, context switches 1696 voluntary and 105 involuntary, minor faults 7364; collection time over wall time 0.05; per collection 5.4 MB given, 32 us; lgc 1440-1882 (1599.5) cc 97-98 (97.6) ccMB 449-454 (453.2) ccus 1000-6000 (3125.0) ccmaxproc 26-35 (30.9) | - | - | - |
| late: load2, ad12, procs 4 | 40 right of 40; median 75 MB, largest 227 MB, over 16 MB in 40, over 64 MB in 28 of 40; median 98 ms | - | - | - |
| late: load2, ad12, runs above 64 MB | 28 runs; 133 ms, user 0.096 s, system 0.072 s, context switches 4118 voluntary and 916 involuntary, minor faults 32424; collection time over wall time 0.19; per collection 7.1 MB given, 429 us; lgc 2190-5926 (3926.8) cc 52-91 (73.5) ccMB 372-457 (435.1) ccus 9000-54000 (27535.7) ccmaxproc 15-36 (23.7) | - | - | - |
| late: load2, ad12, runs at most 64 MB | 12 runs; 69 ms, user 0.061 s, system 0.013 s, context switches 1708 voluntary and 89 involuntary, minor faults 7240; collection time over wall time 0.05; per collection 5.4 MB given, 38 us; lgc 1489-1800 (1617.7) cc 98-98 (98.0) ccMB 454-458 (454.8) ccus 3000-6000 (3750.0) ccmaxproc 26-32 (28.8) | - | - | - |
| late: load2, fad, procs 4 | 40 right of 40; median 110 MB, largest 321 MB, over 16 MB in 40, over 64 MB in 34 of 40; median 120 ms | - | - | - |
| late: load2, fad, runs above 64 MB | 34 runs; 142 ms, user 0.105 s, system 0.076 s, context switches 4423 voluntary and 1074 involuntary, minor faults 35258; collection time over wall time 0.20; per collection 7.9 MB given, 586 us; lgc 2369-8787 (4218.4) cc 27-91 (69.4) ccMB 328-457 (429.1) ccus 10000-84000 (31029.4) ccmaxproc 9-31 (21.8) | - | - | - |
| late: load2, fad, runs at most 64 MB | 6 runs; 69 ms, user 0.060 s, system 0.017 s, context switches 1749 voluntary and 112 involuntary, minor faults 7448; collection time over wall time 0.05; per collection 5.4 MB given, 39 us; lgc 1561-1723 (1655.8) cc 97-98 (97.7) ccMB 453-454 (453.7) ccus 2000-7000 (3833.3) ccmaxproc 28-35 (31.5) | - | - | - |

- TEMPORARY (branch tmp-f5s-late): late: top-ref-late-stats 100000 (top-ref with the ref created after a 100,000-element array, then MPL.GC's counters) at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv). Modes as in tmp-f5s-load: quiet, sampler (lib.sh's memory sampling beside the program), load1 and load2 (one or two busy loops beside it). Builds: main = upstream 5677a3830; ad12 = upstream ad125186b; fad = fork PR 5 on ad125186b.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

