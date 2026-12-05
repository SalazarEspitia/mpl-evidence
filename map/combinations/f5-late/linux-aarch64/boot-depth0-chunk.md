### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 23:35 UTC, 99 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| late: host | 7.0.0-1020-azure; Neoverse-N2; 4 CPUs (4 cores, up to 1 thread(s) each); hypervisor ; steal over the part 0.00% | - | - | - |
| late: quiet, main, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 81 ms | - | - | - |
| late: quiet, main, runs above 64 MB | no runs | - | - | - |
| late: quiet, main, runs at most 64 MB | 40 runs; 81 ms, user 0.108 s, system 0.015 s, context switches 3242 voluntary and 3 involuntary, minor faults 6631; collection time over wall time 0.07; per collection 5.4 MB given, 55 us; lgc 2954-3090 (3030.8) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 5000-7000 (5475.0) ccmaxproc 26-35 (29.4) | - | - | - |
| late: quiet, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 81 ms | - | - | - |
| late: quiet, ad12, runs above 64 MB | no runs | - | - | - |
| late: quiet, ad12, runs at most 64 MB | 40 runs; 80 ms, user 0.108 s, system 0.016 s, context switches 3222 voluntary and 2 involuntary, minor faults 6631; collection time over wall time 0.09; per collection 5.4 MB given, 70 us; lgc 2924-3085 (3015.5) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 5000-8000 (6925.0) ccmaxproc 25-33 (29.3) | - | - | - |
| late: quiet, fad, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 81 ms | - | - | - |
| late: quiet, fad, runs above 64 MB | no runs | - | - | - |
| late: quiet, fad, runs at most 64 MB | 40 runs; 80 ms, user 0.103 s, system 0.021 s, context switches 3225 voluntary and 3 involuntary, minor faults 6631; collection time over wall time 0.09; per collection 5.4 MB given, 70 us; lgc 2926-3076 (3016.1) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 6000-8000 (6950.0) ccmaxproc 25-35 (29.0) | - | - | - |
| late: sampler, main, procs 4 | 40 right of 40; median 28 MB, largest 33 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 231 ms | - | - | - |
| late: sampler, main, runs above 64 MB | no runs | - | - | - |
| late: sampler, main, runs at most 64 MB | 40 runs; 231 ms, user 0.116 s, system 0.010 s, context switches 3163 voluntary and 53 involuntary, minor faults 6671; collection time over wall time 0.03; per collection 5.4 MB given, 62 us; lgc 2843-3093 (2980.7) cc 97-98 (98.0) ccMB 454-454 (454.0) ccus 5000-9000 (6125.0) ccmaxproc 25-33 (29.1) | - | - | - |
| late: sampler, ad12, procs 4 | 40 right of 40; median 28 MB, largest 28 MB, over 16 MB in 40, over 64 MB in 0 of 40; median 232 ms | - | - | - |
| late: sampler, ad12, runs above 64 MB | no runs | - | - | - |
| late: sampler, ad12, runs at most 64 MB | 40 runs; 231 ms, user 0.118 s, system 0.010 s, context switches 3147 voluntary and 52 involuntary, minor faults 6637; collection time over wall time 0.03; per collection 5.4 MB given, 77 us; lgc 2867-3121 (2965.8) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 6000-9000 (7625.0) ccmaxproc 25-34 (28.9) | - | - | - |
| late: sampler, fad, procs 4 | 40 right of 40; median 28 MB, largest 114 MB, over 16 MB in 40, over 64 MB in 1 of 40; median 232 ms | - | - | - |
| late: sampler, fad, runs above 64 MB | 1 runs; 234 ms, user 0.140 s, system 0.050 s, context switches 4398 voluntary and 45 involuntary, minor faults 28817; collection time over wall time 0.09; per collection 6.4 MB given, 253 us; lgc 4161-4161 (4161.0) cc 83-83 (83.0) ccMB 457-457 (457.0) ccus 21000-21000 (21000.0) ccmaxproc 23-23 (23.0) | - | - | - |
| late: sampler, fad, runs at most 64 MB | 39 runs; 232 ms, user 0.119 s, system 0.010 s, context switches 3177 voluntary and 50 involuntary, minor faults 6637; collection time over wall time 0.03; per collection 5.4 MB given, 76 us; lgc 2871-3165 (2993.6) cc 98-98 (98.0) ccMB 454-454 (454.0) ccus 6000-11000 (7512.8) ccmaxproc 26-33 (28.7) | - | - | - |
| late: load1, main, procs 4 | 40 right of 40; median 28 MB, largest 75 MB, over 16 MB in 40, over 64 MB in 4 of 40; median 86 ms | - | - | - |
| late: load1, main, runs above 64 MB | 4 runs; 103 ms, user 0.125 s, system 0.028 s, context switches 3552 voluntary and 221 involuntary, minor faults 17434; collection time over wall time 0.16; per collection 6.1 MB given, 197 us; lgc 3170-3431 (3349.0) cc 83-91 (87.5) ccMB 454-457 (455.5) ccus 11000-24000 (17000.0) ccmaxproc 26-27 (26.2) | - | - | - |
| late: load1, main, runs at most 64 MB | 36 runs; 86 ms, user 0.114 s, system 0.011 s, context switches 3088 voluntary and 148 involuntary, minor faults 6886; collection time over wall time 0.08; per collection 5.4 MB given, 69 us; lgc 2706-3150 (2926.3) cc 95-98 (97.8) ccMB 443-457 (453.8) ccus 5000-11000 (6805.6) ccmaxproc 26-35 (29.4) | - | - | - |
| late: load1, ad12, procs 4 | 40 right of 40; median 28 MB, largest 127 MB, over 16 MB in 40, over 64 MB in 3 of 40; median 85 ms | - | - | - |
| late: load1, ad12, runs above 64 MB | 3 runs; 111 ms, user 0.130 s, system 0.040 s, context switches 3849 voluntary and 261 involuntary, minor faults 22007; collection time over wall time 0.18; per collection 6.2 MB given, 254 us; lgc 3411-3978 (3622.0) cc 78-91 (83.0) ccMB 410-456 (440.0) ccus 13000-25000 (20666.7) ccmaxproc 22-26 (24.0) | - | - | - |
| late: load1, ad12, runs at most 64 MB | 37 runs; 85 ms, user 0.115 s, system 0.011 s, context switches 3010 voluntary and 155 involuntary, minor faults 6800; collection time over wall time 0.09; per collection 5.4 MB given, 80 us; lgc 2664-3015 (2851.9) cc 95-98 (97.8) ccMB 440-455 (453.5) ccus 6000-12000 (7864.9) ccmaxproc 26-36 (30.2) | - | - | - |
| late: load1, fad, procs 4 | 40 right of 40; median 28 MB, largest 141 MB, over 16 MB in 40, over 64 MB in 7 of 40; median 86 ms | - | - | - |
| late: load1, fad, runs above 64 MB | 7 runs; 116 ms, user 0.139 s, system 0.039 s, context switches 4018 voluntary and 260 involuntary, minor faults 25212; collection time over wall time 0.18; per collection 6.2 MB given, 255 us; lgc 3298-4741 (3813.9) cc 76-91 (84.4) ccMB 413-457 (449.9) ccus 14000-30000 (21000.0) ccmaxproc 21-34 (25.3) | - | - | - |
| late: load1, fad, runs at most 64 MB | 33 runs; 85 ms, user 0.115 s, system 0.011 s, context switches 3006 voluntary and 136 involuntary, minor faults 6673; collection time over wall time 0.09; per collection 5.4 MB given, 78 us; lgc 2727-2942 (2841.7) cc 98-98 (98.0) ccMB 454-457 (454.1) ccus 7000-10000 (7697.0) ccmaxproc 25-34 (29.4) | - | - | - |
| late: load2, main, procs 4 | 40 right of 40; median 73 MB, largest 156 MB, over 16 MB in 40, over 64 MB in 22 of 40; median 107 ms | - | - | - |
| late: load2, main, runs above 64 MB | 22 runs; 127 ms, user 0.134 s, system 0.041 s, context switches 3677 voluntary and 878 involuntary, minor faults 25089; collection time over wall time 0.20; per collection 6.5 MB given, 335 us; lgc 2836-4469 (3479.7) cc 57-91 (81.5) ccMB 406-457 (451.0) ccus 15000-43000 (25954.5) ccmaxproc 20-31 (24.6) | - | - | - |
| late: load2, main, runs at most 64 MB | 18 runs; 89 ms, user 0.104 s, system 0.013 s, context switches 2386 voluntary and 269 involuntary, minor faults 7131; collection time over wall time 0.08; per collection 5.4 MB given, 76 us; lgc 1988-2598 (2266.6) cc 96-98 (97.6) ccMB 449-458 (454.1) ccus 5000-14000 (7444.4) ccmaxproc 26-35 (30.2) | - | - | - |
| late: load2, ad12, procs 4 | 40 right of 40; median 37 MB, largest 323 MB, over 16 MB in 40, over 64 MB in 18 of 40; median 94 ms | - | - | - |
| late: load2, ad12, runs above 64 MB | 18 runs; 130 ms, user 0.139 s, system 0.046 s, context switches 3679 voluntary and 948 involuntary, minor faults 28214; collection time over wall time 0.26; per collection 7.2 MB given, 602 us; lgc 2625-6303 (3473.8) cc 36-91 (74.1) ccMB 199-458 (432.3) ccus 15000-79000 (35277.8) ccmaxproc 11-31 (23.4) | - | - | - |
| late: load2, ad12, runs at most 64 MB | 22 runs; 91 ms, user 0.105 s, system 0.013 s, context switches 2439 voluntary and 301 involuntary, minor faults 7477; collection time over wall time 0.11; per collection 5.4 MB given, 107 us; lgc 2106-2931 (2319.3) cc 87-98 (97.2) ccMB 431-458 (453.3) ccus 7000-33000 (10272.7) ccmaxproc 24-37 (29.9) | - | - | - |
| late: load2, fad, procs 4 | 40 right of 40; median 32 MB, largest 238 MB, over 16 MB in 40, over 64 MB in 13 of 40; median 93 ms | - | - | - |
| late: load2, fad, runs above 64 MB | 13 runs; 137 ms, user 0.144 s, system 0.048 s, context switches 3976 voluntary and 1067 involuntary, minor faults 30465; collection time over wall time 0.24; per collection 7.7 MB given, 667 us; lgc 2799-5753 (3757.9) cc 27-91 (73.9) ccMB 394-455 (442.4) ccus 16000-86000 (35461.5) ccmaxproc 8-31 (23.3) | - | - | - |
| late: load2, fad, runs at most 64 MB | 27 runs; 91 ms, user 0.105 s, system 0.014 s, context switches 2416 voluntary and 283 involuntary, minor faults 7409; collection time over wall time 0.11; per collection 5.4 MB given, 99 us; lgc 2103-2485 (2298.9) cc 95-98 (97.6) ccMB 453-458 (454.8) ccus 6000-17000 (9666.7) ccmaxproc 25-34 (29.2) | - | - | - |

- TEMPORARY (branch tmp-f5s-late): late: top-ref-late-stats 100000 (top-ref with the ref created after a 100,000-element array, then MPL.GC's counters) at procs 4, 40 runs per mode and build, interleaved, each under GNU time -v (runs/load.tsv). Modes as in tmp-f5s-load: quiet, sampler (lib.sh's memory sampling beside the program), load1 and load2 (one or two busy loops beside it). Builds: main = upstream 5677a3830; ad12 = upstream ad125186b; fad = fork PR 5 on ad125186b.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `f5ad`: `upstream main ad125186b + fork PR 5 (temporary control)` (up:ad125186b0d759956577a3525c307dd9509d529d + fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree 504b3a1aa, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

