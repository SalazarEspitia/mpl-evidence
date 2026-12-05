# IntInf results larger than a block (upstream PR 247)

**Upstream (MPLLang/mpl):** [PR 247](https://github.com/MPLLang/mpl/pull/247) (merged 2026-11-24 UTC, merge
commit [`9418c55ce`](https://github.com/MPLLang/mpl/commit/9418c55cef7de2c49b7564070497b65cfc14cf08)); for
[issue 126](https://github.com/MPLLang/mpl/issues/126). **Fork PR (SalazarEspitia/mpl):**
[PR 12](https://github.com/SalazarEspitia/mpl/pull/12) (branch `fix-large-intinf-results-rt`, the runtime-only
version that went upstream as PR 247; closed); [PR 3](https://github.com/SalazarEspitia/mpl/pull/3) was the first
version (compiler and runtime; closed, superseded), its Linux runs in `records/` as `history-*`. **Kind:** guard.

**Run:** `./ev run intinf-large-results` (or `./run.sh` here). It builds the three compilers below if they aren't
built yet, runs the programs on each and prints the table; it fails if a hard expectation of `manifest.sh` doesn't
hold. The weekly watch runs only the `main` side, on upstream main's head (`SIDES=main`).

**What the fix guarantees.** An IntInf result larger than a heap block (16 KB on macOS arm64, 4 KB on most Linux
machines) doesn't share its chunk with the objects allocated after it, so storing those objects, and anything else
that looks up their chunk, works. Before the PR, programs that compute such results and then allocate and store
small objects crashed (segfault on Linux, bus error on macOS).

**How it happens.** An IntInf primitive's limit check asks for a bound on its result computed at run time, which
can exceed a block; `GC_collect` then extends the thread into a chunk of several blocks, and the result goes at
its start. Before the PR the thread went on allocating in that chunk, past its first block, and `HM_getChunkOf`
(which finds an object's chunk from its block, so works only in a chunk's first block) went wrong for those
objects: the write barrier's lookup on a store crashed. PR 247 (`runtime/gc/int-inf.c`, the same lines at the
merge commit and on main 5677a3830) tests inline whether a result may be in such a chunk
(`mayBeInOversizedChunk`, `:169`), and if so closes the chunk once the result is in place
(`leaveOversizedChunk`, `:175`): the thread goes on in the chunk before it or in a fresh one, a small result is
moved out and the chunk freed. `GC_collect` (`garbage-collection.c`) drops its assertion that a request fits in a
block and puts the current chunk where `leaveOversizedChunk` looks for it; `enter()` (`enter_leave.c:49`) asserts
on the debug runtime that the mutator never comes back in a chunk larger than a block; `heap.h` names the
compiler's limit for one statically sized check.

**The builds** (`common/refs.sh`), each a commit of upstream main:

| Side | Build | Commit | What it is |
|---|---|---|---|
| before | `up-6384` | `6384f3815` | upstream main just before the merge (PR 246's merge commit) |
| after | `up-9418` | `9418c55ce` | PR 247's merge commit |
| main | `main` | `5677a3830` (the watch: upstream main's head) | upstream main |

**The programs**, 3 runs per row (`RUNS`):

- `intinf-store.sml`: 5000! cubed (about 20 KB) each round, then 64 boxed lists stored into an array and checked;
  `intinf-store 200` at procs 1.
- `intinf-par.sml`: 5000!, its square and cube, their decimal strings (up to 49 KB) and a quotient, in both branches
  of a `ForkJoin.par`, checked against identities and against values computed at start-up; `intinf-par 10` at
  procs 4 (3 under 4 cores).
- `intinf-bitops.sml`: `notb`, `andb`, `orb`, `xorb` on operands up to 20,000 limbs, checked against arithmetic
  identities; right before the PR too: it checks that the fix keeps them right (fork PR 3's first version didn't).
- `top-shift.sml`: `1 << 200000` (25 KB) as the program's first allocation, right after the scheduler boots, then
  stores and more large results at the top level and in a par; at procs 1 and 4. Right before the PR too: an edge
  case for the fix.
- Part `static`: `bigvec-seq.sml` on the debug runtime, one run per side: a vector literal of 3,000 non-constant
  elements, one statically sized allocation of about 23 KB, larger than a block. PR 247 is about requests whose
  size is known only at run time and leaves this one as it was (the PR's "Not fixed"); on the debug runtime an
  assertion stops it on every build, `GC_collect`'s before the PR and `enter()`'s new one after. These rows are soft:
  they show the catch, and whether the vector is larger than a block depends on the block size.

Provenance: `repro/cases/intinf-store.sml`, `intinf-par.sml`, `intinf-bitops.sml` (case `intinf` of
`repro/run.sh`), `repro/cases/linux-1120/top-shift.sml` and `bigvec-seq.sml` (`repro/linux-review.sh`), with their
`.mlb`, of the owner's notes, unchanged.

**Expected.** Hard (the guard fails otherwise): on `after` and `main`, every run of intinf-store, intinf-par,
intinf-bitops and top-shift right. Soft (a record of the bug): on `before`, intinf-store and intinf-par crash; and
bigvec-seq's debug run stops on an assertion on every side.

| Row | Linux x86-64 | macOS arm64 |
|---|---|---|
| intinf-store, intinf-par, before | segfault (1 of 3 programs right: bitops; on the main of the time) | bus error, 0 of 3 each (v-247 on ddb5b5c08, and this folder's first run) |
| intinf-bitops, top-shift, before | right | right (3 of 3; 6 of 6) |
| every program, after / main | right (release; on the debug runtime too, PR 247's head, the slow ones with a 100 ms heartbeat) | right |
| bigvec-seq, debug runtime | before: `GC_collect`'s assertion; with the PR: `enter()`'s | the same |

**What was tested when.** On Linux: `repro/verify-prs.sh 3` with the runtime-only branch, `repro/linux-checks.sh`,
`repro/linux-review.sh` and `repro/linux-debug-heartbeat.sh` (PR 247's head e121f6954, release and debug,
2026-11-18 to 11-21), with the timing runs of `repro/time-p3rt.sh` (`records/`). On macOS:
`tests/pr-verify/v-247.zsh` (PR 247's head merged onto ddb5b5c08, without PR 246, 2026-11-27: the 15 commits
build, suite and examples as main's, main 0 of 3 on store and par, the PR and the current main 3 of 3).
The PR's timing table (`tests/pr247-timing/` of the notes) is a timed run on the owner's machine; it goes with the
timed tables of a later step. This folder's pair is the as-merged one, run first on macOS arm64 on 2026-11-28; CI's
tables are on the results branch.

---

I used AI coding assistants (large language models) to help build this guard and write this text. I've verified it myself and reviewed it.
