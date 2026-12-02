# MPL runtime findings: evidence you can run

This repository holds nothing but small test programs, scripts, and GitHub Actions workflows. Each folder is one
claim about MPL's runtime or compiler, the program that shows it, and one command that runs it and prints a
table. CI runs the same commands on Linux x86-64, Linux on Arm and macOS, one workflow per platform (see "How the
CI works"). It started as the fork's `linux-evidence` branch, whose history it keeps.

Everything is built from commits of MPLLang/mpl and of the fork (`SalazarEspitia/mpl`), named in
`common/refs.sh`. Nothing here changes MPL.

**What it is for: checking results, not timing them.** A folder answers "does this bug show on `main`, and does the
fix remove it?" by counting how many runs were right, wrong, crashed or hung, and by measuring peak memory, on each
platform. Anyone can rerun it and should get the same answer, though not the same counts: races show more or less
often from machine to machine. It is not a benchmark. GitHub's runners are shared machines with few cores, so the
times they give are only indications; where a claim is about speed (`ebr-false-sharing/`), the measured tables were
made on quiet machines and are kept as records, with the commands that made them.

**Two kinds of folder** (the "Kind" column below):
- a **finding** is an open issue or PR. Its job never fails on its results, since a crash on `main` is the
  evidence; the table says whether each row matched what the folder expects.
- a **guard** is a fix already merged upstream that must keep holding. Its job fails when a hard expectation
  doesn't hold, and every week `watch.yml` runs each guard against upstream `main`'s newest commit, opening an
  issue here only when something changed.

## Where to find things

| Looking for | Where |
|---|---|
| Every folder: its claim, the issue and PRs, the expected results, the latest CI tables | the table below |
| One folder in full: the claim, how it happens with file and line, the expected results, how to run it | the folder's `README.md` |
| The Linux runs behind a folder's "Expected on Linux" numbers | the folder's `records/` |
| The latest CI table of each folder on each platform, the regression suite's page, the weekly watch | the [`results` branch](../../tree/results) (`FOLDER/PLATFORM.md`, `watch.md`; its [`README.md`](../../blob/results/README.md) is an index) |
| A CI run's full log | the Actions tab (GitHub keeps logs 90 days; the tables stay on `results`) |
| The builds | `./ev refs`, and "The builds" below |
| How the tooling works: the driver, manifests, builds, the results branch | "common/" below, and [`docs/common-v2.md`](docs/common-v2.md) |
| The discussion of each finding | the upstream issue and PRs, and the fork PRs, named in the table |
| Mechanized proofs (Rocq): the weak-cells design for stale suspect entries, under C11 | [`proofs/weakcells-gpfsl/`](proofs/weakcells-gpfsl/) (its `README.md`: what is proved and not, the findings, how to build it); not run by the CI |
| Mechanized proofs (Rocq): suspect lists and local collections, the forwarding case of the weak-cells proof (an entry is never retargeted through a stale forwarding pointer, given a bound on the write barrier's unpin depth that the depth cap for issue 270 provides) | [`proofs/weakcells-forward/`](proofs/weakcells-forward/) (its `README.md`: what is proved and assumed, the counterexample, the gaps, how to build it); not run by the CI |
| Mechanized proofs (Rocq): design E for the root heap before the boot (issue 115), the model, its invariants and the collection | [`proofs/depth0-optE-rocq/`](proofs/depth0-optE-rocq/) (its `README.md`, as above); not run by the CI |
| Mechanized proofs (Rocq): design E, weak pointers and the heap records' reclamation | [`proofs/depth0-optE-ext/`](proofs/depth0-optE-ext/), on the model above (its `README.md`); not run by the CI |
| Mechanized proofs (Rocq): design E, the work and space bounds | [`proofs/depth0-optE-cost/`](proofs/depth0-optE-cost/), on the model above (its `README.md`); not run by the CI |
| Models and proofs (a Python model checker, TLA+, Rocq): the parallel join clear's window, upstream PR 278's per-chunk counts and the maintainer's proposal on issue 261 | [`proofs/parclear-route/`](proofs/parclear-route/) (its `README.md`: what each model shows, the bounds and assumptions, the gaps, how to run); sequentially consistent memory only; not run by the CI |
| Model checking (GenMC): EBR's epoch and announcement accesses under RC11, TSO and ARMv8, the early free they allow and the orders that remove it | [`proofs/ebr-genmc/`](proofs/ebr-genmc/) (its `README.md`: what is modelled, the verdicts, the limits, how to run it); a bounded model check, not a proof; not run by the CI |

## The findings

The table is written by `./ev index` from each folder's `manifest.sh`; edit the manifests, not the table. Its last
column links each platform's latest CI table on the `results` branch, whose own index
([`README.md` there](../../blob/results/README.md)) says, per folder and platform, how many rows matched their
expectations, and for a guard whether it passed.

<!-- ev index: start (written by ./ev index; do not edit by hand) -->

| Folder | Area | Upstream | Fork PR | Upstream PR | Kind | Claim | Expected on Linux | Expected on macOS | Time | CI results |
|---|---|---|---|---|---|---|---|---|---|---|
| [`block-size-alignment/`](block-size-alignment/) | GC, runtime | - | 7 (merged) | 251 (merged 2026-11-19, 254325b59) | guard | with a block size larger than a page, mmap gave page-aligned blocks and blockOf found the wrong block (crashes); since PR 251 blocks start at multiples of the block size, and a block size that isn't a power of two is refused | before: every procs-4 run crashes at 32K, 64K and 128K; after and main: all right, 48K refused as not a power of two | before: most runs crash; after and main: all right, 48K refused as not a power of two | 1-2 min | [linux-x86_64](../../blob/results/block-size-alignment/linux-x86_64.md) · [linux-aarch64](../../blob/results/block-size-alignment/linux-aarch64.md) · [darwin-arm64](../../blob/results/block-size-alignment/darwin-arm64.md) |
| [`boot-depth0-chunk/`](boot-depth0-chunk/) | GC, scheduler | issue 115 (related) | 5 (branch fix-boot-depth0-chunk) | - | finding | after the boot the program keeps allocating in the never-collected root heap's chunk, so a top-level ref keeps every value stored into it; fork PR 5 moves the thread off that chunk when it first resumes | top-ref peak: main 543 MB (procs 1), 566-572 (procs 4); the fix 3-8 MB; 2000 log lines against 0; the stress test as MLton's on both | main 546 MB (procs 1), 484-494 (procs 4); the fix 4-8 MB; the rest as on Linux | 1-3 min | [linux-x86_64](../../blob/results/boot-depth0-chunk/linux-x86_64.md) · [linux-aarch64](../../blob/results/boot-depth0-chunk/linux-aarch64.md) · [darwin-arm64](../../blob/results/boot-depth0-chunk/darwin-arm64.md) |
| [`bytes-allocated/`](bytes-allocated/) | GC statistics | issue 228 (comment) | 8 (merged) | 254 (merged 2026-11-20, 73c55d122) | guard | gc-summary's total bytes allocated counted the collector's own chunks (to-space, work lists), so it grew with collection; since PR 254 it counts the program's allocation only, the same with collection on and off | before: the count with collection is 1.13 times the count without; after and main: 1.00 | the same as on Linux | 1 min | [linux-x86_64](../../blob/results/bytes-allocated/linux-x86_64.md) · [linux-aarch64](../../blob/results/bytes-allocated/linux-aarch64.md) · [darwin-arm64](../../blob/results/bytes-allocated/darwin-arm64.md) |
| [`cgc-stale-marks/`](cgc-stale-marks/) | GC (concurrent collection) | PR 258 (comment: wrong results on its head) | 2 (merged) | 246 (merged 2026-11-24, 6384f3815) | guard | a concurrent collection unmarked by tracing from the roots again, which misses objects the mutator moved out of reach of the scope; one left marked let the next collection free live children (wrong results, crashes on PR 258's spannable revival); since PR 246 it unmarks the objects it recorded when marking | before: mutate wrong or crashed in every run (PR 258's heads, 0 of 8); after and main: right in every run | before: mutate wrong or crashed in most runs (2 of 14 right), cgc-stale-marks crashes; after and main: right in every run | 1-3 min | [linux-x86_64](../../blob/results/cgc-stale-marks/linux-x86_64.md) · [linux-aarch64](../../blob/results/cgc-stale-marks/linux-aarch64.md) · [darwin-arm64](../../blob/results/cgc-stale-marks/darwin-arm64.md) |
| [`crash-family-2/`](crash-family-2/) | entanglement, collection | issue 274 | 30, 31 (review copies of the upstream PRs); 19 (issue 260's fix, in the part wcspace; merged upstream as PR 277) | 272, 273 | finding | three crashes in the public remembered sets: A (a chunk appended during HM_foreachPublic), B (a torn entry), C (a store into a freed chunk); PR 272 removes A, PR 273 removes B, C remains; a second program, wcspace, crashes in A too, and only PR 272 removes it | procs 4: main A in 4 of 20 runs, b A in 3 of 20, a and ab no A (0 in 160); B never seen on Linux; C at procs 16 and more in every build; wcspace at procs 4-16: A in 7 of 30 runs of main, 0 of 30 with PR 272, 4 with PR 273, 8 with issue 260's fix | rarer: main A 19 and B 2 in 400 runs; a no A, b no B, ab neither (400 runs); a barrier crash in about one run in seven of every build; wcspace: A in some runs without PR 272 (1 of 2 with PR 273, 1 of 2 with issue 260's fix), and wrong results on every build at times (a separate finding) | 4-9 min | [linux-x86_64](../../blob/results/crash-family-2/linux-x86_64.md) · [linux-aarch64](../../blob/results/crash-family-2/linux-aarch64.md) · [darwin-arm64](../../blob/results/crash-family-2/darwin-arm64.md) |
| [`decheck-memset/`](decheck-memset/) | entanglement, runtime (debug) | - | 1 (merged) | 245 (merged 2026-11-19, f541b82d5) | guard | the debug runtime's decheck start-up memset an 8 GB table, so every debug run was that large; since PR 245 the zero-filled mapping is used as it is, and a debug run of a trivial program takes a few MB | before: killed over the memory cap (the memset); after and main: right, about 3 MB | the same as on Linux | 1-2 min | [linux-x86_64](../../blob/results/decheck-memset/linux-x86_64.md) · [linux-aarch64](../../blob/results/decheck-memset/linux-aarch64.md) · [darwin-arm64](../../blob/results/decheck-memset/darwin-arm64.md) |
| [`depth0-root-heap/`](depth0-root-heap/) | GC, scheduler | issue 115 | 23 (design A), 34 (E), 35 (option 1) | 250 (closed, an earlier design) | finding | the root heap is never collected, so a sequential program, or what runs before the scheduler boots, keeps all it allocates; three designs (fork PRs 23, 34, 35) collect it, with MLton's outputs | main 1.6 GB to over 4 GB in every case; each design 3-236 MB, its output MLton's (boot: main's) | main 1.5 GB to past the cap; each design 4-236 MB, outputs as on Linux | 2-4 min | [linux-x86_64](../../blob/results/depth0-root-heap/linux-x86_64.md) · [linux-aarch64](../../blob/results/depth0-root-heap/linux-aarch64.md) · [darwin-arm64](../../blob/results/depth0-root-heap/darwin-arm64.md) |
| [`ebr-false-sharing/`](ebr-false-sharing/) | EBR, performance | issue 271 | 39 (branch gc-ebr-align) | - | finding | EBR's three blocks come from malloc and can share cache lines; 128-byte alignment makes msvspots faster | weak-cells pair, quiet 16-core (32-thread) machine: aligned 23% faster at 3 processors, 27% at 4, 22-40% at 5 to 8 | about 14% faster | 3-6 min | [linux-x86_64](../../blob/results/ebr-false-sharing/linux-x86_64.md) · [linux-aarch64](../../blob/results/ebr-false-sharing/linux-aarch64.md) · [darwin-arm64](../../blob/results/ebr-false-sharing/darwin-arm64.md) |
| [`gc-statistics/`](gc-statistics/) | GC, statistics | issue 106 | 24-29 (drafts; 25-28 stacked) | - | finding | six PRs for issue 106: the heap's current and peak size (MPL.GC and gc-summary), per-processor CPU time, two counters that drift, and the statistics nothing updates removed; each one's check holds | each PR alone on ddb5b5c08 (2026-11-22, 23): builds with main's warnings and its check runs as expected | every check holds (2026-11-27, on 5677a3830): heap figures plausible, peaks 1.2-1.8% below the peak memory, CPU-time lines per processor, bytes in scope 1.2 GB against main's 54-615 GB, 4 JSON fields per thread against 17 | 3-6 min | [linux-x86_64](../../blob/results/gc-statistics/linux-x86_64.md) · [linux-aarch64](../../blob/results/gc-statistics/linux-aarch64.md) · [darwin-arm64](../../blob/results/gc-statistics/darwin-arm64.md) |
| [`gc-summary-live/`](gc-summary-live/) | GC statistics | issue 106 (part) | 9 (merged) | 255 (merged 2026-11-20, 18add3dc5) | guard | gc-summary printed MLton counters MPL never updates (always 0) and none of MPL's, and its JSON form ended with ", }"; since PR 255 it prints the local and concurrent collection counters, and the JSON parses | before: 0 live counter lines, 6 always-0 ones, the JSON doesn't parse; after and main: 4 live lines, none always 0, the JSON parses | the same as on Linux | 1 min | [linux-x86_64](../../blob/results/gc-summary-live/linux-x86_64.md) · [linux-aarch64](../../blob/results/gc-summary-live/linux-aarch64.md) · [darwin-arm64](../../blob/results/gc-summary-live/darwin-arm64.md) |
| [`gc-task-handoff/`](gc-task-handoff/) | GC, scheduler | issue 236 (closed by PR 248) | 11 (merged) | 248 (merged 2026-11-19, f1d78f463) | guard | a concurrent collection's GC task that no worker takes is handed to the scheduler thread through a depth-0 ref, which pinned it for good; since PR 248 nothing stays pinned | before: one GC task pinned per concurrent collection (1,704-1,920 after the last); after and main: 0 pinned | before: 7,150-14,077 pinned after the last; after and main: 0 pinned | 1-3 min | [linux-x86_64](../../blob/results/gc-task-handoff/linux-x86_64.md) · [linux-aarch64](../../blob/results/gc-task-handoff/linux-aarch64.md) · [darwin-arm64](../../blob/results/gc-task-handoff/darwin-arm64.md) |
| [`groups-empty/`](groups-empty/) | compiler pass | - | 21 (branch fix-groups-empty) | - | finding | a constant IntInf shift of 24,192 bits or more doesn't compile on main (restrictAllocInBlock: groups empty); fork PR 21 leaves big static transfers alone and it compiles and runs right | main: 24191 bits compiles, 24192, 24223, 25600 and the regression test don't; the fix compiles and prints each | the same as on Linux | 1-2 min | [linux-x86_64](../../blob/results/groups-empty/linux-x86_64.md) · [linux-aarch64](../../blob/results/groups-empty/linux-aarch64.md) · [darwin-arm64](../../blob/results/groups-empty/darwin-arm64.md) |
| [`intinf-large-results/`](intinf-large-results/) | IntInf, GC | issue 126 | 12 (closed; the branch went upstream as PR 247); fork PR 3, the first version (closed) | 247 (merged 2026-11-24, 9418c55ce) | guard | an IntInf result larger than a block shared its multi-block chunk with the objects allocated after it, where HM_getChunkOf can't find their chunk (crashes); since PR 247 the chunk is closed once the result is in place | before: intinf-store and intinf-par crash (segfault); after and main: every program right; bigvec-seq's debug run stops on an assertion on every build (enter()'s with the PR) | before: intinf-store and intinf-par crash (bus error); after and main: every program right | 1-2 min | [linux-x86_64](../../blob/results/intinf-large-results/linux-x86_64.md) · [linux-aarch64](../../blob/results/intinf-large-results/linux-aarch64.md) · [darwin-arm64](../../blob/results/intinf-large-results/darwin-arm64.md) |
| [`intinf-pinned-header/`](intinf-pinned-header/) | IntInf, runtime (debug) | issue 257 | 13 (merged) | 259 (merged 2026-11-22, ddb5b5c08) | guard | the debug runtime's toBignum asserted an IntInf's whole header, so it failed on a live IntInf with its pin or mark bits set; since PR 259 it compares the type index and valid bit only | before: pin fails toBignum's assertion at procs 1, markpr at procs 4; after and main: all right | before: pin fails toBignum's assertion at procs 1 and 4, markpr at procs 4; after and main: all right | 1-2 min | [linux-x86_64](../../blob/results/intinf-pinned-header/linux-x86_64.md) · [linux-aarch64](../../blob/results/intinf-pinned-header/linux-aarch64.md) · [darwin-arm64](../../blob/results/intinf-pinned-header/darwin-arm64.md) |
| [`lgc-pin-any/`](lgc-pin-any/) | GC (local collection), entanglement | issue 282 | 45 (branch fix-lgc-drop-pin-any) | - | finding | make_entangled pins everything it reaches PIN_ANY at the readers' LCA but adds an entangled entry only for its root; tryUnpinOrKeepPinned then drops a deeper down-pointer entry, the object's only one, and the local collection frees it while readers still point to it; fork PR 45 keeps such an object by marking and scanning it | x86-64, 16 cores (2026-11-30), 5 runs per payload: main right in 7 of 30 (procs 8: vvec1 2, vtup2 0, vlist 1; procs 16: 2, 0, 2), the fix 30 of 30 | procs 8 (2026-11-29), 5 runs per payload: main right in 4 of 15 (vtup2 0, vvec1 0, vlist 4), the fix 15 of 15 | 2-6 min | [linux-x86_64](../../blob/results/lgc-pin-any/linux-x86_64.md) · [linux-aarch64](../../blob/results/lgc-pin-any/linux-aarch64.md) · [darwin-arm64](../../blob/results/lgc-pin-any/darwin-arm64.md) |
| [`lost-store/`](lost-store/) | GC (local collection), entanglement | issue 285 | 43 (branch lgc-cas-writeback) | 291 (open) | finding | a local collection's first phase writes a field back with a plain store, so a store another task made into an entangled array between the read and the write-back is silently lost; fork PR 43's compare-and-swap keeps it | GitHub's runners, procs 4 (2026-11-30): main wrong in every run, release and debug, on x86-64 and arm64 (18-20 of 20 rounds lost stores); the fix right in every run | procs 4: main lost stores in 118 of 120 rounds (release 58 of 60, debug 60 of 60), every run wrong; the fix 0 of 120 | 1 min | [linux-x86_64](../../blob/results/lost-store/linux-x86_64.md) · [linux-aarch64](../../blob/results/lost-store/linux-aarch64.md) · [darwin-arm64](../../blob/results/lost-store/darwin-arm64.md) |
| [`make-entangled-stack/`](make-entangled-stack/) | entanglement, runtime | issue 269 | 38 (branch fix-make-entangled-worklist) | 276 (open) | finding | make_entangled recurses once per pointer and overflows a worker's C stack on a long entangled list; an explicit stack (fork PR 38) runs right at every size | procs 4: main crashes at n 500000 (0 of 5), right up to 100000 (9 of 10); the fix right in every cell (procs 4 and 16) | main overflows its 512 KiB worker stacks from n 100000 at procs 8, and in the wide test at procs 4; the fix all right | 1-3 min | [linux-x86_64](../../blob/results/make-entangled-stack/linux-x86_64.md) · [linux-aarch64](../../blob/results/make-entangled-stack/linux-aarch64.md) · [darwin-arm64](../../blob/results/make-entangled-stack/darwin-arm64.md) |
| [`parallel-clear-nolgc/`](parallel-clear-nolgc/) | entanglement, collection, scheduler | issue 261 | - (branches try-parclear-no-lgc, probe-parclear-count) | - | finding | after PR 278, a local collection between ES_takeClearSet and the clear moves or frees suspects without seeing their entries; raising the thread's minimum local-collection depth during the clear closes that window | CI (2026-11-30, 4 cores, procs 1-4, 5 runs per release row): main crashed in 9 of 35 release runs on x86-64 and 7 of 35 on aarch64 (the probe fired in 7 and 8), the proposal 35 of 35 right with the probe at 0; debug main 4 of 6 and 5 of 6 at the numSuspects assertion, the proposal 6 of 6. The owner's machine (32 threads): main crashed in 21 of 90, the proposal 0 of 90 | release, 10 runs per cell: main's probe fires in 6 of 9 cells, the proposal's in none (90 runs); all right on both. Debug: main fails the numSuspects assertion; the proposal right at procs 1, very slow at procs 2 | 20-60 min | [linux-x86_64](../../blob/results/parallel-clear-nolgc/linux-x86_64.md) · [linux-aarch64](../../blob/results/parallel-clear-nolgc/linux-aarch64.md) |
| [`pass-gcstate/`](pass-gcstate/) | runtime (refactoring) | issue 256 (comment) | 14, 15, 16, 17 (merged) | 263, 264, 265, 266 (merged 2026-11-25; 265 5d04f4f8f, 266 b15d33857, 263 1db6cf8d8, 264 73b576a61) | guard | the runtime functions issue 256 lists take the GC_state from their caller instead of a thread-local lookup; no behaviour changes: the parallel lock test, the examples and the suite run as before | every build: the lock test right, the examples 13 of 13 in each flavour, before and after identical run by run | the same as on Linux | 5-10 min | [linux-x86_64](../../blob/results/pass-gcstate/linux-x86_64.md) · [linux-aarch64](../../blob/results/pass-gcstate/linux-aarch64.md) · [darwin-arm64](../../blob/results/pass-gcstate/darwin-arm64.md) |
| [`refflatten-cas/`](refflatten-cas/) | compiler pass | issue 268 (closed) | 37 (branch fix-refflatten-cas-unify) | 280 (merged 2026-12-01, ad125186b) | finding | refFlatten flattens a ref that a CAS compares, and SSA2's type check fails; fork PR 37 ties the CAS's values to the contents and every program prints what it prints with refFlatten off | main: the issue's program and 10 of 12 variants fail to compile (TypeError SSA2), 2 right; the fix 12 of 12 and the regression test right | the same as on Linux | 2-4 min | [linux-x86_64](../../blob/results/refflatten-cas/linux-x86_64.md) · [linux-aarch64](../../blob/results/refflatten-cas/linux-aarch64.md) · [darwin-arm64](../../blob/results/refflatten-cas/darwin-arm64.md) |
| [`retire-dependants/`](retire-dependants/) | GC | issue 229 | 18 (branch hh-retire-dependants) | - | finding | the branch that frees a dependant without retiring it can't run on main (both callers pass TRUE), so the PR is a cleanup that makes a latent leak impossible; nothing a program does changes | merged with the other PRs onto ddb5b5c08: builds, warnings as main's, examples pass; deps not run on Linux yet | deps: every run right on both builds (25 runs); examples 13 of 13 in each flavour, identical run by run | 3-6 min | [linux-x86_64](../../blob/results/retire-dependants/linux-x86_64.md) · [linux-aarch64](../../blob/results/retire-dependants/linux-aarch64.md) · [darwin-arm64](../../blob/results/retire-dependants/darwin-arm64.md) |
| [`splittypes-cas/`](splittypes-cas/) | compiler pass | issue 179 (closed) | 10 (branch fix-splittypes-cas) | - | finding | the optional splitTypes passes don't model Ref_cas and Array_cas, so programs with a CAS fail to compile with them on; fork PR 10 models both and every program prints what it prints with the passes off | t1-t5 on earlier mains: main 2 of 5 (t1 an SSA type error, t2 and t3 crash in splitTypes), the fix 5 of 5; the ten other cases not run on Linux yet | main 3 of 15 with the passes on (t4, t5, cas-int), the fix 15 of 15 | 2-4 min | [linux-x86_64](../../blob/results/splittypes-cas/linux-x86_64.md) · [linux-aarch64](../../blob/results/splittypes-cas/linux-aarch64.md) · [darwin-arm64](../../blob/results/splittypes-cas/darwin-arm64.md) |
| [`src-acq/`](src-acq/) | entanglement, read barrier, local collection | issue 287 | - | - | finding | an entangled read returns, and pins, an object whose chunk the owner's local collection frees inside the read barrier's window | the owner's machine (2026-12-01, x86-64, 32 threads, 10 runs per procs 2-32): main release 48 of 50 failed (crashes, Fail: Sequence.length, WRONG, 1 hang); debug procs 2 4 of 4, procs 4 2 of 4, procs 8 1 of 4 at assertions; the control 20 of 20 right | main 8fc581924: release 7 of 9 failed (6 segfaults, 1 WRONG), debug 6 of 6 assertions; the control 6 of 6 right at procs 4 and 8 | 5-15 min | [linux-x86_64](../../blob/results/src-acq/linux-x86_64.md) · [linux-aarch64](../../blob/results/src-acq/linux-aarch64.md) · [darwin-arm64](../../blob/results/src-acq/darwin-arm64.md) |
| [`stale-bytes-needed/`](stale-bytes-needed/) | GC, runtime (debug) | issue 213 (closed) | 6 (merged) | 252 (merged 2026-11-20, 64a1816ec) | guard | a thread's bytesNeeded kept an older, larger request after a runtime call that guaranteed less, and the debug runtime's frontier invariant failed (issue 213); since PR 252 each call records what it guarantees | before: invariantForMutatorFrontier's assertion (0 of 3 right); after and main: every run right | before: the assertion in most runs (a race); after and main: every run right | 1 min | [linux-x86_64](../../blob/results/stale-bytes-needed/linux-x86_64.md) · [linux-aarch64](../../blob/results/stale-bytes-needed/linux-aarch64.md) · [darwin-arm64](../../blob/results/stale-bytes-needed/darwin-arm64.md) |
| [`stale-suspects/`](stale-suspects/) | entanglement, collection, scheduler, memory layout | issue 260, issue 261 | 36 (weak cells; the hint build is measurement only) | 277 (issue 260's local-collection path; merged 2026-11-29, 300aaf276); 278 (the maintainer's, for issue 261's concurrent-collection path; merged 2026-11-30, 8fc581924) | finding | suspect entries outlive the chunks they point into (also through the scheduler's parallel clear); a later clear writes into freed or reused memory, and crashes when bit 30 of the heap's addresses is set | msvspots: base 32 of 80 right, weak cells 80 of 80; parallel clear: base some crashes, weak cells all right with stale entries dropped; heap placement: bit 30 clear 50 of 50, set 4 of 50, default 24 of 50; wcspace deep: main 18 of 30 right at procs 4, base 3 of 10 at procs 8, weak cells 57 of 60 at procs 4-16 | base mostly right (the heap sits where bit 30 is clear); weak cells all right; heap placement: clear 5 of 5, set 2 of 5, the way to see the bug on a Mac; wcspace: wrong results on every build (a separate finding) | 13-27 min | [linux-x86_64](../../blob/results/stale-suspects/linux-x86_64.md) · [linux-aarch64](../../blob/results/stale-suspects/linux-aarch64.md) · [darwin-arm64](../../blob/results/stale-suspects/darwin-arm64.md) |
| [`write-barrier-cc-rootlist/`](write-barrier-cc-rootlist/) | write barrier, concurrent collection | issue 281 | 44 (branch fix-maybe-request-cc-merge-depth) | 292 (draft: timing pending) | finding | since upstream PR 258 (0ed83e7b7), HM_HH_maybeRequestCC merges finished concurrent collections at any depth, so a stolen child's write barrier can push into a root list mergeCompletedCCs has freed (a segfault in pthread_mutex_lock); fork PR 44 merges only at the leaf's depth, as before | x86-64, 16 cores (2026-11-30), 20 runs per build per cell: main 12 barrier crashes in 180 runs (2 6 200 w: 1, 7, 0 at procs 8, 16, 32; 200 ewr: 0, 3, 0; 1000 ewr: 0, 1, 0), the fix 0 of 180; issue 274's crash on both (main 33, the fix 35) | procs 8, 40 runs per build per cell (2026-11-29): main 13 of 40 (2 6 200 ewr) and 8 of 40 (2 6 1000 ewr) barrier crashes, procs 4 1 of 40; the fix 0 of 120 | 2-4 min | [linux-x86_64](../../blob/results/write-barrier-cc-rootlist/linux-x86_64.md) · [linux-aarch64](../../blob/results/write-barrier-cc-rootlist/linux-aarch64.md) · [darwin-arm64](../../blob/results/write-barrier-cc-rootlist/darwin-arm64.md) |
| [`write-barrier-depth-fix/`](write-barrier-depth-fix/) | entanglement, write barrier | issue 270 | 50 | (to be opened) | finding | capping manage_entangled's unpin depth by the source's heap and the thread removes issue 270's assertion, crashes and lost joins | CI (2026-12-01, 4 cores): main fails every bug row but the no-fork churn on x86-64, which ends at about 2 GB; the cap right in 34 of 34 runs on each of x86-64 and aarch64; the owner's machine (16 cores, procs 2-16) the same, 39 of 39 | main: every reproducer fails (assertion, crash, hang, memory); the cap: every run right (fork PR 50's Testing) | 8-15 min | [linux-x86_64](../../blob/results/write-barrier-depth-fix/linux-x86_64.md) · [linux-aarch64](../../blob/results/write-barrier-depth-fix/linux-aarch64.md) |
| [`write-barrier-depth/`](write-barrier-depth/) | entanglement, write barrier | issue 270 | 50 (the fix; tested in write-barrier-depth-fix/) | - | finding | the write barrier's entangled branch can pin an object deeper than the writing thread (assign.c:217) | under gdb (2026-11-26, 27): debug runtime the assertion via make_entangled; release with the write 8 of 8 hung; lost work: forkleftgc 5 of 5 hung, forkrightgc and forkpure right | debug runtime: assertion in 3 of 3; release: 5 of 5 crash with the write, 5 of 5 right without; lost work: forkleftgc 13 of 13 fail, the two controls 13 of 13 right | 3-7 min | [linux-x86_64](../../blob/results/write-barrier-depth/linux-x86_64.md) · [linux-aarch64](../../blob/results/write-barrier-depth/linux-aarch64.md) · [darwin-arm64](../../blob/results/write-barrier-depth/darwin-arm64.md) |
| [`write-barrier-null/`](write-barrier-null/) | entanglement, write barrier, debug runtime | issue 286 | 46 | 290 (open) | finding | the debug runtime's write barrier passes NULL to traverseAndCheck (assign.c:223); fork PR 46 passes the required depth | CI (2026-12-01, 4 cores, procs 4): debug main 3 of 3 SIGSEGV on x86-64 and aarch64, the fix 3 of 3 right; release right; without detection main fails to link, the fix links | debug runtime: main 3 of 3 SIGSEGV, the fix 3 of 3 right; release right on both; without detection main fails to link, the fix links | 5-10 min | [linux-x86_64](../../blob/results/write-barrier-null/linux-x86_64.md) · [linux-aarch64](../../blob/results/write-barrier-null/linux-aarch64.md) |

<!-- ev index: end -->

"Expected" is what my own runs gave: Linux on a 16-core (32-thread) x86-64 machine (WSL2), macOS on a 15-core Apple
Silicon machine. The times are for the scripts' default run counts with the compilers already built; a build
adds about 5 minutes each. Each folder's README has the claim, how it happens with file and line, and the
expected results.

`stale-suspects/` is one bug seen three ways (its README is the place to start), and `crash-family-2/` three
bugs of one program; each other folder is one finding. Most folders have a `records/` folder: the Linux runs behind
their numbers, from the owner's 16-core (32-thread) machine, kept as tables.

## How the CI works

Every workflow only calls `./ev`, so a CI job can be repeated by hand with the same command. There is one
workflow per platform, each a thin caller of the reusable `.github/workflows/platform.yml`, so that each platform
has its own mark: a macOS job that never gets a runner reddens the macOS mark only.

| Workflow | Runner | What is particular |
|---|---|---|
| `linux-x86_64.yml` | `ubuntu-latest` | the reference platform (MPL's README lists it; upstream's CI runs there). One job per build and one per folder, in parallel |
| `linux-aarch64.yml` | `ubuntu-24.04-arm` | not in MPL's README, so its jobs may fail without failing the run (`continue-on-error`). Ubuntu has no arm64 MLton, so it comes from MLton's own release |
| `darwin-arm64.yml` | `macos-latest` | serial: one job builds every compiler, one after the other, and a second runs every folder, because GitHub runs few macOS jobs at a time and cancels the ones left waiting |
| `watch.yml` | `ubuntu-latest` | weekly (Mondays 06:17 UTC) and on dispatch: upstream main's head in place of `main`, each folder with `WATCH=yes` (`./ev watch`); `watch.md` to the `results` branch, and an issue here only when something changed |

The platform workflows run on a push to `main` that changes anything but documentation (`*.md`, `docs/`) or
another platform's caller, and on dispatch, with three inputs: `folder` (folders to run; empty: all), `runs` (runs
per row; empty: each script's default) and `suite` (also run MPL's regression suite). `platform.yml`'s jobs:

1. **plan** (`ubuntu-latest`): `./ev plan --json --platform P`, on a push with `--changed` and the push's previous
   commit (the changed folders; the smoke set, or every folder, when `common/` or `ev` changed).
2. **index**: `./ev index --check`, so the README's table can't fall behind the manifests.
3. **build**: `./ev build`, built the way upstream builds (`common/ci-deps.sh build` installs what upstream's CI or
   README names), cached by platform, runner image and tree, then handed to the run's other jobs as an artifact.
4. **folder**: `./ev run`, then `./ev check` and `./ev collect`; the table is in the job's summary. A finding's job
   never fails on its results (crashes are its evidence); a guard's fails when a hard expectation doesn't hold.
5. **suite**, when asked for or when `common/regsuite.sh` or `build.sh` changed: MPL's regression suite at `main`
   with upstream's `-type-check true` (`./ev regsuite`, `REG_FLAGS`); informational, its page goes to
   `results`.
6. **publish**, on `main` only: commits the tables to the `results` branch (`./ev results --stage`, with
   `common/results.sh`). It is the only job that can write to the repository.

The workflows use only the `GITHUB_TOKEN`, with `contents: read` everywhere but in the two publishing jobs
(`contents: write`, and `issues: write` for the watch's issue), and no secrets. Actions are pinned to commits.

The **`results` branch** keeps each folder's latest table per platform (`FOLDER/PLATFORM.md`, with its `.tsv`
tables, verdict and the run it came from), the suite's page, and `watch.md`; its `README.md` is an index of them,
written at each commit. It outlives CI's 90-day logs and starts no workflow.

The runners are shared machines with few cores (4 on Linux, 3 on macOS, so the scripts use 2 and 3 processors there
instead of 2 and 4), so counts will differ from the "expected" column, and the timing in `ebr-false-sharing/` is
only an indication there. Windows is left out: MPL supports Linux and macOS only, and on Windows it runs in WSL2,
which is Linux.

## Running it yourself

You need what MPL needs (MLton, GMP, gcc, GNU make; `brew install mlton make gmp` on a Mac), `git` 2.40 or later
(for builds that merge), `perl` and bash. Clone this repository, then:

```
./ev list                        # the folders
./ev run stale-suspects          # or stale-suspects/run.sh: builds what it needs, runs, prints the table
./ev regsuite run main out/reg   # MPL's regression suite at a build
./ev help                        # the rest
```

Each `run.sh` builds the compilers it needs first (5-10 minutes for a full build; a few minutes when a build with
the same compiler sources is already there; kept in `.builds/` and reused), runs the programs one at a time,
prints a table, and leaves `out/results.md` and every run's output in the folder's `out/`. To put several
platforms' results side by side, copy their `out/` folders under one folder (or `./ev collect FOLDER DIR` on
each machine) and run `./ev combine DIR`.

To use compilers you already have instead of building, give one variable per build, `MPL_<NAME>` with the
build's name in capitals (`MPL_BASE`, `MPL_WEAK`, `MPL_MAIN`, `MPL_F5_DC5D`, ...); a folder with one build also
takes `MPL`. When the compiler's folder records its tree (a build of `common/build.sh`, or a clean worktree as
the owner's `repro/build-variant.sh` makes them), the tree is checked against the one in `common/refs.sh`, and
the table's "Builds" line says whether it matched.

Other settings: `RUNS` (runs per row), `PROCS` (processor counts), `EV_TLIMIT` (seconds before a run counts as
hung, 120), `EV_MEM_MB` (memory cap per run, 5000), `JOBS` (`make -j` for the builds). The header of each script
lists its own; `common/` below lists the shared ones.

A run is **right** when it exits with 0 and prints the expected line (each program checks its own data),
**wrong** when it exits with 0 without it, **crashed** when it dies by a signal or exits with another code
(the table gives the signal and the innermost frames of the faulting thread, from `common/segvbt.c`, or the
failed assertion), and **hung** when it is still running at the time limit.

## The builds

`./ev refs` lists them all (forty): name, the tree of the result, the recipe, and a label. Each is a recipe of
`common/refs.sh`: one or more commits of upstream (`up`) or the fork, merged in order at build time, and checked
against the tree. Every commit is public, so GitHub can fetch it by hash. The names follow a few patterns:

| Name | What it is |
|---|---|
| `main` | upstream `main` at the commit the findings were last checked on (5677a3830 today; the first line of `./ev refs`) |
| `up-XXXX` | upstream `main` at commit XXXX: a guard's "before" and "after", the merge of its PR and the commit before it |
| a short name (`f5`, `rf`, `mes`, `cf2-a`, `lgc260`, `d0-a`, `ebr`, ...) | a fork PR's head; the label names the branch and the PR |
| `NAME-XXXX` (`f5-dc5d`, ...), or a recipe with `+` | a fork branch merged onto upstream commit XXXX at build time |
| `base`, `weak`, `weak0`, `hint` | the stale-suspects builds: `main` at ddb5b5c08 with four fixes for other crashes of the same program, then weak cells (fork PR 36) with and without the EBR alignment, and a measurement-only heap-address hint (see `stale-suspects/README.md`) |

The weekly watch builds upstream `main`'s newest commit in place of `main`.

## common/

What every folder shares. Everything runs with bash 3.2 or later on Linux and macOS and uses no paths of any one
machine; the driver `./ev` calls these, and so can people.

| File | What it does |
|---|---|
| `refs.sh` | The builds by name: `ev_def NAME TREE "RECIPE" "LABEL"`. A recipe is `SOURCE:COMMIT [+ SOURCE:COMMIT ...]` (full commits; `up` is MPLLang/mpl, `fork` SalazarEspitia/mpl), merged in order at build time; `TREE` is the result's git tree. A folder can define more with `ev_def` in its `run.sh`. Settings: `MPL_UP_REPO`, `MPL_FORK_REPO` |
| `build.sh` | `build.sh NAME\|RECIPE [OUTDIR]`: fetches the commits by hash into a bare cache repository (`.builds/git`; depth 1 for one commit, deeper for a merge, until the merge bases are there), merges with `git merge-tree` (no commit made), checks the result's tree against `refs.sh` and stops on a mismatch, then builds as upstream does (Linux: `make`, with apt's `mlton libgmp-dev gcc make`; macOS: `gmake WITH_GMP_DIR=$(brew --prefix gmp)`, with brew's `mlton make gmp`). Cached in `.builds/PLATFORM/TREE`. When a finished build on the platform has a compiler from the same `mlton/` tree, it starts from a copy of it and rebuilds only the runtime and the basis library. The build folder keeps `bin/`, `lib/`, `src/regression` and `src/examples`, and its record (`.tree`, `.recipe`, `.mlton-tree`, `ev-build.txt`). Settings: `EV_BUILDS`, `EV_REUSE` (more build folders to reuse a compiler from, globs allowed), `NO_REUSE=1`, `EV_GIT_ALTERNATES` (local clones whose objects may be read instead of fetching), `EV_FETCH_DEPTH`, `JOBS`, `GMP`, `KEEP_SRC=1` |
| `lib.sh` | Sourced by every script. `ev_mpl NAME` (a compiler: `MPL_<NAME>`, or built); `ev_exec OUT CMD...` (one program: time limit, memory cap that kills the whole process tree, exact peak memory, exit/signal/hung/memory status, one TSV line with `ev_tsv`); the pack's folder interface (`ev_init`, `ev_compile`, `ev_run`, `ev_row`, `ev_row_text`, `ev_note`, `ev_finish`), now also reading the folder's `manifest.sh` and checking its `EXPECT` lines. Settings: `EV_TLIMIT` (120 s), `EV_MEM_MB` (5000), `EV_POLL` (0.2 s), `EV_KEEP` (`all` or `failed`), `EV_LOCK` (a lock folder shared with other scripts on the machine; unset or `none`: no lock), `EV_OUT`, `EV_PLATFORM`, `EV_BUILDS` |
| `lock.sh` | One MPL program at a time: the owner's lock (a directory, first come first served), unchanged, so this repo and the owner's scripts can share one lock on a machine (`EV_LOCK=.../repro/out/.lock`); without `EV_LOCK` nothing is locked, as on CI |
| `footprint.c` | macOS: the physical footprint of a process tree and its lifetime peak, which count compressed memory (RSS doesn't); built on first use into `.builds/.tools/` |
| `regsuite.sh` | MPL's regression suite at a build, as upstream's `bin/regression` runs it (same `.mlb`, per-test flags, `.ok` choice by `-show path-map`), each compile and run under limits: `run BUILD OUT`, `compare A B` (test by test; exit 3 when different), `pair A B OUT`. Writes `results.txt` (the owner's earlier format), `results.tsv`, `info.txt`, `summary.txt`. Settings: `REG_TESTS`, `REG_SRC`, `REG_FLAGS`, `REG_TLIMIT` (60), `REG_CTLIMIT` (300), `REG_MEM_MB` (4000), `REG_KEEP` |
| `examples.sh` | The 13 examples with upstream's examples-workflow commands and expected outputs, in flavours `rel` and `dbg` (debug runtime), at each processor count: `run BUILD OUT`, `compare A B`. Settings: `EX_FLAVOURS` (`rel dbg`), `EX_PROCS` (`1 4`), `EX_ONLY`, `EX_SRC`, `EX_TLIMIT` (300), `EX_MEM_MB` (4000) |
| `combine.sh` | One table per folder with a column per platform, from any tree of `results.tsv` / `PLATFORM.results.tsv` files; says per cell whether the row matched its expectations |
| `results.sh` | The `results` branch: `commit STAGE [MESSAGE]` puts a folder in the branch's shape (`TOPIC/PLATFORM.md` and its tables, `watch.md`) onto it in one commit, writes its `README.md` again (`./ev index --results`), and moves the branch, without touching the working tree; `show [PATH]`. Locally it moves the local branch; with `EV_RESULTS_REMOTE=origin` (CI) it fetches, commits on the remote's tip and pushes, again when another job pushed first. Settings: `EV_RESULTS_BRANCH` (`results`; a scratch name to try it), `EV_RESULTS_REMOTE`, `EV_RESULTS_TRIES` (5). `./ev results FOLDER...` collects and commits a folder's tables |
| `ci-deps.sh` | CI only: `build` installs what building MPL needs on a GitHub runner (apt's `mlton libgmp-dev gcc make`, MLton's own release on Linux Arm, brew's `mlton make gmp`), `run` what the programs need (GMP, gcc, binutils, GNU time) |
| `segvbt.c` | Linked into test programs: the faulting thread's backtrace on SIGSEGV or SIGBUS |

**A folder's `manifest.sh`** gives `KIND` (`guard`: its job fails when a hard expectation doesn't hold;
`finding`: never fails on its results, only says whether they match), the index fields (`TITLE`, `AREA`, `CLAIM`,
`UPSTREAM`, `FORK_PR`, `UPSTREAM_PR`, `EXPECTED_LINUX`, `EXPECTED_MACOS`, `MINUTES`), `BUILDS` and `PLATFORMS`,
`SMOKE=yes` (in the set CI runs when only `common/` or `ev` changed), `WATCH=yes` and `WATCH_ENV` (its runs on
`main` are its main side, which `./ev watch` runs each week on upstream main's head, with `WATCH_ENV`'s settings
leaving out its other builds), and its expectations, one per line:

```
EXPECT [--soft] [--on PLATFORM_GLOB] "ROW_GLOB" COND...
```

where a COND is `right`, `wrong`, `crashed`, `hung`, `bad` (not right) or `runs`, then `=`, `>=` or `<=`, then a
number or `all`; or `text~REGEX` for a row whose result the script computes. Quote each COND (`'bad>=1'`): `>`
is a redirection. The table gets a "Matches expected" column and a line with the count; `verdict.txt` says pass
or fail.

**The driver `./ev`**: `list`, `plan [--json] [--platform P] [--changed GITREF]` (for a workflow's matrix),
`refs`, `build`, `run`, `regsuite`, `examples`, `collect FOLDER DEST` (a folder's tables in the results-branch
shape, `DEST/FOLDER/PLATFORM.*`), `combine`, `index [--check]`.

I used AI coding assistants (large language models) to investigate this, help write the change, and draft this description. I've verified the change myself and reviewed it.
