# Blocks aligned to the block size (upstream PR 251)

**Upstream (MPLLang/mpl):** [PR 251](https://github.com/MPLLang/mpl/pull/251) (merged 2026-11-19 UTC, merge
commit [`254325b59`](https://github.com/MPLLang/mpl/commit/254325b5946f609f76458f0d9509a3206e0521cd)); no upstream
issue. **Fork PR (SalazarEspitia/mpl):** [PR 7](https://github.com/SalazarEspitia/mpl/pull/7) (branch
`fix-block-size-alignment`, merged). **Kind:** guard.

**Run:** `./ev run block-size-alignment` (or `./run.sh` here). It builds the three compilers below if they aren't
built yet, runs the program on each and prints the table; it fails if a hard expectation of `manifest.sh` doesn't
hold. The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** With `@mpl block-size B` larger than the system page (32K, 64K, 128K), every heap
block starts at a multiple of B, so a program runs right at any of these sizes and processor counts; and a block
size that isn't a power of two (48K) is refused at start-up with "block-size must be a power of two".

**How it happens.** `blockOf` finds a pointer's block by rounding it down to a multiple of the block size, but
`mmap` only guarantees page alignment. Before the PR, the block allocator mapped its super-blocks with
`GC_mmapAnon` directly, so with a block size larger than a page most mappings started in the middle of a block
(Linux strace: 3 of 4 block-multiple mappings misaligned at procs 4), and the runtime crashed or, on the debug
runtime, failed an alignment assertion. PR 251 adds `mmapBlockAligned` (`runtime/gc/block-allocator.c:242`, the
same line at the merge commit and on main 5677a3830): it maps one block more than needed, keeps the aligned part
and releases the rest; and `init.c` (`:668` at the merge, `:680` on main) refuses a block size that isn't a power
of two, and an `alloc-blocks-min-size` of 0.

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-f541` | `f541b82d5` | upstream main just before the merge (PR 245's merge commit) |
| after | `up-2543` | `254325b59` | PR 251's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The program.** `trivial.sml` prints its arguments and the processor count; any program shows it. Run as
`trivial x` at `@mpl procs P block-size B` for B in 32K, 64K, 128K (`SIZES`) and P in 1 and 4, 2 runs per row
(`RUNS`); then once at block-size 48K, where the row says how the runtime answered. Provenance:
`repro/cases/trivial.sml` and `.mlb` of the owner's notes (case `block-size` of `repro/run.sh`), unchanged.

**Expected.** Hard (the guard fails otherwise): on `after` and `main`, every run right, and 48K refused as not a
power of two. Soft (a record of the bug): on `before`, on Linux x86-64, every procs-4 run crashes.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| before, procs 1 | right (5 of 5 at each size) | most runs crash (5 of 18 ran, sizes and procs together; this folder's first run: 0 of 3, SIGSEGV) |
| before, procs 4 | crashes (0 of 5 at each size); debug runtime: the misaligned-block assertion | most runs crash (first run: 0 of 3) |
| after / main | right everywhere (5 of 5 per cell, release and debug) | right (18 of 18) |
| 48K | before: refused only by an unrelated check ("alloc-blocks-min-size must be a multiple of the block-size"); after / main: "block-size must be a power of two" | the same |

**What was tested when.** `repro/check-block-align.sh` (release and debug runtimes, strace of the mappings) and
`repro/verify-prs.sh 7` (fork PR 7 merged onto the upstream main of the time, against that main) on Linux,
2026-11-15 and 11-16 (`records/`), and macOS. This folder's pair is the as-merged one, run first on macOS arm64 on
2026-11-28; CI's tables are on the results branch.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
