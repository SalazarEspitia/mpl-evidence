# Crash family 2: the public remembered sets (upstream PRs 272, 273; issue 274)

**Upstream (MPLLang/mpl):** [issue 274](https://github.com/MPLLang/mpl/issues/274); upstream PRs [272](https://github.com/MPLLang/mpl/pull/272) (A) and [273](https://github.com/MPLLang/mpl/pull/273) (B), open. **Fork PR (SalazarEspitia/mpl):** [PR 30](https://github.com/SalazarEspitia/mpl/pull/30) and [PR 31](https://github.com/SalazarEspitia/mpl/pull/31), the review copies of the two upstream PRs.

**Run:** `./ev run crash-family-2` (or `./run.sh` here). It builds upstream `main` dc5ddf163, each fix on it, and
both, then prints the table and writes it to `out/results.md`. Two parts (`PARTS="ccscope wcspace"`, the default,
or either): `ccscope`, below, and [`wcspace`](#wcspace-a-second-reproducer-of-a-mpllangmpl272), a second program
run on main and with one fix each.

**Claim.** One stress program, `ccscope`, ends in three different crashes in the public remembered sets, the
lists of entangled pointers that other processors read while they grow:

- **A** (fixed by upstream PR 272): a local collection's fishy walk of a public remembered set dereferences NULL
  when another processor appended a chunk during the walk. SIGSEGV at address 0x18 in `HM_foreachPublic`, called
  from `HM_HHC_collectLocal`. Frequent on Linux x86-64; rarer on macOS.
- **B** (fixed by upstream PR 273): the walk reads an entry that is still being written (its `object` set, its
  `from` still 0), because the entry and the chunk pointers are published without release/acquire ordering.
  SIGSEGV at address 0 in `tryUnpinOrKeepPinned` under `HM_foreachPublic`. Seen on macOS arm64 only, a few runs in
  a hundred; never on Linux x86-64, which doesn't reorder these loads.
- **C** (issue 274, not fixed): an entangled reader's store into a remembered-set chunk that has already been
  freed; the program crashes later, in the block allocator (`localFreeBlocks` and its callers). It remains with
  both fixes, mostly at 16 processors and more.

A fourth crash, in `pthread_mutex_lock` under `Assignable_writeBarrier` (class "barrier"), is a separate bug of
the write barrier's CC stack that ends some runs of every build; it is counted apart.

**How it happens** (lines on upstream `main`, dc5ddf163).

- A: the fishy walk, `runtime/gc/remembered-set.c:126-152`. After re-checking the fishy chunks it checks whether the
  list grew and steps to `chunk->nextChunk`, but the inner `while (chunk != NULL)` loop only ends with `chunk ==
  NULL`, so it loads from `NULL + offsetof(struct HM_chunk, nextChunk)` = 0x18. PR 272 goes on from the last fishy
  chunk instead.
- B: the writer, `CC_storeInConcListWithPurpose` (`runtime/gc/concurrent-list.c:70-100`), claims a slot with a CAS
  on the chunk's `frontier` and fills it with `memcpy`; walkers take an entry once its `object` is non-zero, then
  read its `from`, with plain accesses on both sides. PR 273 publishes the entry with its object last (release),
  reads it with acquire, makes the list pointers atomic, and re-checks a chunk whose scan stopped short.
- C: issue 274 has the analysis; neither PR touches it.

**The program.** `ccscope.sml` (from the owner's notes, `repro/cases/crash2/`; first written for issue 137): deep
pars, each level with a table of cells pointing up to its parent's; children write fresh cells into their
parent's table and read their siblings' slots (entanglement); levels rebuild their tables between pars, and every
leaf step allocates short-lived lists, so local and concurrent collections free and reuse chunks all the time.
Every cell is checked; it prints `bad 0` when all are intact. Run as `ccscope 2 6 1000 ewr` with
`@mpl cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5
min-collection-size 64K max-cc-depth 5`.

**Run.** `./run.sh` runs `ccscope` on four builds, one run of each in turn, 20 runs per build (`RUNS`) at procs 4
(3 on a machine with fewer than 4 cores). Each crash's class comes from its fault address and first frames, as
`repro/linux-crash2.sh` classifies them. Builds:

| Name | What | Commit |
|---|---|---|
| `up-dc5d` (main) | upstream main dc5ddf163, the base both PRs are on | dc5ddf163 |
| `cf2-a` | + PR 272 (`fix-foreach-public-appended`) | 36ce2e291 |
| `cf2-b` | + PR 273 (`fix-public-remset-publish`, three commits) | ecef7ab9c |
| `cf2-ab` | dc5ddf163 + both, merged at build time | tree 88d554578 |

These are the builds the evidence was gathered on. The PRs are not rebased onto 5677a3830, which differs from
dc5ddf163 in `docs/` only.

**Expected.** Linux x86-64 (16 cores, 32 threads), 20 runs per build and procs, 2026-11-26:

| Build | procs 4 | procs 8 | procs 16 | procs 32 |
|---|---|---|---|---|
| main | 15 right; A 4, C 1 | 9 right; A 11 | 0 right; A 18, C 2 | 0 right; A 17, C 3 |
| + A | 20 right | 18 right; C 1, barrier 1 | 14 right; C 5, barrier 1 | 4 right; C 15, barrier 1 |
| + B | 17 right; A 3 | 11 right; A 8, C 1 | 0 right; A 15, C 3, barrier 2 | 0 right; A 17, C 2, other 1 |
| + both | 20 right | 20 right | 10 right; C 7, barrier 2, other 1 | 6 right; C 14 |

macOS arm64, procs 4 and 8, 2026-11-26: main A in 19 of 400 runs and B in 2; + A no A in 280 (B 2); + B no B in
280 (A 8); both: neither in 400; C and the barrier crash in every build (the barrier crash in about one run in
seven).

**What EXPECT means here** (`manifest.sh`). The hard expectations are the PRs' claims: no class-A crash with PR 272,
no class-B crash with PR 273, neither with both. The crashes themselves are races: main's and PR 273's class-A
crashes are soft expectations on Linux only, since a run of 20 can miss them, and on macOS they are rare. At procs
4 (and 3 on CI's macOS runners) class C is rare; it shows at 16 and 32 processors, which need a bigger machine than
CI's (`PROCS="16 32"` on one; GAPS row 5 defers those runs).

**Records.** [`records/`](records/): three Linux runs of `repro/linux-crash2.sh` part A (WSL2 x86-64, 16 cores /
32 threads): 2026-11-22 and 11-23 on the earlier main ddb5b5c08 with the fixes' first versions, and 2026-11-26 on
dc5ddf163 with the PRs as opened (the table above).

## wcspace: a second reproducer of A (MPLLang/mpl#272)

**Claim.** A program written for another purpose, `wcspace`, crashes on Linux with the same SIGSEGV at 0x18 in
`HM_foreachPublic` from `HM_HHC_collectLocal`, and of three fixes tried one at a time on main only
[MPLLang/mpl#272](https://github.com/MPLLang/mpl/pull/272) removes it: it is class A, and wcspace reproduces the
bug independently of `ccscope`.

**The program.** `wcspace.sml` (from the owner's notes, `repro/cases/entangle-wrong/`; the same file as
`stale-suspects/wcspace.sml`): in each level a producer overwrites the messages of a mailbox its parent owns while a
concurrent consumer reads them, an entangled read each, with allocation between rounds so that collections run
inside the loop. It prints `bad 0` when every message is intact.

**Run.** The part `wcspace` runs `wcspace small 20 200 2000 4 20000` with `@mpl max-cc-depth 6` (the cell `deep`
of `repro/linux-entangle-wrong.sh`) and the records' runtime options (`gc-summary`, `log-level
"block-allocator:info cc-collection:info"`, `block-usage-sample-interval 200m`; `WC_LOG=0` for `gc-summary` alone)
on four builds, one run of each in turn, 5 runs per build (`WC_RUNS`) at procs 4 (`WC_PROCS`; 3 on a machine with
fewer than 4 cores). Its crashes are classed as `ccscope`'s (rows `wcspace classes: ...`). Each run's output is
kept compressed (the log is about 12 MB a run).

| Name | What | Commit |
|---|---|---|
| `up-dc5d` (main) | upstream main dc5ddf163 | dc5ddf163 |
| `cf2-a` (a) | + MPLLang/mpl#272 (`fix-foreach-public-appended`, SalazarEspitia/mpl#30): `remembered-set.c` | 36ce2e291 |
| `cf2-b` (b) | + MPLLang/mpl#273 (`fix-public-remset-publish`, SalazarEspitia/mpl#31, three commits) | ecef7ab9c |
| `lgc260` (lgc) | 5677a3830 + the fix for MPLLang/mpl#260 (`fix-lgc-stale-suspects`, SalazarEspitia/mpl#19; merged upstream as MPLLang/mpl#277 with a stopgap comment added): `hierarchical-heap-collection.c` | b3a633108 |

Each is a fork PR head checked by its full commit; outside `docs/` each changes main by one fix.

**Expected.** Linux x86-64 (WSL2, 16 cores, 32 threads), part D of `repro/linux-entangle-wrong.sh`
(2026-11-28), 10 runs per build at each of procs 4, 8 and 16, the four builds alternating:

| Build | right | crashes in `HM_foreachPublic` (procs 4, 8, 16) | of them at 0x18 | other crashes |
|---|---|---|---|---|
| main | 10 of 30 | 7 (2, 3, 2) | 7 | 13 |
| + MPLLang/mpl#272 | 16 of 30 | 0 | 0 | 14 |
| + MPLLang/mpl#273 | 12 of 30 | 4 (2, 1, 1) | 4 | 14 |
| + the fix for MPLLang/mpl#260 | 11 of 30 | 10 (2, 3, 5) | 8 | 9 |

With parts A and C (main, the base and weak cells, in `stale-suspects/`): main 18 such crashes in 60 runs, the base,
which has MPLLang/mpl#272's fix, 0 in 30, weak cells 0 in 60. The other crashes, in the local collector
(`forwardHHObjptr`, `tryUnpinOrKeepPinned`, the stale-suspect class of `stale-suspects/`) and in the block allocator
(`localFreeBlocks`), stay on every one-fix build; the fix for MPLLang/mpl#260 alone doesn't remove the
local-collector ones. On macOS arm64 class A shows too: in two runs of each build (2026-11-28), A once with
MPLLang/mpl#273 and once with the fix for MPLLang/mpl#260, none on main or with MPLLang/mpl#272 (the other runs
right). The program also gives wrong results on every build there at times (a separate finding).

**What EXPECT means here.** One hard expectation, MPLLang/mpl#272's claim: no class-A crash with it. Main's class A
is a soft expectation on Linux only: at procs 4 it shows in 2 of 10 runs, so 5 runs can miss it. At procs 4 on CI's
runners the comparison is thin; the counts above need procs 4-16 and 10 runs each, a local run with
`PARTS=wcspace WC_PROCS="4 8 16" WC_RUNS=10` (high-core, not CI; GAPS row 5 of the notes defers those runs).

**Records.** [`records/`](records/): part D's `summary.txt` and `runs.tsv`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
