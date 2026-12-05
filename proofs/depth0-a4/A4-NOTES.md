# A4 as theorems: the entanglement checker and the suspects before the boot (design E)

Design E covers MaPLe local collections of the root heap at depth 0, before the scheduler boots. Its code is
SalazarEspitia/mpl PR 34, branch `fork/gc-depth0-one-heap`, head 561d10e69. Every file:line below is at
561d10e69 unless it says otherwise.

Tags:

- **[V]**: checked. It is either a Rocq theorem built in this folder, or a line of code read and quoted.
- **[I]**: inferred. A code reading or argument that no machine checked.

## Result

Assumption A4 of the design-E proofs said: "no entanglement, concurrent collection, suspect or pin before the
boot". Level 1 built it in by leaving things out: the model had no read barrier, no checker state and no
suspects. This folder adds those three to the model and proves A4's two jobs.

**Part 2 [V].** Before the boot:

- the running thread has the root's checker state (`decheckInit`'s `(1,0)`);
- every other thread object has `DECHECK_BOGUS_TID`;
- every chunk has one of those two states;
- so `decheck` succeeds for every reader and every chunk, whatever the sync depths are and whether or not
  entanglement is managed (`A4_decheck_ok`, `A4_read_decheck_ok`).

This covers:

- the main thread;
- the `_export` handler thread and the signal handler thread (both switched to through `xgc_switch`);
- every `copyThread` / `copyCurrentThread` result;
- the handler enter and leave steps;
- every switch E allows (`XSwitch`, `XCallFromC`, `XReturnToC`, `XSigSwitch`, `XSwitchToSigSML`,
  `XSigReturn`).

It also proves that the assertion at switch-thread.c:80 holds before the boot: the receiver's state is bogus
(`A4_handover_receiver_bogus`).

This needs one new clause, `a5`: before the boot nothing calls `MLton.Thread.Disentanglement.decheckSetTid`
or `decheckJoin`. Without it, part 2 fails, and `decheck_can_fail_without_a5` gives the run.

**Part 1 [V].** Before the boot no object is a suspect (`A4_no_suspects`). This follows from part 2 and J2:

- the write barrier's `ES_add` is in its cross-heap branch, which J2 excludes;
- the read barrier's is in its entangled branch, which part 2 excludes.

Two more facts hold **without** `a5`:

- `A4_read_depth_guard`, `A4_read_changes_nothing`: the read barrier returns at its first test before the
  boot. Every object the mutator holds is in H at depth 0, through D1.
- `A4_no_suspects_without_a5`: there is still no suspect. The read barrier acts only on an object that is
  already a suspect, so it can't make the first one.

So A4's safety content (nothing pinned, remembered or made a suspect before the boot) needs no clause beyond
level 1's assumptions. `a5` is needed only for the stronger "decheck would also say yes".

**Level 1's theorems [V].** They keep their statements on the new layer. `xreach_reachable` says every run of
the layer projects to a level-1 run, and each theorem is restated on `xs x` and proved from the level-1 one:

- S1;
- J1–J5 (J3, no pin and no remembered entry, now holds with the read barrier in the model);
- S2, S3 (both), S4 (three theorems), S5 (four theorems), S6 (`S6_no_lazy_heap_before_boot`);
- `reachable_running`, `others_never_before_boot`, `beforeBoot_prefix`, `cur_changes_only_by_switch`.

`S6_lazy_frame` is about level-1 functions alone and needs no lift.

Build and audit:

- Rocq 9.3.0, a clean build.
- Level 1: 28 of 29 theorems are closed, as published.
- A4 layer: 38 of 38 theorems are closed under the global context.
- `rocqchk` over all eight modules passes. The only axioms it lists are ClassicalEpsilon's two, which come
  from level 1's `Sanity.v` (`collect_enabled`).
- No `Admitted`, `admit`, `Axiom` or `Parameter` was added, and the published development has none.

## Starting copy

`Model.v`, `Invariant.v`, `Preserve.v`, `Theorems.v`, `Sanity.v` and `Assumptions.v` are verbatim copies of
mpl-evidence `proofs/depth0-optE-rocq/` at origin/main 81e819316. `cmp` against the checkout shows them
identical. That development was chosen because A4 is an assumption of its model. `depth0-optE-ext` and
`depth0-optE-cost` import it read-only.

The new files are:

- `Checker.v`: the layer;
- `A4.v`: the proofs;
- `A4Sanity.v`: runs;
- `AssumptionsA4.v`: the audit.

The `Makefile` adds them and checks both logs.

## Model additions (Checker.v)

The layer's state is `X = {xs : St; tid : Oid -> Tid; lbl : Cid -> Tid; susp : Oid -> bool}`:

- `tid` is the thread's `decheckState` (thread.h:59);
- `lbl` is the chunk's `decheckState` (chunk.h:80);
- `susp` is the header's SUSPECT_MASK (entanglement-suspects.h:6).

Each level-1 step is duplicated as a layer step with the checker effect the C has. Three things are new: the
read step, the set-tid step, and the initial labels.

