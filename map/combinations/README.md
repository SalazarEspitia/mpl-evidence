# The tables behind [`../combinations.md`](../combinations.md)

[`../combinations.md`](../combinations.md) runs the open fork PRs together and compares what the [map](../README.md)
predicts with what happened. The CI keeps a run's tables only 7 days, so each run's tables are kept here. Each folder
has a `README.md` with what ran, the runs and the result in a few lines; `combinations.md` has the discussion.

## Two kinds of folder

**A combination** (`acq`, `pins`, `g1a`, `g1b`, `rest`, `all`): upstream `main` ad125186b with a set of fork PRs'
heads merged in, on the fork as branch `combo-NAME`, run on a temporary mpl-evidence branch `tmp-combo-NAME`. It
holds:

- `README.md`: the fork PRs, the branch, the runs (x86-64 / aarch64), the result, and the mismatches by kind ((E),
  (U), (D), as in `combinations.md`);
- `PLATFORM/FOLDER.md` for every finding that ran on the combination, and `PLATFORM/combo-suite.md` (MLton's
  regression suite and MPL's 13 examples, `main` against the combination). Next to each, from the same run:
  `FOLDER.results.tsv` (its rows), `FOLDER.runs.tsv` (every run), `FOLDER.run.txt` (the run's log) and
  `FOLDER.verdict.txt` (how many rows matched their expectations).

**A follow-up probe** (`f5-peak-first`, `f5-peak-second`, `f5-load`, `f5-late`, `f5-harness`, `main-seq-deep`): a
question one combination raised, asked on a temporary branch. It holds:

- `README.md`: the question, the result first, then how it was run (branch, commit, runs, settings) and a table per
  host;
- `PLATFORM/` (or `PLATFORM-N/` when several hosts of one platform ran, one folder per host), with the finding's
  tables as above, and where the probe made them, `host.txt` (the runner's CPU and kernel), `builds.txt`,
  `notes.txt` and the probe's own tables (`*.tsv`);
- `probe/`, when the probe had its own script or program: the files as they ran.

The files in the platform folders are copied unchanged from the runs' artifacts.

## The folders

| folder | kind | what | result |
|---|---|---|---|
| [`acq/`](acq/) | combination | fork PRs 51, 52, 54, 57 (with 43), 59 (with 58): fork PR 52's ordering chain | as predicted: issue 287's program right in every run |
| [`pins/`](pins/) | combination | fork PRs 38, 45, 46, 50, 52, 55, 56: the pinning fixes | as predicted; issue 287's program still wrong on x86-64 in some runs (no fast-path fix) |
| [`g1b/`](g1b/) | combination | the map's group 1 with fork PR 59 | as predicted: every folder holds on both platforms |
| [`g1a/`](g1a/) | combination | group 1 with fork PR 58 in place of 59 | the same as `g1b`, row by row |
| [`rest/`](rest/) | combination | the 16 open code PRs outside group 1 | as predicted: no interaction found |
| [`all/`](all/) | combination | all 27 open code PRs | as predicted; one high peak of fork PR 5 at procs 4, followed up below |
| [`f5-peak-first/`](f5-peak-first/) | probe | fork PR 5's peak at procs 4: PR 5 alone, `all`, `rest`, 30 runs each | every run right; peaks like PR 5 alone's |
| [`f5-peak-second/`](f5-peak-second/) | probe | the same with PR 5 on ad125186b added | high peaks on an AWS host for every build: the host, not the combining |
| [`f5-load/`](f5-load/) | probe | fork PR 5's peak with and without processes beside it | the spread follows CPU contention |
| [`f5-late/`](f5-late/) | probe | upstream `main` with the same garbage at depth 1 | `main` spreads the same way |
| [`f5-harness/`](f5-harness/) | probe | the evidence harness's watch loop beside a program | the old loop caused the high peaks; the new one doesn't |
| [`main-seq-deep/`](main-seq-deep/) | probe | upstream `main` alone: a sequential program at procs 4, and the debug runtime on deep stacks | large peaks with fewer free CPUs than processors; deep stacks too slow in the debug runtime |

---

I used AI coding assistants (large language models) to help write this page. I've checked it against the folders myself.
