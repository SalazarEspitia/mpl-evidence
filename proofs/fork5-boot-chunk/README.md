# `proofs/fork5-boot-chunk/`: the boot thread's depth-0 chunk (fork PR 5, upstream PR 297), a Rocq model

After the scheduler boots, the original thread is at depth 1 but keeps bump-allocating in its depth-0 chunk, in
the root heap that nothing collects, until something moves it; a top-level ref then keeps every value stored into
it ([`../../findings/boot-depth0-chunk/`](../../findings/boot-depth0-chunk/), related to upstream issue 115).
Fork PR 5 ([SalazarEspitia/mpl PR 5](https://github.com/SalazarEspitia/mpl/pull/5), branch
`fix-boot-depth0-chunk`, a0d46dd85; upstream PR 297) moves a thread off a depth-0 chunk when it first resumes at
depth 1 or deeper (Fix 1, in `switch-thread.c`), and keeps a local collection from resuming a thread at depth 1
or deeper in the root heap's chunk (Fix 2, in `hierarchical-heap-collection.c`).

**The PR has changed since.** After the upstream reviews of 2026-12-07 and 12-09, its head (2ce571770) calls
`HH.forceLeftHeap` in the scheduler right after the boot's `setDepth`, and leaves `switch-thread.c` and
`hierarchical-heap-collection.c` as on `main`. This model is of a0d46dd85 and wasn't redone for the head.

This folder is a Rocq model of the threads, chunks and objects around the boot, of `main`'s steps, and of five
additions a design may make to them; fork PR 5 is two of the five. It is a model of the design, not of the C code:
the link to the code is the table in "The model against the code". Code lines are upstream MPLLang/mpl `main` at
ad125186b unless they name a0d46dd85 (the branch merges onto ad125186b without conflict). No MPL program was built
or run for this folder; the measurements are in the finding above.

Marks: **[V]** a theorem built here, or a code line read at those commits; **[I]** inferred.

The folder has two parts that must be read apart:

1. **What the Rocq model proves** (50 statements, below). These are theorems.
2. **The comparison with other designs** (section "The design comparison: an argument"). Of the sixteen designs,
   four are in the model as designs and three more as one computed run each; the conclusion that none of the
   fifteen alternatives is asymptotically better is **argued, not proved**.

## 1. What the Rocq model proves [V]

50 statements, all closed under the global context, and `rocqchk` lists no axiom: 31 theorems and 19 runs by
computation (`vm_compute`). Every theorem holds of the states reachable from `init` by the model's steps; five
of them hold of every state or step, which is stronger (`fix_moves_nothing`, `fix_keeps_chunk_depths`,
`step_is_main_then_fixup`, `pr5_fixup_shape`, `settled_forever`).

- **Every design** (`main`'s steps plus any of the five additions): threads and chunks stay well formed
  (`reach_TW`), objects too (`reach_OW`); a root-heap object never moves and is never freed (`root_object_fixed`);
  an object born at depth 1 or deeper is never in a depth-0 chunk (`deep_object_stays_deep`); a design's addition
  moves no object and changes no existing chunk's depth (`fix_moves_nothing`, `fix_keeps_chunk_depths`); every
  step is `main`'s step followed by the design's addition (`step_is_main_then_fixup`); a thread out of its window
  at depth 1 or deeper stays so (`settled_forever`); a thread leaves depth 0 at most once (`reach_WI`).
- **Fix 2**: a thread at depth 1 or deeper with a depth-0 current chunk is in its *window* (from the `setDepth`
  that takes it off depth 0 until it first gets a chunk at depth 1 or deeper) (`reach_NoExp`); what a thread
  allocates at depth 1 or deeper outside its window is born at depth 1 or deeper (`reach_BornDeep`) and is never
  an object the barriers' depth-0 test skips (`post_window_object_barriered`, `skip_only_root_born`,
  `skipped_object_fixed`, `post_window_object_never_root`).
- **Fix 1**: the window ends at the thread's next resume (`resume_settles`; with Fix 2, `resume_off_depth0`).
- **Counts** (the cost in the model): one test per switch and one per collection, at most one added extend per
  collection (`pr5_tests`); the window-ending extend fires at most once per thread and a thread leaves at most
  one depth-0 chunk behind (`once_per_thread`); PR 5's addition to a step is nothing or one extend
  (`pr5_fixup_shape`).
- **The designs that are in the model** (A', C, D below): `setDepth` extending leaves no window (`sdx_no_window`,
  `sdx_never_exposed`, `sdx_all_deep`), which on the boot as it is puts `amOriginal` at depth 1 (`run_sdx_std`);
  the leaf-heap test is PR 5's test on runs with no join inside a window (`leaf_equiv`) and misses otherwise
  (`run_leaf_merge`, where PR 5 does not: `run_pr5_merge`); `Thread.copy` extending ends the window at the copy
  (`copy_settles`); designs without a switch-time test add nothing to a switch (`no_switch_test`).
- **Runs** (`Sanity.v`): the boot under each design, the chunk-fill corner (`run_pr5_fill`, `run_main_fill`:
  if the original thread's chunk fills between `setDepth` and `amOriginal`'s allocation, `amOriginal` is at
  depth 1 on `main` and with PR 5 alike), Fix 2's case (`run_fix1_collect`, `run_pr5_collect`,
  `run_main_collect`), a scheduler thread's window (`run_pr5_sched`, `run_main_sched`), and a run through every
  kind of step (`run_all_labels`).

