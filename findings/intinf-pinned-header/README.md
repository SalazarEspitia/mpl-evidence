# toBignum's assertion and an IntInf's pin and mark bits (upstream PR 259)

**Upstream (MPLLang/mpl):** [PR 259](https://github.com/MPLLang/mpl/pull/259) (merged 2026-11-22 UTC, merge
commit [`ddb5b5c08`](https://github.com/MPLLang/mpl/commit/ddb5b5c08ec0115eddc66a3bfe202469d19f9a5c)); it answers
[issue 257](https://github.com/MPLLang/mpl/issues/257) (Sam Westrick's). **Fork PR (SalazarEspitia/mpl):**
[PR 13](https://github.com/SalazarEspitia/mpl/pull/13) (branch `fix-intinf-pinned-header`, merged). **Kind:** guard.

**Run:** `./ev run intinf-pinned-header` (or `./run.sh` here). It builds the three compilers below if they aren't
built yet, runs the programs on each and prints the table; it fails if a hard expectation of `manifest.sh` doesn't
hold. The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** On the debug runtime, an IntInf operation on a live IntInf whose header has its pin
bits set (it was stored into a shallower heap) or its mark bit set (a concurrent collection is marking it) runs
without failing `toBignum`'s assertion. Before the PR the assertion compared the whole header with
`GC_INTINF_HEADER`, so such a program stopped on the debug runtime.

**How it happens.** `toBignum` (`runtime/gc/int-inf.c:24`, the same at the merge commit and on main 5677a3830)
asserted `bp->header == GC_INTINF_HEADER`. PR 259 compares
`bp->header & (TYPE_INDEX_MASK | GC_VALID_HEADER_MASK)` with it instead (`:35-:39`), so the pin, unpin-depth and
mark bits don't count; the comment says why.

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-a3c3` | `a3c3237c8` | upstream main just before the merge (PR 258's merge commit) |
| after | `up-ddb5` | `ddb5b5c08` | PR 259's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The programs**, both compiled with `-debug-runtime true` and run at procs 1 and 4 (3 under 4 cores), 5 runs per
row (`RUNS`):

- `pin.sml`: issue 257's example: the left branch of a `ForkJoin.par` stores `2^100 + 1` into an array of the
  parent's heap (so it is pinned), and the program prints the value plus one, `1267650600228229401496703205378`.
- `markpr.sml`: 300 rounds that build lists of IntInfs kept in a list, with par branches that only read them while
  concurrent collections mark them; prints `0`. Before the PR it fails on the mark bit.

Provenance: `repro/cases/linux-1120/pin.sml`, `markpr.sml` and their `.mlb` of the owner's notes (parts B6 and B7
of `repro/linux-review.sh`), unchanged.

**Expected.** markpr's failure depends on a collection marking at the right moment, so the hard expectation (the
guard fails otherwise) asks only that `after` and `main` never fail: every run right, in every row. Soft (a record
of the bug, on Linux): on `before`, pin fails at procs 1 and markpr at procs 4.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| pin, before | the assertion at procs 1; right at procs 4 (PR 259's fork branch against the main of the time) | the assertion in every run at procs 1 and 4 (5 of 5 each, this folder's first run) |
| markpr, before | right at procs 1; the assertion at procs 4 (3 of 3) | right at procs 1; the assertion at procs 4 (5 of 5) |
| after / main | pin prints 1267650600228229401496703205378 and markpr 0, every run | the same |

**What was tested when.** `repro/linux-review.sh` part B (main 695aa7360 against the fork branch) on Linux,
2026-11-21 (`records/`), and the review runs of the notes (`p257-review/`, `p257-notes/`, with a diagnostic build)
on macOS. This folder's pair is the as-merged one, run first on macOS arm64 on 2026-11-28; CI's tables are on the
results branch.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
