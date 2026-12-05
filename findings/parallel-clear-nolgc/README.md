# The parallel join clear: upstream main against the maintainer's proposal

**Upstream (MPLLang/mpl):** [issue 261](https://github.com/MPLLang/mpl/issues/261) (the proposal is the maintainer's,
in its 2026-11-30 comment; our results are in the reply there); upstream PR: none. **Fork branches
(SalazarEspitia/mpl):** `try-parclear-no-lgc` (the proposal as tested) and `probe-parclear-count` (a probe, test
only); no fork PR. The rest of issue 260/261's story is [`stale-suspects/`](../stale-suspects/).

**Models:** [`proofs/parclear-route/`](../../proofs/parclear-route/) has three models of this window, of PR 278's
counts and of the proposal (a word-level model checker, TLA+, Rocq), with what they assume and don't cover.

**Run:** `./ev run parallel-clear-nolgc` (or `./run.sh` here). It builds upstream `main` 8fc581924 with the probe
(`pcmain`) and the same with the proposal (`pcnolgc`), then runs `t3` on both, release and debug.

**Claim.** After PR 278, a local collection between `ES_takeClearSet` and the parallel clear can move or free
suspects without seeing their entries; the clear then writes into that memory. Raising the thread's minimum
local-collection depth above the clear set's depth until the set is deleted closes that window. The probe prints at
exit `probe: chunks freed with suspect entries N (entries M)`; N > 0 means the window was hit.

**Expected:** Linux CI (x86-64 and aarch64, 4 cores, procs 1-4): `main` crashed in 9 and 7 of 35 release runs, the
proposal in none, with the probe at 0; debug `main` 4 and 5 of 6 at the `numSuspects` assertion, the proposal 6 of
6 right. A 32-thread Linux machine: `main` crashed in 21 of 90 runs, the proposal in none. macOS: no crash, but the
probe fires on `main` in most cells.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
