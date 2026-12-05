# rb-fastpath/records

The CI runs behind the folder's "Expected" column and fork PR 58's Testing, made on temporary branches of this
repository (`tmp-rbfast`, 2026-12-02 UTC; `tmp-rbacq`, 2026-12-05 UTC) on GitHub's runners (4 cores on Linux, 3 on
macOS), each table as CI wrote it, with its runs where it has any. Those branches ran earlier versions of this
folder's parts, in temporary folders, with three differences:

- **the fix is named by its earlier commits.** `acq` is fix-rb-fastpath-acquire faf05bc08 (the primitive, its C
  code generator case and the fast path; the native code generators stop on it), `acq2` is d0eca883a (faf05bc08 plus
  the native code generators' cases). The branch was then rewritten into two commits that each build; its head
  d5ba2d9c3 (this folder's `rbf`) has d0eca883a's tree apart from comment lines in `ssa2-to-rssa.fun` (`git diff
  d0eca883a d5ba2d9c3`), so the compiled code is the same. `p52acq` and `f57b5acq` merged faf05bc08;
- **the row names differ** (`acq` for `fix`; `287, release: p52acq` for `issue 287's program: p52+fix`); the
  "skips per run" rows of the witness tables show "not run" in their last column only because a glob of the
  temporary manifest matched them;
- **the temporary branches had folders this one doesn't**: the hardware litmus test (`hw` rows, aarch64 only, in
  the 2026-12-02 table), the compare-and-swap test on fork PR 57 + fork PR 5 (`lostcas` rows in the `287` tables),
  and MLton's regression suite with MPL's examples (`suite`). They are kept here as records; this folder doesn't
  rerun them.

Each temporary run's conclusion on GitHub is "failure" only because of its README index job, which fails on a
temporary branch by design; every folder job passed.

| File | What |
|---|---|
| `linux-x86_64-2026-12-02-ci-main.md`, `.runs.tsv` | [run 46806829513](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46806829513) (branch `tmp-rbfast` 7df49852b, folder `rb-fastpath-tmp`), main ad125186b only: rbmp's fast path header first at `-O1` and `-O2` (GCC 15.2); the witness skipped 1,206, 1,447 and 1,128 times per 10^6 rounds, all confirmed |
| `linux-aarch64-2026-12-02-ci-main.md`, `.runs.tsv` | [run 46806833328](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/46806833328), the same on aarch64 (GCC 13.3): field first at `-O1`, the field load not found at `-O2` (an `ldp`, which that classifier didn't know); the witness 0 skips in 3 runs; the hardware litmus test: MPL's writer (`ldsetal`, then `str`) 0 bad outcomes with every reader, the plain-store writer 81 to 797,156 |
| `linux-x86_64-2026-12-05-ci-witness.md`, `.runs.tsv` | [run 47457426575](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47457426575) (`tmp-rbacq` 3f61fcbf2, folder `rbacq-tmp`): main header first, `acq` field first (`mov`) at `-O1` and `-O2`; the witness main 6,428, 6,944, 6,267, 6,041, 6,516 skips per 10^6 rounds, `acq` 0 in 5 runs |
| `linux-aarch64-2026-12-05-ci-witness.md`, `.runs.tsv` | [run 47457429295](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47457429295): main field first with `ldr` at `-O1` (an `ldp` at `-O2`), `acq` field first with `ldar`; the witness 0 skips on both, 5 runs each |
| `linux-x86_64-2026-12-05-ci-vibe.md`, `.runs.tsv` | [run 47459047202](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47459047202) (`tmp-rbacq` ecec6f34f): `-codegen vibe-amd64`, no `ldar` (a plain `mov`) on either build; the witness 0 skips on main and `acq2`, 5 runs each |
| `linux-aarch64-2026-12-05-ci-vibe.md`, `.runs.tsv` | [run 47459049813](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47459049813): `-codegen vibe-arm64`, 0 `ldar` in rbmp on main, 159 on `acq2`; the witness 0 skips on both, 5 runs each |
| `linux-x86_64-2026-12-05-ci-287.md`, `.runs.tsv` | [run 47457540950](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47457540950) (`tmp-rbacq` 3f61fcbf2, folder `rbacq287-tmp`): issue 287's program on fork PR 52 wrong in 2 of 8 runs at procs 4 and 2 of 8 at procs 8, with faf05bc08 merged in 0 of 16; the compare-and-swap test on fork PR 57 + fork PR 5 refused swaps in 5 of 6 runs (9 rounds), with faf05bc08 in 0 of 6 |
| `linux-aarch64-2026-12-05-ci-287.md`, `.runs.tsv` | [run 47457543943](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47457543943): the same on aarch64, every run right on every build |
| `linux-x86_64-2026-12-05-ci-suite.md`, `.runs.tsv` | run 47457540950, folder `sacq-tmp`: MLton's regression suite (`-type-check true`) identical on main and `acq` test by test; MPL's 13 examples 52 of 52 on each (release and debug runtimes, procs 1 and 4), identical run by run |
| `linux-aarch64-2026-12-05-ci-suite.md`, `.runs.tsv` | run 47457543943, the same on aarch64 |
| `linux-x86_64-2026-12-05-ci-scan-1.md` | [run 47466567665](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47466567665) (`tmp-rbacq` 896ab2353, folder `rbscan-tmp`), the scan's first pass: three parallel-ml-bench programs failed to compile with GCC 15 (no `-Wno-error=incompatible-pointer-types` yet, upstream issue 283), and the checker, which then looked only within a block on x86-64, left 175 (GCC) and 5 (clang) fast paths of `acq2` as HEADER_FIRST |
| `linux-x86_64-2026-12-05-ci-scan-2.md` | [run 47468652304](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47468652304) (e91e92861): with the flag and with the checker following every path into a block (FIELD_FIRST_PATHS), 1 HEADER_FIRST left per compiler on `acq2`, both in `pml-quickhull`, read by hand: field first, the object kept in a callee-saved register across the slow path's call. The checker in this folder (`tmp-rbacq` b74fb856c) follows paths through calls by the System V ABI and classifies both as field first; it was rerun on that run's kept disassembly, not on CI, before this folder |
| `linux-aarch64-2026-12-05-ci-scan.md` | [run 47466569665](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47466569665) (896ab2353; the later checker changes are for x86-64 only): main unordered in every fast path with each compiler; `acq2` 0 unordered with GCC 13.3, clang 18.1 and `vibe-arm64` |
| `darwin-arm64-2026-12-05-ci-scan.md` | [run 47466571709](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47466571709) (896ab2353, `macos-latest`): main with Apple clang 21 7,647 header first and 2,473 plain of 10,120 found, `vibe-arm64` every fast path plain; `acq2` 0 unordered with both |