What this says about fork PR 5, and what it doesn't:

- A thread at depth 1 or deeper has a depth-0 current chunk only in its window, which ends at its next resume
  and never reopens; no object moves [V].
- **Scheduler threads** allocate at depth 0 while at depth 1 until their first resume, idle collection or chunk
  fill, as on `main` (`run_pr5_sched`) [V]. "After the boot no thread at depth 1 or deeper allocates in a depth-0
  chunk" is true for each thread only from the end of its window.
- The barriers' depth-0 skip never applies to an object allocated outside a window [V]; whether the barriers
  handle every object correctly is not modelled (no pointers, see below).
- Work and span: the counts are theorems about the model; that MPL's work and span bounds keep their form follows
  from "a constant per switch and per collection" [I], not from a model of the scheduler's costs.

### The model's hypotheses

| Theorem | Needs (beyond reachability) |
|---|---|
| `reach_TW`, `reach_OW`, `root_object_fixed`, `depth0_and_window_objects_root`, `deep_object_stays_deep`, `settled_forever`, `fix_moves_nothing`, `fix_keeps_chunk_depths`, `step_is_main_then_fixup`, `reach_CI`, `reach_WI` | nothing: every design |
| `reach_NoExp`, `reach_BornDeep`, `post_window_object_never_root`, `skip_only_root_born`, `post_window_object_barriered`, `skipped_object_fixed` | Fix 2 |
| `resume_settles` | Fix 1 |
| `resume_off_depth0` | Fix 1 and Fix 2 |
| `reach_KI`, `once_per_thread`, `depth0_thread_untouched` | Fix 2, or neither Fix 1 nor `cpx` (so `main` too) |
| `pr5_tests`, `pr5_fixup_shape` | the design is PR 5 |
| `no_switch_test` | neither Fix 1 nor the leaf-heap test |
| `sdx_no_window`; `sdx_never_exposed`, `sdx_all_deep` | `sdx`; `sdx` and Fix 2 |
| `leaf_equiv`, `reach_nm_WL` | runs in which no thread joins (`LMerge`) while in its window |
| `copy_settles` | `cpx` |

### What the model assumes from the code

Each is a reading of the code at ad125186b ([V] as a reading) or an argument ([I]):

- `HM_HH_extend` gives a chunk at the thread's depth (`hierarchical-heap.c:616-669`) [V].
- Local collections don't touch depth 0 (`hierarchical-heap-collection.c:266`) [V]; concurrent collections don't
  either, being registered at depth 1 or deeper [I].
