### Read barrier fast path: the header test ahead of the field load (main) and the acquire field load (fork PR 58)

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:26 UTC, 1521 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| compile: main, rbmp, -O1 (MPL's default) | copy 1: header first (mov), copy 2: header first (mov) | - | header first (GCC 15.2, CI 2026-12-02 and 2026-12-05) | yes |
| compile: main, rbmp, -O2 | copy 1: header first (mov), copy 2: header first (mov) | - | header first (GCC 15.2, CI 2026-12-02 and 2026-12-05) | yes |
| compile: fix, rbmp, -O1 (MPL's default) | copy 1: field first (mov), copy 2: field first (mov) | - | field first, with an acquire load (x86-64 mov, arm64 ldar or ldapr) | yes |
| compile: fix, rbmp, -O2 | copy 1: field first (mov), copy 2: field first (mov) | - | field first, with an acquire load (x86-64 mov, arm64 ldar or ldapr) | yes |
| witness: main, procs 2 | 0 right of 5; 5 wrong | - | skips in every run: 1,128-1,447 per 10^6 rounds (CI 2026-12-02, 3 runs), 6,041-6,944 (CI 2026-12-05, 5 runs) | yes |
| skips per run (witness): main | 14457 of 1000000 (14457 confirmed); 15452 of 1000000 (15452 confirmed); 18037 of 1000000 (18037 confirmed); 18827 of 1000000 (18827 confirmed); 16358 of 1000000 (16358 confirmed) | - | - | - |
| witness: fix, procs 2 | 5 right of 5 | 1.01 s | no skip | yes |
| skips per run (witness): fix | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| vibe: main, vibe-amd64, ldar instructions in rbmp's assembly | 0 | - | 0 | yes |
| vibe: fix, vibe-amd64, ldar instructions in rbmp's assembly | 0 | - | 0 (x86-64: a plain mov, kept in order by x86-TSO) | yes |
| vibe witness: main, vibe-amd64, procs 2 | 5 right of 5 | 0.99 s | no skip (field first in all 159 fast paths of rbmp; 5 runs, CI 2026-12-05) | yes |
| skips per run (vibe witness): main | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| vibe witness: fix, vibe-amd64, procs 2 | 5 right of 5 | 0.99 s | no skip | yes |
| skips per run (vibe witness): fix | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| scan: main, c, fast paths | unordered 10324 of 10332 found (truth 10332) in 37 programs: FIELD_FIRST=6 FIELD_FIRST_PATHS=2 HEADER_FIRST=10324 (125 s) | - | header first in 10,324 of 10,332 (GCC 15.2, CI 2026-12-05, this checker rerun on its disassembly) | yes |
| scan: main, c, compile failures | 0 | - | 0 | yes |
| scan: main, clang, fast paths | unordered 8455 of 10119 found (truth 10332) in 37 programs: FIELD_FIRST=1657 FIELD_FIRST_PATHS=7 HEADER_FIRST=8455; found below truth: ex-coins 188/192; ex-dedup 135/139; ex-dmm 224/233; ex-fib 163/166; ex-msort 170/173; ex-nn 228/236; ex-nqueens 168/171; ex-primes 170/173; ex-random 165/168; ex-ray 185/191; ex-reverb 238/245; ex-seam-carve 262/267; ex-tokens 107/110; pml-bfs 384/393; pml-bfs-tree-entangled 381/388; pml-bignum-add 313/318; pml-centrality 377/386; pml-dedup-entangled 106/109; pml-delaunay 285/294; pml-dense-matmul 371/382; pml-grep 328/331; pml-integrate 328/333; pml-linefit 309/314; pml-low-d-decomp 369/376; pml-max-indep-set 375/384; pml-mcss 306/311; pml-msort-strings 319/323; pml-nearest-nbrs 306/317; pml-ocaml-binarytrees5 292/295; pml-ocaml-game-of-life 204/207; pml-primes 290/293; pml-quickhull 362/374; pml-raytracer 297/302; pml-suffix-array 363/370; pml-tinykaboom 370/375; pml-triangle-count 363/370; pml-wc 318/323 (122 s) | - | header first in 8,455 of 10,119 found (clang 21.1, CI 2026-12-05, this checker rerun on its disassembly) | yes |
| scan: main, clang, compile failures | 0 | - | 0 | yes |
| scan: main, vibe-amd64, fast paths | unordered 0 of 10332 found (truth 10332) in 37 programs: FIELD_FIRST=10332 (76 s) | - | unordered 0 of 10,332: field first in every fast path, kept in order by x86-TSO | yes |
| scan: main, vibe-amd64, compile failures | 0 | - | 0 | yes |
| scan: fix, c, fast paths | unordered 0 of 10332 found (truth 10332) in 37 programs: FIELD_FIRST=10122 FIELD_FIRST_PATHS=210 (129 s) | - | unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64 | yes |
| scan: fix, c, compile failures | 0 | - | 0 | yes |
| scan: fix, clang, fast paths | unordered 0 of 10323 found (truth 10332) in 37 programs: FIELD_FIRST=10318 FIELD_FIRST_PATHS=5; found below truth: ex-ray 190/191; ex-reverb 244/245; ex-seam-carve 266/267; pml-msort-strings 320/323; pml-quickhull 371/374 (124 s) | - | unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64 | yes |
| scan: fix, clang, compile failures | 0 | - | 0 | yes |
| scan: fix, vibe-amd64, fast paths | unordered 0 of 10332 found (truth 10332) in 37 programs: FIELD_FIRST=10332 (81 s) | - | unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64 | yes |
| scan: fix, vibe-amd64, compile failures | 0 | - | 0 | yes |
| issue 287's program: p52, procs 4 | 7 right of 8; 1 wrong | 20.74 s | wrong in some runs: 2 of 8 at each procs (CI 2026-12-05); 0 of 15 at procs 8 with -cc-opt -fno-tree-sink (../src-acq/) | yes |
| issue 287's program: p52+fix, procs 4 | 8 right of 8 | 22.87 s | right (x86-64 and aarch64 8 of 8 at each procs, CI 2026-12-05) | yes |
| issue 287's program: p52, procs 8 | 7 right of 8; 1 wrong | 25.97 s | wrong in some runs: 2 of 8 at each procs (CI 2026-12-05); 0 of 15 at procs 8 with -cc-opt -fno-tree-sink (../src-acq/) | yes |
| issue 287's program: p52+fix, procs 8 | 8 right of 8 | 25.30 s | right (x86-64 and aarch64 8 of 8 at each procs, CI 2026-12-05) | yes |

Expectations (manifest.sh, finding): 26 of 26 rows match.

- compile: the C compiler MPL called: `gcc` (gcc (Ubuntu 15.2.0-16ubuntu1) 15.2.0); the instructions per copy of the reader's loop are in runs/compile-BUILD-LEVEL/order.txt, the disassembly with line numbers in rbmp.*.dis.
- witness: `rbrepro wit 200 5000` (10^6 rounds per run). A skip is a round where READER's `!r` returned WRITER's new object without the barrier's entangled path (the entanglement count didn't move), while a later read of the same ref counted one; a run with a skip is "wrong".
- scan: cc is `cc (Ubuntu 15.2.0-16ubuntu1) 15.2.0`; clang is `Ubuntu clang version 21.1.8 (6ubuntu1)`; objdump is `GNU objdump (GNU Binutils for Ubuntu) 2.46`; 4 compiles at once. Programs: MPL's examples at ad125186b (the build's src/examples) and parallel-ml-bench 342bfd3bc (mpllib 6cfabda8f). Unordered = HEADER_FIRST + LDP, and PLAIN_FIELD_FIRST on arm64 (x86-64 keeps loads in order). "Truth" counts the fast paths in the generated C or assembly; fewer found means the C compiler merged or removed whole fast paths. Per program: runs/scan/BUILD-CG/NAME/ (check.txt, listing.txt with 8 instructions before each HEADER_FIRST or ACQ_FIRST_UNMATCHED case, truth, compile.log; on x86-64 the disassembly, odis.gz).
- Builds: main = upstream ad125186b; fix = fix-rb-fastpath-acquire d5ba2d9c3 (fork PR 58, on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire in C; ldar in vibe-arm64; a plain mov in vibe-amd64); p52 = fix-src-acq-window 26ac51fac (fork PR 52); p52+fix = p52 with d5ba2d9c3 merged in.
- TEMPORARY (branch tmp-combo-pins): the builds mes pin cap w286 p52 w55 r56 are all the combination combo-pins (bbbaabf5f: fork PRs 38 45 46 50 52 55 56, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `p52`: `combo-pins in place of p52 (temporary)` (fork:bbbaabf5f175c4d3bdf3c62f7400cd737447965a), tree 026366bd1, built by common/build.sh (fresh)
- `p52rbf`: `fix-src-acq-window + fix-rb-fastpath-acquire (fork PRs 52 and 58)` (fork:26ac51fac811faf1e46b9169f8401782663e5a44 + fork:d5ba2d9c3002ca91ce53480e6d74ba79445de8c4), tree 41f8a13d3, built by common/build.sh (fresh)
- `rbf`: `fix-rb-fastpath-acquire (fork PR 58, on ad125186b)` (fork:d5ba2d9c3002ca91ce53480e6d74ba79445de8c4), tree 85423f2d6, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 142; each run's in runs.tsv.

