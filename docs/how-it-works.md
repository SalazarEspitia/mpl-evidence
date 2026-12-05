# How it works: the CI, the builds, `common/` and the driver

The repository's front page is [`../README.md`](../README.md); the findings are in [`../findings/`](../findings/).
The design of the tooling, in more depth: [`common-v2.md`](common-v2.md).

## The CI

Every workflow only calls `./ev`, so a CI job can be repeated by hand with the same command. There is one
workflow per platform, each a thin caller of the reusable `.github/workflows/platform.yml`, so that each platform
has its own mark: a macOS job that never gets a runner reddens the macOS mark only.

| Workflow | Runner | What is particular |
|---|---|---|
| `linux-x86_64.yml` | `ubuntu-latest` | the reference platform (MPL's README lists it; upstream's CI runs there). One job per build and one per folder, in parallel |
| `linux-aarch64.yml` | `ubuntu-24.04-arm` | not in MPL's README, so its jobs may fail without failing the run (`continue-on-error`). Ubuntu has no arm64 MLton, so it comes from MLton's own release |
| `darwin-arm64.yml` | `macos-latest` | serial: one job builds every compiler, one after the other, and a second runs every folder, because GitHub runs few macOS jobs at a time and cancels the ones left waiting |
| `watch.yml` | `ubuntu-latest` | weekly (Mondays 06:17 UTC) and on dispatch: upstream main's head in place of `main`, each folder with `WATCH=yes` (`./ev watch`); `watch.md` to the `results` branch, and an issue here only when something changed |

The platform workflows run on a push to `main` that changes anything but documentation (`*.md`, `docs/`) or
another platform's caller, and on dispatch, with three inputs: `folder` (folders to run; empty: all), `runs` (runs
per row; empty: each script's default) and `suite` (also run MPL's regression suite). `platform.yml`'s jobs:

1. **plan** (`ubuntu-latest`): `./ev plan --json --platform P`, on a push with `--changed` and the push's previous
   commit (the changed folders; the smoke set, or every folder, when `common/` or `ev` changed).
2. **index**: `./ev index --check`, so `findings/README.md`'s tables can't fall behind the manifests.
3. **build**: `./ev build`, built the way upstream builds (`common/ci-deps.sh build` installs what upstream's CI or
   README names), cached by platform, runner image and tree, then handed to the run's other jobs as an artifact.
4. **folder**: `./ev run`, then `./ev check` and `./ev collect`; the table is in the job's summary. A finding's job
   never fails on its results (crashes are its evidence); a guard's fails when a hard expectation doesn't hold.
5. **suite**, when asked for or when `common/regsuite.sh` or `build.sh` changed: MPL's regression suite at `main`
   with upstream's `-type-check true` (`./ev regsuite`, `REG_FLAGS`); informational, its page goes to
   `results`.
6. **publish**, on `main` only: commits the tables to the `results` branch (`./ev results --stage`, with
   `common/results.sh`). It is the only job that can write to the repository.

The workflows use only the `GITHUB_TOKEN`, with `contents: read` everywhere but in the two publishing jobs
(`contents: write`, and `issues: write` for the watch's issue), and no secrets. Actions are pinned to commits.

The **`results` branch** keeps each folder's latest table per platform (`FOLDER/PLATFORM.md`, with its `.tsv`
tables, verdict and the run it came from), the suite's page, and `watch.md`; its `README.md` is an index of them,
written at each commit. It outlives CI's 90-day logs and starts no workflow.

The runners are shared machines with few cores (4 on Linux, 3 on macOS, so the scripts use 2 and 3 processors there
instead of 2 and 4), so counts will differ from the "expected" column, and the timing in `findings/ebr-false-sharing/` is
only an indication there. Windows is left out: MPL supports Linux and macOS only, and on Windows it runs in WSL2,
which is Linux.

## Running a folder: the details

Each `run.sh` builds the compilers it needs first (5-10 minutes for a full build; a few minutes when a build with
the same compiler sources is already there; kept in `.builds/` and reused), runs the programs one at a time,
prints a table, and leaves `out/results.md` and every run's output in the folder's `out/`. To put several
platforms' results side by side, copy their `out/` folders under one folder (or `./ev collect FOLDER DIR` on
each machine) and run `./ev combine DIR`.

To use compilers you already have instead of building, give one variable per build, `MPL_<NAME>` with the
build's name in capitals (`MPL_BASE`, `MPL_WEAK`, `MPL_MAIN`, `MPL_F5_DC5D`, ...); a folder with one build also
takes `MPL`. When the compiler's folder records its tree (a build of `common/build.sh`, or a clean worktree as
the owner's `repro/build-variant.sh` makes them), the tree is checked against the one in `common/refs.sh`, and
the table's "Builds" line says whether it matched.

