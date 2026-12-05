### Read barrier fast path: the header test ahead of the field load (main) and the acquire field load (fork PR 58)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:05 UTC, 1225 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| compile: main, rbmp, -O1 (MPL's default) | copy 1: field first (ldr), copy 2: field first (ldr) | - | field first, plain ldr (GCC 13.3, CI 2026-12-02 and 2026-12-05) | yes |
| compile: main, rbmp, -O2 | copy 1: one load (ldp), copy 2: one load (ldp) | - | one ldp: both words in one instruction, unordered (GCC 13.3, CI 2026-12-05) | - |
| compile: fix, rbmp, -O1 (MPL's default) | copy 1: field first (ldar), copy 2: field first (ldar) | - | field first, with an acquire load (x86-64 mov, arm64 ldar or ldapr) | yes |
| compile: fix, rbmp, -O2 | copy 1: field first (ldar), copy 2: field first (ldar) | - | field first, with an acquire load (x86-64 mov, arm64 ldar or ldapr) | yes |
| witness: main, procs 2 | 5 right of 5 | 1.00 s | no skip (8 runs, CI 2026-12-02 and 2026-12-05: GCC 13 loads the field first) | yes |
| skips per run (witness): main | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| witness: fix, procs 2 | 5 right of 5 | 1.17 s | no skip | yes |
| skips per run (witness): fix | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| vibe: main, vibe-arm64, ldar instructions in rbmp's assembly | 0 | - | 0 | yes |
| vibe: fix, vibe-arm64, ldar instructions in rbmp's assembly | 159 | - | one per fast path (159 on Linux aarch64, CI 2026-12-05) | yes |
| vibe witness: main, vibe-arm64, procs 2 | 5 right of 5 | 1.04 s | no skip seen (field first, plain ldr: only the processor can reorder; 0 in 5 runs on Linux aarch64, 0 in 30 on the owner's Mac) | yes |
| skips per run (vibe witness): main | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| vibe witness: fix, vibe-arm64, procs 2 | 5 right of 5 | 1.19 s | no skip | yes |
| skips per run (vibe witness): fix | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| scan: main, c, fast paths | unordered 10337 of 10337 found (truth 10337) in 37 programs: PLAIN_FIELD_FIRST=10337 (107 s) | - | unordered 10,337 of 10,337: field first, plain ldr (GCC 13.3, CI 2026-12-05) | yes |
| scan: main, c, compile failures | 0 | - | 0 | yes |
| scan: main, clang, fast paths | unordered 10123 of 10123 found (truth 10337) in 37 programs: HEADER_FIRST=9187 PLAIN_FIELD_FIRST=936; found below truth: ex-coins 188/192; ex-dedup 135/139; ex-dmm 224/233; ex-fib 163/166; ex-msort 170/173; ex-nn 228/236; ex-nqueens 168/171; ex-primes 170/173; ex-random 165/168; ex-ray 185/191; ex-reverb 238/245; ex-seam-carve 262/267; ex-tokens 107/110; pml-bfs 385/394; pml-bfs-tree-entangled 382/389; pml-bignum-add 313/318; pml-centrality 377/386; pml-dedup-entangled 106/109; pml-delaunay 285/294; pml-dense-matmul 371/382; pml-grep 328/331; pml-integrate 328/333; pml-linefit 309/314; pml-low-d-decomp 370/377; pml-max-indep-set 376/385; pml-mcss 306/311; pml-msort-strings 318/323; pml-nearest-nbrs 306/317; pml-ocaml-binarytrees5 292/295; pml-ocaml-game-of-life 204/207; pml-primes 290/293; pml-quickhull 362/374; pml-raytracer 297/302; pml-suffix-array 363/370; pml-tinykaboom 370/375; pml-triangle-count 364/371; pml-wc 318/323 (103 s) | - | unordered 10,123 of 10,123 found: 9,187 header first, the rest plain ldr (clang 18.1) | yes |
| scan: main, clang, compile failures | 0 | - | 0 | yes |
| scan: main, vibe-arm64, fast paths | unordered 10337 of 10337 found (truth 10337) in 37 programs: PLAIN_FIELD_FIRST=10337 (73 s) | - | unordered 10,337 of 10,337: field first, plain ldr | yes |
| scan: main, vibe-arm64, compile failures | 0 | - | 0 | yes |
| scan: fix, c, fast paths | unordered 0 of 10337 found (truth 10337) in 37 programs: ACQ_FIELD_FIRST=10119 ACQ_FIRST_UNMATCHED=218 (110 s) | - | unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64 | yes |
| scan: fix, c, compile failures | 0 | - | 0 | yes |
| scan: fix, clang, fast paths | unordered 0 of 10295 found (truth 10337) in 37 programs: ACQ_FIELD_FIRST=10289 ACQ_FIRST_UNMATCHED=6; found below truth: ex-nn 235/236; ex-ray 190/191; pml-bignum-add 285/318; pml-msort-strings 320/323; pml-nearest-nbrs 316/317; pml-quickhull 371/374 (109 s) | - | unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64 | yes |
| scan: fix, clang, compile failures | 0 | - | 0 | yes |
| scan: fix, vibe-arm64, fast paths | unordered 0 of 10337 found (truth 10337) in 37 programs: ACQ_FIELD_FIRST=10337 (71 s) | - | unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64 | yes |
| scan: fix, vibe-arm64, compile failures | 0 | - | 0 | yes |
| issue 287's program: p52, procs 4 | 8 right of 8 | 16.02 s | right (Linux aarch64 8 of 8 at each procs, CI 2026-12-05) | yes |
| issue 287's program: p52+fix, procs 4 | 8 right of 8 | 15.86 s | right (x86-64 and aarch64 8 of 8 at each procs, CI 2026-12-05) | yes |
| issue 287's program: p52, procs 8 | 8 right of 8 | 17.13 s | right (Linux aarch64 8 of 8 at each procs, CI 2026-12-05) | yes |
| issue 287's program: p52+fix, procs 8 | 8 right of 8 | 17.59 s | right (x86-64 and aarch64 8 of 8 at each procs, CI 2026-12-05) | yes |

Expectations (manifest.sh, finding): 25 of 25 rows match.

- compile: the C compiler MPL called: `gcc` (gcc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0); the instructions per copy of the reader's loop are in runs/compile-BUILD-LEVEL/order.txt, the disassembly with line numbers in rbmp.*.dis.
- witness: `rbrepro wit 200 5000` (10^6 rounds per run). A skip is a round where READER's `!r` returned WRITER's new object without the barrier's entangled path (the entanglement count didn't move), while a later read of the same ref counted one; a run with a skip is "wrong".
- scan: cc is `cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0`; clang is `Ubuntu clang version 18.1.3 (1ubuntu1)`; objdump is `GNU objdump (GNU Binutils for Ubuntu) 2.42`; 4 compiles at once. Programs: MPL's examples at ad125186b (the build's src/examples) and parallel-ml-bench 342bfd3bc (mpllib 6cfabda8f). Unordered = HEADER_FIRST + LDP, and PLAIN_FIELD_FIRST on arm64 (x86-64 keeps loads in order). "Truth" counts the fast paths in the generated C or assembly; fewer found means the C compiler merged or removed whole fast paths. Per program: runs/scan/BUILD-CG/NAME/ (check.txt, listing.txt with 8 instructions before each HEADER_FIRST or ACQ_FIRST_UNMATCHED case, truth, compile.log; on x86-64 the disassembly, odis.gz).
- Builds: main = upstream ad125186b; fix = fix-rb-fastpath-acquire d5ba2d9c3 (fork PR 58, on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire in C; ldar in vibe-arm64; a plain mov in vibe-amd64); p52 = fix-src-acq-window 26ac51fac (fork PR 52); p52+fix = p52 with d5ba2d9c3 merged in.
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `p52`: `combo-all in place of p52 (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `p52rbf`: `combo-all in place of p52rbf (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `rbf`: `combo-all in place of rbf (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 143; each run's in runs.tsv.

