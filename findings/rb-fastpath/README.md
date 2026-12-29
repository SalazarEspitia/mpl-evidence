# The read barrier's fast path: the suspect-bit test can come before the field load

**Upstream (MPLLang/mpl):** no issue or PR yet (it is to go up as a PR only). Related to
[issue 287](https://github.com/MPLLang/mpl/issues/287): fork PR 52 closes that issue's window inside the barrier and
lists this fast path as what it leaves open. **Fork PR (SalazarEspitia/mpl):**
[PR 58](https://github.com/SalazarEspitia/mpl/pull/58) (branch `fix-rb-fastpath-acquire`: 986770e0d adds the
primitive, d5ba2d9c3 uses it in the fast path; upstream `main` 41dbc1ad9 is merged in since 2026-12-21).

**Run:** `./ev run rb-fastpath` (or `./run.sh` here). It builds upstream `main` 41dbc1ad9, fork PR 58's head
1ee3820ec, fork PR 52's head 16033e420 and the two merged, if they aren't built yet, then prints the table and writes
it to `out/results.md`. Until 2026-12-21 it ran `main` ad125186b, d5ba2d9c3 and 26ac51fac.

**Claim.** When a task reads a pointer from a ref or an array (`!r`, `Array.sub` on pointers) with entanglement
detection on, the default, the compiled code inlines a fast path that loads the field, then the header of `r`, and
skips the read barrier when `r`'s suspect bit is clear. The two are plain loads, so nothing keeps the header load
after the field load: GCC 15 and 16 move the field load after the header test, and an arm64 processor may carry out
two plain loads in either order. A reader can then see a newly stored down-pointer with the old header and keep it
without the barrier, so no collection knows the reader holds it. Fork PR 58 loads the field with an acquire load:
the witness then never skips the barrier, and in 37 compiled programs the checker finds no fast path that reads
the header first or loads the field with a plain load (what the checker shows, and what it doesn't, is under "The
scan" below).

**How it happens** (code of upstream `main` ad125186b; fork PR 58's "Problem"):

- **The reader** (`mlton/backend/ssa2-to-rssa.fun:1986-2001`, `:2038-2039`): a `Select` marked `readBarrier`
  (`Ref_deref`, `Array_sub`) with a pointer result becomes `optRead`, a plain `Bind` of the field, then a plain load
  of `r`'s header masked with `0x40000000` and shifted, then a branch: bit clear, continue with the loaded value; bit
  set, call `GC_readBarrier`. In the generated C: `T(P, 1) = O(Objptr, T(P, 0), 0);` then
  `Word64_andb (O(Word64, T(P, 0), -8), 0x40000000ull)`.
- **The writer** (`ssa2-to-rssa.fun:1209-1215`): the compiled store of the field runs after the `GC_writeBarrier`
  call returns. The barrier (`runtime/gc/assign.c:189-211`) pins the stored object `PIN_DOWN`, remembers it, then
  `ES_add (r)`, whose `mark_suspect` is a `__sync_fetch_and_or` on `r`'s header (`entanglement-suspects.c:8`).
- **The slow path** is ordered already: `Assignable_readBarrier` reloads the field with an acquire load before it
  looks at the header (`assign.c:44-48`).

With the header load first, an ordinary interleaving is enough: the reader loads the header (bit clear), the writer
sets the bit and stores the field, the reader loads the field. With the field load first but plain, an arm64
processor can still satisfy the header load first. x86-64 keeps loads in order, so there only the compiler's order
matters.

**The fix** (fork PR 58): a primitive `CPointer_loadObjptrAcquire` (in C, `__atomic_load_n (field,
__ATOMIC_ACQUIRE)`; `ldar` in `vibe-arm64`; a plain `mov` in `vibe-amd64`), used for the fast path's field load.
The header test, the branch and the slow path are unchanged.

## The parts

| part | program | what it shows |
|---|---|---|
| `compile` | `rbmp.sml` (a writer storing fresh list cells into a shared ref while a sibling reads it; not run) | in the reader's loop, the order of the field load and the header access in the object code, at MPL's `-O1` and at `-O2`, with this machine's C compiler (`objdump -d -l`, the C lines of the two loads, `classify` in `run.sh`); per copy of the loop `field first`, `header first` or `one load (ldp)`, with the instruction |
| `witness` | `rbrepro.sml wit 200 5000` (10^6 rounds per run, procs 2) | under a task at depth 1 or more, a writer stores a fresh array into a fresh ref (a down-pointer) while a stolen reader spins on `!r`, once per round; a round is a **skip** when the read that returned the new array didn't move the runtime's entanglement count while a later read of the same ref did (`MPL.GC.numberEntanglements`, a sum of counters that only grow, so another processor can hide a skip but never invent one). A run with a skip is `wrong` |
| `vibe` | the witness with `-codegen vibe-amd64` (x86-64) or `vibe-arm64` (arm64), and `rbmp`'s generated assembly | the native code generators: whether the fast path's field load is an `ldar`, and the witness on both builds |
| `scan` | 37 programs: MPL's 13 examples (the build's `src/examples`) and 24 parallel-ml-bench programs (commit 342bfd3bc, mpllib 6cfabda8f), compiled with `-detect-entanglement true -keep g -keep o` | every fast path in the object code (every test of header bit 30, which the compiler emits only there), classified by `check_fastpath.py` (its header has the classes): unordered = header first or one `ldp`, and on arm64 a plain field load first. The totals are checked against the fast paths counted in the generated C. With this machine's cc, clang (Linux, when installed) and the native code generator. Compiles only |
| `287` | issue 287's program (`../src-acq/srcacq.mlb`, `arr 10 5000 700 1000 1 8 0 0`), procs 4 and 8 | fork PR 52 closes issue 287's window; on x86-64 some of its runs stay wrong because of this fast path (they were right with `-cc-opt -fno-tree-sink`: `../src-acq/`); with fork PR 58 merged in, every run is right |

| build | what |
|---|---|
| `main` (`up-41db`) | upstream `main` 41dbc1ad9 |
| `fix` (`rbf-1ee3`) | fork PR 58's head 1ee3820ec (that `main` merged in) |
| `p52` (`p52-1603`) | fork PR 52's head 16033e420 (`fix-src-acq-window`, on that `main`) |
| `p52+fix` (`p52rbf-1603`) | 16033e420 with 1ee3820ec merged in |

With GCC 14 or later as the C compiler (Linux x86-64's runner has GCC 15), `rbrepro`, `srcacq` and three of the
parallel-ml-bench programs don't compile without `-cc-opt -Wno-error=incompatible-pointer-types`
([issue 283](https://github.com/MPLLang/mpl/issues/283): GCC 14 rejects a pointer compare-and-swap in `c-chunk.h`).
The script passes it to every C compile; it changes nothing in the read path.

## Expected

From the CI runs in `records/` (GitHub's runners) and the owner's Mac (Apple M5 Pro). The CI runs used the fix's
earlier commits faf05bc08 (C) and d0eca883a (native code generators, the scan), whose code is d5ba2d9c3's
(`records/README.md`).

| | `main` | the fix |
|---|---|---|
| `rbmp`'s fast path, Linux x86-64 (GCC 15.2) | header first at `-O1` and `-O2`, both copies (`testb $0x40,-0x5(%r14)` before `mov (%r14),%rax`) | field first (`mov`) |
| the same, Linux aarch64 (GCC 13.3) | `-O1`: field first, plain `ldr`; `-O2`: one `ldp` (both words in one instruction) | field first, `ldar` |
| the same, macOS (Apple clang, the owner's Mac) | field first, plain `ldr` (in the witness's loop clang puts the header first) | field first, `ldapr` |
| witness, Linux x86-64 | a skip in every run: 1,206, 1,447, 1,128 per 10^6 rounds (2026-12-02), 6,428, 6,944, 6,267, 6,041, 6,516 (2026-12-05); every skip confirmed | 0 in 5 runs |
| witness, Linux aarch64 | 0 in 8 runs | 0 in 5 runs |
| witness, macOS (the owner's Mac, procs 2, 4, 8) | 306 in 30 runs with Apple clang (1-22 per run), 2,036 with GCC 16; on CI see below | 0 in 30 runs with each |
| witness, `vibe-amd64` (Linux) and `vibe-arm64` (Linux; the owner's Mac) | 0 in 5 runs each (field first; on arm64 a plain `ldr`); 0 in 30 runs on the Mac; a skip in 5 of 5 on GitHub's macOS runner (below) | 0 (`ldar` in all 159 fast paths of `rbmp` on arm64) |
| scan, Linux x86-64 | GCC 15.2: 10,324 of 10,332 header first; clang 21.1: 8,455 of 10,119 found; `vibe-amd64`: 0 (field first). The CI table has 10,326 and 8,462: its checker was this one but for calls, which this one follows by the ABI (rerun on that run's disassembly) | 0 unordered with each; the second check (below): every fast path has its own object's load first |
| scan, Linux aarch64 | every fast path unordered: GCC 13.3 and `vibe-arm64` a plain field load first, clang 18.1 9,187 header first | 0 unordered with each, by the first checker only (218 ACQ_FIRST_UNMATCHED with GCC 13.3, 6 with clang 18.1; below) |
| scan, macOS arm64 (CI) | Apple clang 21: 7,647 header first, 2,473 plain of 10,120 found; `vibe-arm64` every fast path plain | 0 unordered with each, by the first checker only (8 ACQ_FIRST_UNMATCHED with Apple clang; below) |
| issue 287's program, Linux x86-64 | on `p52`: wrong in 2 of 8 runs at procs 4 and 2 of 8 at procs 8; 2026-12-28, 3 of 8 and 4 of 8 | on `p52+fix`: 16 of 16 right, both times |
| issue 287's program, Linux aarch64 | on `p52`: 16 of 16 right | 16 of 16 right |

Why the rows differ:
- **x86-64:** the hardware keeps loads in order, so `main`'s skips there are GCC's order alone (its `-ftree-sink`
  moves the field load into the branch that uses it, at MPL's default `-O1`). Why the rate differed about fivefold
  between the two days (different runner machines) wasn't examined.
- **Linux aarch64:** GCC 13 keeps the field load first, so a skip needs the processor to satisfy the two plain loads
  out of order. No witness run on a runner showed one, and the hardware litmus test of 2026-12-02 (`records/`) gave 0
  bad outcomes on a runner core with MPL's writer (an atomic read-modify-write on the header, then the store). The
  hardware route on arm64 rests on that litmus test on an Apple M5 Pro (12,530 to 42,441 bad outcomes per 10.24
  million trials with a plain field load, 0 with `ldar` or `ldapr`) and on herd7's Arm model: it depends on the
  core. So `main`'s aarch64 witness row is expected right, and its scan rows unordered.
- **macOS:** with MPL's default Apple clang, the skip rounds on the owner's Mac read no bad value; damage (a reader
  reading reused memory in 14 of 67 skip rounds) was seen only with GCC 16 as the C compiler, on a build that also
  had fixes for issues 287 and 281 (whose failures otherwise end the runs first). On GitHub's
  macOS runner (2026-12-28) `main` skipped in every witness run, 14,093 to 34,953 per 10^6 rounds with Apple clang
  and 7,470 to 20,356 with `vibe-arm64`, whose fast path has the field first with a plain `ldr`: there the processor
  reorders the two loads. The fix skipped in none.
- **The scan:** "found" can be below the fast paths counted in the C where clang merged or removed whole fast paths.
  On arm64 a few of the fix's fast paths fall in the checker's class ACQ_FIRST_UNMATCHED (an acquire load comes first
  on every path into the header test, but the object pointer came from another block); they are not counted as
  unordered. For those the checker shows only that some acquire load comes before the header load, not that it is
  this fast path's own field; and where it does match, it accepts an earlier load of any field of the same object
  (or any slot of the same array). So "0 unordered" means no fast path in the checker's unordered classes, not
  that each one was shown to load its own field first. A second, tighter check (the owner's notes, not in this
  folder) counts one acquire load for each header load along every path into it on arm64, and on x86-64 refuses a
  load that an earlier fast path on the same object already answers for. With the fix it passes on the six builds
  whose disassembly was kept: on the owner's Mac (Apple M5 Pro) all 10,337 header loads pair with GCC 16 (its 222
  ACQ_FIRST_UNMATCHED included), all 10,326 with Apple clang and all 10,337 with `vibe-arm64`; on Linux x86-64 every
  fast path has its own object's load first with GCC 15.2, clang 21.1 and `vibe-amd64` (CI's kept disassembly).
  The Linux aarch64 builds and the macOS runner's were not rechecked, since this folder doesn't keep their
  disassembly: their 218, 6 and 8 rest on the first checker. Nothing suggests a compiler moved an acquire load
  below a later load, which is the failure these cases could hide.

The manifest holds the fix to every row: no skip, `rbmp` field first with an acquire load (`mov` on x86-64), 0
unordered fast paths (the first checker's classes), every compile succeeding, issue 287's program right on `p52+fix`. It holds `main` on Linux
x86-64 to a skip in the witness and the header first in `rbmp` (hard: every run so far; it rests on the runner's
GCC 15), and every platform's `main` scan to some unordered fast paths; the rest of `main`'s rows, and `p52`'s, are
soft.

## Not here

In fork PR 58's Testing, not rerun by this folder: herd7 (now 30 tests, in [`proofs/rb-fastpath-herd7/`](../../proofs/rb-fastpath-herd7/)) and an earlier GenMC model; the hardware litmus
test on the Apple M5 Pro (its Linux aarch64 run is in `records/`); the damage runs with GCC 16 on macOS; the
compare-and-swap test on fork PR 57 + fork PR 5 (refused swaps in 5 of 6 x86-64 runs, 0 of 6 with the fix:
`records/linux-x86_64-2026-12-05-ci-287.md`); MLton's regression suite and MPL's examples (the same as `main` on
both Linux runners: `records/*-ci-suite.md`). Not run anywhere: the witness and the suite with the debug runtime, and
the cost in time (parallel-ml-bench timed runs are under way).

Open, as in fork PR 58: the writer's field store is still plain, so under the C11 model the pair is still a data
race (a release on the writer's side would make it formally clean; whether to add one is a question for the
maintainers); the fast path tests bit 30 without the header's valid bit; an explicit `-align 4` on arm64 is untested.

**Settings:** `PARTS` (`compile witness vibe scan 287`), `RUNS` (witness runs per build, 5), `PROCS` (2),
`WIT_ARGS` (`wit 200 5000`), `SRUNS` (issue 287's runs per row, 8), `JOBS` (scan compiles at once), `PROGS`, `CGS`
(`c clang vibe`), `EX_SRC`, and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
