# Write barrier: an unpin depth deeper than the writing thread

**Upstream (MPLLang/mpl):** [issue 270](https://github.com/MPLLang/mpl/issues/270); upstream PR: not yet. **Fork PR (SalazarEspitia/mpl):** [PR 50](https://github.com/SalazarEspitia/mpl/pull/50), the fix: its runs against `main` are in [`write-barrier-depth-fix/`](../write-barrier-depth-fix/).

**Claim.** On upstream `main`, when a task stores a pointer to an older object into a mutable object that a
concurrent task allocated, the write barrier can pin the older object with an unpin depth deeper than the
writing thread itself, and adds a suspect entry at that depth of the writer's heap chain. The debug runtime
stops on an assertion. The release runtime creates a heap deeper than the thread, and the program later
crashes or hangs.

**Status.** Reproduced on macOS arm64, then on Linux x86-64 under gdb (2026-11-26 and 27, the owner's machine;
`records/`); not yet reviewed by anyone else. The debug runtime's stack shows the path to the assertion. Why the
release runtime then loses work is narrowed down by the lost-work variants below; the last step of that is
inferred from the code.

**Run:** `./ev run write-barrier-depth` (or `./run.sh` here).

**How it happens** (lines on upstream `main`, 5677a3830; the same on 73b576a61, the build of this folder's first
runs).

1. `assign.c:217`: in the barrier's entangled branch (`src` is ordered for the writer, `dst` is not), it calls
   `manage_entangled(s, src, HM_getChunkOf(dstp)->decheckState)`. The "reader" it passes is the label of
   `dst`'s chunk, the task that allocated `dst`, not the writer.
2. `decheck.c:484`: `unpinDepth = lcaHeapDepth(reader, allocator)`, computed from two labels, neither of them
   the writing task's.
3. `decheck.c:286-288`: for two labels with equal paths, `lcaHeapDepth` returns `tree_depth + 1`, the depth of
   that task itself.
4. `make_entangled` takes the heap at that depth, `HM_HH_getHeapAtDepth(s, getThreadCurrent(s), unpinDepth)`
   (`decheck.c:449`, called from `manage_entangled`, `:508`): the debug runtime's stack on Linux shows this call,
   not the one at `:516` that issue 270 names.
   `hierarchical-heap.c:572` asserts `depth <= thread->currentDepth`. Without assertions, if there is no heap
   at that depth it makes one and links it in as the chain's head (`:590-592`), deeper than the thread.

(The comments inside the two programs give the lines of an earlier `main`, ddb5b5c08: one less in
`hierarchical-heap.c`.)

**The programs.** Both arrange the same schedule (every `par` is given time to be promoted):

```
root --par--> E (depth 2)
  phase 1:  E --par--> . --par--> A (depth 4)  allocates X; after the joins X is at depth 2
  phase 2:  E --par--> . --par--> T (depth 4)  allocates D and publishes it in a ref of E
                 \--> W (depth 3, stolen)      reads D from the ref, then does  D[0] := X
```

X's and D's labels have the same path, so the depth comes out as 4; W is at depth 3.

- `wb217.sml` stops there. With `-debug-runtime true` it fails the assertion.
- `wb217b.sml` goes on: E builds a list and forks; one side reads the list again and again, the other
  allocates. `wb217b write` does W's store; `wb217b nowrite` is the same program without it.

**Why the release runtime loses work** (the owner's `tests/wb270-hang/`, 2026-11-27; notes
`wb-entangled-unpin-depth.md` sections 8-9.1). After W's join, E's thread is at depth 2 with its chain's head heap at
depth 3. The variants in `lostwork/` keep phases 1-2 of `wb217b` as they are (`lostwork/common.sml`) and replace
phase 3 by a single fork:

- `forkleftgc`: the left branch allocates (it spins 1.5 s with `Time.now`), so its processor does local
  collections; the right branch only counts. The join never comes: the program hangs (or crashes).
- `forkrightgc`: the same with the branches swapped. Right.
- `forkpure`: neither branch allocates. Right.

So the work is lost only when the fork's **left** branch collects between the spawn and the join. The mechanism,
inferred from the code and not shown by a run: at a promoted fork, `doSpawn` allocates the join point (the right
side's thread slot, its result, `incounter = ref 2`; `basis-library/schedulers/spork/Scheduler.sml:598-600`) before
`HH.setDepth (thread, depth + 1)` (`:637`). With E's head heap already at depth 3, these cells go there
(`HM_HH_extend` adds a level only when the head is shallower than the thread, `hierarchical-heap.c:627`). After the
fork, depth 3 is the left branch's own level, so its local collection copies the join point and frees the old copy
that the stolen right side still uses; each side then decrements a different counter, and neither reaches zero.

**Run.** `./run.sh` builds the programs with upstream `main`, then runs `wb217` (debug runtime) 3 times, `wb217b
nowrite` and `write` (release) 5 times each, with a 60 s limit, and the three lost-work variants 3 times each
(`LRUNS`) with a 20 s limit (`LW_TLIMIT`; a right run takes 0.5-2 s), all at 4 processors.

**Expected.**

| | macOS arm64 | Linux x86-64 (under gdb) |
|---|---|---|
| `wb217`, debug runtime | every run: `Assertion failed: (depth <= thread->currentDepth)`, `hierarchical-heap.c:572` | the same (2 of 2), the stack through `make_entangled` |
| `wb217b nowrite`, release | right, 5 of 5 | right, 3 of 3 |
| `wb217b write`, release | SIGSEGV, 5 of 5 (on another build: some runs hang instead) | 8 of 8 hung, every processor in the scheduler's idle loop |
| `forkleftgc`, release | 13 of 13 not right (12 hung, 1 SIGSEGV) | 5 of 5 hung |
| `forkrightgc`, release | right, 13 of 13 | right, 3 of 3 |
| `forkpure`, release | right, 13 of 13 | right, 3 of 3 |

**What EXPECT means here** (`manifest.sh`). A finding never fails its CI job. The controls are expected right in
every run. The debug runtime's assertion and `wb217b write`'s failure need W to be stolen while T runs, and so far
that happened in every run on both platforms; they stay hard expectations, as in this folder's first version.
`forkleftgc` has failed in all 18 runs so far too, but is new here, so its failure is a soft expectation until CI
has run it.

The schedule needs W to be stolen while T runs. A run where that didn't happen prints a timeout and proves
nothing; the script counts those.

**Records.** [`records/`](records/): the two Linux runs under gdb (WSL2 x86-64, 16 cores / 32 threads, main
dc5ddf163): `repro/linux-wb270.sh` (2026-11-26: the release hangs and the debug stack) and `repro/linux-wb270b.sh`
(2026-11-27: the lost-work split, its controls, and the measurement-only probe build `wb270-probe` 12c12cca9, which
is not pushed and so not run here).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
