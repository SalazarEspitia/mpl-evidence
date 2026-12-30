# A concurrent collection frees reachable objects when its heap's depth drops before the filter

**Upstream (MPLLang/mpl):** [PR 316](https://github.com/MPLLang/mpl/pull/316) (open; no issue). **Fork PR (SalazarEspitia/mpl):**
[PR 85](https://github.com/SalazarEspitia/mpl/pull/85) (branch `fix-cc-filter-depth`).

**Run:** `./ev run cc-filter-depth` (or `./run.sh` here). It builds upstream `main` 45d66a4e0 and the same with fork
PR 85's head 2b94ac9de merged in, if they aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** One concurrent collection (CC) with default options can free objects that an entangled program still
reaches. The program then reads wrong data or crashes. With fork PR 85 it is right in every run.

**How it happens** (lines at 45d66a4e0).

1. A task stores new objects in its sibling's array. Each is pinned at the depth of the two tasks' common ancestor, say
   1, and gets an entry with no holder in the remembered set of the task's heap, at depth 2.
2. A CC of that heap is registered. Its snapshot has no pointers from the sibling's side, so these entries are all that
   keeps the objects alive.
3. The two tasks join, and the heap's depth drops to 1.
4. The CC's filter (`CC_tryUnpinOrKeepPinned`, `concurrent-collection.c:679-684`) drops an entry with no holder when the
   object's unpin depth is at least the heap's depth. It reads the depth at that moment, 1 instead of 2, so the entry
   goes, nothing marks the object, and it is freed.

Fork PR 85 saves the depth when the CC is registered, and the filter compares with that.

**The programs.** `onecc.sml`: one task stores 60,000 strings in its sibling's array, starts a CC and joins at once;
after the join the program allocates, to reuse freed memory, and checks every string. `oneccctl.sml` is the control: it
allocates before the join, so the CC ends first. Both need at least 2 processors.

**Expected** (runs that were right):

| | procs | main 45d66a4e0 | with fork PR 85 |
|---|---|---|---|
| GitHub's Linux x86-64 runners (2026-12-27) | 2 | 0 of 20 | 20 of 20 |
| | 4 | 0 of 20 | 20 of 20 |
| GitHub's Linux aarch64 runners (2026-12-27) | 2 | 0 of 20 | 20 of 20 |
| | 4 | 1 of 20 | 20 of 20 |
| the owner's Mac (2026-12-26) | 2 and 6 | 0 of 20 | 20 of 20 |
| this folder on CI (2026-12-28): Linux x86-64, Linux aarch64, macOS arm64 | 2 | 0 of 20 on each | 20 of 20 on each |
| | 4 | 0, 1 and 0 of 20 | 20 of 20 on each |
| the control, Linux, both architectures (2026-12-27) | 4 | 20 of 20 on each | not run then |
| the control, this folder on CI, all three platforms | 4 | 10 of 10 on each | 10 of 10 on each |

**What it doesn't fix.** Two CCs of the same chain that overlap can also free reachable objects. That is a separate bug,
as frequent with this change as without: [issue 317](https://github.com/MPLLang/mpl/issues/317), in
[`cc-chain-overlap`](../cc-chain-overlap/).

**Not here** (in fork PR 85): time and memory, MLton's regression suite and MPL's examples, and the count of the entries
the filter drops.

**Settings:** `RUNS` (20), `CRUNS` (10: the control), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
