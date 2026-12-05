# The GC_state passed, not looked up (upstream PRs 263-266)

**Upstream (MPLLang/mpl):** four PRs for [issue 256](https://github.com/MPLLang/mpl/issues/256) (the owner's
comment there offered them), all merged 2026-11-25 UTC, in this order:
[PR 265](https://github.com/MPLLang/mpl/pull/265) (group 4, merge commit
[`5d04f4f8f`](https://github.com/MPLLang/mpl/commit/5d04f4f8f4cb40d84791ed707feceb6728643e1d)),
[PR 266](https://github.com/MPLLang/mpl/pull/266) (group 4, the parallel functions,
[`b15d33857`](https://github.com/MPLLang/mpl/commit/b15d3385714cb6c196045ba49558dc505a6a7354)),
[PR 263](https://github.com/MPLLang/mpl/pull/263) (group 1,
[`1db6cf8d8`](https://github.com/MPLLang/mpl/commit/1db6cf8d87ed38270fd40bdb8bd905a1fa8b5f9a)) and
[PR 264](https://github.com/MPLLang/mpl/pull/264) (groups 2 and 3,
[`73b576a61`](https://github.com/MPLLang/mpl/commit/73b576a619fb7ac725c56622e3b0cb3012a168d2)).
**Fork PRs (SalazarEspitia/mpl):** [14](https://github.com/SalazarEspitia/mpl/pull/14) (`pass-gcstate-group1`),
[15](https://github.com/SalazarEspitia/mpl/pull/15) (`-group2`), [16](https://github.com/SalazarEspitia/mpl/pull/16)
(`-group4`), [17](https://github.com/SalazarEspitia/mpl/pull/17) (`-group4-parallel`), merged. **Kind:** guard.

**Run:** `./ev run pass-gcstate` (or `./run.sh` here). It builds the three compilers below if they aren't built
yet, runs the test and the examples on each and prints the table; it fails if a hard expectation of `manifest.sh`
doesn't hold. The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** Nothing a program can see changes: the four PRs are a refactoring, so the guard is
that the merged runtime behaves as the one before. The runtime functions issue 256 lists (`HM_HH_updateValues`,
`HM_HHC_collectLocal`, the remembered set's, the `Parallel_*` functions called from the basis, ...) take the
`GC_state` from their caller instead of looking it up with `pthread_getspecific(gcstate_key)`; the functions
called from SML get it through the basis's existing `GCState.t` argument. In `runtime/gc` the lookups go from 20
at `bd820dc40` to 6 at `73b576a61` (5 on main 5677a3830; counted with `git grep`). 36 files change, 32 of them in
`runtime/gc`.

**The builds** (`common/refs.sh`), each a commit of upstream main. The four merges are consecutive, so one span
covers them:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-bd82` | `bd820dc40` | upstream main just before PR 265's merge (PR 262's merge commit) |
| after | `up-73b5` | `73b576a61` | PR 264's merge commit, the last of the four |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The tests.**

- Part `lock`: `test_parallel_lock.sml`, the targeted test of the independent review of the four PRs: in two
  `ForkJoin.parfor` phases it checks `MLton.Parallel.numberOfProcessors` and `processorNumber`, the
  `MLton.Parallel.Deprecated` lock under contention (32 tasks of 2,000 increments: 64,000), and parallel writes of
  new strings into refs of an older array (down-pointers, the remembered set). Compiled three ways (opt; dbg with
  `-debug true -debug-runtime true`; nodetect with `-detect-entanglement false`), at procs 1 and 4 (3 under 4
  cores), 2 runs per row. Provenance: `tests/pr256-review/test_parallel_lock.sml` and `.mlb` of the owner's notes
  (the review's workspace, kept there), unchanged.
- Part `examples`: MPL's 13 examples with upstream's examples workflow's commands and expected outputs
  (`common/examples.sh`), release and debug runtimes, procs 1 and 4, on each side, and before against after run by
  run.
- Part `suite` (not in the default: about 15-30 minutes a build): MLton's regression suite on before and after,
  compared test by test (`common/regsuite.sh pair`). CI's suite job runs it on main.

**Expected.** Hard (the guard fails otherwise): on `after` and `main`, the lock test right in every row and the
examples 52 of 52; the examples (and the suite, when run) identical before and after. Soft: `before` right too (the
reference).

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| parallel lock | not run on Linux | 3 of 3 in each flavour at procs 1, 4 and 20, on ddb5b5c08 and with the four merged onto it (2026-11-23) |
| examples | 13 of 13 release and debug, procs 1 and 4, all four merged onto ddb5b5c08; each group built alone with no new warning (2026-11-22; group heads before their last updates) | 13 of 13 in each flavour and count |
| suite | not in these records | as main's, test by test (`verify.zsh`, the four merged onto ddb5b5c08) |

**What was tested when.** Before the merges, on the fork branches (`tests/pr256-verify/verify.zsh` of the notes,
52 of 52 checks: every commit builds with no new warning, the suite as main's, the examples, the lock test) on
macOS, and `repro/linux-next.sh` part G256 and `repro/linux-catchup-a.sh` on Linux, 2026-11-22 and 11-23
(`records/`). This folder's span is the as-merged one, run first on macOS arm64 on 2026-11-28; CI's tables are on
the results branch.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
