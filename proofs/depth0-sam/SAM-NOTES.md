# What the maintainer asked for on issue 115, as distinct from design E

Made 2026-12-03, macOS arm64. Marks: **[V]** checked here (a build, the code read at the cited line, or a
measurement recorded as [V] in the cited note); **[I]** inferred. Nothing was run on MPL.
The review of E's own proofs (private notes, not published) runs separately and isn't
duplicated here: E's level-1 model is used as it is published.

## In short

- The maintainer's words on issue 115 fix a mechanism (the local collector, run sequentially, at depth 0, only while no scheduler runs,
  with a small change to the local GC code) and a target (sequential code before the scheduler is initialized).
- The **smallest design that meets the mechanism literally is S**: fork PR 23 (design A) without its scan of the
  other depth-0 heaps, plus one flag write in `copyThreadWithHeap` that ends root-heap collections at the first
  thread copy. Sketch: +184 −45 in 8 runtime files, uncompiled [I]; A is +334 −81, E +492 −110 [V].
- **S is proved** at the level of `depth0-optE-rocq` (a Rocq model of the design): safety, the phase, and E's work
  and space bounds, all inside the collecting phase. 37 theorems, all closed under the global context [V].
- **S doesn't reach that target.** A program that links the scheduler makes its C-call and signal handler
  threads at basis initialization, each with a depth-0 heap whose stack points into the root heap. S's phase ends
  there, before the first line of user code, so S never collects in such a program. S helps only programs with
  no scheduler, no `_export`, no signal handler and no `MLton.Thread`.
- So the idea in our 2026-11-21 comment ("the full root set and `minDepth == 0`") isn't enough on its own for that
  target case: something must handle the other depth-0 heaps. A scans them (work not bounded by live data), D scans
  them and stops at the first callback (a cliff; not built, not proved), B registers them (basis change), E
  removes them (thread switching changes).
- **E against the constraints:** it meets sequential, reuse, "only before the boot", and its change to the local
  GC code is about S's size and half of A's. It departs in changing thread switching, thread creation and the
  signal handler's enter and leave (243 of its 492 added lines), and after the boot a thread made before it gets
  its heap at its first run. Whether that is acceptable is the question in our 2026-11-26 comment.

## 1. The constraints, from the maintainer's words

Sources [V, `gh issue view 115 -R MPLLang/mpl --comments`, read 2026-12-03]:

- 2020: "currently the GC is disabled until the scheduler boots up (i.e. it is disabled until
  `$(SML_LIB)/basis/fork-join.mlb` is loaded). Ideally, this initial part of the program should still be GC'ed
  with a simple sequential algorithm."
- 2026-11-21, after upstream PR 258: "the only remaining issue is sequential code that runs prior to initializing the
  scheduler. I think the idea of reusing the local collector at depth 0 could work! Hopefully it would only
  require a small change to the local GC code."
- The idea the reply answered (our comment, 2026-11-21): "run the existing local collector at depth 0, but only while no
  scheduler is running (no deque registered) ... It would need the full root set (the globals) and
  `minDepth == 0` in that state only. Once the scheduler has booted, depth 0 would stay as it is now."

| | Constraint | From |
|---|---|---|
| C1 | The collection is sequential: one thread, no concurrent phase | "a simple sequential algorithm" (2020) |
| C2 | It is the existing local collector, not a new one | "reusing the local collector at depth 0" |
| C3 | The change to the local GC code is small (a hope, not a condition) | "Hopefully it would only require a small change to the local GC code" |
| C4 | Depth 0 is collected only while no scheduler runs | "only while no scheduler is running (no deque registered)", "in that state only" (the idea the reply answered) |
| C5 | After the boot, depth 0 is as on `main` | "Once the scheduler has booted, depth 0 would stay as it is now" (same) |
| C6 | The target: sequential code that runs before the scheduler is initialized, in a program that then initializes it | "the only remaining issue is sequential code that runs prior to initializing the scheduler" |

What the words don't say: anything about callbacks from C, signal handlers or thread copies before the boot;
whether thread switching may change; whether the basis may change. Our comment's idea didn't mention the other
depth-0 heaps either (`depth0-lgc.md` 2.4 calls it "the assumption the comment missed").

## 2. The designs against the constraints

