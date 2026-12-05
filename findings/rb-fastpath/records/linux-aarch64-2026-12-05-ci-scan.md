### Read barrier fast path: every fast path's load order in 37 compiled programs

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 02:24 UTC, 403 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| scan: main, c, fast paths | unordered 10337 of 10337 found (truth 10337) in 37 programs: PLAIN_FIELD_FIRST=10337 (75 s) | - | macOS clang/GCC 16: most header first, the rest plain field first; vibe: plain field first (x86-64 vibe: field first) | yes |
| scan: main, c, compile failures | 0 | - | 0 | yes |
| scan: main, clang, fast paths | unordered 10123 of 10123 found (truth 10337) in 37 programs: HEADER_FIRST=9187 PLAIN_FIELD_FIRST=936; found below truth: ex-coins 188/192; ex-dedup 135/139; ex-dmm 224/233; ex-fib 163/166; ex-msort 170/173; ex-nn 228/236; ex-nqueens 168/171; ex-primes 170/173; ex-random 165/168; ex-ray 185/191; ex-reverb 238/245; ex-seam-carve 262/267; ex-tokens 107/110; pml-bfs 385/394; pml-bfs-tree-entangled 382/389; pml-bignum-add 313/318; pml-centrality 377/386; pml-dedup-entangled 106/109; pml-delaunay 285/294; pml-dense-matmul 371/382; pml-grep 328/331; pml-integrate 328/333; pml-linefit 309/314; pml-low-d-decomp 370/377; pml-max-indep-set 376/385; pml-mcss 306/311; pml-msort-strings 318/323; pml-nearest-nbrs 306/317; pml-ocaml-binarytrees5 292/295; pml-ocaml-game-of-life 204/207; pml-primes 290/293; pml-quickhull 362/374; pml-raytracer 297/302; pml-suffix-array 363/370; pml-tinykaboom 370/375; pml-triangle-count 364/371; pml-wc 318/323 (77 s) | - | macOS clang/GCC 16: most header first, the rest plain field first; vibe: plain field first (x86-64 vibe: field first) | - |
| scan: main, clang, compile failures | 0 | - | 0 | yes |
| scan: main, vibe-arm64, fast paths | unordered 10337 of 10337 found (truth 10337) in 37 programs: PLAIN_FIELD_FIRST=10337 (49 s) | - | macOS clang/GCC 16: most header first, the rest plain field first; vibe: plain field first (x86-64 vibe: field first) | - |
| scan: main, vibe-arm64, compile failures | 0 | - | 0 | yes |
| scan: acq2, c, fast paths | unordered 0 of 10337 found (truth 10337) in 37 programs: ACQ_FIELD_FIRST=10119 ACQ_FIRST_UNMATCHED=218 (75 s) | - | unordered 0: every fast path ACQ_FIELD_FIRST (x86-64: FIELD_FIRST), a few ACQ_FIRST_UNMATCHED | yes |
| scan: acq2, c, compile failures | 0 | - | 0 | yes |
| scan: acq2, clang, fast paths | unordered 0 of 10328 found (truth 10337) in 37 programs: ACQ_FIELD_FIRST=10322 ACQ_FIRST_UNMATCHED=6; found below truth: ex-nn 235/236; ex-ray 190/191; pml-msort-strings 320/323; pml-nearest-nbrs 316/317; pml-quickhull 371/374 (74 s) | - | unordered 0: every fast path ACQ_FIELD_FIRST (x86-64: FIELD_FIRST), a few ACQ_FIRST_UNMATCHED | yes |
| scan: acq2, clang, compile failures | 0 | - | 0 | yes |
| scan: acq2, vibe-arm64, fast paths | unordered 0 of 10337 found (truth 10337) in 37 programs: ACQ_FIELD_FIRST=10337 (51 s) | - | unordered 0: every fast path ACQ_FIELD_FIRST (x86-64: FIELD_FIRST), a few ACQ_FIRST_UNMATCHED | yes |
| scan: acq2, vibe-arm64, compile failures | 0 | - | 0 | yes |

Expectations (manifest.sh, finding): 10 of 10 rows match.

- scan: cc is `cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0`; clang is `Ubuntu clang version 18.1.3 (1ubuntu1)`; objdump is `GNU objdump (GNU Binutils for Ubuntu) 2.42`; 4 compiles at once. Programs: MPL's examples at ad125186b and parallel-ml-bench 342bfd3bc (mpllib 6cfabda8f). Per program: runs/scan/BUILD-CG/NAME/ (check.txt, listing.txt with 8 instructions before each HEADER_FIRST or ACQ_FIRST_UNMATCHED case, truth, compile.log).
- Builds: main = upstream ad125186b; acq2 = fix-rb-fastpath-acquire d0eca883a (on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire in C; ldar in vibe-arm64; a plain mov in vibe-amd64, ordered by x86-TSO).

Builds:
- `acq2`: `fix-rb-fastpath-acquire d0eca883a (+ the native code generators)` (fork:d0eca883a3efec2153dbf571425d8798f34edc7b), tree cfce7e4fc, built by common/build.sh (fresh)
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 0; each run's in runs.tsv.

