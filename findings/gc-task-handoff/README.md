# The GC task handed over without pinning (upstream PR 248)

**Upstream (MPLLang/mpl):** [PR 248](https://github.com/MPLLang/mpl/pull/248) (merged 2026-11-19 UTC, merge
commit [`f1d78f463`](https://github.com/MPLLang/mpl/commit/f1d78f463634d9fe9b0f11e43688e2ed31ccb24e)); it closed
[issue 236](https://github.com/MPLLang/mpl/issues/236). **Fork PR (SalazarEspitia/mpl):**
[PR 11](https://github.com/SalazarEspitia/mpl/pull/11) (branch `fix-gctask-handoff`, merged). **Kind:** guard.

**Run:** `./ev run gc-task-handoff` (or `./run.sh` here). It builds the three compilers below if they aren't built
yet, runs the program on each and prints the table; it fails if a hard expectation of `manifest.sh` doesn't hold.
The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** When a concurrent collection's GC task is handed from a worker's task thread to its
scheduler thread, nothing of it stays pinned or remembered: after each concurrent collection's filter, the count
of pinned objects the collection log reports is 0. Before the PR, each task handed over this way stayed pinned for
good, so a program that starts many concurrent collections from sequential code (issue 236's paregex) kept one
more pinned task per collection: memory grew and the remembered set with it.

**How it happens.** `workerLocalData` is allocated at boot, at depth 0, and its `gcTask` ref carries the task from
`syncGC` to `afterReturnToSched` (`basis-library/schedulers/spork/Scheduler.sml`). Before the PR, `setGCTask`
assigned it through the write barrier: for a depth-0 ref the barrier pins the stored task with unpin depth 0 and
remembers it, and no collection runs at depth 0 to unpin it. PR 248 (`Scheduler.sml:438-442` at the merge commit,
`:441-445` on main 5677a3830) uses `HM.refAssignNoBarrier` and `HM.refDerefNoBarrier`, as for `taskBoxes`, and as
when another worker steals the task through the deque; the comment above it says why nothing can move or free the
task between the store and the read.

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-1943` | `194301ef5` | upstream main just before the merge (the merge's first parent) |
| after | `up-f1d7` | `f1d78f463` | PR 248's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The programs.**

- `gc-task-pins.sml`: many small parallel computations, one after another, from sequential code at the top level
  (issue 236's pattern): 20,000 rounds of an array filled by nested `ForkJoin.par` tasks; prints `ok` when the sum
  is right. Run at `@mpl procs 1 min-cc-size 512K log-level cc-collection:info log-file FILE`. min-cc-size 512K
  because at the default 1M the program starts only a few concurrent collections and the leak barely shows.
  Provenance: `repro/cases/gc-task-pins.sml` and `.mlb` of the owner's notes (case `gc-task-pins` of
  `repro/run.sh`), unchanged.
- Part `paregex` (not in the default, `PARTS="pins paregex"`): issue 236's own program,
  [Forthoney/paregex](https://github.com/Forthoney/paregex) at `71809eebad6e5e202b4d95c1f83533cf4f537a73` (the
  commit the issue names), compiled with `-default-type int64 -default-type word64` and run with the issue's
  pattern at procs 1 (at procs 4 and 8 this program starts no concurrent collection). It needs a checkout
  (`PAREGEX_DIR`) or the network to clone one; case `paregex` of `repro/run.sh`.

**Expected.** Hard (the guard fails otherwise): on `after` and `main`, the program right in every run, at least
one concurrent collection per run, and 0 pinned after the last. Soft (a record of the bug): on `before`, some
tasks still pinned after the last collection.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| gc-task-pins, before | right; 1,704-1,920 pinned after the last collection (three sessions, fork branch on ca16e27ea) | right; 7,150-14,077 pinned, 117-229 MB (14,077 of 14,078 collections in this folder's first run) |
| gc-task-pins, after / main | right; 0 pinned | right; 0 pinned after about 1,420 collections, 7-10 MB |
| paregex procs 1, before | 6,101-6,177 pinned | 7,382-7,465 pinned, 123 MB |
| paregex procs 1, after / main | 0 pinned | 0 pinned, 6-9 MB |

**What was tested when.** The fix was verified with `repro/verify-prs.sh 11` (fork PR 11 merged onto the upstream
main of the time, against that main) on Linux (2026-11-16 to 11-18, `records/`) and macOS. This folder's pair is
the as-merged one, run first on macOS arm64 on 2026-11-28 (`./ev run gc-task-handoff`, the results branch has
CI's). The cost check (parallel-ml-bench, Linux) is in `records/` too; it is not rerun here.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
