# splitTypes and compareAndSwap (fork PR 10)

**Upstream (MPLLang/mpl):** [issue 179](https://github.com/MPLLang/mpl/issues/179) (closed) reported the crash; upstream PR: none. **Fork PR (SalazarEspitia/mpl):** [PR 10](https://github.com/SalazarEspitia/mpl/pull/10) (branch `fix-splittypes-cas`).

**Run:** `./ev run splittypes-cas` (or `./run.sh` here). It builds upstream `main` and the fork PR's head (a compiler
change: the first build of the fix makes a full compiler), then compiles each program twice on each build and
prints the table.

**Claim.** The SSA passes `splitTypes1` and `splitTypes2` have been off by default since ba59f033c (June 2023)
because the pass "does not yet support primitive polymorphic CAS". With them turned on, upstream `main` fails to
compile most programs that use `compareAndSwap` or `arrayCompareAndSwap`: an SSA type error, or a crash in the pass
(`SplitTypes.transform.conTycon: dummy_0`, the message of issue 179), or one in RemoveUnused afterwards. With the
fork PR, every program tried compiles with the passes on and prints what it prints with them off. The passes stay
off by default; turning them on is not part of the PR.

**How it happens** (`mlton/ssa/split-types.fun` on upstream `main` 5677a3830). SplitTypes' analysis relates the
operands and the result of each heap primitive it models (`Ref_ref`, `Ref_deref`, `Ref_assign`, `Array_update`,
`Array_sub`, `Vector_sub`, ...) to the contents type of the ref or array. `Ref_cas (r, old, new)` and `Array_cas
(a, i, old, new)` aren't among them and fall through to `default ()`, so the pass splits their operands and result
independently, and the rewrite then recomputes the primitive's type arguments from types that no longer agree. The
fork PR (four commits on 5677a3830: 9963bb917 models both CASes, 1e9c8444f the array copies, 4499f4a22 a comment in
`simplify.fun`, 0c0c65234 a CAS whose result is unused) relates them to the contents as for the other primitives.

**The programs** (from the owner's `tests/fork-pr10/cases/`, unchanged; `splittypes-t1` to `t5` are also
`repro/cases/splittypes-t*.sml`):

- `splittypes-t1` (a CAS on a `bool ref`), `t2` (a constructor that reaches the ref only through a CAS), `t3` (a CAS
  result scrutinized by `case`), `t4`, `t5`;
- `ac-*` (`Array_cas`: a constructor, `bool`, `case`, a discarded result, only the expected value used),
  `rc-old-only`, `rc-discard`, `bool-discard`, `cas-int`, `cas-single`.

`fj.sml`, a fork-join program of the same set, fails to compile with the passes on, with the fix as on main (in
the SSA type check of spork, `checkSpork`, and in later passes): a separate limit of the passes, left out here.

**Run.** Each program is compiled on each build with the passes off and with `-enable-pass splitTypes1
-enable-pass splitTypes2`, and each binary is run once. Right: with the passes on it compiles, exits 0 and prints
what the same build prints with them off. A failed compile counts as crashed, with the compiler's error.

**Expected.**

| Row | upstream main | the fix |
|---|---|---|
| passes off | 15 of 15 compile and run | the same |
| passes on | macOS, 5677a3830: 3 of 15 (t4, t5, cas-int); the other 12 fail to compile. Linux, t1-t5 on earlier mains: 2 of 5 (t1 a type error, t2 and t3 the conTycon crash) | 15 of 15, the same output as with the passes off (Linux: t1-t5, 5 of 5) |

MPL's regression suite with the fix gives main's results, with the passes off and on (macOS, at the PR's earlier
head b9ca9c4d1, `tests/fork-pr10/logs/` of the notes; on 0c0c65234 with the passes off, 2026-11-27).

**What EXPECT means here** (`manifest.sh`). Compile-time results, not timing: every expectation is hard (a finding
never fails its CI job either way). Main's count is exact, so the weekly watch notices if upstream changes it.

**Records.** [`records/`](records/): four Linux runs of `repro/verify-prs.sh` (2026-11-16 to 11-18), with the PR's
first versions on the mains of then (ca16e27ea, 194301ef5); none on the current head. These runs are the Linux
evidence for t1-t5 only.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
