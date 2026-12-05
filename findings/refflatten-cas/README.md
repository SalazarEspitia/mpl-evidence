# refFlatten and compareAndSwap (issue 268)

**Upstream (MPLLang/mpl):** [issue 268](https://github.com/MPLLang/mpl/issues/268); upstream PR [280](https://github.com/MPLLang/mpl/pull/280), merged 2026-12-01 (ad125186b; issue 268 closed) (the fork PR's two commits on main 300aaf276). **Fork PR (SalazarEspitia/mpl):** [PR 37](https://github.com/SalazarEspitia/mpl/pull/37) (branch `fix-refflatten-cas-unify`).

**Run:** `./ev run refflatten-cas` (or `./run.sh` here). It builds upstream `main` and the fork PR's head (a
compiler change: the first build of the fix makes a full compiler), then compiles and runs each program and prints
the table.

**Claim.** A `compareAndSwap` on a ref whose contents are themselves a ref (issue 268's program: `val r = ref (ref
0)`, then a CAS on `r` and a read of the inner ref) makes upstream `main`'s compiler fail its SSA2 type check
after the refFlatten pass. Close variants fail the same way, and so does `Array_cas` on an `int ref ref array`.
The issue's own proposal (`dontFlatten` on the CAS's three arguments) leaves some of them failing. Fork PR 37
makes refFlatten treat both CASes as DeepFlatten does, tying the expected and new values to the contents. Every
program then compiles and prints what it prints with `-disable-pass refFlatten`.

**How it happens** (lines on upstream `main`, 5677a3830, in `mlton/ssa/ref-flatten.fun`). `Ref_cas` (`:493-496`)
keeps only the ref itself unflattened, and `Array_cas` (`:441-449`) only its expected and new values. Neither
relates those values to the contents, and both return a fresh value (`result ()`, `:432`). So the inner ref can be
flattened into the outer one, which makes `r` and `!r` the same object, or the new value's fields can be laid out
differently from the contents'. The lowering (`ssa2-to-rssa.fun:1406`, `:1453`) is right only if neither happens.
The fork PR (two commits on 5677a3830: 110e106e3 changes `ref-flatten.fun`, 4a0c75018 adds the regression test)
applies DeepFlatten's rule (`deep-flatten.fun:721-729`).

**The programs** (copied unchanged; provenance in brackets).

- `t268.sml`: issue 268's program [the notes' `repro/cases/issue268/`, the same as `tests/issue268-269/t268.sml`].
- `t268b.sml` ... `t268l.sml`: eleven variants (an expected value not read from the ref, refs three levels deep, a
  ref holding a tuple with a ref, `Array_cas`, ...), and `t268all.sml` with all of them and its `.ok`
  [`repro/cases/issue268/`, the same as `tests/issue268-269/v268/`].
- `ref-flatten-cas.sml` and `.ok`: the fork PR's regression test [`regression/` at 4a0c75018].

**Run.** Each program is compiled with the basis and MLton's library, then run once, three ways: upstream main
with `-disable-pass refFlatten` (the reference output), upstream main, and the fix. Right: it compiles, exits 0 and
prints the reference output (the regression test: its `.ok`). A failed compile counts as crashed, with the
compiler's error.

**Expected** (the same on Linux x86-64 and macOS arm64, 2026-11-27):

| Row | upstream main | the fix |
|---|---|---|
| issue 268's program | compile fails: `TypeError (SSA2)` | prints 0, as with refFlatten off |
| the 11 variants and t268all | 2 right (t268d, t268h); 10 fail to compile, `TypeError (SSA2)` | 12 of 12 as with refFlatten off |
| regression test `ref-flatten-cas` | compile fails | prints its `.ok` |

**What EXPECT means here** (`manifest.sh`). These are compile-time results and don't depend on timing, so every
expectation is hard (a finding's job still never fails on them): the reference compiles and runs, main fails as in
the table, the fix is right everywhere.

**Not here.** MPL's regression suite with the fix (the same results as main's, plus `ref-flatten-cas` passing, on
Linux and macOS) takes about an hour; its Linux results are in the records, and `./ev regsuite pair` runs it. The
check that the fix leaves refFlatten's output unchanged on 252 of 253 programs is in the owner's notes
(`tests/issue268-269/up/`).

**Records.** [`records/`](records/): the Linux run of `repro/linux-f5-268.sh` parts R and U (2026-11-27 10:53,
WSL2 x86-64, 16 cores / 32 threads), main dc5ddf163 against the fix at 3d5f7bdd2 (the same change before its rebase
onto 5677a3830): the table above, and the regression suite of both builds with their difference.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
