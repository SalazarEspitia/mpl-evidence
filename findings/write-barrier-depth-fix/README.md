# Write barrier: issue 270's reproducers against the depth cap (fork PR 50)

**Upstream (MPLLang/mpl):** [issue 270](https://github.com/MPLLang/mpl/issues/270); upstream PR: 293 (merged 2026-12-20, 75888d51f). **Fork PR
(SalazarEspitia/mpl):** [PR 50](https://github.com/SalazarEspitia/mpl/pull/50) (branch `fix-entangled-unpin-depth`).
The bug itself, on upstream `main`, is [`write-barrier-depth/`](../write-barrier-depth/).

**Run:** `./ev run write-barrier-depth-fix` (or `./run.sh` here). It builds upstream `main` 8fc581924 (`m8fc`) and
fork PR 50's commit on it (`cap`), then runs every program on both and prints the table.

**Claim.** `manage_entangled` takes the unpin depth from two allocation labels, which can outlive their heap level;
in issue 270's schedule that depth is deeper than the writing thread. Capping it by the object's current heap depth
(unless 0) and by the thread's depth removes the debug assertion, the release runtime's lost joins and crashes, and
the heap growth on E.

**The programs** (`progs/`, `sp/`): `wb217` (debug runtime), `wb217b` (`write` and the `nowrite` control),
`forkleftgc` (a fork right after the write whose left branch collects: the lost join), `nofork` (a churn on E with
no fork), `gcbefore` (a forced collection on E right after the write), and `join` (an outside reviewer's fixture,
with two compile fixes and a safe point in its wait loop, at `max-cc-depth 1`; `nowrite` is its control).

**Expected** ([records/](records/) has the owner's Linux run): `main` fails every bug row (assertion, segfaults,
hangs, memory) except `nofork` on Linux x86-64, which ends there at about 2 GB; the cap is right in every run, on
macOS arm64, Linux x86-64 (CI and a 16-core machine, procs 2-16) and Linux aarch64 (CI). The programs need
particular steals, so a run that misses the schedule says so (counted under the table).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
