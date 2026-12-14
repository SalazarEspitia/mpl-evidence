# Fork PRs 69-73: the suite and examples, first round (tmp-mm1)

**Cited by:** fork PR [69](https://github.com/SalazarEspitia/mpl/pull/69). Fork PRs 70-73 cite the second round,
[`../mm1-second/`](../mm1-second/), made after their reviews.

**Runs:** [48197792885](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/48197792885) (x86-64) / [48197796776](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/48197796776) (aarch64), 2026-12-09, temporary
branch `tmp-mm1` (211fffbfd).

**Builds:** `main` = upstream `main` 10112587c, against each branch on 10112587c:

| folder | fork PR | branch at this run |
|---|---|---|
| `mm1bp-suite` | 69 | `fix-lgc-chunk-move-release` 081bc6178 (the same tree as the PR's head, efca52cf1) |
| `mm1a-suite` | 70 | `fix-cc-state-atomics` 1cb278c10 |
| `mm1b-suite` | 71 | `fix-levelhead-depth-atomics` f6309a787 |
| `mm1c-suite` | 72 | `fix-make-entangled-writeback-atomic` 8471d85e2 |
| `mm1n5-suite` | 73 | `fix-fsa-freelist-atomics` 95648f254 |

**What ran.** In each folder, MPL's 13 examples (release and debug runtimes, procs 1 and 4: 52 runs per build) and MLton's regression suite (255 tests), on upstream `main` and on the branch, compared run by run and test by test. GitHub's 4-core runners, shared, not timed; each folder took 26-43 min.

**Result:** every branch identical to `main` on both platforms: the examples right in 52 of 52 runs and the suite
211 PASS of 255 tests on every build, the same run by run and test by test. All rows matched their expectations.

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