Other settings: `RUNS` (runs per row), `PROCS` (processor counts), `EV_TLIMIT` (seconds before a run counts as
hung, 120), `EV_MEM_MB` (memory cap per run, 5000), `JOBS` (`make -j` for the builds). The header of each script
lists its own; "`common/`" below lists the shared ones.

A run is **right** when it exits with 0 and prints the expected line (each program checks its own data),
**wrong** when it exits with 0 without it, **crashed** when it dies by a signal or exits with another code
(the table gives the signal and the innermost frames of the faulting thread, from `common/segvbt.c`, or the
failed assertion), and **hung** when it is still running at the time limit.

## The builds

`./ev refs` lists them all (forty): name, the tree of the result, the recipe, and a label. Each is a recipe of
`common/refs.sh`: one or more commits of upstream (`up`) or the fork, merged in order at build time, and checked
against the tree. Every commit is public, so GitHub can fetch it by hash. The names follow a few patterns:

| Name | What it is |
|---|---|
| `main` | upstream `main` at the commit the findings were last checked on (5677a3830 today; the first line of `./ev refs`) |
| `up-XXXX` | upstream `main` at commit XXXX: a guard's "before" and "after", the merge of its PR and the commit before it |
| a short name (`f5`, `rf`, `mes`, `cf2-a`, `lgc260`, `d0-a`, `ebr`, ...) | a fork PR's head; the label names the branch and the PR |
| `NAME-XXXX` (`f5-dc5d`, ...), or a recipe with `+` | a fork branch merged onto upstream commit XXXX at build time |
| `base`, `weak`, `weak0`, `hint` | the stale-suspects builds: `main` at ddb5b5c08 with four fixes for other crashes of the same program, then weak cells (fork PR 36) with and without the EBR alignment, and a measurement-only heap-address hint (see `findings/stale-suspects/README.md`) |

The weekly watch builds upstream `main`'s newest commit in place of `main`.

## common/

What every folder shares. Everything runs with bash 3.2 or later on Linux and macOS and uses no paths of any one
machine; the driver `./ev` calls these, and so can people.

