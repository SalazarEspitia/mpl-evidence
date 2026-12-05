# common/ v2: what changed from the pack, what was tested, what's left

Written 2026-11-27, on the branch `common-v2` of the local `mpl-evidence` repository. Nothing has been pushed or
published. The repository was started from the fork's `linux-evidence` branch (245d759c3), with its history;
`main` is that branch renamed, and has no remote.

Later (2026-12-04): the folders moved into `findings/` (temporary ones into `tmp/`), and the index moved to
`findings/README.md`; a folder named below as `NAME/` is now `findings/NAME/`. See [`how-it-works.md`](how-it-works.md).

## What changed from the pack

**Builds (`refs.sh`, `build.sh`).**
- A build is a recipe, `SOURCE:COMMIT [+ SOURCE:COMMIT ...]`, merged in order at build time, with the tree of
  the result recorded in `refs.sh` and checked after the merge: a recipe that gives another tree stops the build.
  The pack named single commits of the fork only.
- Commits come by hash from MPLLang/mpl (`up`, merged upstream) or SalazarEspitia/mpl (`fork`). `main`
  (73b576a61) is now fetched from MPLLang/mpl; the other five pack builds are fork commits as before.
- Fetching: depth 1 for a single commit (as the pack); a merge starts at depth 100 (`EV_FETCH_DEPTH`) and
  deepens to 1000, then to the whole history, until every step has a merge base. If a shallow fetch gives a
  tree other than the recorded one, the whole history is fetched and the merge redone before it fails.
  (2026-11-28) Each fetched commit gets a ref, `refs/ev/COMMIT`; git's automatic maintenance is off in the
  cache, and one `build.sh` at a time fetches and merges there (`EV_BUILDS/git.lock`). A `git fetch` starts that
  maintenance in the background, and in a shallow repository it rewrites the `shallow` file, so the next fetch
  died with "shallow file has changed since we read it" (CI run 46127675596, `cf2-ab`). A fetch that still meets
  the error (a maintenance an older `build.sh` started) is tried again, up to three times.
- Merging uses `git merge-tree --write-tree` (git 2.40 or later), so no commit is made and no git identity is
  needed. A step with several merge bases (a criss-cross) after the first is refused rather than guessed.
- The cache is keyed on platform and tree: `.builds/PLATFORM/TREE`. Before fetching, a finished build of the
  recorded tree is found by its folder name, so a cached build needs no network.
- Compiler reuse, from the owner's `repro/build-variant.sh`: when a finished build on the platform (in
  `.builds/PLATFORM/`, or in `EV_REUSE`) has a compiler made from the same `mlton/` tree, it starts from a copy
  and runs only `make runtime` and `make basis-no-check`. Otherwise a full `make`, as upstream's CI.
- The build folder now also keeps `src/regression` and `src/examples` of its tree, for the suite and examples.
- Kept for the pack's workflow: `build.sh NAME OUTDIR`, `ref_commit`, `ref_branch`, and `ev_mpl` finding a
  build of the old layout `.builds/COMMIT`. The workflow itself is unchanged.

**Running (`lib.sh`, `lock.sh`, `footprint.c`).**
- `ev_exec`, the generic run of one program, under `ev_run`: time limit, memory cap killing the whole process
  tree, exit/signal/hung/memory status, and peak memory, exact from `/usr/bin/time` (GNU `-v` on Linux; `-l` on
  macOS, the larger of maximum RSS and peak footprint), else sampled (Linux `/proc` VmHWM; macOS footprint and
  its lifetime peak, from `footprint.c`, now reading `ri_lifetime_max_phys_footprint` too).
- One MPL program at a time: `lock.sh` is the owner's lock, unchanged, taken around each program when `EV_LOCK`
  names a lock folder (unset, empty or `none`: no lock, as on CI; changed after answer 3 below; it first
  defaulted to `.lock` in the repo). Compiles don't take it.
- `runs.tsv` gains two columns (peak MB, exit code) after the pack's four, so the pack's scripts read it as
  before. `EV_KEEP=failed` keeps only the output of runs that weren't right.
- `ev_mpl` names: `MPL_<NAME>` with "-" as "_" (`MPL_F5_DC5D`). A given compiler's tree is checked when its folder
  records one (`.tree`, or a clean worktree as build-variant.sh makes), and the table says whether it matched.

**New.**
- `regsuite.sh`: the regression suite, test by test, as upstream's `bin/regression` runs it, with limits, and a
  compare mode (exit 3 when two runs differ). From `tests/i256-g1/bin/regsuite` and the R/U parts of
  `repro/linux-d0optE.sh` and `repro/linux-f5-268.sh`; see "Differences from the owner's earlier runs" below.
