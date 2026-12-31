# Two overlapping concurrent collections of one chain free reachable objects

**Upstream (MPLLang/mpl):** [issue 317](https://github.com/MPLLang/mpl/issues/317). No PR yet. A separate bug in the same filter is in
[`cc-filter-depth`](../cc-filter-depth/).

**Run:** `./ev run cc-chain-overlap` (or `./run.sh` here). It builds upstream main 45d66a4e0 if it isn't built yet, then prints the table
and writes it to `out/results.md`. It needs at least 3 processors.

**Claim.** When a second concurrent collection (CC) of a chain starts while the first is still running, it can free an object that the
program still reaches. The program then reads wrong data, gets an exception or crashes. With `@mpl max-cc-chain-length 1`, which stops a CC
from starting while another one is in its chain, both programs here are right.

**How it happens** (lines at 45d66a4e0). The filter of the remembered set drops an entry in two cases:

1. The holder is in the heap being collected ([`concurrent-collection.c:672-675`](https://github.com/MPLLang/mpl/blob/45d66a4e02212a4f142479490f28f71154cbd059/runtime/gc/concurrent-collection.c#L672-L675)).
2. The entry has no holder, since it comes from an entangled access, and the object's unpin depth isn't shallower than the heap
   ([`:679-684`](https://github.com/MPLLang/mpl/blob/45d66a4e02212a4f142479490f28f71154cbd059/runtime/gc/concurrent-collection.c#L679-L684)).

But the heap that the first CC is collecting can also point to the object, and the second CC doesn't scan that heap.

**The programs.**

- `lost.sml`: case 1, the issue's program. It prints `right 3000000` or `WRONG 3000000`.
- `lostctl.sml`: its control. The object's first holder stays live, so the second CC marks the object through it.
- `filter.sml`: case 2, 3 rounds per run. A task makes an array `x` and a chain of 1,048,576 cells; CC 1 starts on its heap. Its sibling then
  stores a new array in `x[0]`, an entangled store. They join, and CC 2 starts. It prints `right 3` or `WRONG K of 3`.

**Expected** (right runs; `lost` depends on timing):

| | procs | `lost` | `lost`, chain length 1 | `lostctl` | `filter` | `filter`, chain length 1 |
|---|---|---|---|---|---|---|
| the owner's Mac (2026-12-30) | 4 | 3 of 20 | 20 of 20 | 10 of 10 | 0 of 10 | 10 of 10 |
| GitHub's Linux x86-64 runner (2026-12-30) | 4 | 20 of 20 | 20 of 20 | 10 of 10 | 0 of 10 | 10 of 10 |
| GitHub's Linux aarch64 runner (2026-12-30) | 4 | 11 of 20 | 20 of 20 | 10 of 10 | 0 of 10 | 10 of 10 |
| Linux x86-64, before this folder (in the issue) | 4 | 15 of 30 | not run | 20 of 20 | not run | not run |
| Linux aarch64, before this folder (in the issue) | 4 | 17 of 30 | not run | 20 of 20 | not run | not run |

`lost` can be right in every run, as on x86-64 on 2026-12-30: the second CC has to start while the first is still running. `filter` failed in
every run on all three platforms, so it is the one to look at first.

On the Mac, the failures of `filter` were 9 crashes or exceptions and 1 `WRONG`; those of `lost`, 13 `WRONG` and 4 crashes or exceptions.

**Not here:** what `max-cc-chain-length 1` costs in time and memory (the issue has some numbers), and how often ordinary programs meet this,
which isn't known.

**Settings:** `RUNS` (20: `lost`), `CRUNS` (10: the control), `FRUNS` (10) and `ROUNDS` (3) for `filter`, `P` (4; 3 on a machine with fewer
than 4 cores), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the programs and write this text. I've verified it myself and reviewed it.
