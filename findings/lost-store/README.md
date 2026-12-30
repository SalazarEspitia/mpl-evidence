# Stores lost to a local collection's write-back

**Upstream (MPLLang/mpl):** [issue 285](https://github.com/MPLLang/mpl/issues/285); upstream PR [291](https://github.com/MPLLang/mpl/pull/291) (merged 2026-12-21, e356252d5). **Fork PR (SalazarEspitia/mpl):**
[PR 43](https://github.com/SalazarEspitia/mpl/pull/43) (branch `lgc-cas-writeback`).

**Run:** `./ev run lost-store` (or `./run.sh` here). It builds upstream `main` 300aaf276 and the fork PR's head if
they aren't built yet (the runtime only differs, so the second build reuses the first's compiler), then prints the
table and writes it to `out/results.md`.

**Claim.** A local collection can undo a store another task made into an entangled object, and the program goes on
with the old value: no crash, no assertion, a wrong result. With default settings.

**How it happens** (`runtime/gc/hierarchical-heap-collection.c` at 300aaf276). In its first phase, a local
collection traces the entangled (`PIN_ANY`) objects of the heaps it collects, in place (`markAndAdd`, `:1229`). Other
tasks can reach these objects. For each field, the collection reads the value, copies the object it points to if
that object is in scope, and writes the new address back with a plain store (`*opp = fop;` at `:1261`, the line
with the comment `SAM_UNSAFE :: potential bug here because race with reader`, and `*opp = op_new;` at `:1299`). If another task stores into the
field between the read and the write-back, the write-back overwrites that store. The comment names a race with a
reader; this one is with a writer.

Fork PR 43 writes back with `__sync_bool_compare_and_swap(opp, op, newOp)` against the value read; if the field
changed, it's left alone, which is the state `main` reaches when the other task's store lands just after the
write-back. The copying phase (`forwardHHObjptr`, `:1709`) keeps the plain store; the PR argues that no other task
stores into the fields it writes back.

**The program.** `lost.sml` (45 lines). Per round, task Y makes an array of 45,000 slots that all hold one element
Y allocated, and publishes it in a shared ref; task W reads the array through that ref (an entangled read, which
pins it) and stores a fresh `ref i` into slot i, while Y keeps allocating, so Y's local collections run during W's
stores: they copy Y's element and write its new address back into the slots that still held it. Afterwards every
slot is checked. `lost ROUNDS` runs ROUNDS rounds (20 by default) and prints, for each round that lost stores,
`round R: K stores lost`, then a last line ending `ok` or `WRONG`.

**Expected** (macOS arm64, procs 4, 3 runs of 20 rounds per row; [records/](records/)):

| | main 300aaf276 | the fix (fork PR 43) |
|---|---|---|
| release runtime | wrong in 3 of 3 runs: 58 of 60 rounds lost stores (1-11 per round) | right in 3 of 3: 0 of 60 |
| debug runtime | wrong in 3 of 3: 60 of 60 rounds (2-8 per round) | right in 3 of 3: 0 of 60 |

Every run exits 0. On GitHub's runners (2026-11-30, procs 4 on Linux, 3 on macOS) every run of main was wrong too,
release and debug, on Linux x86-64, Linux arm64 and macOS (18-20 of 20 rounds lost stores on Linux), and every run
of the fix right. The loss depends on timing, so the counts differ between machines; on CI's
runners (3-4 cores) the runs use 4 processors on Linux and 3 on macOS.

**Not here** (in fork PR 43): a larger test with the same pattern and its control, a probe build that counted the
write-backs whose field changed since the read (in exactly the wrong runs), the regression suite and the examples
on the fix (the same as `main`), and the timing (parallel-ml-bench geometric means 0.995-1.001).

**Settings:** `PARTS` (`lost debug`), `SIDES` (`main fix`), `RUNS` (3), `ROUNDS` (20), `PROCS`, `MAIN_BUILD`
(`up-300a`; `main` runs it on upstream main's head, as the weekly watch would), `MPL_UP_300A` and `MPL_LCW` for compilers already built, `PROCS` (4; 3 under 4
cores), `LOST_TLIMIT` (seconds before a run counts as hung, 120).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
