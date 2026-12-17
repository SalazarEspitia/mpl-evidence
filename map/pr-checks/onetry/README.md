# Fork PRs 52 and 57 with PR 52's one try: the suite and examples (tmp-onetry)

**Cited by:** fork PRs [52](https://github.com/SalazarEspitia/mpl/pull/52) (`fix-src-acq-window`) and
[57](https://github.com/SalazarEspitia/mpl/pull/57) (`fix-cas-forwarded`), at their heads after the second outside
review of 2026-12-13.

**Runs:** [49210628774](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/49210628774) (x86-64) / [49210631520](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/49210631520) (aarch64), 2026-12-14, temporary
branch `tmp-onetry` (1ecaed0f8).

**Builds:** `main` = upstream `main` 1928961be, against each PR's head on 1928961be:

| folder | fork PR | branch at this run (the PR's head) |
|---|---|---|
| `onetry-suite-52` | 52 | `fix-src-acq-window` 8d5d6beb2 |
| `onetry-suite-57` | 57 | `fix-cas-forwarded` 4253ecfdc |

**What ran.** In each folder, MPL's 13 examples (release and debug runtimes, procs 1 and 4: 52 runs per build) and
MLton's regression suite (255 tests, `-type-check true`), on upstream `main` and on the branch, compared run by run
and test by test. GitHub's 4-core runners, shared, not timed; each folder took 30-43 min.

**Result:** both branches identical to `main` on both platforms: the examples right in 52 of 52 runs and the suite
211 PASS of 255 tests on every build, the same run by run and test by test. All rows matched their expectations.

The same runs also ran `findings/src-acq/` and `findings/cas-forwarded/` on these heads; those tables aren't kept
here (`findings/cas-forwarded/` runs PR 57's head itself since 2026-12-16).

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
