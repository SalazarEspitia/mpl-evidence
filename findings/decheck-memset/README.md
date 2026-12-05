# The debug runtime's synch-depths table without a memset (upstream PR 245)

**Upstream (MPLLang/mpl):** [PR 245](https://github.com/MPLLang/mpl/pull/245) (merged 2026-11-19 UTC, merge
commit [`f541b82d5`](https://github.com/MPLLang/mpl/commit/f541b82d53a2cd498288fcbd0f30a18d6acf3bc5)); no upstream
issue. **Fork PR (SalazarEspitia/mpl):** [PR 1](https://github.com/SalazarEspitia/mpl/pull/1) (branch
`fix-debug-decheck-memset`, merged). **Kind:** guard.

**Run:** `./ev run decheck-memset` (or `./run.sh` here). It builds the three compilers below if they aren't built
yet, runs the program on each and prints the table; it fails if a hard expectation of `manifest.sh` doesn't hold.
The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** A program compiled with the debug runtime (`-debug-runtime true`) doesn't touch
decheck's synch-depths table at start-up: a trivial program peaks at a few MB. Before the PR the start-up
memset the whole table, `SYNCH_DEPTHS_LEN` = 4 bytes x 2^31 paths = 8 GB with the default `MAX_FORK_DEPTH` of 31,
so every debug run was at least that large.

**How it happens.** `decheckInit` (`runtime/gc/decheck.c:35`, the debug branch under `#if ASSERT`) maps the table
anonymously at a fixed address, and anonymous mappings are zero-filled. Before the PR it then cleared it with
`memset(synch_depths, 0, MAX_PATHS * sizeof(uint32_t))`, which makes every page resident. PR 245 removes the memset
and maps the table `PROT_READ | PROT_WRITE` (it was `PROT_WRITE` only); the comment at `decheck.c:37` says why.
(The lines are the same at the merge commit and on main 5677a3830.)

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-f1d7` | `f1d78f463` | upstream main just before the merge (PR 248's merge commit) |
| after | `up-f541` | `f541b82d5` | PR 245's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The program.** `trivial.sml` prints its arguments and the processor count; any program shows it. Compiled with
`-debug-runtime true` and run as `trivial a b` at `@mpl procs 2`, 3 runs per side (`RUNS`), each under a memory cap
on the whole process tree (`DM_MEM_MB`, 1000 MB; `repro/run.sh` used a 2 GB watchdog), sampled every 0.05 s so the
memset is stopped early on machines with little memory (CI's macOS runners have 7 GB). Provenance:
`repro/cases/trivial.sml` and `.mlb` of the owner's notes (case `debug-rt` of `repro/run.sh`), unchanged.

**Expected.** Hard (the guard fails otherwise): on `after` and `main`, right in every run, under the cap. Soft (a
record of the bug): on `before`, every run killed over the cap.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| before | killed past the 2 GB watchdog (2,025-2,093 MB) in 3 of 3 sessions (fork branch on ca16e27ea) | killed over the 1000 MB cap, 2 of 2 (1,363 and 3,404 MB when killed: the memset outruns the samples) |
| after / main | right, 3 MB | right, about 3 MB |

**What was tested when.** `repro/verify-prs.sh 1` (fork PR 1 merged onto the upstream main of the time, against
that main), Linux 2026-11-16 (`records/`) and macOS. This folder's pair is the as-merged one, run first on macOS
arm64 on 2026-11-28; CI's tables are on the results branch.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
