# Fork PR 79: the suite and examples (tmp-review3)

**Cited by:** fork PR [79](https://github.com/SalazarEspitia/mpl/pull/79) (`fix-cc-stack-lifetime`). Its findings
are [`../../../findings/write-barrier-cc-rootlist/`](../../../findings/write-barrier-cc-rootlist/) and
[`../../../findings/cc-rootlist-entangled/`](../../../findings/cc-rootlist-entangled/).

**Runs:** [49249270077](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/49249270077) (x86-64) / [49249274472](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/49249274472) (aarch64), 2026-12-14, temporary
branch `tmp-review3` (a46b3264e), folder `tmp/review3-suite-ccsl`.

**Builds:** `main` = upstream `main` 1928961be; `combo` = `fix-cc-stack-lifetime` 8a3be480f on 1928961be (the
branch's fifth commit, ae01cd0c9, changes only two comments).

**What ran.** In each folder, MPL's 13 examples (release and debug runtimes, procs 1 and 4: 52 runs per build) and MLton's regression suite (255 tests), on upstream `main` and on the branch, compared run by run and test by test. GitHub's 4-core runners, shared, not timed; each folder took 26-43 min.

**Result:** identical to `main` on both platforms: the examples right in 52 of 52 runs and the suite 211 PASS of
255 tests on both builds, the same run by run and test by test. All rows matched their expectations.

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
