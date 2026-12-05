# A concurrent collection unmarks exactly what it marked (upstream PR 246)

**Upstream (MPLLang/mpl):** [PR 246](https://github.com/MPLLang/mpl/pull/246) (merged 2026-11-24 UTC, merge
commit [`6384f3815`](https://github.com/MPLLang/mpl/commit/6384f3815806725f8a2683db253dc8264e9a0661)); no upstream
issue. The wrong results it fixes on the spannable revival were reported in a comment on
[PR 258](https://github.com/MPLLang/mpl/pull/258). **Fork PR (SalazarEspitia/mpl):**
[PR 2](https://github.com/SalazarEspitia/mpl/pull/2) (branch `fix-cgc-stale-marks`, merged); fork PR 20 (a
per-chunk mark sense, closed when PR 246 was chosen) is a superseded alternative, its Linux runs in `records/` as
`history-*`. **Kind:** guard.

**Run:** `./ev run cgc-stale-marks` (or `./run.sh` here). It builds the three compilers below if they aren't built
yet, runs the programs on each and prints the table; it fails if a hard expectation of `manifest.sh` doesn't hold.
The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** After a concurrent collection, every object it marked is unmarked again, and no
other: so the next collection of the same heap traces everything live, and doesn't free the chunks of objects
reachable only from one left marked. Before the PR, a program that updates a live structure while concurrent
collections run got wrong results or crashed; on PR 258's spannable revival (merged just before) this program
does in most runs.

**How it happens.** Before the PR, `CC_collectWithRoots` (`runtime/gc/concurrent-collection.c`) unmarked by tracing
again from the roots, the remembered set and the snapshots (`unmarkPinned`, `forceUnmark`, `unmarkLoop`). That
trace misses objects the mutator made reachable only through objects outside the collection's scope, and the write
barrier doesn't record old values already marked, so some stayed marked. PR 246 records each object once when it is
marked (`rememberMarked`, `concurrent-collection.c:181`, called where objects are marked, `:333` and `:441` at the
merge commit) in a list in the collection's arguments (`markedObjects`, `concurrent-collection.h`), and at the end
unmarks exactly those (`:942`; `:943` on main 5677a3830, where `rememberMarked` also takes the `GC_state`); the
comment there says why nothing else changes those marks in between.

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-ddb5` | `ddb5b5c08` | upstream main just before the merge (PR 259's merge commit; it has PR 258) |
| after | `up-6384` | `6384f3815` | PR 246's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The programs**, at procs 4 (3 under 4 cores):

- `mutate.sml`: a table of 100,000 lists, 30,000,000 random updates (a cons onto the list, or a fresh one), with
  the scheduler loaded but no `par`, so that the write barrier runs while concurrent collections are in progress;
  prints `procs P 1099149`. Run at `@mpl procs 4 cc-seq-threshold-ratio 2` (concurrent collections often), 5 runs
  per side (`RUNS`), about 10 s each. Provenance: `repro/cases/linux-1121/mutate.sml` and `.mlb` of the owner's
  notes (`repro/linux-revival.sh`, and `tests/pr-verify/v-246.zsh`), unchanged.
- `cgc-stale-marks.sml`: 300 rounds that push a fresh list onto a list held in a top-level ref and fork a task that
  reads it, checked against a sequential run; prints `cgc-stale-marks: ok`. 10 runs per side (`CRUNS`). Written
  against the main before PR 258, where it crashed; it crashes on `before` too. Provenance:
  `repro/cases/cgc-stale-marks.sml` and `.mlb` (case `cgc` of `repro/run.sh`), unchanged.

**Expected.** The failures before the PR are races with the mutator, so the hard expectation (the guard fails
otherwise) asks only that `after` and `main` never show one: every run right. Soft (a record of the bug): on
`before`, some runs of each program wrong or crashed.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| mutate, before | 0 of 8 right on every PR 258 head tried (exit 139) | 2 of 8 right (v-246, 2026-11-27); 0 of 6 (5 SIGSEGV, 1 wrong; this folder's first run) |
| mutate, after / main | 8 of 8 right on PR 258's heads with PR 246 | 8 of 8 at procs 4 and 2; 6 of 6 |
| cgc-stale-marks, before | on the main before PR 258 (ca16e27ea): 0, 4 and 1 of 5 right in three sessions | 0 of 13 (SIGSEGV; this folder's first runs) |
| cgc-stale-marks, after / main | 5 of 5 | 13 of 13 |

**What was tested when.** On Linux: `repro/verify-prs.sh 2` (fork PR 2 on ca16e27ea, 2026-11-16) and
`repro/linux-revival.sh` (PR 258's heads with and without PR 246, 2026-11-21), with parallel-ml-bench's timing and
operation counts (`records/`). On macOS: `tests/pr-verify/v-246.zsh` (PR 246's head merged onto ddb5b5c08, its
tree as merged, 2026-11-27: PASS 18 of 18, with the suite, the examples and every commit built). This folder's pair
is the as-merged one, run first on macOS arm64 on 2026-11-28; CI's tables are on the results branch.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
