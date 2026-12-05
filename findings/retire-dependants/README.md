# HM_HH_freeAllDependants always retires (issue 229)

**Upstream (MPLLang/mpl):** [issue 229](https://github.com/MPLLang/mpl/issues/229); upstream PR: none. **Fork PR (SalazarEspitia/mpl):** [PR 18](https://github.com/SalazarEspitia/mpl/pull/18) (branch `hh-retire-dependants`).

**Run:** `./ev run retire-dependants` (or `./run.sh` here). It builds upstream `main` and the fork PR's head if
they aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** `HM_HH_freeAllDependants` has a branch that frees a dependant's union-find node without retiring it
through EBR, which would leak the node's payload. On upstream `main` that branch can't run: the function's two
callers pass the constant `TRUE`. So there is no failing case, on any schedule, and none can be built. The fork PR
removes the branch and the parameter: a cleanup that makes the leak impossible, with no effect on running
programs. This folder shows that nothing changes.

**The code** (upstream `main`, 5677a3830; code reading, checked with `git grep`):

- `runtime/gc/hierarchical-heap.c:1426-1429`: `HM_HH_freeAllDependants(s, hh, bool retireInsteadOfFree)`.
- `:1482-1486`: `if (retireInsteadOfFree) HH_EBR_retire(s, child); else freeFixedSize(myUFAllocator, child);`.
- The only callers: `concurrent-collection.c:1104` (the end of a concurrent collection) and
  `hierarchical-heap-collection.c:749` (a local collection's from-space heap), both with `TRUE`. Nothing else
  refers to the function: no function pointer, nothing in the basis library or the compiler.

The fork PR (one commit, e93f529c8, on 5677a3830) replaces the test of the constant by the retire, and drops the
parameter and an unused local (4 files, +8 -16).

**What was measured in the owner's notes** (`tests/i229-failing/`, macOS arm64, 2026-11-27). A probe build (branch
`i229-probe` bf915f037, counters only; local, not pushed, so not run here) counted 14,450 calls, every one with
`TRUE`, 13,927 dependants retired, none in the `else` branch, and no heap record left without its node at exit;
25 runs of main, the fix and the probe (release and debug, procs 1 and 4) printed the same in every configuration.
`tests/i229-sam/` (on ddb5b5c08) forced the branch with a test switch and measured the leak it would cause: one
record per dependant.

**The program.** `deps.sml` (from `tests/i229-failing/src/deps/`): R rounds of a parallel sum over N leaves; each
promoted `par` gets its own heap, which the join links into its parent's, a dependant that the next collection of
that heap frees through `HM_HH_freeAllDependants`. It prints the sum, which depends on N and R only.

**Run.** Two parts (`PARTS`):

- `deps`: N 200000 with R 1, 4 and 16 at procs 4 (3 on machines with fewer than 4 cores), R 4 at procs 1, and the
  debug runtime at N 50000, R 2, procs 1 and 4; main and the fix alternating, 2 runs each (`RUNS`). Right: the
  expected sum.
- `examples`: MPL's 13 examples (`common/examples.sh`, upstream's examples workflow) on both builds, release and
  debug runtimes, procs 1 and 4, then compared run by run.

**Expected.** Every run right on both builds, and the examples identical run by run (macOS arm64, 2026-11-28:
12 deps rows and 52 + 52 example runs). The regression suite with the fix gave main's results test by test
(macOS, 2026-11-27, `tests/pr-verify/out/fork18/` of the notes); it takes about an hour and isn't run here
(`./ev regsuite pair main rd OUT` runs it).

**What EXPECT means here** (`manifest.sh`). There is no failing case to expect; every row is expected right, and
the examples the same on both builds.

**Records.** [`records/`](records/): two Linux runs of `repro/linux-catchup-a.sh` (2026-11-22 and 11-23), with the
PR merged with the other fork PRs of the time onto ddb5b5c08 (the merge train): it builds, its warnings are main's,
the examples pass, and issue 229's two alternatives build. The PR alone has no Linux run.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