| File | What it does |
|---|---|
| `refs.sh` | The builds by name: `ev_def NAME TREE "RECIPE" "LABEL"`. A recipe is `SOURCE:COMMIT [+ SOURCE:COMMIT ...]` (full commits; `up` is MPLLang/mpl, `fork` SalazarEspitia/mpl), merged in order at build time; `TREE` is the result's git tree. A folder can define more with `ev_def` in its `run.sh`. Settings: `MPL_UP_REPO`, `MPL_FORK_REPO` |
| `build.sh` | `build.sh NAME\|RECIPE [OUTDIR]`: fetches the commits by hash into a bare cache repository (`.builds/git`; depth 1 for one commit, deeper for a merge, until the merge bases are there), merges with `git merge-tree` (no commit made), checks the result's tree against `refs.sh` and stops on a mismatch, then builds as upstream does (Linux: `make`, with apt's `mlton libgmp-dev gcc make`; macOS: `gmake WITH_GMP_DIR=$(brew --prefix gmp)`, with brew's `mlton make gmp`). Cached in `.builds/PLATFORM/TREE`. When a finished build on the platform has a compiler from the same `mlton/` tree, it starts from a copy of it and rebuilds only the runtime and the basis library. The build folder keeps `bin/`, `lib/`, `src/regression` and `src/examples`, and its record (`.tree`, `.recipe`, `.mlton-tree`, `ev-build.txt`). Settings: `EV_BUILDS`, `EV_REUSE` (more build folders to reuse a compiler from, globs allowed), `NO_REUSE=1`, `EV_GIT_ALTERNATES` (local clones whose objects may be read instead of fetching), `EV_FETCH_DEPTH`, `JOBS`, `GMP`, `KEEP_SRC=1` |
| `lib.sh` | Sourced by every script. `ev_mpl NAME` (a compiler: `MPL_<NAME>`, or built); `ev_exec OUT CMD...` (one program: time limit, memory cap that kills the whole process tree, exact peak memory, exit/signal/hung/memory status, one TSV line with `ev_tsv`); the pack's folder interface (`ev_init`, `ev_compile`, `ev_run`, `ev_row`, `ev_row_text`, `ev_note`, `ev_finish`), now also reading the folder's `manifest.sh` and checking its `EXPECT` lines. Settings: `EV_TLIMIT` (120 s), `EV_MEM_MB` (5000), `EV_POLL` (0.2 s), `EV_KEEP` (`all` or `failed`), `EV_LOCK` (a lock folder shared with other scripts on the machine; unset or `none`: no lock), `EV_OUT`, `EV_PLATFORM`, `EV_BUILDS` |
| `lock.sh` | One MPL program at a time: the owner's lock (a directory, first come first served), unchanged, so this repo and the owner's scripts can share one lock on a machine (`EV_LOCK=.../repro/out/.lock`); without `EV_LOCK` nothing is locked, as on CI |
| `footprint.c` | macOS: the physical footprint of a process tree and its lifetime peak, which count compressed memory (RSS doesn't); built on first use into `.builds/.tools/` |
| `regsuite.sh` | MPL's regression suite at a build, as upstream's `bin/regression` runs it (same `.mlb`, per-test flags, `.ok` choice by `-show path-map`), each compile and run under limits: `run BUILD OUT`, `compare A B` (test by test; exit 3 when different), `pair A B OUT`. Writes `results.txt` (the owner's earlier format), `results.tsv`, `info.txt`, `summary.txt`. Settings: `REG_TESTS`, `REG_SRC`, `REG_FLAGS`, `REG_TLIMIT` (60), `REG_CTLIMIT` (300), `REG_MEM_MB` (4000), `REG_KEEP` |
| `examples.sh` | The 13 examples with upstream's examples-workflow commands and expected outputs, in flavours `rel` and `dbg` (debug runtime), at each processor count: `run BUILD OUT`, `compare A B`. Settings: `EX_FLAVOURS` (`rel dbg`), `EX_PROCS` (`1 4`), `EX_ONLY`, `EX_SRC`, `EX_TLIMIT` (300), `EX_MEM_MB` (4000) |
| `combine.sh` | One table per folder with a column per platform, from any tree of `results.tsv` / `PLATFORM.results.tsv` files; says per cell whether the row matched its expectations |
| `results.sh` | The `results` branch: `commit STAGE [MESSAGE]` puts a folder in the branch's shape (`TOPIC/PLATFORM.md` and its tables, `watch.md`) onto it in one commit, writes its `README.md` again (`./ev index --results`), and moves the branch, without touching the working tree; `show [PATH]`. Locally it moves the local branch; with `EV_RESULTS_REMOTE=origin` (CI) it fetches, commits on the remote's tip and pushes, again when another job pushed first. Settings: `EV_RESULTS_BRANCH` (`results`; a scratch name to try it), `EV_RESULTS_REMOTE`, `EV_RESULTS_TRIES` (5). `./ev results FOLDER...` collects and commits a folder's tables |
| `ci-deps.sh` | CI only: `build` installs what building MPL needs on a GitHub runner (apt's `mlton libgmp-dev gcc make`, MLton's own release on Linux Arm, brew's `mlton make gmp`), `run` what the programs need (GMP, gcc, binutils, GNU time) |
| `segvbt.c` | Linked into test programs: the faulting thread's backtrace on SIGSEGV or SIGBUS |

**A folder's `manifest.sh`** gives `KIND` (`guard`: its job fails when a hard expectation doesn't hold;
`finding`: never fails on its results, only says whether they match), the index fields (`TITLE`, `AREA`, `CLAIM`,
`UPSTREAM`, `FORK_PR`, `UPSTREAM_PR`, `EXPECTED_LINUX`, `EXPECTED_MACOS`, `MINUTES`), `BUILDS` and `PLATFORMS`,
`SMOKE=yes` (in the set CI runs when only `common/` or `ev` changed), `WATCH=yes` and `WATCH_ENV` (its runs on
`main` are its main side, which `./ev watch` runs each week on upstream main's head, with `WATCH_ENV`'s settings
leaving out its other builds), and its expectations, one per line:

```
EXPECT [--soft] [--on PLATFORM_GLOB] "ROW_GLOB" COND...
```

where a COND is `right`, `wrong`, `crashed`, `hung`, `bad` (not right) or `runs`, then `=`, `>=` or `<=`, then a
number or `all`; or `text~REGEX` for a row whose result the script computes. Quote each COND (`'bad>=1'`): `>`
is a redirection. The table gets a "Matches expected" column and a line with the count; `verdict.txt` says pass
or fail.

**The driver `./ev`**: `list`, `plan [--json] [--platform P] [--changed GITREF]` (for a workflow's matrix),
`refs`, `build`, `run`, `regsuite`, `examples`, `collect FOLDER DEST` (a folder's tables in the results-branch
shape, `DEST/FOLDER/PLATFORM.*`), `combine`, `index [--check]`.

**Where folders live.** A finding or guard is a folder `findings/NAME/`; a temporary folder, for a CI run on a
temporary branch, is `tmp/NAME/` and is never indexed (CI fails on `main` when `tmp/` holds a folder). `./ev` finds a
folder by its name alone, in `tmp/` first and then in `findings/` (`ev_fdir` in `common/lib.sh`), so the CI's
`folder` input, `./ev run NAME` and the `results` branch's `NAME/PLATFORM.md` stay the same wherever it lives. A
finding's manifest may give `GROUP` (`reads-pins`, `suspects`, `ebr`, `lists`, `depth0`, `standalone`): the section
of `findings/README.md` it is listed in; a guard is listed with the guards.
