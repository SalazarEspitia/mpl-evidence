# MPL runtime findings: evidence you can run

This repository holds nothing but small test programs, scripts, and GitHub Actions workflows. Each folder is one
finding about MPL's runtime: a claim, the program that shows it, and one command that runs it and prints a
table. It started as the fork's `linux-evidence` branch, whose history it keeps; its workflow still runs the
same commands on Linux x86-64, Linux on Arm and macOS (see "How the CI works").

Everything is built from commits of MPLLang/mpl and of the fork (`SalazarEspitia/mpl`), named in
`common/refs.sh`. Nothing here changes MPL.

## The findings

The table is written by `./ev index` from each folder's `manifest.sh`; edit the manifests, not the table. Its last
column links each platform's latest CI table on the `results` branch, whose own index
([`README.md` there](../../blob/results/README.md)) says, per folder and platform, how many rows matched their
expectations, and for a guard whether it passed.

<!-- ev index: start (written by ./ev index; do not edit by hand) -->

| Folder | Area | Upstream | Fork PR | Upstream PR | Kind | Claim | Expected on Linux | Expected on macOS | Time | CI results |
|---|---|---|---|---|---|---|---|---|---|---|
| [`ebr-false-sharing/`](ebr-false-sharing/) | EBR, performance | issue 271 | 36 (carries the change; branch gc-ebr-align) | - | finding | EBR's three blocks come from malloc and can share cache lines; 128-byte alignment makes msvspots faster | weak-cells pair, quiet 16-core (32-thread) machine: aligned 23% faster at 3 processors, 27% at 4, 22-40% at 5 to 8 | about 14% faster | 3-6 min | [linux-x86_64](../../blob/results/ebr-false-sharing/linux-x86_64.md) · [linux-aarch64](../../blob/results/ebr-false-sharing/linux-aarch64.md) · [darwin-arm64](../../blob/results/ebr-false-sharing/darwin-arm64.md) |
| [`heap-placement/`](heap-placement/) | entanglement, memory layout | issue 261 (the heap-address comment) | 36 (weak cells; the hint build is measurement only) | - | finding | whether the stale entries crash depends on bit 30 of the heap's addresses: clear, always right; set, mostly crashes | bit 30 clear: 50 of 50 right; set: 4 of 50; default: 24 of 50 | clear 5 of 5, default 5 of 5, set 2 of 5: the way to see the bug on a Mac | 3-8 min | [linux-x86_64](../../blob/results/heap-placement/linux-x86_64.md) · [linux-aarch64](../../blob/results/heap-placement/linux-aarch64.md) · [darwin-arm64](../../blob/results/heap-placement/darwin-arm64.md) |
| [`parallel-clear/`](parallel-clear/) | entanglement, scheduler, collection | issue 260, issue 261 (the third path) | 36 (weak cells) | - | finding | a third path to a stale suspect entry: the scheduler's parallel clear, when a local collection runs meanwhile | base mostly right, some crashes; weak cells all right and count the stale entries they dropped (above 0) | the same, crashes rarer | 3-5 min | [linux-x86_64](../../blob/results/parallel-clear/linux-x86_64.md) · [linux-aarch64](../../blob/results/parallel-clear/linux-aarch64.md) · [darwin-arm64](../../blob/results/parallel-clear/darwin-arm64.md) |
| [`stale-suspects/`](stale-suspects/) | entanglement, collection | issue 260, issue 261 | 36 (weak cells) | - | finding | suspect entries outlive the chunks they point into; a later clear writes into freed or reused memory | base crashes in most runs (32 of 80 right); weak cells 80 of 80 | base mostly right (see heap-placement/); weak cells all right | 5-10 min | [linux-x86_64](../../blob/results/stale-suspects/linux-x86_64.md) · [linux-aarch64](../../blob/results/stale-suspects/linux-aarch64.md) · [darwin-arm64](../../blob/results/stale-suspects/darwin-arm64.md) |
| [`write-barrier-depth/`](write-barrier-depth/) | entanglement, write barrier | issue 270 | - | - | finding | the write barrier's entangled branch can pin an object deeper than the writing thread (assign.c:217) | not run before this pack: the CI Linux columns are the first | debug runtime: assertion in 3 of 3; release: 5 of 5 crash with the write, 5 of 5 right without | 2-6 min | [linux-x86_64](../../blob/results/write-barrier-depth/linux-x86_64.md) · [linux-aarch64](../../blob/results/write-barrier-depth/linux-aarch64.md) · [darwin-arm64](../../blob/results/write-barrier-depth/darwin-arm64.md) |

<!-- ev index: end -->

"Expected" is what my own runs gave: Linux on a 16-core (32-thread) x86-64 machine (WSL2), macOS on a 15-core Apple
Silicon machine. The times are for the scripts' default run counts with the compilers already built; a build
adds about 5 minutes each. Each folder's README has the claim, how it happens with file and line, and the
expected results.

The first three findings are one bug seen from three sides, and `stale-suspects/README.md` is the place to
start. The last two are separate.