| Model | Code |
|---|---|
| `Tid`, `bogus = (0,0)`, `root_tid = (1,0)`, `tree_depth`, `dag_depth`, `norm_path` | decheck.h:15-32, decheck.c:49-50, :64-75 |
| `is_ordered sd reader t1` (with `ctz`); `sd` is any table | decheckIsOrdered, decheck.c:266-268, :295-318 |
| `decheck mg sd reader alloc` = not managed, or either side bogus, or ordered | decheck.c:577-601; constant true without DETECT_ENTANGLEMENT (:603-608, runtime/Makefile:69-71) |
| `xinit`: T0 gets the root; every other thread is bogus; chunks are bogus (root allowed); no suspects | init-world.c:173 (decheckInit after initDynHeap's extends at :105, :113), new-object.c:226-229, :263 |
| `XExtend`, `XAllocLarge`: the new chunk gets the thread's state | hierarchical-heap.c:646-647, sequence-allocate.c:100 |
| `XCopyEnd`: new thread is bogus; before the boot the stack chunk gets the current chunk's state; after it both new chunks are bogus | new-object.c:117-118, :148, :309, :226-229, :263 |
| `XCopyCurrent`: new thread is bogus | new-object.c:148 |
| `XGrowStack`: the new stack chunk gets the old stack chunk's state | garbage-collection.c:97 |
| the six switches through `xgc_switch`: the hand-over moves the tid (`ho_tid`); the lazy heap gives a bogus stack chunk and the thread's state to the allocation chunk | switch-thread.c:19-20, :80, :95-119 (:111) |
| `XHandlerEnter` / `XHandlerLeave`: the hand-over moves the tid; leave sets the current thread bogus | handler.c:308, :352, :363 |
| `XCollect`: a to-space chunk gets a source chunk's state, the thread's state, or bogus | hierarchical-heap-collection.c:1974 with :1996, :2016; :903; chunk.c:109 |
| `XWrite`: any suspects are added unless both objects share a level head | assign.c:167-171, :208-211 |
| `XRead` (new): returns if the heap depth is 0 or `o` isn't a suspect; otherwise `decheck`; if that fails, an arbitrary pin, remember and suspect outcome | Assignable_readBarrier assign.c:36-72 (:47, :52, :66); Assignable_decheckObjptr :11-34 (:18, :24, :28); c-chunk.h:87-89, :104-106; manage_entangled/make_entangled decheck.c:384-523 |
| `XSetTid` (new): the running thread's state becomes any value; with `a5`, only after the boot | GC_HH_decheckSetTid decheck.c:145-158, decheckJoin :182-209 |
| `XAfterBoot`: any change of the checker state | thread.c:254-255, hierarchical-heap.c:431, :753, :1046, decheck.c:150, :199 |

### Every decheckState write at 561d10e69 [V: grep and reading]

- **Before the boot, in the model:**
  - chunk.c:109;
  - hierarchical-heap.c:647, :649;
  - new-object.c:117-118, :148, :226-229, :263, :309;
  - garbage-collection.c:97;
  - switch-thread.c:19-20;
  - handler.c:363;
  - hierarchical-heap-collection.c:1974.
- **After the boot only:**
  - switch-thread.c:111;
  - hierarchical-heap.c:431/433, :753/755, :1046/1048;
  - thread.c:254-255 (GC_HH_moveNewThreadToDepth);
  - decheck.c:150, :199 (excluded before the boot by `a5`).
- **Dead:** decheck.c:141 (`setStateIfBogus`). Its only callers, :152-153, are commented out.

### Every suspect-bit setter [V: grep and reading]

`mark_suspect` (entanglement-suspects.c:5-8) is called by `ES_mark` (:89), which has no caller, and by
`ES_add` (:96-99). `ES_add` is called at:

| Site | Before the boot? |
|---|---|
| assign.c:210, the write barrier, after the same-level-head return :167-171 | modelled (`XWrite`); J2 rules out the branch |
| decheck.c:450, make_entangled | modelled (`XRead`'s entangled outcome); part 2 rules it out |
| decheck.c:517, manage_entangled | same as :450 |
| decheck.c:538 | commented out |

Upstream main ad125186b has the same three callers.

The other suspect-list writers only move or clear existing entries, so they can't create a suspect:

- clear_suspect :62, :75, and :282;
- copySuspect, hierarchical-heap-collection.c:1206-1234;
- the loop at :721-737;
- ES_move at hierarchical-heap.c:240, :408, :479, :763.

## Premises, before and after

| | Before (level 1) | After (this folder) |
|---|---|---|
| A4 | assumed, built in by omission: no read barrier, checker state or suspects | **theorems**: `A4_no_suspects`, `A4_decheck_ok`, `A4_read_changes_nothing`, J3 on the layer |
| A1, A3, A5 | used | used unchanged. `moveNewThreadToDepth` is still after the boot (A5, `XAfterBoot`) |
| new `a5`: before the boot nothing calls `decheckSetTid` / `decheckJoin` | none | needed only by `A4_thread_states`, `A4_handover_receiver_bogus`, `A4_chunk_labels`, `A4_decheck_ok`, `A4_read_decheck_ok`, `A4_no_suspects`. Not needed by the read guard, `A4_read_changes_nothing`, `A4_no_suspects_without_a5`, or any lifted level-1 theorem |

Why `a5` is separate from A5 [V]: A5 is about `MLton.Thread.HierarchicalHeap`. These two calls are in
`MLton.Thread.Disentanglement` (thread.sig:113-129).

Why `a5` holds of the basis [I]:

- In the basis, the only callers are spork's Scheduler.sml :645, :701, :745 and :1100.
- :645 and :745 come right after `HH.setDepth (thread, depth + 1)` (:637, :737) on the current thread. In
  the model, that step is itself the boot if it is still before the boot (S5).
- :701 and :1100 run on the right side of a spawn, so only after a spawn has run.
- The real boot is Scheduler.sml:1410, at load time.
- A user program calling `Disentanglement` directly before the boot is excluded by the clause, like A5.

What the code would need if `a5` should be checked rather than assumed: an
`assert(!HM_HH_beforeBoot(s))`-style check in `GC_HH_decheckSetTid` and `GC_HH_decheckJoin`. A4's safety
part doesn't need it.

## Runs (A4Sanity.v) [V]

**`decheck_can_fail_without_a5`** (2 processors, `a5 = false`). The steps:

1. init;
2. `decheckSetTid(left = (2,33))`;
3. `HM_HH_extend` makes chunk 8, labelled left;
4. allocate object 10 in chunk 8;
5. `decheckSetTid(right = (3,33))`.

The labels are the two children of `decheckFork` from the root. With sync depths `sd 1 = 1`, `decheck` is
false for the reader on chunk 8. Still:

- the run is before the boot;
- object 10 is reachable;
- every read step leaves the state unchanged;
- no object is a suspect.

**`run_root_label`** (`a5 = true`). The steps:

1. extend chunk 8, which gets the root's label;
2. `copyThread` (begin and end): the new thread 4 is bogus, and its stack chunk gets the current chunk's
   label;
3. switch to 4, which takes the root's tid while T0 becomes bogus;
4. a read.

So `A4_decheck_ok` isn't only about bogus labels.

**`xinit_exists`**: an initial state exists for every processor count.

## What remains a code reading [I]

- **The step-to-C correspondence:** each constructor against the lines in the table. Steps are atomic, as in
  level 1.
- **Entries against bits.** The model has one suspect bit per object. List entries are only added together
  with the bit (`ES_add` returns early if `mark_suspect` finds it already set), so "no bit" means "no
  entry".
- **Main's assertion.** The `ES_countSuspect` assertion at chunk.c:189 (upstream main) is not modelled.
- **Concurrent collection.** `addRootForCollector` and CC's suspect handling need a heap at depth 1 or
  more, which D1 excludes before the boot. That isn't modelled: CC is outside level 1.
- **Over-approximations.** These only make the theorems stronger:
  - the entangled outcome (any pins, remembered entries, suspects);
  - the write barrier's suspect set;
  - any `sd` and `mg`;
  - initial chunk labels may be the root.
- **Arithmetic.** It is on naturals: equal to the C's `uint32` while paths stay below 2^32 (the C asserts
  tree depth < 31, decheck.c:103).
- **`XHandlerLeave`.** It abstracts the extend inside `handOverHeap`; level 1 does the same.
- **The proof doesn't say every run is covered.** A lemma that every level-1 run lifts to some layer run is
  not proved. Without it, a level-1 run could in principle have no counterpart in the layer, and the
  theorems would say nothing about it.
- **`a5` holds of the basis**: the reading above.

## What remains, with estimates

| Item | Estimate |
|---|---|
| Lifting completeness: every level-1 run is the projection of a layer run (choose the labels by the C's rules) | 1–2 h |
| Model the sync-depth table precisely instead of any `sd` (only needed for a result after the boot) | half a day |
| A step for CC's root and suspect handling, with the D1 guard | half a day |
| Move the line numbers to upstream main and re-check them | 1 h |

## Runs of the build (1 core, shared machine)

| Run | Wall time | other jobs used up to |
|---|---|---|
| clean build and check | 24 s | 12 cores |
| clean build and check | 20 s | 11 cores |
| clean build and check (final, with the nine extra lifts) | 15 s | 7 cores |
| `rocqchk` | 46 s | 15 cores |
| `rocqchk` (final) | 40 s | 10 cores |

No MPL program was run.

## How to check

```
cd proofs/depth0-a4
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
rocqchk -silent -o -Q . D0E D0E.Model D0E.Invariant D0E.Preserve D0E.Theorems D0E.Sanity D0E.Checker D0E.A4 D0E.A4Sanity
```

`make` prints `level 1: ... 28 of 29`, `A4 layer: ... 38 of 38` and `check: OK`. It fails if any A4-layer
theorem depends on an axiom, or if any source file contains `Admitted`, `admit`, `Axiom` or `Parameter`.

`rocqchk` (Rocq 9.3.0) lists only `ClassicalEpsilon.constructive_indefinite_description` and
`Classical_Prop.classic`, both from level 1's `Sanity.v`.
