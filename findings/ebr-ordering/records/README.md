# ebr-ordering/records

The runs behind the folder's "Expected" tables, all of 2026-12-02, with an earlier version of `run.sh` that differs
from this folder's in three ways:
- **the fix is named by its earlier head**, fork PR 51's 852739f23; 953e54630 has the same tree (only the commit
  message was reworded), so `ebr.c` is the same;
- **the long rows had the base rows' names** (`mp0, 1+1, main, ARCH` rather than `mp0 10s, ...`). Their tables
  therefore list `mp0`, `mp1` and `sb0` twice per build: the first time with the 3 base runs, the second time with
  those 3 and the 5 long runs together (8 runs). Count the second only; the run totals in the folder's README do;
- **a third commit, the C11-clean probe** de2904754 (branch `fix-ebr-ordering-c11`), was built where it could be
  fetched. It is a local probe branch, not public: the Mac's matrix has its rows (build `c11`, 0 of 42 runs failed),
  GitHub's runners couldn't fetch it and left them out, and this folder doesn't build it.

| File | What |
|---|---|
| `macos-2026-12-02-full-2.results.md` | macOS arm64 (Apple M5 Pro, 15 cores), 2026-12-02 01:56 UTC, 1,597 s: the whole matrix, arm64 and the x86-64 builds under Rosetta 2, every thread count; the table with its expectations as they were then. The machine was shared with three 8-core jobs and a GenMC job, so these are not timed runs |
| `macos-2026-12-02-full-2.runs.tsv` | the same, one line per run (row, result, milliseconds, detail, peak MB, exit code): 364 runs |
| `macos-2026-12-02-full-2.detections.tsv` | the same, per row: runs, failed runs, detections (poison, changed, waf), reader iterations, frees, seconds |
| `macos-2026-12-02-sources.txt` | the commits the matrix compiled, and the controls' changes to main's `ebr.c` |
| `macos-2026-12-02-leave-orders.txt` | the ordering instructions in each build's compiled `EBR_leaveQuiescentState` (Apple clang 21 -O2): main has only the CAS (`casal`, `lock cmpxchg`); the fix adds `ldapr`, `stlr` and `dmb ish` on arm64, `lock orl $0` on x86-64 |
| `linux-aarch64-2026-12-02-ci.md` | Linux aarch64, GitHub's `ubuntu-24.04-arm` runner (4 cores, GCC 13.3 -O2), [run 46793177214](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46793177214) on a temporary branch: the table as CI wrote it (34 of 36 rows as expected then; the two soft mismatches are `mp1`, which never failed there) |
| `linux-aarch64-2026-12-02-ci.runs.tsv` | the same, one line per run (125 runs) |
| `linux-aarch64-2026-12-02-ci.detections.tsv` | the same, per row, computed from the run outputs in the run's artifact as `run.sh` computes it |
| `linux-x86_64-2026-12-02-ci.md` | Linux x86-64, GitHub's `ubuntu-latest` runner (4 cores, GCC 15.2 -O2), [run 46800181428](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46800181428): the rerun with `ebr-tu.c` built without auto-vectorization, after [run 46793173536](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46793173536) crashed at once in every build (the folder README's note on GCC 15); 32 of 32 rows as expected then |
| `linux-x86_64-2026-12-02-ci.runs.tsv` | the same, one line per run (125 runs) |
| `linux-x86_64-2026-12-02-ci.detections.tsv` | the same, per row |

The aarch64 run built `ebr-tu.c` with auto-vectorization (the flag came with the x86-64 rerun); on aarch64 GCC 13 did
not fault there, and EBR's leave and retire code is scalar either way.

Run totals (failed runs of runs; from the `runs.tsv` files, each run counted once):

| | `main` | `fix` | `ctl-sc` | `ctl-skipcheck` | `ctl-twobags` |
|---|---|---|---|---|---|
| Linux aarch64 | 18 of 42 | 0 of 42 | 0 of 27 | 7 of 7 | 7 of 7 |
| Linux x86-64 | 13 of 42 | 0 of 42 | 0 of 27 | 7 of 7 | 7 of 7 |
| macOS arm64 | 24 of 54 | 0 of 54 | 0 of 39 | 7 of 7 | 7 of 7 |
| macOS, Rosetta 2 | 11 of 54 | 0 of 54 | 0 of 39 | 7 of 7 | 7 of 7 |
