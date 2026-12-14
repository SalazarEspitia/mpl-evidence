# Fork PR 68: the suite and examples (tmp-n4)

**Cited by:** fork PR [68](https://github.com/SalazarEspitia/mpl/pull/68) (`fix-atomics-version-test`).

**Runs:** [48188629128](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/48188629128) (x86-64) / [48188633021](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/48188633021) (aarch64), 2026-12-09, temporary
branch `tmp-n4` (7d9e8ae7a), folder `tmp/n4-suite`.

**Builds:** `main` = upstream `main` 10112587c; `fix` = `fix-atomics-version-test` bc0f96c37 on 10112587c (the same tree as the PR's
head, f99df0145).

**What ran.** In each folder, MPL's 13 examples (release and debug runtimes, procs 1 and 4: 52 runs per build) and MLton's regression suite (255 tests), on upstream `main` and on the branch, compared run by run and test by test. GitHub's 4-core runners, shared, not timed; each folder took 26-43 min. The folder also records which `__atomic` helpers `runtime/cenv.h` picks with the runner's GCC
(13.3.0 on aarch64, 15.2.0 on x86-64).

**Result:** `main` takes the pre-4.8 helpers (`lt48`), the branch the current ones (`gte48`), on both platforms.
The examples are right in 52 of 52 runs and the suite passes 211 of 255 tests on both builds (the other 44 are the
same tests on both), identical run by run and test by test. All 5 rows matched their expectations on each platform.

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