Sizes [V]: `git diff --numstat` of each fork branch against its merge base with upstream `main` ad125186b
(5677a3830 for all three): A `fork/gc-depth0-before-scheduler` a5113860b, B `fork/gc-depth0-callbacks-in-caller`
3e1420b2a, E `fork/gc-depth0-one-heap` 561d10e69. "Collector files" are `hierarchical-heap-collection.c`, `.h`
and `local-heap.c`. S is the sketch of section 3 [I]. D isn't built; its figures are estimates [I].

| | S (new, section 3) | A (PR 23) | D (not built) | B (PR 35) | E (PR 34) |
|---|---|---|---|---|---|
| C1 sequential | yes [V model] | yes [I code] | yes [I] | yes [I code] | yes [V model] |
| C2 the local collector | yes | yes | yes | yes | yes |
| C3 collector files | +95 −42 [I] | +241 −78 | about A's [I] | +162 −43 | +130 −48 |
| runtime in all | +184 −45, 8 files [I] | +334 −81, 9 files | about +346 −81 [I] | +384 −52, 12 files, and the basis +38 −7 | +492 −110, 14 files |
| outside the collector | the scope test, the flag in `GC_HH_setDepth` and `copyThreadWithHeap` | the same without the copy's flag, and the write barrier (`assign.c` +11) | as A, and a stop flag at the first switch | a registry, `handler.c`, `thread.sml` (3 hunks), 2 runtime calls | thread switching (`switch-thread.c` +120 −2), thread creation (`new-object.c` +91 −3, `copy-thread.c` +7 −1), `handler.c` +25 −51 |
| C4 only before the boot | yes [V `sam_collect_only_in_phase`] | yes [I code: `HM_HH_canCollectRootHeap`] | yes [I] | yes [I code] | yes [V `S4_collect_only_before_boot`] |
| C5 after the boot as `main` | yes: one flag load in `GC_HH_setDepth` and in `copyThreadWithHeap`, a deque test in the scope [I] | yes: one flag load, one test in the barrier's slow path [I] | as A [I] | no: two runtime calls per callback, the worker stack in the basis [V review] | no: a thread made before the boot gets its heap at its first run after it; flag loads in the switches, the copy, `GC_HH_setDepth` [V, the review of E (private notes)] |
| C6 code before the boot of a program that boots | **no**: the phase ends at basis initialization (section 4) | yes [V `boot`: 111 MiB against 1451] | yes, until a callback or signal handler runs [I] | yes [V] | yes [V `boot` 111–120 MiB] |
| callbacks before the boot | never collected again | collected; work not bounded (10M callbacks 2.89 s) [V] | end all collection | collected (1.39 s) [V] | collected (1.09 s) [V] |
| thread copies before the boot | the first ends all collection | a heap each, scanned when reached | a heap each, scanned | a heap each, registered, scanned (640 MiB at 20,000) [V] | no heap; collected (3.2 MiB) [V] |
| work per collection | O(live + globals) [V model, in the phase] | O(live + globals + other heaps whole) [V measured] | O(live + globals + dormant stacks) [I] | as D plus holes H1, H2 (`depth0-opt1-proof.md`) | O(live + globals) [V model] |
| proved | yes, here | no | no | written proof with two holes | yes (`depth0-optE-rocq`, `-ext`, `-cost`) |

## 3. The smallest design that meets the mechanism literally: S

**The rule.** The root heap H is collected by the local collector while H is the only heap SML code has. That
ends, for good, at the first of: the boot (`GC_HH_setDepth` moves a thread whose heap is at depth 0 deeper, or
`Parallel_init`), or the first `GC_copyThread`. Nothing else changes: thread switching, thread creation, the
signal handler's enter and leave, the write barrier and the basis are `main`'s.

**Why the first copy.** On `main` every thread made by `GC_copyThread` gets a depth-0 heap of its own
(`copy-thread.c:52`, `newThreadWithHeap`, `new-object.c:147-166` at ad125186b [V]). Its stack is a copy of the
source's and points into H. A collection of H alone neither keeps nor updates those pointers. Without scanning
that heap (A, D), listing it (B) or not making it (E), the only sound choice is to stop.

**What happens to what makes depth 0 hard** [V for the code cited, I for the conclusions]:

