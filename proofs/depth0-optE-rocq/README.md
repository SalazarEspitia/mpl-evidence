# `proofs/depth0-optE-rocq/`: design E for the root heap before the boot, the model and its invariants

A Rocq model of **design E** for MPLLang/mpl issue [115](https://github.com/MPLLang/mpl/issues/115) (nothing
collects depth 0 before the scheduler boots), with the design's central invariants and its collection proved for
every reachable state before the boot. This is "level 1": a model of the design, not of the C code. The link to
the code is the table in "How the model relates to the C".

**Design E.** Until the scheduler boots, only one pthread runs SML code and no deque exists. In that phase the
program keeps a single heap H at depth 0. The running thread holds it, and every thread switch hands it to the
next thread. Threads made before the boot have no heap of their own, and the local collector collects H like a
leaf heap, with the globals and the threads `GC_state` holds as extra roots. The code is SalazarEspitia/mpl
[PR 34](https://github.com/SalazarEspitia/mpl/pull/34) (branch `gc-depth0-one-heap`), a prototype.

**Which commit.** The model follows E at 7ecbbee07 (14 commits on MPLLang/mpl main b15d33857). The PR's current tip
(561d10e69) is the same 14 commits rebased onto main 5677a3830. In the files this model cites, the rebase changed
only the `GC_state s` arguments that upstream's PRs 263 and 264 added (265 and 266 were already in b15d33857), and
line numbers by up to seven lines. The
line numbers below are 7ecbbee07's.

**Checked against upstream `main` ad125186b (2026-12-03).** The PR's tip still merges onto it without conflict
(`git merge-tree`). Since 5677a3830, three of the files these folders cite have changed, none in a step of the
model:
- `chunk.c` and `hierarchical-heap-collection.c` gained per-chunk counts of suspect entries (set to 0 when a chunk
  is made, asserted 0 when it's freed, kept up to date by `copySuspect`), and `copySuspect` gained a test for an
  object pinned in a chunk the collection frees. Before the boot there is no suspect entry (A4; the write barrier's
  `ES_add` is in the cross-heap branch that J2 excludes), so the counts stay 0 and `copySuspect` never runs. The new
  debug assertion that a freed chunk has no suspect entry (`chunk.c:189` on main) now checks this on every chunk a
  collection of H frees.
- `hierarchical-heap.c`: `mergeCompletedCCs` reads a concurrent collection's state with an acquire load. There is
  no concurrent collection before the boot.

Line numbers in those three files have moved by up to 39 lines after the changes.

**The written proof.** The model mechanizes a written proof of design E made by reading the code
(`depth0-optE-proof.md`, which the sources cite by section; it isn't in this repository). Its claims are named S1
to S9, its invariants J1 to J5 and its assumptions A1 to A8; this README says what each one is where it's used.

Two more folders build on this one, without changing it: [`../depth0-optE-ext/`](../depth0-optE-ext/) (weak
pointers, and the heap records' reclamation) and [`../depth0-optE-cost/`](../depth0-optE-cost/) (the work and
space bounds).

## What is proved

- **J1 to J5 hold in every reachable state before the boot**, for any number of processors, threads, objects,
  chunks and heaps (`S1_invariant`):
  - **J1, one heap, one holder.** Processor 0's current thread holds H at depth 0, with its current chunk in H.
    Processor p's initial thread holds its own heap Q_p. Every other thread object has no heap and no chunk.
  - **J2, where objects are.** Every object reachable from the roots is in H, or is a Q_p thread or stack. From
    every root but the other processors' current threads, only objects of H are reached.
  - **J3.** There is no remembered entry and no pin.
  - **J4.** The stack of every thread (except a `copyCurrent` prototype) is the only object of its chunk.
  - **J5.** The holder's allocation counters equal everything allocated since the last collection of H, whichever
    thread allocated it; every other thread's counters are zero.
- **S2, every switch hands H over.** Before the boot, a step that changes processor 0's current thread is one of
  the switch paths, and it moves the heap, the current chunk, the depth, both counters and the checker state from
  the old thread to the new one.
- **S3, threads made before the boot** have no heap, no chunk and zero counters; their stack is the only object of
  a new chunk of H, and its bytes are counted. A collection inside `GC_copyThread` keeps the source thread.
- **S4, the collection of H.** `HM_HH_canCollectRootHeap` holds in every state before the boot. A collection of H
  frees exactly the unreachable objects of H, keeps everything reachable through any pointer, leaves the Q_p
  objects alone and leaves no pointer dangling; J1 to J5 hold after it.
- **S5, the boot.** "Before the boot" never comes back once it ends. The other processors never see it as true,
  whatever their load of `bootStarted` returns. The phase ends at the `GC_HH_setDepth` that moves the holder
  deeper, or at `Parallel_init`. After it there is no hand-over, no collection of H, and a copy gets a heap of its
  own.
- **S6, the frame of the lazy heap.** The step that gives a heapless thread a heap after the boot makes a fresh
  heap record, two fresh chunks and a fresh stack, and changes only the thread's own fields.
- **The model isn't vacuous:** an initial state exists for every processor count, a concrete run copies a thread
  and switches to it before the boot, and a collection can start in every reachable state before the boot.
- **Proof hygiene:**
  - 29 theorems are printed by `Print Assumptions`; 28 are closed under the global context;
  - the one that isn't, `collect_enabled`, uses classical logic on purpose (below);
  - no `Admitted`, `admit`, `Axiom` or `Parameter`; `make check` fails otherwise.

| Written proof | Rocq | Statement, briefly |
|---|---|---|
| S1 (J1-J5) | `S1_invariant`, `inv_init`, `inv_step` | `reachable s -> beforeBoot s -> Inv s`; the start; every step |
| J1 | `J1`, `J1_unique_holder` | the holders are processor 0's current thread (H) and the Q_p threads; a thread that holds H is the current one |
| J2 | `J2`, `J2_only_through_current` | every reachable object is in H or a Q_p object; only the other processors' current threads reach a Q_p object |
| J3, J4, J5 | `J3`, `J4`, `J5` | no remembered entry or pin; each stack alone in its chunk; the counters |
| S2 | `cur_changes_only_by_switch`, `S2_switch_hands_over` | only the switch steps change `currentThread`; before the boot a switch hands everything over |
| S2, S6 | `S6_no_lazy_heap_before_boot` | before the boot `GC_switchToThread` is the hand-over and the assignment of `currentThread`, nothing more |
| S3 | `S3_copy_before_boot`, `S3_collection_inside_copy` | a copy before the boot; the parked source survives a collection |
| S4 | `S4_root_heap_collectable`, `S4_root_set_complete`, `S4_collect_only_before_boot` | H can be collected; a collection frees only unreachable objects of H; only before the boot |
| S5 | `beforeBoot_prefix`, `reachable_running`, `others_never_before_boot`, `S5_boot_moment` | the flag is monotone; one processor runs before `procInit`; the others see "after"; the step that ends the phase |
| S5 | `S5_no_handover_after_boot`, `S5_no_root_collection_after_boot`, `S5_copy_after_boot_has_heap` | what stops at the boot |
| S6 | `S6_lazy_frame` | the lazy heap touches only fresh records, chunks and a stack, and the thread's own fields |
| (not vacuous) | `init_exists`, `run_switches`, `collect_enabled` | an initial state; a run that copies and switches; a collection can start |

**The classical lemma.** `collect_enabled` uses `ClassicalEpsilon.constructive_indefinite_description` and
`Classical_Prop.classic`. A collection step needs its survivor set as a function to `bool`, and in an arbitrary
reachable state (tables are total functions, pointers any relation) reachability isn't decidable without them.
The lemma only shows that the collection step can be taken. No other theorem depends on it: `Theorems.v` doesn't
import `Sanity.v`, and the theorems of the other two folders are all closed.

## What is assumed

Every theorem has the hypothesis `0 < P` (at least one processor). The written proof's assumptions enter the model
as follows. They're properties of the program, the basis, the compiler or the start-up code, which a model of the
runtime state can't derive.

| Assumption | In the model |
|---|---|
| A1: before the boot one pthread runs SML code | processor 0 always runs; any other only after `SProcStart`, which needs `Parallel_init`'s flag. Proved from this: the other processors see "before the boot" as false |
| A2: every objptr is in a chunk (no static heap) | built in: every object has a chunk |
| A3: runtime calls are GC points with the live objptrs in the frame | built in: steps are atomic; the mutator's registers are pointers from the current stack |
| A4: no entanglement, concurrent collection, suspect or pin before the boot | the only step that pins or remembers is the write barrier's cross-heap case, and J2 proves it isn't taken; the read barrier, the concurrent collector and suspects aren't modelled |
| A5: before the boot nothing but the boot uses `MLton.Thread.HierarchicalHeap`, and nothing switches to a `copyCurrent` prototype | preconditions of steps: switch targets aren't prototypes; a deque is registered only after the boot; merges, joins and `moveNewThreadToDepth` aren't steps. `GC_HH_setDepth` has no restriction (see Findings) |
| `GC_handlerEnterHeapOfThread` isn't given the running thread | a precondition of `SHandlerEnter`; the written proof uses it without listing it (see Findings) |
| A6: the boot happens on the original thread | not used |
| A7 (heap records' reclamation), A8 (measurements) | not modelled here; see `../depth0-optE-ext/` for the part of A7 that is E's |
| the collector's roots (written proof 4.1) | built in: the globals, every `GC_state` slot and the current thread of each processor; a collection's survivor set must be exactly what is traced from them |

## What is not proved (yet)

- **The C code.** The model is of the design; the link to the code is the table below, read against 7ecbbee07.
- **After the boot.** One step allows any change except to the boot flags and to which processors run. So S6 is
  a frame property of one step, not an invariant after the boot.
- **Interleaving inside an operation.** Each step is atomic. The claim of `currentProcNum`, the frontier and limit,
  and "no collection between the two halves of a switch" aren't modelled. A collection may happen between any two
  steps, which over-approximates the real collection points.
- **Sizes and the policy.** Allocation counts any number of bytes and any collection is allowed, so the bound (S8)
  isn't covered here; it is in `../depth0-optE-cost/`.
- **Left out:** a stack's frames (a stack is one object whose pointers stand for its frames); the sync depths and
  other per-thread fields; the atomic state, apart from `amInSignalHandler`; the heap records' reclamation (S7);
  the remembered sets' split; weak pointers as their own kind (here they are strong pointers, which is what E does;
  `../depth0-optE-ext/` names them).
- Relocation keeps object identities; only an object's chunk changes.

## Findings

- **No disagreement with the written proof.** Every claim of its sections 1, 2, 3, 4.1, 4.4 and 5 that the model
  expresses is proved as stated, under the restrictions above.
- **A5's clause on `setDepth` isn't needed for J1 to J5.** The model lets the mutator set the depth of any thread
  before the boot, and the invariant holds. Setting the running thread's depth above 0 is the boot itself; any
  other thread may get any depth, and the hand-over overwrites it with 0 when it next runs. What the clause
  protects is the lazy heap's debug assertion `currentDepth == 0` (`switch-thread.c:103`), after the boot, which
  the model doesn't cover.
- **An assumption the written proof uses without listing it, made explicit:** `GC_handlerEnterHeapOfThread` must
  not be given the running thread. Before the boot that thread holds the heap, so the enter would take the branch
  for a thread with a heap and call `handOverHeap(current, current)`. A debug build stops on the assertion
  `from != to` (`switch-thread.c:11`); a release build copies the fields, then clears the giver, and the running
  thread is left without the heap. As far as the basis was read, it never does this: the handler thread runs
  atomically and enters the interrupted thread's heap (`basis-library/mlton/thread.sml:376-379`; inferred, not
  checked exhaustively).
- **The Q_p objects must point nowhere into H**, as the written proof's 4.2 says: the collector doesn't scan
  them, so such a pointer would dangle after a collection. It is part of the invariant, and holds.
- **Outside the model:** `Proc_signalInitialization` (`processor.c:47-52` at 7ecbbee07, `:33-38` on main)
  stores `Proc_initializedCount = 1` and then `Proc_beginInit = TRUE` as two plain `volatile` stores. On a weakly
  ordered processor (arm64) a waiting processor could see the flag first; its `__sync_add_and_fetch` (`:34`, `:26`
  on main) would then be overwritten by the store of 1, and start-up would hang. This is `main`'s code, not E's.
  SalazarEspitia/mpl [PR 40](https://github.com/SalazarEspitia/mpl/pull/40) makes the flag a release store and an
  acquire load, and also reads the count with acquire in `Proc_isInitialized`: that second load is the one the
  model's `bb_view` relies on (a processor that runs has seen the full count). With PR 40 the plain `bootStarted`
  flag also gets a happens-before edge from processor 0's write to the others' reads; the model covers it with
  `view_ok` instead. It is a robustness fix: no run has shown the hang, and a stress test of the sequence lost no
  increment in 800,000 trials.

## How the model relates to the C

Steps are in `Model.v` (25 kinds); files are under `runtime/gc/` at 7ecbbee07 unless noted.

| Step (`Model.v`) | C |
|---|---|
| `SAlloc` | `newObject` and the small sequences, in the current chunk (`new-object.c:132`) |
| `SExtend` | `HM_HH_extend` (`hierarchical-heap.c:615-665`; the new-heap branch at `:630`) |
| `SAllocLarge` | a large sequence's chunk (`sequence-allocate.c:100`) |
| `SWrite` | a store and the write barrier's same-level-head return (`assign.c:167-171`); the cross-heap case is abstract |
| `SSetGlobal`, `SSetSlot`, `SReadSlot` | stores to globals; `Prim.setSaved`, `setCallFromCHandlers`, `setSignalHandlers`; `Prim.saved` (`GC_getSavedThread`, `gc_state.c:379-391`) |
| `SCopyBegin`, `SCopyEnd` | `copyThreadWithHeap` (`copy-thread.c:40-85`): savedThread at `:51`, `newThreadInCurrentHeap` (`new-object.c:178-184`; `newThreadWithStack` `:92-166`, the stack counted at `:124-125`) or `newThreadWithHeap` (`copy-thread.c:58`), `copyStack` (`:65-67`), the slot cleared (`:60`) |
| `SCopyCurrent` | `GC_copyCurrentThread` (`copy-thread.c:87-114`), `newThread` (`new-object.c:168-170`) |
| `SGrowStack` | `growStackCurrent` (`garbage-collection.c:15`; the new chunk at `:73-94`) |
| `handover` | `handOverHeapExceptSyncDepths` (`switch-thread.c:10-27`) as called by `handOverHeapBeforeBoot` (`:58-83`) |
| `switch_to`, `lazy_heap` | `switchToThread` (`switch-thread.c:121-158`), `giveHeapToThreadMadeBeforeBoot` (`:95-119`) |
| `SSwitch` | `GC_switchToThread` (`switch-thread.c:160-228`; the hand-over `:204-206`, `switchToThread` `:208`), from `Prim.switchTo` |
| `SCallFromC`, `SReturnToC` | `MLton_callFromC` (`include/c-main.h:56-61`, `:64-65`) |
| `SSigSwitch` | `GC_startSignalHandler` (`handler.c:20-37`) and `switchToSignalHandlerThreadIfNonAtomicAndSignalPending` (`handler.c:52-86`; the hand-over `:63-65`) |
| `SSwitchToSigSML`, `SSigReturn` | `MLton.Thread.switchToSignalHandler` (`basis-library/mlton/thread.sml:417-428`); the handler's end (`thread.sml:385-387`) |
| `SHandlerEnter`, `SHandlerLeave` | `GC_handlerEnterHeapOfThread` (`handler.c:287-326`; the NULL branch `:294-301`), `GC_handlerLeaveHeapOfThread` (`:329-395`; the NULL branch `:340-348`) |
| `SSetDepth` | `GC_HH_setDepth` (`thread.c:61-80`), `HM_HH_noteBootStarted` (`hierarchical-heap.c:1325`) |
| `SParallelInit`, `SProcStart` | `Parallel_init` (`parallel.c:5-15`); `Proc_signalInitialization`, `Proc_waitForInitialization`, `Proc_isInitialized` (`processor.c:20-56`) |
| `beforeBoot`, `bb_view` | `HM_HH_beforeBoot` (`hierarchical-heap.c:1335-1337`); `bb_view` is a processor's view of it, with any value its load of `bootStarted` can return |
| `SCollect`, `collect` | `HM_HH_canCollectRootHeap` (`hierarchical-heap.c:1365-1370`) at `local-heap.c:91`; `HM_HHC_collectLocal` with `rootHeap` (`hierarchical-heap-collection.c:199-`): its roots (`:499-625`), `forwardHHObjptr` (`:1723-1926`; an object outside the from-space untouched, `:1799-1811`), `relocateObject` (`:1093-`; a single-object chunk relinked, `:1136-1152`), the from-space freed (`:779-791`), the to-space zipped into H (`:876`), the current thread's chunk and counters (`:879-907`) |
| `init` | `initWorld`, `initThreadAndHeap`, `initDynHeap`, `duplicateWorld` (`init-world.c:131-194`) |
| `SAfterBoot` | everything after the boot, unconstrained |

**What the model abstracts from the C:** identities are natural numbers and every table is a total function, so
nothing bounds the sizes. Pointers are a relation. Each step is atomic and is taken by a processor that runs.

## Building it

```
make            # builds, writes assumptions.log, runs the check
make clean
```

A clean build with the check takes about 5 s. It needs **Rocq 9.3.0** and its Stdlib only (no std++, no Iris).
`ROCQ` selects the compiler, e.g. `make ROCQ="opam exec --switch=myswitch -- rocq compile"`.

## Files

| File | What |
|---|---|
| `Model.v` | the state, the primitive changes, the hand-over, the lazy heap, the collection, the step relation (25 kinds), `init`, `reachable` |
| `Invariant.v` | the invariant `Inv` (J1 to J5 and what their proof needs), and that the primitive changes keep it |
| `Preserve.v` | the switch (hand-over and new current thread) and the collection of H keep it; the root set is complete |
| `Theorems.v` | the start, every step (`inv_step`), and the theorems above |
| `Sanity.v` | the model isn't vacuous: an initial state for every P >= 1, a concrete run (P = 2) that copies a thread and switches to it before the boot, and `collect_enabled` |
| `Assumptions.v` | `Print Assumptions` for the 29 theorems |

---

I used AI coding assistants (large language models) to help make the model and write this text. I've verified it myself and reviewed it.
