### Read barrier fast path: field load against header test, upstream main ad125186b

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-02 04:03 UTC, 49 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| compile: rbmp reader's fast path, -O1 (MPL's default) | copy 1: field first, copy 2: field first | - | macOS arm64: MPL's clang field first, GCC 16 header first; Linux unknown | - |
| compile: rbmp reader's fast path, -O2 | copy 1: field load not found, copy 2: field load not found | - | macOS arm64: MPL's clang field first, GCC 16 header first; Linux unknown | - |
| witness: rbrepro wit 200 5000, procs 2 | 3 right of 3 | 1.03 s | macOS arm64 (ad125186b, clang -O1, header first): 8-14 skips per 10^6 rounds in 5 runs (GCC 16: 67-98); 0-2 in a smoke on a loaded machine | - |
| witness: skips per run | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | macOS arm64: 8-14 per 10^6 rounds in 5 runs, all confirmed (0-2 under load) | - |
| hw: plain, ldr, same, spin | 0 right of 1; 1 wrong | - | calibration: bad > 0 | yes |
| hw: plain, ldr, same, spin, counts | bad 525115 of 10240000 that saw NEW (trials 10240000) | - | calibration: bad > 0 | - |
| hw: plain, ldar, same, spin | 0 right of 1; 1 wrong | - | calibration: bad > 0 | - |
| hw: plain, ldar, same, spin, counts | bad 81 of 10240000 that saw NEW (trials 10240000) | - | calibration: bad > 0 | - |
| hw: plain, ldapr, same, spin | 0 right of 1; 1 wrong | - | calibration: bad > 0 | - |
| hw: plain, ldapr, same, spin, counts | bad 119 of 10240000 that saw NEW (trials 10240000) | - | calibration: bad > 0 | - |
| hw: plain, dep, same, spin | 0 right of 1; 1 wrong | - | calibration: bad > 0 | - |
| hw: plain, dep, same, spin, counts | bad 252 of 10240000 that saw NEW (trials 10240000) | - | calibration: bad > 0 | - |
| hw: rmw, ldr, same, spin | 1 right of 1 | 1.09 s | macOS M5 Pro: bad 12,530-42,441 (same), 3,952-5,069 (split) | - |
| hw: rmw, ldr, same, spin, counts | bad 0 of 10240000 that saw NEW (trials 10240000) | - | macOS M5 Pro: bad 12,530-42,441 (same), 3,952-5,069 (split) | - |
| hw: rmw, ldar, same, spin | 1 right of 1 | 1.11 s | bad 0 (macOS: 0 in every run) | yes |
| hw: rmw, ldar, same, spin, counts | bad 0 of 10240000 that saw NEW (trials 10240000) | - | bad 0 (macOS: 0 in every run) | - |
| hw: rmw, ldapr, same, spin | 1 right of 1 | 1.10 s | bad 0 (macOS: 0 in every run) | yes |
| hw: rmw, ldapr, same, spin, counts | bad 0 of 10240000 that saw NEW (trials 10240000) | - | bad 0 (macOS: 0 in every run) | - |
| hw: rmw, dep, same, spin | 1 right of 1 | 1.08 s | bad 0 (macOS: 0 in every run) | yes |
| hw: rmw, dep, same, spin, counts | bad 0 of 10240000 that saw NEW (trials 10240000) | - | bad 0 (macOS: 0 in every run) | - |
| hw: plain, ldr, split, spin | 0 right of 1; 1 wrong | - | calibration: bad > 0 | yes |
| hw: plain, ldr, split, spin, counts | bad 797156 of 10239999 that saw NEW (trials 10240000) | - | calibration: bad > 0 | - |
| hw: plain, ldar, split, spin | 0 right of 1; 1 wrong | - | calibration: bad > 0 | - |
| hw: plain, ldar, split, spin, counts | bad 1762 of 10240000 that saw NEW (trials 10240000) | - | calibration: bad > 0 | - |
| hw: plain, ldapr, split, spin | 0 right of 1; 1 wrong | - | calibration: bad > 0 | - |
| hw: plain, ldapr, split, spin, counts | bad 3302 of 10240000 that saw NEW (trials 10240000) | - | calibration: bad > 0 | - |
| hw: plain, dep, split, spin | 0 right of 1; 1 wrong | - | calibration: bad > 0 | - |
| hw: plain, dep, split, spin, counts | bad 3406 of 10240000 that saw NEW (trials 10240000) | - | calibration: bad > 0 | - |
| hw: rmw, ldr, split, spin | 1 right of 1 | 1.05 s | macOS M5 Pro: bad 12,530-42,441 (same), 3,952-5,069 (split) | - |
| hw: rmw, ldr, split, spin, counts | bad 0 of 10240000 that saw NEW (trials 10240000) | - | macOS M5 Pro: bad 12,530-42,441 (same), 3,952-5,069 (split) | - |
| hw: rmw, ldar, split, spin | 1 right of 1 | 1.06 s | bad 0 (macOS: 0 in every run) | yes |
| hw: rmw, ldar, split, spin, counts | bad 0 of 10240000 that saw NEW (trials 10240000) | - | bad 0 (macOS: 0 in every run) | - |
| hw: rmw, ldapr, split, spin | 1 right of 1 | 1.05 s | bad 0 (macOS: 0 in every run) | yes |
| hw: rmw, ldapr, split, spin, counts | bad 0 of 10240000 that saw NEW (trials 10240000) | - | bad 0 (macOS: 0 in every run) | - |
| hw: rmw, dep, split, spin | 1 right of 1 | 1.05 s | bad 0 (macOS: 0 in every run) | yes |
| hw: rmw, dep, split, spin, counts | bad 0 of 10239999 that saw NEW (trials 10240000) | - | bad 0 (macOS: 0 in every run) | - |

Expectations (manifest.sh, finding): 8 of 8 rows match.

- compile: the C compiler MPL called: `gcc` (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0); the instructions per copy are in compile-O1/order.txt and compile-O2/order.txt, the disassembly with line numbers in rbmp.*.dis.
- witness: a skip is a round where READER's `!r` returned WRITER's new object without the barrier's entangled path (the entanglement count didn't move), while a later read of the same ref counted one (the ref was a suspect and the object entangled).
- hw: hw-mp.c built with cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0 -O2; 5000 rounds x 2048 slots per row; the asm is bin/hw-mp.s. Rows "right" = no bad outcome in the run.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 8; each run's in runs.tsv.

