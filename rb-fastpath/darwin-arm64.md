### Read barrier fast path: the header test ahead of the field load (main) and the acquire field load (fork PR 58)

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-14 16:41 UTC, 1656 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| compile: main, rbmp, -O1 (MPL's default) | copy 1: field first (ldr), copy 2: field first (ldr) | - | field first, plain ldr (Apple clang, the owner's Mac; in rbrepro's loop clang puts the header first) | - |
| compile: main, rbmp, -O2 | copy 1: field first (ldr), copy 2: field first (ldr) | - | field first, plain ldr (Apple clang, the owner's Mac; in rbrepro's loop clang puts the header first) | - |
| compile: fix, rbmp, -O1 (MPL's default) | copy 1: field first (ldapr), copy 2: field first (ldapr) | - | field first, with an acquire load (x86-64 mov, arm64 ldar or ldapr) | yes |
| compile: fix, rbmp, -O2 | copy 1: field first (ldapr), copy 2: field first (ldapr) | - | field first, with an acquire load (x86-64 mov, arm64 ldar or ldapr) | yes |
| witness: main, procs 2 | 0 right of 5; 5 wrong | - | skips at procs 2 on the owner's Mac (Apple clang -O1 puts the header first in this loop): 8-14 per 10^6 rounds | yes |
| skips per run (witness): main | 17314 of 1000000 (17314 confirmed); 16019 of 1000000 (16019 confirmed); 25417 of 1000000 (25417 confirmed); 14435 of 1000000 (14435 confirmed); 13805 of 1000000 (13805 confirmed) | - | - | - |
| witness: fix, procs 2 | 5 right of 5 | 0.81 s | no skip | yes |
| skips per run (witness): fix | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| vibe: main, vibe-arm64, ldar instructions in rbmp's assembly | 0 | - | 0 | yes |
| vibe: fix, vibe-arm64, ldar instructions in rbmp's assembly | 159 | - | one per fast path (159 on Linux aarch64, CI 2026-12-05) | yes |
| vibe witness: main, vibe-arm64, procs 2 | 0 right of 5; 5 wrong | - | no skip seen (field first, plain ldr: only the processor can reorder; 0 in 5 runs on Linux aarch64, 0 in 30 on the owner's Mac) | no (soft): right=all |
| skips per run (vibe witness): main | 11295 of 1000000 (11295 confirmed); 9018 of 1000000 (9018 confirmed); 9595 of 1000000 (9595 confirmed); 10670 of 1000000 (10670 confirmed); 10407 of 1000000 (10407 confirmed) | - | - | - |
| vibe witness: fix, vibe-arm64, procs 2 | 5 right of 5 | 0.83 s | no skip | yes |
| skips per run (vibe witness): fix | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| scan: main, c, fast paths | unordered 10120 of 10120 found (truth 10337) in 37 programs: HEADER_FIRST=7647 PLAIN_FIELD_FIRST=2473; found below truth: ex-coins 188/192; ex-dedup 135/139; ex-dmm 224/233; ex-fib 163/166; ex-msort 170/173; ex-nn 226/236; ex-nqueens 168/171; ex-primes 170/173; ex-random 165/168; ex-ray 185/191; ex-reverb 238/245; ex-seam-carve 262/267; ex-tokens 107/110; pml-bfs 385/394; pml-bfs-tree-entangled 382/389; pml-bignum-add 313/318; pml-centrality 377/386; pml-dedup-entangled 106/109; pml-delaunay 285/294; pml-dense-matmul 371/382; pml-grep 328/331; pml-integrate 328/333; pml-linefit 309/314; pml-low-d-decomp 370/377; pml-max-indep-set 376/385; pml-mcss 306/311; pml-msort-strings 318/323; pml-nearest-nbrs 305/317; pml-ocaml-binarytrees5 292/295; pml-ocaml-game-of-life 204/207; pml-primes 290/293; pml-quickhull 362/374; pml-raytracer 297/302; pml-suffix-array 363/370; pml-tinykaboom 370/375; pml-triangle-count 364/371; pml-wc 318/323 (214 s) | - | unordered 10,120 of 10,120 found: 7,647 header first, the rest plain ldr (Apple clang 21, CI 2026-12-05) | yes |
| scan: main, c, compile failures | 0 | - | 0 | yes |
| scan: main, vibe-arm64, fast paths | unordered 10337 of 10337 found (truth 10337) in 37 programs: PLAIN_FIELD_FIRST=10337 (138 s) | - | unordered 10,337 of 10,337: field first, plain ldr | yes |
| scan: main, vibe-arm64, compile failures | 0 | - | 0 | yes |
| scan: fix, c, fast paths | unordered 0 of 10326 found (truth 10337) in 37 programs: ACQ_FIELD_FIRST=10318 ACQ_FIRST_UNMATCHED=8; found below truth: ex-nn 235/236; ex-ray 190/191; ex-reverb 244/245; ex-seam-carve 266/267; pml-msort-strings 320/323; pml-nearest-nbrs 316/317; pml-quickhull 371/374 (154 s) | - | unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64 | yes |
| scan: fix, c, compile failures | 0 | - | 0 | yes |
| scan: fix, vibe-arm64, fast paths | unordered 0 of 10337 found (truth 10337) in 37 programs: ACQ_FIELD_FIRST=10337 (150 s) | - | unordered 0: every fast path field first with an acquire load (x86-64: FIELD_FIRST or FIELD_FIRST_PATHS), a few ACQ_FIRST_UNMATCHED on arm64 | yes |
| scan: fix, vibe-arm64, compile failures | 0 | - | 0 | yes |
| issue 287's program: p52, procs 4 | 8 right of 8 | 20.45 s | right (Linux aarch64 8 of 8 at each procs, CI 2026-12-05) | - |
| issue 287's program: p52+fix, procs 4 | 8 right of 8 | 19.99 s | right (x86-64 and aarch64 8 of 8 at each procs, CI 2026-12-05) | yes |
| issue 287's program: p52, procs 8 | 8 right of 8 | 34.63 s | right (Linux aarch64 8 of 8 at each procs, CI 2026-12-05) | - |
| issue 287's program: p52+fix, procs 8 | 8 right of 8 | 31.52 s | right (x86-64 and aarch64 8 of 8 at each procs, CI 2026-12-05) | yes |

Expectations (manifest.sh, finding): 17 of 18 rows match; 1 don't (0 on a hard expectation).

- compile: the C compiler MPL called: `gcc` (Apple clang version 21.0.0 (clang-2100.1.1.101)); the instructions per copy of the reader's loop are in runs/compile-BUILD-LEVEL/order.txt, the disassembly with line numbers in rbmp.*.dis.
- witness: `rbrepro wit 200 5000` (10^6 rounds per run). A skip is a round where READER's `!r` returned WRITER's new object without the barrier's entangled path (the entanglement count didn't move), while a later read of the same ref counted one; a run with a skip is "wrong".
- scan: cc is `Apple clang version 21.0.0 (clang-2100.1.1.101)`; clang is `Apple clang version 21.0.0 (clang-2100.1.1.101)`; objdump is `Apple LLVM version 21.0.0`; 3 compiles at once. Programs: MPL's examples at ad125186b (the build's src/examples) and parallel-ml-bench 342bfd3bc (mpllib 6cfabda8f). Unordered = HEADER_FIRST + LDP, and PLAIN_FIELD_FIRST on arm64 (x86-64 keeps loads in order). "Truth" counts the fast paths in the generated C or assembly; fewer found means the C compiler merged or removed whole fast paths. Per program: runs/scan/BUILD-CG/NAME/ (check.txt, listing.txt with 8 instructions before each HEADER_FIRST or ACQ_FIRST_UNMATCHED case, truth, compile.log; on x86-64 the disassembly, odis.gz).
- Builds: main = upstream ad125186b; fix = fix-rb-fastpath-acquire d5ba2d9c3 (fork PR 58, on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire in C; ldar in vibe-arm64; a plain mov in vibe-amd64); p52 = fix-src-acq-window 26ac51fac (fork PR 52); p52+fix = p52 with d5ba2d9c3 merged in.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (reused)
- `p52`: `fix-src-acq-window (fork PR 52, on ad125186b)` (fork:26ac51fac811faf1e46b9169f8401782663e5a44), tree 944a80b0c, built by common/build.sh (fresh)
- `p52rbf`: `fix-src-acq-window + fix-rb-fastpath-acquire (fork PRs 52 and 58)` (fork:26ac51fac811faf1e46b9169f8401782663e5a44 + fork:d5ba2d9c3002ca91ce53480e6d74ba79445de8c4), tree 41f8a13d3, built by common/build.sh (fresh)
- `rbf`: `fix-rb-fastpath-acquire (fork PR 58, on ad125186b)` (fork:d5ba2d9c3002ca91ce53480e6d74ba79445de8c4), tree 85423f2d6, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 352; each run's in runs.tsv.