- A heap's depth changes only between values of 1 or more (joins, `promoteChunks`); the one change from 0 is a new
  task thread's heap before it runs, folded into the thread's creation [I].
- A thread's depth never returns to 0. The signal handler thread's does (`handler.c:384`); the model treats the
  handler as running as the thread whose heap it entered [I].
- After a collection the current chunk is a chunk at depth 1 or deeper or the thread's last root-heap chunk
  (`hierarchical-heap-collection.c:843-855`) [I].
- Every resume goes through `GC_switchToThread` [V].
- The boot is `Scheduler.sml`'s order around `:1410-1440`, with nothing else allocating in between [I].
- `splitHeapForCC`, the large-sequence path and `IntInf`'s chunk restore leave the thread in a chunk at depth 1 or
  deeper when it was in one (see the table of `currentChunk` writes) [I].

### What the model leaves out

- Pointers, the entanglement checker's state, pins, remembered sets and suspects. So "the barriers' skip doesn't
  apply to this object" is proved, not "the barriers handle it correctly".
- When collections are triggered and what they free: `LMove` and `LFree` may act on any object in a heap at depth
  1 or deeper, at any time.
- The heap hierarchy beyond depths: no ancestor chains, no ownership.
- Processors: a thread is running or not; any running thread may step.
- Sizes: chunks never fill by themselves; `LExtend` may happen at any time. The space claim "at most one block
  per thread left behind" counts chunks in the model; the block size is [I].
- Timing: no constant was measured.

## 2. The design comparison: an argument

The written comparison is in the author's private notes (not published). It lists sixteen designs: PR 5 (A) and
fifteen others (A', B, B', C, C+R, A+R, D, E, F, G, H, I, J, K, L), some from PR 5's own list of options and some
new. Its conclusions, with what backs each:

