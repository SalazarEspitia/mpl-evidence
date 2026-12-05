### Read barrier fast path: the acquire field load against upstream main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 00:58 UTC, 67 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| compile: main, rbmp reader's fast path, -O1 (MPL's default) | copy 1: header first (mov), copy 2: header first (mov) | - | x86-64 GCC 15: header first (2026-12-01); aarch64 GCC 13 -O1: field first | - |
| compile: main, rbmp reader's fast path, -O2 | copy 1: header first (mov), copy 2: header first (mov) | - | x86-64 GCC 15: header first (2026-12-01); aarch64 GCC 13 -O1: field first | - |
| compile: acq, rbmp reader's fast path, -O1 (MPL's default) | copy 1: field first (mov), copy 2: field first (mov) | - | field first, with an acquire load (x86-64 mov, aarch64 ldar or ldapr) | - |
| compile: acq, rbmp reader's fast path, -O2 | copy 1: field first (mov), copy 2: field first (mov) | - | field first, with an acquire load (x86-64 mov, aarch64 ldar or ldapr) | - |
| witness: main, rbrepro wit 200 5000, procs 2 | 0 right of 5; 5 wrong | - | x86-64 (2026-12-01): 1,128-1,447 skips per 10^6 rounds in 3 runs; aarch64 0 | yes |
| witness: main, skips per run | 6428 of 1000000 (6428 confirmed); 6944 of 1000000 (6944 confirmed); 6267 of 1000000 (6267 confirmed); 6041 of 1000000 (6041 confirmed); 6516 of 1000000 (6516 confirmed) | - | - | not run |
| witness: acq, rbrepro wit 200 5000, procs 2 | 5 right of 5 | 1.15 s | no skip | yes |
| witness: acq, skips per run | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | not run |

Expectations (manifest.sh, finding): 2 of 4 rows match; 2 don't (0 on a hard expectation).

- compile: the C compiler MPL called: `gcc` (gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0); the instructions per copy are in compile-BUILD-LEVEL/order.txt, the disassembly with line numbers in rbmp.*.dis.
- witness: a skip is a round where READER's `!r` returned WRITER's new object without the barrier's entangled path (the entanglement count didn't move), while a later read of the same ref counted one.
- Builds: main = upstream ad125186b; acq = fix-rb-fastpath-acquire faf05bc08 (on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire).

Builds:
- `acq`: `fix-rb-fastpath-acquire (on ad125186b)` (fork:faf05bc088936abe98eef839e4dd343ea8e75a02), tree ddf33b0cb, built by common/build.sh (fresh)
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 8; each run's in runs.tsv.

