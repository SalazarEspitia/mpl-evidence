# A compare-and-swap on a real ref doesn't compile with the C codegen

**Upstream (MPLLang/mpl):** PR [295](https://github.com/MPLLang/mpl/pull/295) (merged 2026-12-07, 3c6935eb2) (no issue). **Fork PR
(SalazarEspitia/mpl):** [PR 53](https://github.com/SalazarEspitia/mpl/pull/53) (branch `fix-realref-cas`, the review
copy).

**Run:** `./ev run realref-cas` (or `./run.sh` here). It builds upstream `main` ad125186b, fork PR 53's head
1c608c498 (three commits on ad125186b: the fix, its regression test, a README paragraph), and that head merged with
fork PR 47's head de7013cb7, if they aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** `MLton.Parallel.compareAndSwap` on a `real ref` or a `Real32.real ref` doesn't compile with the C codegen
(the default) on upstream `main`, with any C compiler tried: `RefR64_cas` and `RefR32_cas` (`include/c-chunk.h`) are
macros that call `__sync_val_compare_and_swap` on a `Real64*` or a `Real32*`, and GCC and clang reject a
floating-point operand there. It is a compile error, not wrong code. With the fix (the two macros become functions
that do the compare-and-swap on the bits, through a `Word64*` or a `Word32*`, as the real-array forms already do) the
programs compile and print their expected output.

**The programs**, each checked against its `.ok`, compiled once per build with MPL's default C compiler (a failed
compile is the row's result, with the CAS functions named in the compiler's errors), then run `RUNS` times at procs
`PROCS`:
- `realref`, `realref32`: one compare-and-swap on a real ref, a `Real32.real` ref.
- `real-ref-cas`: the fix's regression test (success, failure, `0.0` against `~0.0`), the same as
  `regression/real-ref-cas.sml` on the branch.
- `realrefpar`: 4,000 parallel compare-and-swap loops adding 1.0 into a real ref and a `Real32.real` ref; the sums
  must be 4,000.
- `realcas`: the real-array compare-and-swap, which this fix doesn't change: without fork PR 47 (upstream PR
  [284](https://github.com/MPLLang/mpl/pull/284)) it fails to compile with GCC 14 and later.

Only atomicity and the join are relied on: no order between tasks, and no identity of immutable values (the swapped
values are reals, compared by value).

**Expected:**

| GitHub's Linux runners (2026-12-02, on the fix's 7c1ac8f8f, the same code) | x86-64 (GCC 15.2) | aarch64 (GCC 13.3) |
|---|---|---|
| the four real-ref programs, `main` | compile fails (1 to 14 errors, `__sync_val_compare_and_swap` on a real pointer) | the same |
| the four real-ref programs, the fix, and the fix with PR 47 | right, 3 of 3 each | right, 3 of 3 each |
| `realcas`, `main` and the fix | compile fails (`ArrayR64_cas`, `ArrayR32_cas`: PR 47's case) | right (a warning with GCC 13) |
| `realcas`, the fix with PR 47 | right | right |

The owner's Mac (2026-12-02): `main` fails to compile the four real-ref programs with Apple clang 21, clang 22 and
GCC 16; the fix and the fix with PR 47, 15 of 15 runs right each.

**Not here** (in fork PR 53): the design choice it flags (a real compare-and-swap compares bits, as the real-array
form and the vibe codegens already do: `~0.0` and `0.0` don't match, a NaN matches its own bits), the README note on
checking the result by bits rather than `Real.==`, and MLton's regression suite and MPL's examples on the fix.

**Settings:** `RUNS` (3), `PROCS` (4), `PROGS`, `SIDES` ("ad12 rr rr47"), `MPL_AD12`, `MPL_RR` and `MPL_RR47`
(existing compilers), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