- **Thread copies** (`MLton.Thread.Basic.copy`, `MLton.Thread`'s threads): the first one ends the phase.
- **Callbacks from C:** a callback needs the C-call handler threads, which `thread.sml:538-540` makes with
  `Basic.copy` when `register` is evaluated (`thread.sml:436-546`), that is at basis initialization of any program
  with an `_export`. So no callback can run in the phase; the program is already past it.
- **Signal handlers:** the handler threads are made by `Basic.copy` in `setSimpleSignalHandler`
  (`thread.sml:402-410`), called from `signal.sml:247` when a handler is first needed. The same.
- **`copyCurrent` prototypes** (`GC_copyCurrentThread`, `copy-thread.c:81-108`, `newThread`,
  `new-object.c:89-145`): no heap, thread and stack in the current chunk of H. They are ordinary objects of H and
  don't end the phase. Nothing can switch to one (`switch-thread.c:12` asserts the target has a heap).
- **The other processors' initial threads** (`init-world.c:133`): heaps of their own that hold a thread and an
  empty stack and point nowhere into H; left alone, as in A and E.

So in the phase exactly one thread runs, the original one, and every switch is a switch to itself.

**The sketch** is `S-sketch.diff` in this folder (against 5677a3830, the fork branches' base; uncompiled,
untested [I]). It is PR 23's change with the other-heaps scan taken out, and one hunk added. Anchors at upstream
ad125186b [V for the lines]:

| Where | Change | From |
|---|---|---|
| `hierarchical-heap.c`, before `:1326` | the flag `rootHeapCollectionsEnded`, and `HM_HH_canCollectRootHeap`: no deque, flag clear, `!Proc_isInitialized`, thread and heap at depth 0 | A |
| `hierarchical-heap.c:1330`, `:1340` | `HM_HH_desiredCollectionScope`: don't return early when the root heap is collectable; scope 0 | A |
| `local-heap.c:89` | a forced collection collects the root heap in that state | A |
| `hierarchical-heap-collection.c:223-231`, `:256-266`, `:283`, `:1029` | `HM_HHC_collectLocal`: no deque to read or claim in that state; `minDepth == 0` allowed there only | A |
| `hierarchical-heap-collection.c:590-593` | roots: `foreachGlobalObjptr` in place of the deque slice | A |
| `hierarchical-heap-collection.c:1739` | `forwardHHObjptr`: the root-heap skip only when `minDepth > 0` | A |
| `hierarchical-heap-collection.c:1869`, `:2026-2032`, `relocateObject` (`:1048`) | weak objects kept as strong ones in a root-heap collection (tested by `0 == args->minDepth`) | A |
| `thread.c:61-65` | `GC_HH_setDepth` sets the flag at the boot | A |
| `copy-thread.c:52` | **new:** `copyThreadWithHeap` sets the flag before `newThreadWithHeap` | S |
| `parallel.c:5-8`, `processor.c:20-37` | the survivor count reset at `Parallel_init`; waiting processors quiescent for the heap records' reclamation | A |
| not in S | `assign.c` (A's barrier change), `struct HM_HHC_otherRootHeaps`, `noteOtherRootHeap`, `scanOtherRootHeaps`, the alternating scan loop | A only |

The new hunk:

```c
  /* The copy gets a depth-0 heap of its own, and its stack points into the
   * root heap. A collection of the root heap alone wouldn't trace or update
   * those pointers, so root-heap collections end here, for good. */
  if (!HM_HH_rootHeapCollectionsEnded())
    HM_HH_endRootHeapCollections();
  to = newThreadWithHeap (s, alignStackReserved(s, used), 0);
```

**Size** [I, `git diff --no-index --numstat` of the sketch]: +184 −45 over 8 files (+156 −17 ignoring
whitespace); `hierarchical-heap-collection.c` +92 −40. Without the two optional hunks (`processor.c` +14,
`parallel.c` +6) about +164.

## 4. Where S falls short, and by how much

**In a program that links the scheduler, S collects nothing.** Both sets of handler threads exist before user code:

- `MLton.Parallel.registerProcessorFunction` holds an `_export` (`parallel.sml:93`), so `register` is live and
  its `let` runs at basis initialization, making one C-call handler thread per processor [V code].
- `signal.sml`'s `handler_` is a `val` whose `let` calls `setSimpleSignalHandler` (`signal.sml:155-250`), making
  one signal handler thread per processor [V code].
- Measured before [V, `depth0-opt1.md` section 5, `depth0-lgc.md:131`]: in `boot` at procs 4 the collections that
  run before the boot reach 11 other heaps (4 signal handler, 4 C-call handler, 3 initial threads). In `loop` and
  `live`, which don't link the scheduler, no other heap exists.

So S misses C6, the one case the 2026-11-21 reply names. It covers the wider sentence of 2020 only for programs
that never load `fork-join.mlb` and use no `_export`, signal handler or thread.

**By how much** [I: after its phase S is `main`; `main`'s and E's figures are V in `issue-115-depth0-size.md`,
macOS arm64, procs 1]:

| Program | S | E | `main` |
|---|---|---|---|
| `loop`: 10M short lists, no scheduler | as E, about 3.2 MiB [I: the same collection and policy] | 3.2 MiB | 3193 MiB |
| `boot`: a loop before `fork-join.mlb` | as `main`, about 1450 MiB | 111–120 MiB | 1451–1455 MiB |
| `export`: 10M callbacks that allocate | as `main`, past 4 GB | 3.2 MiB, 1.09 s | past 4 GB, stopped |
| `tcopy`: 20,000 thread copies | as `main`, about 658 MiB | 3.2 MiB | 658 MiB |

**In the model** [V, `SamVsE.v`]:

- `sam_fragment_of_E`: in the phase, a step of S is a step of E's model or a switch to the running thread. S's
  collection, counters and invariant are E's; what E adds is what happens once a second thread exists.
- `copy_run_S` against `copy_run_E`: the same two steps of the same program (two processors; `GC_copyThread` of
  the original thread). Under E the state is still before the boot and `HM_HH_canCollectRootHeap` holds. Under S
  the phase is over and no run from there contains a collection of the root heap.
- `S_copy_is_a_cliff` and `E_copy_keeps_phase` say the same for every reachable state and any processor count.

**What would reach C6 with the least code: D.** S plus A's in-place scan of the other heaps reached, with the
stop moved from the first copy to the first switch to another thread. While no other thread has run, each other
heap holds a thread and its stack only, so a collection costs O(live + globals + those stacks) [I, the review's
bound]. It needs A's scan loop, so it is about A's size plus the stop flag, about +346 −81 [I], and one callback
or handled signal ends all collection. **D isn't proved here.** E's invariant doesn't fit it: `i_inH` (every
object is in H or is an initial thread's) and `i_heapless` (every other thread has no heap) are false with
dormant heaps, and the collection must trace through objects outside H, which the model's `creach` doesn't. It
needs its own level-1 invariant; reusing E's proofs would mean porting `Invariant.v` and `Preserve.v`, not
importing them.

## 5. What is proved about S

A Rocq model of the design, at the level of `depth0-optE-rocq` ("level 1": the design, not the C). E's level-1
sources are copied unchanged into `e/` (SalazarEspitia/mpl-evidence `proofs/depth0-optE-rocq` at 81e819316).

**The model** (`SamModel.v`). E's state. Steps:

- 16 kinds are E's steps as they stand (`shared`): allocation, `HM_HH_extend`, stores, slots, `GC_copyThread`'s
  first half, `copyCurrent`, stack growth, `GC_HH_setDepth`, `Parallel_init`, the processors' start, the deque,
  the collection of the root heap, and everything after the phase (any change at all).
- The six switches are `main`'s: `s->currentThread = op`, nothing else.
- `GC_copyThread`'s second half is `main`'s (a heap of its own, always) and sets the flag when the phase is on.
- The signal handler's enter and leave are `main`'s; the target must have a heap.

E's `bootStarted` is S's one flag, and E's `beforeBoot` reads "the collecting phase".

**Theorems** [V: `make`, 37 of 37 closed under the global context, no `Admitted`, `admit`, `Axiom` or
`Parameter`]. The general ones have the premise `0 < P` (at least one processor), except `sam_phase_prefix`,
which needs none; the runs fix P at 1 or 2.

| Theorem (`file`) | Statement | Premises |
|---|---|---|
| `sam_invariant` (`SamSafety.v`) | E's invariant J1–J5 and K hold. K: processor 0 runs the original thread, and every thread object that isn't a `copyCurrent` prototype is that thread or another processor's initial thread | reachable, in the phase |
| `sam_one_heap` | the original thread holds H at depth 0 with its chunk in H and the counters; every other thread is an initial thread or a heapless prototype; every object is in H or is an initial thread's; nothing remembered or pinned | reachable, in the phase |
| `sam_switch_moves_nothing` | a switch leaves every `currentThread`, object, pointer, chunk, heap and the flag as it was | reachable, in the phase |
| `sam_collect_only_in_phase` | a collection of the root heap is a step only in the phase | reachable |
| `sam_root_heap_collectable` | `HM_HH_canCollectRootHeap` holds | reachable, in the phase |
| `sam_collection_safe` | a collection frees no object reachable from the roots, frees only unreachable objects of H, leaves the initial threads' objects alone, leaves no pointer to a freed object, and J1–J5 and K hold after it | reachable |
| `sam_phase_prefix`, `sam_phase_end` | the phase never comes back; the step that ends it is `GC_HH_setDepth`, `Parallel_init` or `GC_copyThread`, and the invariant holds just before | reachable, in the phase |
| `sam_phase_persists` (`SamVsE.v`) | any other step keeps the phase on | reachable, in the phase |
| `sam_copy_ends_phase`, `sam_no_collection_after`, `S_copy_is_a_cliff` | a copy ends the phase; after the phase no run contains a collection of the root heap | reachable |
| `sam_fragment_of_E`, `E_copy_keeps_phase`, `copy_run_S`, `copy_run_E` | section 4 | |
| `S8_total_work`, `S8_collection_count`, `S8_policy_collection_paid`, `S8_collection_cost`, `S8_counter_le_allocated`, `S8_run_work`, `L3_forced_unbounded` (`SamCost.v`) | the collections the policy starts cost B·m·W ≤ κ·A in all, that is W ≤ 4(cL + cK/B)·A + 4(c0 + cG·G)·A/m, and there are at most 4A/m; forced ones aren't bounded | a run of the cost layer (steps of S in the phase) |
| `S8_space`, `S8_space_accounting`, `S8_space_peak` (`SamSpace.v`) | size(H) ≤ (1 + r)·S + (4/3)·U + m + C; during a collection that plus the new survivors | r ≥ 1 |
| `chunks_monotone`, `lift_cost`, `lift_cost_bounds`, `lift_space`, `lift_space_bound` (`SamComplete.v`) | every run of S's model in the phase with sizes given to its chunks is a run of the cost and space layers, so the bounds hold for it. A copy adds no chunk to H and counts nothing | the sizing hypotheses `HZ_*`, as for E |
| `xinit_exists`, `policy_collection_reachable`, `space_run_reachable`, `crun_init_exists` | not vacuous: a start; a run of S that reaches a collection the policy starts | |

A, W, N, S, U, C, κ and the constants are E's (`proofs/depth0-optE-cost/README.md` on mpl-evidence).

**Side conditions, exactly.**

- Every safety and cost statement is about the collecting phase: no `GC_copyThread` has completed, `GC_HH_setDepth`
  hasn't moved a thread whose heap is at depth 0 deeper, and `Parallel_init` hasn't run. In terms of programs: no
  `_export`, no signal handler, no `MLton.Thread` thread, no scheduler linked.
- After the phase the model allows any change, and no bound is claimed: depth 0 grows by every byte allocated.
- E's assumptions that S keeps: A1 (one pthread runs SML code before `Parallel_init`), A2, A3, A5's clause that
  nothing switches to a `copyCurrent` prototype and that a deque is registered only after the boot.
- S doesn't need E's assumption that `GC_handlerEnterHeapOfThread` isn't given the running thread: in the phase
  the enter can't be a step at all (it needs a second thread with a heap).
- The cost layers' hypotheses are E's: finitely many chunks of H at the start and after each collection, every
  chunk at least a block, sizes kept, survivors within H, the trigger for a collection labelled as the policy's;
  for space also the counted bytes and r ≥ 1. The cost of a collection is an abstract linear function.

**How the proof reuses E's.** Safety: a step shared with E keeps J1–J5 by E's `inv_step`; K is kept because such
a step can make no thread but a prototype (`shared_PM`); with K, a switch target is the running thread, so the
switch keeps the invariant by E's `inv_cur_same`; a copy ends the phase; the handler's enter and leave can't
happen. Collection: E's `collect_keeps_reachable`, `collect_frees`, `col_objs_Q`. Cost: `SamCost.v`,
`SamSpace.v`, `SamCostSanity.v` and `SamComplete.v` are E's files with the step relation replaced
(`derive-cost.py` makes them), and the three lemmas that look inside a step re-proved for S.

**Not proved.**

- The C. The sketch isn't compiled or tested.
- That after the phase S behaves as `main` [I, from the sketch: every added test is false or skipped once the
  flag is set].
- D, in any form.
- E's extensions for the IntInf chunk free and the call structure (`IntInf.v`, `Calls.v`) aren't carried over, so
  C in the space bound stays the abstract term, not `cs + 3·ca`.
- Limits inherited from E's level 1: steps are atomic; a collection may happen between any two steps; stacks are
  one object; weak pointers are strong.

**Build.** `make` in this folder (`ROCQ="opam exec --switch=S -- rocq compile"` picks a switch). Rocq 9.3.0 and
its Stdlib. Last run [V]: 26 s wall on a shared machine (10 s user), "closed under the
global context: 37 of 37 (expected 37)", "check: OK".

## 6. E against the constraints

- **C1, C2, C4: met.** E collects with `HM_HHC_collectLocal`, on the one thread that runs, only before the boot
  [V `S4_collect_only_before_boot`, `S5_no_root_collection_after_boot`].
- **C3: met as well as by any design.** E's change to the collector files is +130 −48, against S's +95 −42 and
  A's +241 −78 [V]. E's collector path is S's: one heap, the full root set, no other heap scanned.
- **C6: met, and more.** E also collects what callbacks, signal handlers and copied threads allocate before the
  boot, which the constraints don't ask for.
- **Where E departs:**
  1. It changes code outside the local GC: thread switching hands the heap over (`switch-thread.c` +120 −2),
     threads made before the boot get no heap (`new-object.c` +91 −3, `copy-thread.c` +7 −1), and the signal
     handler's enter and leave lose their heap swap before the boot (`handler.c` +25 −51). That is 243 of its 492
     added lines [V]. The constraints neither ask for this nor exclude it; our comment of 2026-11-26 asks about it.
  2. **C5 isn't met literally.** Depth 0 isn't collected after the boot, as now. But a thread made before the
     boot gets its heap, with a copy of its stack, at its first run after it instead of at creation, and the
     switches, the copy and `GC_HH_setDepth` each load a flag [V, the review of E (private notes); heaps in use after the boot
     equal `main`'s summed over processors].
  3. Before the boot an object whose address C keeps across a callback can move. Under S it can't, since no
     callback runs while S collects.
- **Read plainly:** E isn't what the sentence "reuse the local collector at depth 0 ... `minDepth == 0` in that
  state only" describes; S is, and S doesn't cover the case C6 names. E makes that sentence hold in that case by
  making the state it assumes (one heap) hold. Whether the price, thread switching before the boot, is acceptable
  is for the maintainers to decide.

## Files

| File | What |
|---|---|
| `SAM-NOTES.md` | this note |
| `SamModel.v` | S's steps on E's state |
| `SamSafety.v` | the invariant, the phase, the collection |
| `SamVsE.v` | S against E: the general theorems and the two-step run |
| `SamCost.v`, `SamSpace.v`, `SamCostSanity.v`, `SamComplete.v` | E's cost, space, sanity and lift files derived for S |
| `derive-cost.py` | makes those four from mpl-evidence's `proofs/depth0-optE-cost` (reads this repository's 81e819316 with `git show`) |
| `SamAssumptions.v`, `assumptions.log` | `Print Assumptions` for the 37 theorems, and its output |
| `Makefile` | `make` builds `e/`, S's files, and checks |
| `e/` | E's level-1 sources, unchanged (mpl-evidence 81e819316) |
| `S-sketch.diff` | the code sketch of S against 5677a3830; not applied anywhere |

Scratch files (the sketch's file copies, a signature check) are not kept.