## How the CI works

For now the CI is still the pack's: `.github/workflows/linux-evidence.yml`, unchanged, which `common/` keeps
working (it builds with `common/build.sh NAME .builds/COMMIT`, which `ev_mpl` still finds). It is to be replaced
by one reusable platform workflow with three thin callers (Linux x86-64, Linux arm64, macOS arm64) that only call
`./ev plan --json`, `./ev build`, `./ev run` and `./ev collect`, and commit each platform's tables to a `results`
branch; that is not written yet. What the current workflow does:

`.github/workflows/linux-evidence.yml` runs on every push to this branch:

1. **build**: `common/build.sh` fetches each commit and builds it the way upstream's `ci.yml` does on Linux
   (`apt-get install mlton libgmp-dev gcc make`, then `make --silent`), and the way the README says on macOS
   (`brew install mlton make gmp`, then `gmake WITH_GMP_DIR=$(brew --prefix gmp)`; upstream's CI has no Mac
   job). Builds are cached by commit and platform, so a later push only reruns the tests.
2. **finding**: restores the builds it needs, runs the folder's `run.sh`, writes the table to the job's
   summary, and uploads `results.md`, the per-run table and every run's output as an artifact.
3. **results by platform**: collects every platform's results and writes one table per finding with a column
   per platform (`common/combine.sh`), in the run's summary and as the artifact `results-combined`.

The platforms:

- `ubuntu-latest`: Linux x86-64, 4 cores. The main evidence. One job per build and one per finding, in
  parallel.
- `ubuntu-24.04-arm`: Linux on Arm, 4 cores, the same jobs. MPL's README doesn't name this platform and I
  hadn't tested it, so its jobs are allowed to fail. Ubuntu has no arm64 package of MLton, so there MLton comes
  from MLton's own release (`mlton-20241230-1.arm64-linux.ubuntu-24.04-arm_glibc2.39.tgz`), unpacked and put on
  the `PATH`. If it runs, it shows Linux's heap placement together with Arm's weaker memory ordering.
- `macos-latest`: macOS arm64, 3 cores, so the scripts use 2 and 3 processors there instead of 2 and 4. It
  runs as two jobs, one that builds every commit and one that runs every finding, each one after the other:
  GitHub runs only a few macOS jobs at a time, and with one job per build and finding most of them waited in
  the queue until they were cancelled.

Windows is left out: MPL supports Linux and macOS only, and on Windows it runs in WSL2, which is Linux.

A green job means the script ran to the end, not that nothing crashed: crashes are the evidence. Read the
tables. The runners are shared machines with few cores, so counts will differ from the "expected" column, and
the timing in `ebr-false-sharing/` is only an indication there.

## Running it yourself

You need what MPL needs (MLton, GMP, gcc, GNU make; `brew install mlton make gmp` on a Mac), `git` 2.40 or later
(for builds that merge), `perl` and bash. Clone this repository, then:

```
./ev list                        # the folders
./ev run stale-suspects          # or stale-suspects/run.sh: builds what it needs, runs, prints the table
./ev regsuite run main out/reg   # MPL's regression suite at a build
./ev help                        # the rest
```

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
lists its own; `common/` below lists the shared ones.

A run is **right** when it exits with 0 and prints the expected line (each program checks its own data),
**wrong** when it exits with 0 without it, **crashed** when it dies by a signal or exits with another code
(the table gives the signal and the innermost frames of the faulting thread, from `common/segvbt.c`, or the
failed assertion), and **hung** when it is still running at the time limit.

## The builds

`./ev refs` lists them. Each is a recipe of `common/refs.sh` with the tree of its result:

| Name | Recipe | What it is |
|---|---|---|
| `main` | up 73b576a61 | upstream `main` at PR 264's merge |
| `base` | fork 5336a5cc4 (`cc261-base`) | upstream `main` at ddb5b5c08 plus four fixes for other crashes of the same test program (see `stale-suspects/README.md`) |
| `weak` | fork c08f29257 (`cc-suspects-weakcells`) | `base` plus the weak-cells prototype, plus the EBR alignment change |
| `weak0` | fork f57e866d8 (the parent of `weak`) | `weak` without the EBR alignment change |
| `hint` | fork 757d675aa (`heapaddr-hint`) | `base` plus a measurement-only `MPL_HEAP_HINT` |
| `ebr` | fork fb5828e01 (`gc-ebr-align`) | upstream `main` plus the EBR alignment change |
| `up-dc5d` | up dc5ddf163 | upstream `main` at PR 267's merge |
| `f5-dc5d` | up dc5ddf163 + fork 28c4bef9b (`fix-boot-depth0-chunk`) | fork PR 5 merged onto that `main`, at build time |

## common/

What every folder shares. Everything runs with bash 3.2 or later on Linux and macOS and uses no paths of any one
machine; the driver `./ev` calls these, and so can people.

