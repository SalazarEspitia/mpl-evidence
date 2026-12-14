# Fork PRs 70-72 at their heads: the suite and examples (tmp-mm2)

**Cited by:** fork PRs [70](https://github.com/SalazarEspitia/mpl/pull/70), [71](https://github.com/SalazarEspitia/mpl/pull/71)
and [72](https://github.com/SalazarEspitia/mpl/pull/72). Their earlier runs, before the commits listed below, are in
[`../mm1-second/`](../mm1-second/).

**Runs:** [49340815743](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/49340815743) (x86-64) / [49340821691](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/49340821691) (aarch64), 2026-12-14, temporary
branch `tmp-mm2` (d2b4291f9).

**Builds:** `main` = upstream `main` 10112587c, against each PR's head on 10112587c:

| folder | fork PR | branch at this run (the PR's head) | commits since `mm1-second` |
|---|---|---|---|
| `mm2a-suite` | 70 | `fix-cc-state-atomics` ade6213b3 | 04e9e7aa4, ade6213b3 |
| `mm2b-suite` | 71 | `fix-levelhead-depth-atomics` a0504130c | a0504130c |
| `mm2c-suite` | 72 | `fix-make-entangled-writeback-atomic` 7ce611d3f | 7ce611d3f |

**What ran.** In each folder, MPL's 13 examples (release and debug runtimes, procs 1 and 4: 52 runs per build) and
MLton's regression suite (255 tests), on upstream `main` and on the branch, compared run by run and test by test.
GitHub's 4-core runners, shared, not timed; each folder took 32-43 min.

**Result:** every branch identical to `main` on both platforms: the examples right in 52 of 52 runs and the suite
211 PASS of 255 tests on every build, the same run by run and test by test. All rows matched their expectations.

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