- `examples.sh`: the 13 examples with upstream's examples-workflow commands, release and debug runtimes, at
  each processor count, and a compare mode. From `linux-d0optE.sh` part E and `tests/i256-g1/bin/examples-*`.
- Each folder's `manifest.sh`: `KIND` (guard or finding), the index fields, `BUILDS`, `PLATFORMS`, and `EXPECT`
  lines checked against the table (the owner adopted the layout review's recommendations, 2026-11-27). The
  table gets a "Matches expected" column, and `verdict.txt` a pass/fail; only a guard's hard expectation can
  fail a run.
- The driver `./ev`: `list`, `plan --json` (for a workflow's matrix), `refs`, `build`, `run`, `regsuite`,
  `examples`, `collect` (the results-branch shape), `combine`, `index [--check]` (the README table, generated
  from the manifests).
- `combine.sh` finds the folders from the tables themselves, titles them from their manifests, reads the
  results-branch files too, and marks each cell that matched its expectations.
- Each folder README now opens with its upstream issues, upstream PR and fork PR.

**Differences from the owner's earlier suite runs.** The suite follows upstream's `bin/regression` where the
owner's copies didn't: an `.ok` override (`NAME.arm64.ok`, ...) counts only when `NAME.ok` exists, the target's
names come from `mpl -show path-map`, stdout and stderr are compared together, and `world*` gets `-link-opt
-no-pie` on Linux (skipped on macOS, as upstream). Upstream's `-type-check true` is not passed by default
(`REG_FLAGS`), as in the owner's runs. So counts can differ slightly from the old `results.txt` files; compare
runs made by the same script.

## What was tested, and how

All on macOS arm64 (the owner's machine, 15 cores), with bash 3.2 (`/bin/bash`), each step a light job of the
machine queue (`heavy-run --light`, labels `mpl-gc/ev-*`), MPL programs one at a time under the owner's shared
lock (`EV_LOCK=~/Claude/mpl-gc/repro/out/.lock`). Builds went to `.builds/` in the repo; nothing in
`~/Claude/mpl-gc/variants/` was changed (two of its builds were read: one to copy a compiler from, one as a
`MPL_<NAME>` override).

| Test | How | Result |
|---|---|---|
| Recipe build, network fetch, compiler reuse | `EV_REUSE='.../variants/*/build' common/build.sh f5-dc5d` (dc5ddf163 + fork's 28c4bef9b), fresh `.builds/` | fetched both at depth 100 from MPLLang/mpl and the fork; tree c50b1aa85, as recorded, and the same as the owner's `variants/f5-dc5ddf163` (its HEAD's tree); compiler copied from `variants/cf2up-a` (same `mlton/` tree 781157670); 34 s |
| Deepening | the same with `EV_FETCH_DEPTH=2`, in an empty cache | no merge base at depth 2; deepened to 1000; same tree; built in 35 s |
| Cache hit | the same name again | "already built", nothing fetched |
| Wrong recorded tree | a copy of `refs.sh` with f5-dc5d's tree changed | stops before building: "gives tree c50b1aa85..., but refs.sh records 1111..." (exit 1) |
| Conflicting recipe | fork 7ecbbee07 + fork ce2826308 (the two depth-0 designs) | stops: lists the conflicting paths (exit 1); nothing built |
| Malformed recipe | short commits | refused (exit 2) |
| Recipe without a tree | the f5 recipe given directly | builds, and prints the tree to record |
| Full build of a plain commit | `NO_REUSE=1 JOBS=8 common/build.sh main` (73b576a61, from MPLLang/mpl) | full `gmake`, 446 s, tree 1040ce6d6 |
| Reuse within the repo | `common/build.sh hint` (fork 757d675aa, depth 1) | compiler reused from the `main` build just made (same `mlton/` tree a0cc7369a); 40 s |
| Run helpers | a self-test of `ev_exec` with small shell and Python programs | exit 3; SIGSEGV (rc 139); hung at a 1 s limit; killed over a 100 MB cap (a 400 MB program); peak 314 MB from `time -l` for a 300 MB program, 316 MB sampled without `time`; `EV_CWD`, `EV_ENV` |
| Regression suite, three builds | `REG_TESTS="array int-inf.0 exn-history thread0 gc-collect2 real-str ref-flatten real world1 serialize"`, on f5-dc5d (built), up-dc5d (`MPL_UP_DC5D=variants/pr267-70655249d/...`, tree checked from its worktree: fc31b9846) and main | each: 9 tests, 6 pass, 2 diff (real, thread0: "MLton.Thread.switch unsupported"), serialize skipped; MPL has no world1. The same two DIFFs as in the owner's earlier macOS suite runs. `compare` up-dc5d with f5-dc5d and with main: identical, test by test; against an edited copy: the changed test listed, exit 3 |
| Examples | `EX_ONLY="fib primes ray seam-carve reverb"`, release and debug, procs 1 and 4, on f5-dc5d | 20 of 20 pass (the checksums of ray, seam-carve and reverb included); `compare` with itself: identical |
| A finding end to end | `./ev run write-barrier-depth` (builds `main` if missing; it was there) | debug runtime 3 of 3 stop on the assertion; release with the write 3 SIGSEGV and 2 hung, control 5 of 5 right; 3 of 3 rows match the manifest; status pass |
| A second finding | `RUNS=3 ./ev run heap-placement` (`hint`) | bit 30 clear 3 of 3 right; set 1 of 3 (2 SIGSEGV: CC_filterPinned, ES_foreachSuspect); default 3 of 3; 2 of 2 rows match; peak 132 MB |
| A guard that fails | a throwaway folder with `KIND=guard` and a failing hard `EXPECT` | its row says "no: right=all; soft: crashed=0", the table "the guard fails", `verdict.txt` fail, `./ev run` exit 1 |
| Driver | `./ev list`, `plan`, `plan --json --platform linux-x86_64`, `plan --changed HEAD`, `refs`, `collect` (two folders into a results-branch-shaped folder), `combine` of that, `index`, `index --check` | as described in the README |

The findings' headers give 9252 s and 2768 s: that is mostly waiting for the shared lock behind other sessions'
runs, which the header's time includes.

## Added after the owner's answers (2026-11-27, later)

Commits on `common-v2` after 8482395be, each tested as said; nothing has run on GitHub yet.

- **No lock unless `EV_LOCK` names one** (answer 3; a30c50f83).
- **`ev plan` for the workflows, `ev check`, and where a result came from** (c80f9a984): `--only` (a dispatch's
  folders), `--suite`, the smoke set (`SMOKE=yes`; none marked yet, so a `common/` change runs every folder), each
  build's tree in the JSON (the cache key) and a `suite` flag; `ev check` reads `verdict.txt`; `ev collect` writes
  `PLATFORM.run.txt` (this repo's commit, the date, the CI run).
- **The results branch** (75f7ac8a4): `common/results.sh commit STAGE` puts a folder in the branch's shape
  (`TOPIC/PLATFORM.md` and its tables, `watch.md`) onto `results` in one commit made from a temporary folder and
  index (the working tree is never touched), and writes the branch's `README.md` with `./ev index --results`.
  Locally it moves the local branch; with `EV_RESULTS_REMOTE=origin` it fetches, commits on the remote's tip and
  pushes, and starts again when another job pushed first. `./ev results FOLDER...`. The README index gains a
  column linking each platform's page there.
- **`ev watch`** (4a6fdc7c9): builds upstream main's head (or a given commit), redefines `main` as that commit
  through `EV_REFS_EXTRA` (sourced last by `refs.sh`), runs each `WATCH=yes` folder (`WATCH_ENV` leaves its other
  builds out) and compares with the previous `watch.tsv`: `changed` is yes when a row's match with its
  expectations changed, or a new row doesn't match. `write-barrier-depth` is the first watched folder.
- **The workflows** (9b86f4688, 0ed3cdb62): `platform.yml` (reusable: plan, index check, build, folder, the
  `-type-check true` suite job of answer 1, publish) and `linux-x86_64.yml`, `linux-aarch64.yml`,
  `darwin-arm64.yml` (answer 2's names), replacing the pack's `linux-evidence.yml`; `watch.yml`. Actions are
  pinned to commits (checkout v5.1.0, cache v5.1.0, upload-artifact v6.0.0, download-artifact v6.0.0); only the
  `GITHUB_TOKEN`, with `contents: write` (and `issues: write`) in the two publishing jobs only.
  `common/ci-deps.sh` installs a runner's needs; `./ev suite-collect` makes the suite's page. Then (9e74ee206)
  CI keeps every run's output: `EV_KEEP=failed` deleted the output that folders count lines in afterwards.
- **`stale-suspects/` folded** (answer 4, after the workflows; e79928d5d): `parallel-clear/` and `heap-placement/` are parts
  of it (`PARTS="msvspots parallel placement"`), with rows named by part and one manifest.

**How these were checked (macOS arm64, light jobs of the machine's queue, MPL runs under the shared lock).**

| Check | How | Result |
|---|---|---|
| Workflow files | actionlint is not installed (`brew info actionlint`: 1.7.12 available; not installed without asking); each file parsed with Ruby's YAML; every `run:` block extracted and checked with `bash -n`; no `${{ }}` inside a `run:` (inputs go through `env:`) | all parse; 31 blocks, no syntax error |
| The plan step | its script run locally with jq for both layouts (one job per build and folder; serial), all folders and one, dispatch and push | the matrices as platform.yml reads them (6 builds / 5 folders; one entry each when serial; the suite adds main) |
| Pack and unpack | the build job's pack step and the folder job's unpack step on a copy of the `main` build | one 10 MB `.tgz` per tree; unpacked and found by `ev_mpl` |
| A folder job | its run and verdict steps in a temporary clone, `write-barrier-depth` with `RUNS=1` | 3 of 3 rows as expected; the stage in the branch's shape |
| The suite job | `REG_TESTS="array int-inf.0 real-str" REG_FLAGS="-type-check true"`, then its page step | 3 of 3 pass; `suite-type-check/darwin-arm64.md` |
| Publish | the publish step against a bare repository as `origin`, with the bot's identity | one commit on `results`, its README listing both pages |
| Two jobs publishing at once | two clones committing different folders to one bare remote at the same time | one push refused, made again on the new tip: both on the branch |
| Results on a scratch branch | `EV_RESULTS_BRANCH=scratch-results ./ev results --from ...` in a temporary clone, three times | a first commit without a parent, a second, then "nothing changed"; the working tree untouched; author from the global config |
| The watch | `./ev watch --head 73b576a61 ...` (main, already built), `RUNS=1`; a previous `watch.tsv` made up; then the watch's publish step against the bare remote | `main` redefined (the table's Builds line names the watch); rows, changes and `changed` as designed; `watch.md` and `watch.tsv` committed |
| Change detection | `watch_diff` on made-up tables | a match change is a change; rows added or gone are notes |
| The folded `stale-suspects/` | `RUNS=1 PROCS=2 ./ev run stale-suspects` (built `base` and `weak` with `main`'s compiler, 22-23 s each); then `PARTS=parallel RUNS=1` with every output kept | 22 rows, every run right (one run each; macOS rarely crashes); 10 of 12 rows as expected, the 2 others soft: bit 30 set didn't crash in its one run, and the stale-entries count read 0 because `EV_KEEP=failed` had deleted the outputs it counts (the fix above). With outputs kept: 676,449 stale entries dropped, 8 of 8 rows as expected |

## What's left

- **Run on GitHub**: none of the workflows has run there. What only GitHub can check: the matrix expressions
  and `fromJSON`, the caller-to-reusable permissions, artifact and cache behaviour (including
  `download-artifact` with a pattern that matches nothing, set to continue), the `GITHUB_TOKEN` push to
  `results`, the issue, the arm64 MLton release on `ubuntu-24.04-arm`, the runner images' `ImageOS`, and the
  macOS queue. The first run on `linux-x86_64` is also the tooling's first Linux run (owner, 2026-11-27).
- The arm64 MLton archive is fetched without a checksum unless `MLTON_SHA256` is set; record its hash after the
  first run.
- High-core runs (procs 8-16) on the owner's machines: deferred (owner, 2026-11-27).
- No folder has `SMOKE=yes` yet; a `common/` change runs every folder until the folder count makes that slow.
- The watch runs every guard (a guard is watched unless its manifest says `WATCH=no`; added with the guards,
  2026-11-28) and each finding with `WATCH=yes`.
- `darwin-x86_64.yml` is not written (optional in LAYOUT).
- `--json` output is built by hand in bash; fine for the current fields, but a field with a newline would break
  it.
- A folder's header time includes waiting for the lock; on a busy machine it says little. The per-run times
  don't include it.
- Each wait for the lock prints a "lock: waiting" line; on a shared machine that is one per program.
- Not ported yet from the plan's `common/` list: `pmb.sh` (parallel-ml-bench) and `mlton.sh` (MLton 20241230 for
  reference outputs), and `inputs/`.

## The owner's answers to the open questions (2026-11-27)

All five as recommended:

1. Suite flags: the default stays without `-type-check true` (the owner's earlier choice); a separate CI job runs
   the suite with `REG_FLAGS="-type-check true"` (platform.yml's `suite` job).
2. Platform names: `ev_plat`'s (`linux-x86_64`, `linux-aarch64`, `darwin-arm64`, and `darwin-x86_64` if needed)
   everywhere: manifests, builds, tables, the results branch, workflow file names and inputs.
3. Lock: none on CI; on the owner's machines the shared repro lock through the environment (`EV_LOCK`, set by
   the owner's machines to `repro/out/.lock`); unset means no lock.
4. The three stale-suspects folders fold into one `stale-suspects/` after the workflows, in their own commit.
5. Guards come with the merged-PR folders; the current folders stay findings.