| File | What it does |
|---|---|
| `refs.sh` | The builds by name: `ev_def NAME TREE "RECIPE" "LABEL"`. A recipe is `SOURCE:COMMIT [+ SOURCE:COMMIT ...]` (full commits; `up` is MPLLang/mpl, `fork` SalazarEspitia/mpl), merged in order at build time; `TREE` is the result's git tree. A folder can define more with `ev_def` in its `run.sh`. Settings: `MPL_UP_REPO`, `MPL_FORK_REPO` |
| `build.sh` | `build.sh NAME\|RECIPE [OUTDIR]`: fetches the commits by hash into a bare cache repository (`.builds/git`; depth 1 for one commit, deeper for a merge, until the merge bases are there), merges with `git merge-tree` (no commit made), checks the result's tree against `refs.sh` and stops on a mismatch, then builds as upstream does (Linux: `make`, with apt's `mlton libgmp-dev gcc make`; macOS: `gmake WITH_GMP_DIR=$(brew --prefix gmp)`, with brew's `mlton make gmp`). Cached in `.builds/PLATFORM/TREE`. When a finished build on the platform has a compiler from the same `mlton/` tree, it starts from a copy of it and rebuilds only the runtime and the basis library. The build folder keeps `bin/`, `lib/`, `src/regression` and `src/examples`, and its record (`.tree`, `.recipe`, `.mlton-tree`, `ev-build.txt`). Settings: `EV_BUILDS`, `EV_REUSE` (more build folders to reuse a compiler from, globs allowed), `NO_REUSE=1`, `EV_GIT_ALTERNATES` (local clones whose objects may be read instead of fetching), `EV_FETCH_DEPTH`, `JOBS`, `GMP`, `KEEP_SRC=1` |
| `lib.sh` | Sourced by every script. `ev_mpl NAME` (a compiler: `MPL_<NAME>`, or built); `ev_exec OUT CMD...` (one program: time limit, memory cap that kills the whole process tree, exact peak memory, exit/signal/hung/memory status, one TSV line with `ev_tsv`); the pack's folder interface (`ev_init`, `ev_compile`, `ev_run`, `ev_row`, `ev_row_text`, `ev_note`, `ev_finish`), now also reading the folder's `manifest.sh` and checking its `EXPECT` lines. Settings: `EV_TLIMIT` (120 s), `EV_MEM_MB` (5000), `EV_POLL` (0.2 s), `EV_KEEP` (`all` or `failed`), `EV_LOCK` (a lock folder shared with other scripts on the machine; unset or `none`: no lock), `EV_OUT`, `EV_PLATFORM`, `EV_BUILDS` |
| `lock.sh` | One MPL program at a time: the owner's lock (a directory, first come first served), unchanged, so this repo and his scripts can share one lock on a machine (`EV_LOCK=.../repro/out/.lock`); without `EV_LOCK` nothing is locked, as on CI |
| `footprint.c` | macOS: the physical footprint of a process tree and its lifetime peak, which count compressed memory (RSS doesn't); built on first use into `.builds/.tools/` |
| `regsuite.sh` | MPL's regression suite at a build, as upstream's `bin/regression` runs it (same `.mlb`, per-test flags, `.ok` choice by `-show path-map`), each compile and run under limits: `run BUILD OUT`, `compare A B` (test by test; exit 3 when different), `pair A B OUT`. Writes `results.txt` (the owner's earlier format), `results.tsv`, `info.txt`, `summary.txt`. Settings: `REG_TESTS`, `REG_SRC`, `REG_FLAGS`, `REG_TLIMIT` (60), `REG_CTLIMIT` (300), `REG_MEM_MB` (4000), `REG_KEEP` |
| `examples.sh` | The 13 examples with upstream's examples-workflow commands and expected outputs, in flavours `rel` and `dbg` (debug runtime), at each processor count: `run BUILD OUT`, `compare A B`. Settings: `EX_FLAVOURS` (`rel dbg`), `EX_PROCS` (`1 4`), `EX_ONLY`, `EX_SRC`, `EX_TLIMIT` (300), `EX_MEM_MB` (4000) |
| `combine.sh` | One table per folder with a column per platform, from any tree of `results.tsv` / `PLATFORM.results.tsv` files; says per cell whether the row matched its expectations |
| `results.sh` | The `results` branch: `commit STAGE [MESSAGE]` puts a folder in the branch's shape (`TOPIC/PLATFORM.md` and its tables, `watch.md`) onto it in one commit, writes its `README.md` again (`./ev index --results`), and moves the branch, without touching the working tree; `show [PATH]`. Locally it moves the local branch; with `EV_RESULTS_REMOTE=origin` (CI) it fetches, commits on the remote's tip and pushes, again when another job pushed first. Settings: `EV_RESULTS_BRANCH` (`results`; a scratch name to try it), `EV_RESULTS_REMOTE`, `EV_RESULTS_TRIES` (5). `./ev results FOLDER...` collects and commits a folder's tables |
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

I used AI coding assistants (large language models) to investigate this, write the scripts, and draft this description.
