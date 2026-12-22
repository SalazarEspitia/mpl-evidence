# make_entangled's recursion and the C stack (issue 269)

**Upstream (MPLLang/mpl):** [issue 269](https://github.com/MPLLang/mpl/issues/269); upstream PR [276](https://github.com/MPLLang/mpl/pull/276), open. **Fork PR (SalazarEspitia/mpl):** [PR 38](https://github.com/SalazarEspitia/mpl/pull/38) (branch `fix-make-entangled-worklist`).

**Run:** `./ev run make-entangled-stack` (or `./run.sh` here). It builds upstream `main` and the fork PR's head if
they aren't built yet, then prints the table below and writes it to `out/results.md`.

**Claim.** With `-detect-entanglement true`, an entangled read makes the runtime pin everything the object reaches
that isn't pinned yet. On upstream `main`, `make_entangled` does that by recursion, one C stack frame per pointer
it follows. A long immutable list that another task reads while it is being built makes the recursion as deep as
the list, and the worker thread's C stack overflows: SIGSEGV on Linux (8 MiB stacks), SIGBUS on macOS, where MPL's
worker threads have 512 KiB stacks. (In this folder's runs on macOS the crash shows as SIGILL: the backtrace
handler every program is linked with, `common/segvbt.c`, can't run on the overflowed stack, and macOS then kills
the program with SIGILL.) The fork PR walks with an explicit stack in `malloc`ed memory, in
`make_entangled` and in the debug runtime's `traverseAndCheck`, and runs right at every size tried.

**How it happens** (lines on upstream `main`, 5677a3830).

- `manage_entangled` (`runtime/gc/decheck.c:461`) calls `make_entangled(s, &ptr, ptr, &mea)` (`:508`) for an
  object that has to be pinned.
- `make_entangled` (`:384`) pins the object, then calls `foreachObjptrInObject` (`:421`) with itself as the
  closure (`:418`): each field leads to a nested call, so a list of n cells is n frames deep.
- The debug runtime's `traverseAndCheck` (`:330`, `:363`) recurses the same way.

The fork PR (seven commits on 5677a3830, head 367c00db7, the last three after 9d284b36d; `runtime/gc/decheck.c` only)
replaces both recursions with an explicit stack, visits an object's fields one at a time with a cursor (so a wide
object doesn't push all its fields at once), and keeps `make_entangled` out of line.

**The programs.**

- `t269.sml` is issue 269's program as Sam Westrick posted it: two concurrent copies of a racy list build
  (`r := i :: !r` from the leaves of a parallel loop over n), so that the lists are read while they grow. The race
  loses updates by design: any two numbers printed are right.
- `t269s.sml` is the same race with a vector payload in each list cell (`t269s MODE N W GRAIN CHURN PATTERN`, see
  its header): the walk then goes through sequences, the fix's cursor branch, which `t269`'s lists never reach. It
  checks every payload it can reach against a fresh copy and prints `ok` when all are intact. Used here with three
  layouts (pointers only; a tuple with non-pointers and two pointers; nested vectors) at N 20000, W 16.

Provenance: `t269.sml` and `.mlb` are `repro/cases/issue269/` of the owner's notes (the same file as
`tests/issue268-269/t269.sml`); `t269s.sml` and `.mlb` are `tests/issue269-wide/` (2026-11-27), unchanged.

**Run.** `./run.sh` compiles each program with `-detect-entanglement true` and runs three parts (`PARTS`):

- `t269`: n 20000, 100000 and 500000, main and the fix alternating, 3 runs per row (`RUNS`), procs 4 (3 on a
  machine with fewer than 4 cores, as the CI's macOS runners);
- `debug`: the fix's debug runtime (`-debug true`) at n 20000, 2 runs;
- `wide`: `t269s` with each of the three layouts, main and the fix alternating, 2 runs per row (`WRUNS`).

**Expected.**

| Row | Linux x86-64 (16 cores, 32 threads) | macOS arm64 |
|---|---|---|
| t269, main, n 20000 | right (5 of 5) | right (20 of 20 at procs 4 and 8) |
| t269, main, n 100000 | right at procs 4 (9 of 10); at procs 16, 0 of 5 | procs 8: 4 of 10 right |
| t269, main, n 500000 | procs 4: 0 of 5 (SIGSEGV) | procs 8: 1 of 10 right |
| t269, fix | all right (every cell, procs 4 and 16, n up to 500000) | all right |
| t269 debug runtime, fix | right (3 of 3 at procs 4, n 20000; 1 of 1 at procs 8, n 100000) | right (5 of 5) |
| wide, main | no overflow (an 8 MiB stack holds it); vvec1 crashes now and then (see below) | about half the runs overflow at procs 4 |
| wide, fix | right, but vvec1 crashes now and then (see below) | all right (51 of 51 over every layout, both patterns, procs 4 and 8) |

**What EXPECT means here** (`manifest.sh`). A finding never fails its CI job. The fix's rows are expected right
in every run. Main's crashes depend on the stack size and on how the race goes, so they are soft expectations:
main at n 500000 should crash at least once on every platform, and the wide rows only on macOS, whose worker
stacks are 512 KiB. A run of main that is right proves nothing either way. The fix's `wide vvec1` row is soft on
Linux only, for the crash below.

**Also seen with the wide test, not part of this finding.** At procs 8 and more, with very wide payloads (W 2000),
main and the fix alike give wrong results or crash (Linux, `repro/out/linux-entangle-wrong/20261127-220752/` of the
notes; macOS, `tests/issue269-wide/NOTE.md`, "Found along the way"). It is a separate, uninvestigated problem. The
rows here stay at procs 4 and W 16, where it was first not seen, but CI on `main` shows it there too, in the
`vvec1` layout on Linux: one run of two crashes (SIGSEGV, in `Chunk_1` or `makeInitialElem`, the concurrent
collector's work list on a garbage header). Results on the `results` branch up to 2026-12-14, 2 runs each:

| row | Linux x86-64 | Linux aarch64 | macOS arm64 |
|---|---|---|---|
| wide vvec1, main | a crash in 8 of 30 results | 0 of 31 | (overflows, as above) |
| wide vvec1, fix | a crash in 5 of 30 | a crash in 6 of 31 | 0 of 29 |
| wide vlist and vtup2, fix | 0 of 30 | 0 of 31 | 0 of 29 |

On x86-64 both builds crash; on aarch64 only the fix has, so far. That difference isn't explained: the crash's
signature is the same on both builds, but these counts can't rule out that the fix's explicit stack changes how
often it shows there.

**Records.** [`records/`](records/): the two Linux runs of `repro/linux-269.sh` (2026-11-27 06:23 and 10:22, WSL2
x86-64, 16 cores / 32 threads), main dc5ddf163 against the fix as it was then (430be9162, then f6aa1b9eb; the PR's
head of that time, 9d284b36d, is the same change rebased onto 5677a3830, whose code is dc5ddf163's outside `docs/`). They also
have parallel-ml-bench's `dedup-entangled` at procs 16 with the same sorted output on both builds.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
