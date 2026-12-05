# gc-summary's live statistics and its JSON (upstream PR 255)

**Upstream (MPLLang/mpl):** [PR 255](https://github.com/MPLLang/mpl/pull/255) (merged 2026-11-20 UTC, merge
commit [`18add3dc5`](https://github.com/MPLLang/mpl/commit/18add3dc562c07cd3eb7fe1e65a45f7c5a4ec79a)); part of
[issue 106](https://github.com/MPLLang/mpl/issues/106). **Fork PR (SalazarEspitia/mpl):**
[PR 9](https://github.com/SalazarEspitia/mpl/pull/9) (branch `gc-summary-live-stats`, merged). **Kind:** guard.

**Run:** `./ev run gc-summary-live` (or `./run.sh` here; python3 reads the JSON). It builds the three compilers
below if they aren't built yet, runs the program on each and prints the table; it fails if a hard expectation of
`manifest.sh` doesn't hold. The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** `@mpl gc-summary` prints the counters MPL maintains: per processor, the local
collections (count, wall time, time on remembered sets, bytes in scope, bytes reclaimed) and the concurrent ones
(count, wall time, bytes in scope, bytes reclaimed), and none of the MLton counters MPL never updates (bytes
scanned, max hierarchical heap LC size, ..., which always printed 0). And `gc-summary-format json` writes a file
that parses as JSON.

**How it happens.** All in `runtime/gc/done.c`. `displayCumulativeStatistics` (`:71` at the merge commit and on main
5677a3830) printed MLton's copying, mark-compact and minor collection lines and sync, crit and bsp times, which
MPL's collectors never update. PR 255 replaces them with the `numHHLocalGCs`, `timeLocalGC`, `timeLocalPromo`,
`bytesInScopeForLocal`, `bytesReclaimedByLocal`, `numCCs`, `timeCC`, `bytesInScopeForCC` and
`bytesReclaimedByCC` lines (`:98-:114`), and drops the global section (max global heap occupancy, never updated
either). In `displayCumulativeStatisticsJSON` (`:119`) the global part ended with a separator and a commented-out
field, so the object closed as `, }`, which JSON doesn't allow; the PR ends it after `totalTime`.

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-2543` | `254325b59` | upstream main just before the merge (PR 251's merge commit) |
| after | `up-18ad` | `18add3dc5` | PR 255's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The program.** `gc-summary.sml`: a `ForkJoin.par` whose left branch allocates 10,000,000 three-element lists and
sums their lengths (prints 30000000). Run at `@mpl procs 2 gc-summary` (the summary goes to stderr), and again
with `gc-summary-format json gc-summary-file F`, once each per side (`RUNS`). The rows count the summary's lines of
live counters (`local collections: bytes reclaimed`, `concurrent collections: wall time`) and of always-0 ones
(`bytes scanned`, `max hierarchical heap LC`), and say whether python3's `json` module reads the file.
Provenance: `repro/cases/gc-summary.sml` and `.mlb` of the owner's notes (case `gc-summary` of `repro/run.sh`),
unchanged.

**Expected.** Hard (the guard fails otherwise): on `after` and `main`, the program right, live counter lines and
no always-0 ones, and the JSON parses. Soft (a record of the bug): on `before`, no live counter lines and a JSON
file that doesn't parse.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| before | 0 live / 6 always-0 lines; JSON rejected (the trailing `, }`) | the same (this folder's first run: 0 / 6; "Illegal trailing comma") |
| after / main | 4 live / 0 always-0 lines; JSON parses | the same |

**What was tested when.** `repro/verify-prs.sh 9` (fork PR 9 merged onto the upstream main of the time, against
that main) and `repro/round2.sh` on Linux, 2026-11-16 to 11-18 (`records/`), and `tests/json-summary/check.sh` on
macOS. This folder's pair is the as-merged one, run first on macOS arm64 on 2026-11-28; CI's tables are on the
results branch.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
