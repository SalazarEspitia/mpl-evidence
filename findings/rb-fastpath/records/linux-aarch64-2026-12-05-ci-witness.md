### Read barrier fast path: the acquire field load against upstream main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 00:59 UTC, 72 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| compile: main, rbmp reader's fast path, -O1 (MPL's default) | copy 1: field first (ldr), copy 2: field first (ldr) | - | x86-64 GCC 15: header first (2026-12-01); aarch64 GCC 13 -O1: field first | - |
| compile: main, rbmp reader's fast path, -O2 | copy 1: field load near the header access (ldp x0,  x1,  [x26,  #-8] at 151c0) not found, copy 2: field load near the header access (ldp x0,  x1,  [x19,  #-8] at 17868) not found | - | x86-64 GCC 15: header first (2026-12-01); aarch64 GCC 13 -O1: field first | - |
| compile: acq, rbmp reader's fast path, -O1 (MPL's default) | copy 1: field first (ldar), copy 2: field first (ldar) | - | field first, with an acquire load (x86-64 mov, aarch64 ldar or ldapr) | - |
| compile: acq, rbmp reader's fast path, -O2 | copy 1: field first (ldar), copy 2: field first (ldar) | - | field first, with an acquire load (x86-64 mov, aarch64 ldar or ldapr) | - |
| witness: main, rbrepro wit 200 5000, procs 2 | 5 right of 5 | 1.10 s | x86-64 (2026-12-01): 1,128-1,447 skips per 10^6 rounds in 3 runs; aarch64 0 | - |
| witness: main, skips per run | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| witness: acq, rbrepro wit 200 5000, procs 2 | 5 right of 5 | 1.08 s | no skip | yes |
| witness: acq, skips per run | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | not run |

Expectations (manifest.sh, finding): 1 of 2 rows match; 1 don't (0 on a hard expectation).

- compile: the C compiler MPL called: `gcc` (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0); the instructions per copy are in compile-BUILD-LEVEL/order.txt, the disassembly with line numbers in rbmp.*.dis.
- witness: a skip is a round where READER's `!r` returned WRITER's new object without the barrier's entangled path (the entanglement count didn't move), while a later read of the same ref counted one.
- Builds: main = upstream ad125186b; acq = fix-rb-fastpath-acquire faf05bc08 (on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire).

Builds:
- `acq`: `fix-rb-fastpath-acquire (on ad125186b)` (fork:faf05bc088936abe98eef839e4dd343ea8e75a02), tree ddf33b0cb, built by common/build.sh (fresh)
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 8; each run's in runs.tsv.

