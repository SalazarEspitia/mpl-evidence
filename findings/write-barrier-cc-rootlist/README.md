# The write barrier and a freed concurrent collection's root list

**Upstream (MPLLang/mpl):** [issue 281](https://github.com/MPLLang/mpl/issues/281); upstream PR [292](https://github.com/MPLLang/mpl/pull/292), a draft until its timing is in. **Fork PRs
(SalazarEspitia/mpl):** [PR 44](https://github.com/SalazarEspitia/mpl/pull/44) (branch
`fix-maybe-request-cc-merge-depth`); [PR 79](https://github.com/SalazarEspitia/mpl/pull/79) (branch
`fix-cc-stack-lifetime`), the more general fix.

**Run:** `./ev run write-barrier-cc-rootlist` (or `./run.sh` here). It builds upstream `main` 300aaf276 with upstream
PRs 272 and 273 merged (fork PRs 30 and 31), and the same with fork PR 44 (upstream PR 292, merged 2026-12-21); and
upstream `main` 41dbc1ad9, which has all three, and fork PR 79's head 78a3ff44a on it; if they aren't built yet. Then it prints the table and writes it to
`out/results.md`.

**Claim.** Since upstream PR 258 (0ed83e7b7), a program in which a stolen child writes into its parent's heap
sometimes segfaults inside the write barrier: `pthread_mutex_lock` <- `CC_stack_data_push` <-
`Assignable_writeBarrier` (`CC_stack_push` on Linux), at a small address: processor p's lock in a concurrent
collection's root list whose `stacks` array is already NULL (40 + 104 p on macOS arm64, 56 + 80 p on Linux x86-64).

**How it happens** (lines at 300aaf276). The barrier pushes the overwritten value into the root list of a heap that
a concurrent collection (CC) has registered (`assign.c:144-154`, `HM_HH_addRootForCollector`). Another processor's
`mergeCompletedCCs` frees that list (`CC_freeStack` -> `CC_stack_free`, which sets `stacks = NULL`). PR 258 moved
the merge in `HM_HH_maybeRequestCC` (`hierarchical-heap.c:974`) above that function's depth checks, so it also runs
right after a spawn, when the thread is deeper than its leaf heap and the stolen right side is running with that
leaf as an ancestor. Fork PR 44 merges only when the leaf is at the thread's current depth, as `registerCont` and
`promoteChunks` do; a postponed merge happens at the thread's next `GC_collect`, par or join at that depth.

**The program.** `ccscope.sml` (crash-family-2's): `ccscope D K N MODE` spawns and joins many tasks whose children
write into their parents' heaps (`w`: write; `e`, `r`: entangled reads and reads of what was written). The six
runtime options make local and concurrent collections frequent; `max-cc-depth 5` is needed (with 2 or 3, none of
100 runs crashed in the barrier). The right output ends in `bad 0`.

On upstream `main` ad125186b (2026-12-01, CI, 20 runs per cell at procs 8): x86-64 no barrier crash on either build, aarch64 `main` 7 in 60 runs and the fix none.

**Expected** ([records/](records/)):

| | main 300aaf276 + PRs 272, 273 | the same + fork PR 44 |
|---|---|---|
| macOS arm64 (2026-11-29), procs 8, 40 runs per build per cell | barrier crashes: 13 of 40 (`2 6 200 ewr`), 8 of 40 (`2 6 1000 ewr`); procs 4: 1 of 40 | 0 of 120 |
| Linux x86-64, 16 cores (2026-11-30), 20 runs per build per cell, procs 8, 16, 32 | 12 of 180: `2 6 200 w` 1, 7, 0; `2 6 200 ewr` 0, 3, 0; `2 6 1000 ewr` 0, 1, 0 | 0 of 180 |

Issue 274's crash in the block allocator (class C) shows on both builds, mostly at procs 16 and 32 on Linux (main 33,
the fix 35 of 180), and ends some runs first; neither build fixes it. On Linux main also crashed twice elsewhere
at procs 32 (class other). The race is rarer on Linux and on machines with few cores, so a CI runner may show no
barrier crash on main; the fix's expectation (no barrier crash) is the hard one.

**Fork PR 79** (the second pair, on 41dbc1ad9; until 2026-12-21 on 1928961be with PRs 272 and 273). Fork PR 44 stops the merge from running under a stolen child; an
entangled writer can still meet the free (the crash in [`cc-rootlist-entangled/`](../cc-rootlist-entangled/)). Fork
PR 79 changes the free instead: `mergeCompletedCCs` closes a finished collection's list under each bag's lock (a later
push is refused) and retires it through the heap records' EBR, so it is freed only once no barrier can still hold it.
Expected: no barrier crash with it on either path. On `main` 41dbc1ad9 none is expected from this program either, since PR
292 is in; on 1928961be it was rare at procs 8 on CI hosts.

**Not here** (in fork PR 44 and issue 281): the bisect to 0ed83e7b7 (0 of 120 runs at its parent), an instrumented
runtime that keeps freed root lists and checks every push (a push into a freed list in 40 of 70 runs without the
fix, 0 of 70 with it), the regression suite and the examples on the fix (the same as main), and the timing (not
measured yet).

**Settings:** `RUNS` (20), `PROCS` (`8`), `ARGSETS` (`2 6 200 w|2 6 200 ewr|2 6 1000 ewr`), `WB_TLIMIT` (seconds
before a run counts as hung, 120), `WB_BUILDS` (`main fix main1928 pr79`), and `MPL_CF2_AB300`, `MPL_BFIX_AB300`, `MPL_M1928_AB`, `MPL_CCSL_AB` for compilers
already built.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
