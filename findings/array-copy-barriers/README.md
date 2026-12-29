# Array.copy of pointers without the barriers (fork PR 60)

**Upstream (MPLLang/mpl):** no issue; upstream PR [315](https://github.com/MPLLang/mpl/pull/315), open. **Fork PR (SalazarEspitia/mpl):** [PR 60](https://github.com/SalazarEspitia/mpl/pull/60) (branch `fix-seqcopy-barrier`).

**Run:** `./ev run array-copy-barriers` (or `./run.sh` here). It builds upstream `main` 45d66a4e0 and the fork PR's head
on it (5f2400600) if they aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** `Array.copy`, `ArraySlice.copy`, `Array.copyVec` and `ArraySlice.copyVec` of 5 or more elements store
pointers with no write barrier. A task that copies pointers to its own fresh objects into an array its parent made
leaves them unpinned and unremembered, so its next local collections move or free what the parent's array points to.
An ordinary parallel program fails that way on `main`, with default settings, nearly always with a crash.

**How it happens** (upstream `main` 45d66a4e0).

- From 5 elements on, the basis calls the copy primitive (`basis-library/arrays-and-vectors/sequence0.sml:203-213`;
  below 5, an `Array.updateUnsafe` per element, which has the barriers).
- The compiler turns the primitive into a call to `GC_sequenceCopy` (`mlton/backend/ssa2-to-rssa.fun:1510`), which is
  a `memmove` (`runtime/gc/sequence.c:77-90`).

**The fix.** With fork PR 60 (5f2400600), the basis uses its loop of `Array.updateUnsafe` at every length when the
elements have pointers, which is known at compile time. Elements without pointers keep the `memmove`. Until 2026-12-28 the
PR held a first version (5e5780335) that went through the barriers inside `GC_sequenceCopy`, in the runtime. The loop
replaced it on the maintainer's advice: compiled code gets the barriers the normal way, and heartbeats are handled during
a copy.

**The programs.**

- `fmtblocks.sml`: formats 1,000,000 lines of text, block by block in a parallel loop, into one output array, with an
  `ArraySlice.copy` per block (mode `slice`), then checks every line. Nothing in it forces a collection. Mode
  `update` stores the same lines with an `Array.update` each, through the write barrier: the control.
- `array-copy-par.sml` and `.ok`: the regression test of the PR's first version, from `regression/` at 5e5780335 (the PR no
  longer adds it). A child copies 500 fresh lists into its parent's array with each of `Array.copy`, `ArraySlice.copy` and
  `Array.copyVec`, 20 rounds each; then copies from a suspect array, and overlapping copies.
- `cost.sml`: the time per element of a copy and of the same `Array.update` loop. Run only with `PARTS=cost`.

**Expected** (3 runs per row):

| | main 45d66a4e0 | the fix (fork PR 60) |
|---|---|---|
| `fmtblocks slice`, procs 4 | fails in the first round, in every run | right |
| `fmtblocks update`, procs 4 | right | not run |
| `array-copy-par`, procs 1 and 4 | crashes in every run | right: the `.ok`'s output |

On macOS arm64 (2026-12-28, Apple M5 Max, a shared machine; [`records/macos-2026-12-28.md`](records/macos-2026-12-28.md)): `main` crashed in 9 of 9
runs of the copying programs and was right in 3 of 3 with `update`; the fix was right in 9 of 9.
In longer runs of the two copying programs on 2026-12-27 and 28 ([`records/loop-2026-12-28.md`](records/loop-2026-12-28.md)), `main` was right in none of
38 runs on each of two Linux x86-64 machines and one aarch64, and none of 26 on macOS arm64; the fix was right in all of them.

**What the fix costs.** A copy of pointers now takes what an `Array.update` per element takes. From `cost.sml`
(1,000,000 elements, procs 1, a quiet machine: Linux x86-64 under WSL2, AMD Ryzen AI Max+ 395; medians of 10 runs, 2026-12-28), ns per
element:

| Case | `main` | the first version | the fix | `Array.update` loop |
|---|---|---|---|---|
| `Array.copy`, top-level heap | 0.11 | 6.22 | 6.13 | 5.96 |
| `Array.copy`, a child's own arrays | 0.12 | 3.59 | 3.38 | 3.39 |
| `Array.copy`, from the parent's array | 0.14 | 5.06 | 4.38 | 4.37 |
| `Array.copy`, into the parent's array | fails | 17.27 | 16.80 | 16.39 |
| `Array.vector`, top-level heap | 1.22 | 6.79 | 6.45 | |

Copies of elements without pointers are unchanged. On macOS arm64 the fix was between 11% faster and 17% slower than the first version. CI
doesn't check timing.

**Not here** (in upstream PR 315): the whole regression suite and the examples on the fix (the same as `main`),
parallel-ml-bench on Linux, and heartbeats during a copy.

**Settings:** `PARTS` (`program test`; `cost`), `SIDES` (`main fix`), `RUNS` (3), `ROUNDS` (3), `NLINES` (1000000) and
`BLOCK` (1000) for `fmtblocks`, `PROCS` (4; 3 under 4 cores), `MAIN_BUILD` (`up-45d6`; the weekly watch sets `main`),
`MPL_UP_45D6` and `MPL_SEQLOOP` for compilers already built, `COPY_TLIMIT` (seconds before a run counts as hung, 120).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
