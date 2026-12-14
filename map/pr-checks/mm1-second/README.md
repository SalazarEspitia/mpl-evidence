# Fork PRs 70-73: the suite and examples, after their reviews (tmp-mm1)

**Cited by:** fork PRs [70](https://github.com/SalazarEspitia/mpl/pull/70), [71](https://github.com/SalazarEspitia/mpl/pull/71),
[72](https://github.com/SalazarEspitia/mpl/pull/72) and [73](https://github.com/SalazarEspitia/mpl/pull/73). The first
round, with fork PR 69, is [`../mm1-first/`](../mm1-first/).

**Runs:** [48200833036](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/48200833036) (x86-64) / [48200836041](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/48200836041) (aarch64), 2026-12-09, temporary
branch `tmp-mm1` (9403d5bba).

**Builds:** `main` = upstream `main` 10112587c, against each branch on 10112587c:

| folder | fork PR | branch at this run | the PR's later commits, not in these runs |
|---|---|---|---|
| `mm1a-suite` | 70 | `fix-cc-state-atomics` d02d6f952 | 04e9e7aa4, ade6213b3 |
| `mm1b-suite` | 71 | `fix-levelhead-depth-atomics` bb9f43dbe | a0504130c |
| `mm1c-suite` | 72 | `fix-make-entangled-writeback-atomic` e85ebad8d | 7ce611d3f |
| `mm1n5-suite` | 73 | `fix-fsa-freelist-atomics` 04b367cf2 | none (the PR's head) |

Fork PRs 70, 71 and 72 at their heads, with these later commits: [`../mm2/`](../mm2/).

**What ran.** In each folder, MPL's 13 examples (release and debug runtimes, procs 1 and 4: 52 runs per build) and MLton's regression suite (255 tests), on upstream `main` and on the branch, compared run by run and test by test. GitHub's 4-core runners, shared, not timed; each folder took 26-43 min.

**Result:** every branch identical to `main` on both platforms: the examples right in 52 of 52 runs and the suite
211 PASS of 255 tests on every build, the same run by run and test by test. All rows matched their expectations.

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
