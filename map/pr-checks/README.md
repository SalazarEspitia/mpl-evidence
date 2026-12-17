# Checks the fork PRs cite

A fork PR's text often says its branch changes nothing else: MLton's regression suite and MPL's 13 examples give the
same results as upstream `main`, test by test and run by run. Those checks ran on temporary branches (`tmp-*`), in
temporary folders that never come to `main` (see [`../../tmp/README.md`](../../tmp/README.md)), and the CI keeps a
run's tables only 7 days. So the tables a fork PR cites are kept here, one folder per set of runs.

Findings, which show a bug and its fix, go to [`../../findings/`](../../findings/) instead, and their tables are on
the `results` branch.

## What a folder holds

- `README.md`: which fork PRs cite it, the temporary branch and its commit, the runs (x86-64 / aarch64), the builds
  with their commits, and the results in a few lines.
- `PLATFORM/FOLDER.md`, one per temporary folder that ran: the table as the CI wrote it. Next to it, from the same
  run, `FOLDER.results.tsv` (its rows), `FOLDER.runs.tsv` (every run), `FOLDER.run.txt` (the run's log) and
  `FOLDER.verdict.txt` (how many rows matched their expectations).

The files are copied unchanged from the runs' `results-PLATFORM-FOLDER` artifacts. The `runs-*` artifacts, with each
program's output, stay in the Actions runs (kept 90 days) and aren't copied.

## The folders

| folder | fork PRs | what ran | result |
|---|---|---|---|
| [`n4/`](n4/) | 68 | the suite and examples on `fix-atomics-version-test` against upstream `main` 10112587c | identical to `main` on both platforms |
| [`mm1-first/`](mm1-first/) | 69 | the suite and examples on five atomics branches (fork PRs 69-73's heads on 2026-12-09, first round) against 10112587c | identical to `main` on both platforms, every branch |
| [`mm1-second/`](mm1-second/) | 73 (and 70-72 before their last commits) | the same after their reviews, four branches | identical to `main` on both platforms, every branch |
| [`mm2/`](mm2/) | 70, 71, 72 | the same on their heads of 2026-12-14 | identical to `main` on both platforms, every branch |
| [`review3-ccsl/`](review3-ccsl/) | 79 | the suite and examples on `fix-cc-stack-lifetime` 8a3be480f against upstream `main` 1928961be | identical to `main` on both platforms |
| [`onetry/`](onetry/) | 52, 57 | the suite and examples on fork PRs 52 and 57's heads after PR 52's one try (8d5d6beb2, 4253ecfdc) against upstream `main` 1928961be | identical to `main` on both platforms, both branches |

---

I used AI coding assistants (large language models) to help collect these tables and write this page. I've checked it against the folders myself.
