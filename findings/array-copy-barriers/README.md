# Array.copy of pointers without the barriers (fork PR 60)

**Upstream (MPLLang/mpl):** no issue; upstream PR [315](https://github.com/MPLLang/mpl/pull/315), open. **Fork PR (SalazarEspitia/mpl):** [PR 60](https://github.com/SalazarEspitia/mpl/pull/60) (branch `fix-seqcopy-barrier`).

**Run:** `./ev run array-copy-barriers` (or `./run.sh` here). It builds upstream `main` e356252d5 and the fork PR's head
on it (5e5780335) if they aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** `Array.copy`, `ArraySlice.copy`, `Array.copyVec` and `ArraySlice.copyVec` of 5 or more elements store
pointers with no write barrier. A task that copies pointers to its own fresh objects into an array its parent made
leaves them unpinned and unremembered, so its next local collections move or free what the parent's array points to.
An ordinary parallel program crashes that way on `main`, with default settings.

**How it happens** (upstream `main` e356252d5).

- From 5 elements on, the basis calls the copy primitive (`basis-library/arrays-and-vectors/sequence0.sml:203-213`;
  below 5, an `Array.updateUnsafe` per element, which has the barriers).
- The compiler turns the primitive into a call to `GC_sequenceCopy` (`mlton/backend/ssa2-to-rssa.fun:1510`), which is
  a `memmove` (`runtime/gc/sequence.c:77-90`).

With fork PR 60, `GC_sequenceCopy` copies an element with pointers one pointer at a time: the read barrier if the
source is a suspect, the write barrier, then the store. Elements without pointers keep the `memmove`.

**The programs.**

- `fmtblocks.sml`: formats 1,000,000 lines of text, block by block in a parallel loop, into one output array, with an
  `ArraySlice.copy` per block (mode `slice`), then checks every line. Nothing in it forces a collection. Mode
  `update` stores the same lines with an `Array.update` each, through the write barrier: the control.
- `array-copy-par.sml` and `.ok`: the fork PR's regression test, from `regression/` at 5e5780335. A child copies 500
  fresh lists into its parent's array with each of `Array.copy`, `ArraySlice.copy` and `Array.copyVec`, 20 rounds each;
  then copies from a suspect array, and overlapping copies.
- `cost.sml`: the time per element of a copy and of the same `Array.update` loop. Run only with `PARTS=cost`.

**Expected** (3 runs per row):

| | main e356252d5 | the fix (fork PR 60) |
|---|---|---|
| `fmtblocks slice`, procs 4 | crashes in the first round, in every run | right |
| `fmtblocks update`, procs 4 | right | not run |
| `array-copy-par`, procs 1 and 4 | crashes in every run | right: the `.ok`'s output |

On macOS arm64 (2026-12-22, Apple M5 Max, a shared machine; [records/](records/)): `main` crashed in 9 of 9 runs of the
copying programs (SIGSEGV, SIGBUS) and was right in 3 of 3 with `update`; the fix was right in 9 of 9.
On Linux x86-64 and arm64 (GitHub's runners, 2026-12-08, one run each; [records/](records/)) `array-copy-par` aborted on
`main` and was right with the fix; `fmtblocks` has not run on Linux yet.

**What the fix costs.** `Array.copy` of pointers now takes what an `Array.update` per element takes. From
`cost.sml` (1,000,000 elements, procs 1, quiet machines, `main` 5a90702f0 and the fix on it), ns per element:

| Case | macOS arm64, `main` | the fix | `Array.update` loop | Linux x86-64, `main` | the fix | `Array.update` loop |
|---|---|---|---|---|---|---|
| top-level heap | 0.11 | 5.00-5.34 | 4.99-5.22 | 0.12-0.14 | 6.00 | 5.78 |
| a child, its own arrays | 0.11 | 2.69-2.76 | 2.93-3.04 | 0.12-0.14 | 3.54 | 3.26 |
| a child, from its parent's array | 0.11-0.12 | 5.22-5.39 | 4.94-5.00 | 0.12-0.14 | 4.89 | 4.67 |
| a child, into its parent's array | crashes or wrong | 8.87-9.15 | 8.66-9.24 | crashes or wrong | 16.21 | 15.92 |

Copies of ints are unchanged. (macOS: Apple M5 Max, the range of three runs. Linux: WSL2, AMD Ryzen AI Max+ 395, medians
of 10 runs.) CI doesn't check timing.

**Not here** (in upstream PR 315): the whole regression suite and the examples on the fix (the same as `main` but for the
new test), parallel-ml-bench on Linux, and the debug runtime.

**Settings:** `PARTS` (`program test`; `cost`), `SIDES` (`main fix`), `RUNS` (3), `ROUNDS` (3), `NLINES` (1000000) and
`BLOCK` (1000) for `fmtblocks`, `PROCS` (4; 3 under 4 cores), `MAIN_BUILD` (`up-e356`; the weekly watch sets `main`),
`MPL_UP_E356` and `MPL_SEQCOPY` for compilers already built, `COPY_TLIMIT` (seconds before a run counts as hung, 120).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