| Claim | Status |
|---|---|
| Every design adds O(1) per thread switch and per collection, and leaves at most a block per thread; so none of the fifteen is asymptotically better than PR 5 | **argued [I]**. The counts are theorems only for the designs in the model; the lower bound (a block can't be shared by two heaps, so the leftover can't be smaller) is an argument from `new-object.c:26-44` |
| Some designs add nothing at a thread switch (B, the old scheduler call; C and C+R, `setDepth` extending; D, `Thread.copy` extending), and A' keeps the test but reads one field instead of walking the chunk's union-find chain | `no_switch_test`, `leaf_equiv` [V] for the designs in the model; that the saving doesn't matter is [I] (no timing) |
| C alone, on the boot as it is, puts `amOriginal` (and what the scheduler thread's stack copy refers to) at depth 1 | `run_sdx_std` [V, one run of the boot]; that this matters in practice [I] |
| A+R (one line of the scheduler moved) removes the chunk-fill corner, which is on `main` today | `run_pr5_reorder_fill` [V]; that the move is safe and the corner harmless [I] (not built, not run) |
| PR 5 is the only design here that needs no basis change, covers every thread and every scheduler, and depends on no fact about the boot's order | [I], from the designs' descriptions; Fix 2 is needed by every design (`run_fix1_collect` [V]) |

**Which designs are in the model.** The model's five flags are `fix1`, `fix1leaf`, `fix2`, `sdx` and `cpx`
(`Model.v`, `Design`). They give A (PR 5: `fix1` and `fix2`), A' (`fix1leaf` and `fix2`), C (`sdx`) and D (`cpx`)
as designs, B as a run (`run_basis`: Fix 2 with the boot making the old scheduler call), and A+R and C+R as runs
on a reordered boot (`run_pr5_reorder`, `run_sdx_reorder`). The other nine (B', E, F, G, H, I, J, K, L) are not in
the model: they are compared by reading the code. So the comparison covers four designs by theorems over all
reachable states (A, A', C, D), three by one computed run each (B `run_basis`, A+R `run_pr5_reorder`, C+R
`run_sdx_reorder`), and the other nine by argument.

## The model against the code

Lines are at ad125186b unless they name a0d46dd85.

| Model | Code |
|---|---|
| `dep` | `thread->currentDepth` (`runtime/gc/thread.h`) |
| `chk`, `cd` | `thread->currentChunk`; `HM_HH_getDepth(HM_getLevelHead(chunk))` (`chunk.c:509-519`) |
| `leaf` | `HM_HH_getDepth(thread->hierarchicalHeap)` |
| `init` | `initWorld` (`init-world.c:157-185`): one thread at depth 0 with one depth-0 heap |
| `LAlloc t` | the mutator's bump allocation in `currentChunk`; `newObject` (`new-object.c:24-52`); `Thread.copyCurrent`'s thread and stack copy, made by `newThread` in the caller's chunk (`copy-thread.c:81-108`, `new-object.c:97-111`) |
| `LSetDepth t d`, from depth 0 | `GC_HH_setDepth` (`thread.c:61-68`), called at `Scheduler.sml:1410` (boot) and `:1215` (`setupSchedLoop`); it changes `currentDepth` only |
| `LSetDepth t d`, from depth 1 or deeper | the same at spawns (`Scheduler.sml:637`, `:737`); joins (`thread.c:266`, `:341`), where `promoteChunks` lowers the leaf heap with the thread (`hierarchical-heap.c:364-413`) |
| `LExtend t` | `HM_HH_extend` (`hierarchical-heap.c:616-669`): a leaf heap at `currentDepth` if there is none (`:627-634`), a chunk in it (`:636-665`). Callers: `HM_ensureHierarchicalHeapAssurances` (`local-heap.c:139-151`), `newObject` crossing a block (`new-object.c:33-44`), `forceLeftHeap` (`:671-712`), `forceNewChunk` (`:714-727`), `getRoot` (`:1072-1092`), the large-sequence path (`sequence-allocate.c:93-100`), `ensureNotEmpty` (`:596-614`) |
| `LSwitch t t'` (`base`) | `GC_switchToThread` (`switch-thread.c:46-110`), `switchToThread` (`:9-44`) |
| `fix1` | a0d46dd85 `switch-thread.c`: `leaveDepth0Chunk`, passed as `ensureCurrentLevel`; `local-heap.c:139-145` then extends |
| `LCollect t r` (`base`) | `HM_HHC_collectLocal`: it never collects depth 0 (`hierarchical-heap-collection.c:266`); the chunk to resume in (`:843-855`). `CFresh d`: a chunk at depth `d`, 1 or deeper. `CRoot`: every heap from the thread's depth to depth 1 is empty, so the root heap's last chunk |
| `fix2` | a0d46dd85 `hierarchical-heap-collection.c`: `resumeAtDepth0` added to the condition at `:857` |
| `LMove`, `LFree` | a collector forwarding or freeing an object in a heap at depth 1 or deeper (local: `:266`; concurrent: registered at depth 1 or deeper [I]) |
| `LRelabel c d` | `promoteChunks`: `hh->depth--` (`hierarchical-heap.c:385`) or the merge into the parent heap (`:404-411`), between depths of 1 or more |
| `LCopy t t'` | `GC_copyThread` (`copy-thread.c:110-136`), `copyThreadWithHeap` (`:40-79`), `newThreadWithHeap (s, ..., 0)` (`new-object.c:147-239`): a depth-0 heap of the new thread's own |
| `LSpawn t t' d` | a task thread: `Thread.copy`, `HH.moveNewThreadToDepth` (`thread.c:231-246`), `HH.setDepth (taskThread, depth+1)` (`Scheduler.sml:1335-1341`, `:1361-1367`), as one step |
| `LProc t'` | another processor's first thread: `duplicateWorld` (`init-world.c:187-194`) |
| `LMerge t l` | a join giving the thread a deeper leaf heap: `HM_HH_merge` (`hierarchical-heap.c:310-331`) |
| `sdx`, `cpx`, `fix1leaf` | in no branch: designs C, D and A' |
| `skips` | the barriers' depth-0 tests (`assign.c:18`, `:47`, `:208`, `:213`) |

Every write of `thread->currentChunk` at ad125186b (`git grep`) [V]:

| Line | Covered by |
|---|---|
| `hierarchical-heap.c:665` (`HM_HH_extend`) | `LExtend`, and each design's addition |
| `hierarchical-heap-collection.c:855` | `LCollect` |
| `new-object.c:123`, `:220` (new threads) | `LCopy`, `LSpawn`, `LProc` |
| `handler.c:295`, `:318`, `:358`, `:395` | the signal handler thread enters and leaves a thread's heap; not modelled [I] |
| `hierarchical-heap.c:435` (`promoteChunks`), `:758` (`splitHeapForCC`) | a fresh chunk in the thread's leaf heap; not modelled separately [I] |
| `sequence-allocate.c:116`, `int-inf.c:209`, `:231` | the previous chunk is restored; not modelled [I] |

## Files

| File | What |
|---|---|
| `Model.v` | states, `main`'s steps (`base`), the designs' additions (`fixup`), `step`, `reach`, `exec` |
| `Safety.v` | `TW`: threads and chunks, every design |
| `Objects.v` | `OW`: objects, every design; the additions move nothing; births are permanent |
| `Pr5.v` | Fix 2 and Fix 1: `NoExp`, the window's end, where objects are born, the barriers' skip |
| `Cost.v` | counters: tests, extends, windows, chunks left behind |
| `Designs.v` | `sdx`, the leaf-heap test (A'), `cpx` |
| `Sanity.v` | runs by computation |
| `Assumptions.v` | `Print Assumptions` for the 50 statements |
| `Makefile` | `make`: build, the assumptions log, the source scan, `rocqchk` |
| `results/assumptions.log`, `results/rocqchk.log` | the outputs of the build of 2026-12-04 |

## Tool and how to rerun

Rocq 9.3.0 and its Stdlib only.

```
cd proofs/fork5-boot-chunk
make clean && make     # ROCQ and ROCQCHK name the commands, e.g. through an opam switch S:
                       # ROCQ="opam exec --switch=S -- rocq compile" ROCQCHK="opam exec --switch=S -- rocqchk"
# expect: rocqchk's "Axioms: <none>", "closed under the global context: 50 of 50 (expected 50)", "check: OK"
diff assumptions.log results/assumptions.log && diff rocqchk.log results/rocqchk.log
```

`make` compiles every file, prints `Print Assumptions` for the 50 statements into `assumptions.log` (each must
read "Closed under the global context"), scans the sources for `Admitted`, `admit`, `Axiom` and `Parameter`, and
runs `rocqchk -silent -o` over the eight modules, which must list no axiom.

## Runs

| Run | Result | Time |
|---|---|---|
| 2026-12-04, first build | 50 of 50 closed; `rocqchk`: `Axioms: <none>`; source scan clean | under a minute, shared machine |
| 2026-12-05, rerun from this folder after a fresh copy (no build products) | the same; `assumptions.log` and `rocqchk.log` identical to `results/` | 13 s wall, on a shared machine (about 89% idle) |

## Review status

- **Machine-checked:** the 50 statements of part 1 (31 theorems, 19 runs by computation), all closed under the
  global context, with a clean source scan and no axiom in `rocqchk`. They hold of the model; the link between the
  model and the C code is the tables above, read by hand. Part 2, the design comparison, is an argument, not
  machine-checked.
- **Independent review (2026-12-05):** the folder's claims were checked against its outputs and the code (the
  theorem lists against the sources, the cited commits). The review rebuilt the model from a fresh copy
  (`make clean && make`: 50 of 50, `assumptions.log` and `rocqchk.log` identical to `results/`). Its findings were
  applied the same day: which theorems hold of every state, and how many designs the model covers and how.
- **Not reviewed by the maintainers.**

---

I used AI coding assistants (large language models) to help make the model and write this text. I've verified it myself and reviewed it.
