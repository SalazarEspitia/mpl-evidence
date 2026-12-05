# `proofs/depth0-optE-cost/`: design E before the boot, the work and space bounds

A cost and space layer on the level-1 model of **design E** for MPLLang/mpl issue
[115](https://github.com/MPLLang/mpl/issues/115), in [`../depth0-optE-rocq/`](../depth0-optE-rocq/) (read its README
first). It proves the written proof's claim **S8**: the collections the policy starts before the boot cost
O(A + G·A/m) together, A the counted allocation (whole chunks, so at least the bytes the program asked for), and size(H) stays within (1 + r)·S + (4/3)·U + m + C, S the size of H
after the last collection. It also
proves that every run of level 1 lifts to these layers, adds the IntInf chunk free, and bounds what one runtime
call adds. The level-1 model isn't changed: these files import its modules and use its J5,
`S4_collect_only_before_boot` and `init_state`, and restate nothing.

**Design E.** Until the scheduler boots, only one pthread runs SML code and no deque exists. In that phase the
program keeps a single heap H at depth 0. The running thread holds it, and every thread switch hands it to the
next thread. Threads made before the boot have no heap of their own, and the local collector collects H like a
leaf heap, at the usual threshold. The code is SalazarEspitia/mpl
[PR 34](https://github.com/SalazarEspitia/mpl/pull/34) (branch `gc-depth0-one-heap`), a prototype. The model
follows E at 7ecbbee07; the PR's current tip (561d10e69) is the same commits rebased onto MPLLang/mpl main
5677a3830, and in the files cited here only the `GC_state s` arguments that upstream's PRs 263 and 264 added differ (265 and 266 were already in b15d33857),
with line numbers moved by up to seven lines. The line numbers below are 7ecbbee07's. Checked against upstream `main` ad125186b on 2026-12-03: see
[`../depth0-optE-rocq/`](../depth0-optE-rocq/), "Which commit".

The written proof cited is design E's (`depth0-optE-proof.md`, sections 4.4, 4.5 and 7.2), which isn't in this
repository.

## What is proved

**Notation.** B the block size, m `minCollectionSize`, r = rn/rd `collectionThresholdRatio`, G the root slots
(the globals, 5 per processor, 4 more; a free parameter, since the model doesn't count them); cost constants c0 (fixed per collection), cL (per survivor byte), cG (per
root slot), cK (per chunk of H), cS (any other step). **A**: the sum of the rises of the allocation counter over
the run's steps that aren't collections. **W**: the work of the collections the policy started. a: the counter (the
running thread's, by level 1's J5). **S**: size(H) just after the last collection (the survivors in whole chunks);
**U**: the bytes of chunks added since without being counted (a stack that outgrew its chunk); **C**: the bytes
of chunks added since the last check that said "don't collect". κ = 4·(B·c0 + B·m·cL + B·cG·G + m·cK). The
constants are section variables, so every theorem holds for all their values, under the premises it states (r ≥ 1
for the space bounds).

- **The work (S8's total).** In every run of the cost layer, B·m·W ≤ κ·A, that is
  **W ≤ 4(cL + cK/B)·A + 4(c0 + cG·G)·A/m**, and at most 4A/m collections are started by the policy.
  - **One collection** with L ≤ size(H) survivor bytes costs O(size(H) + G), the per-chunk term included, since
    K·B ≤ size(H).
  - **A collection the policy starts is paid for:** its cost is at most κ·a/(B·m), and m ≤ 4a.
  - **Forced collections** (`MLton.GC.collect`) can happen in any state, change neither A nor W, and empty the
    counter, so they never weaken the bound for the others; they aren't bounded themselves (limit L3).
- **The space (r ≥ 1).** In every state, size(H) ≤ (1 + r)·S + (4/3)·U + m + C. During a collection, from-space
  plus to-space ≤ that bound + S′, S′ the survivors of that collection. Between collections,
  size(H) = S + a + U exactly. **U isn't bounded by S or by A**, and while S + U > 3a the trigger says "don't
  collect" (`hierarchical-heap.c:1395-1403`), so grown stacks delay collections. A test on E's build
  ([`stackgrow/`](stackgrow/), 2026-12-03, macOS arm64): a program that recursed 1M frames deep and
  then allocated a 1M-element list, in rounds, levelled off at 304 MiB peak RSS from 20 to 50 rounds, against
  157 MiB without the recursion; `main`, which collects nothing before the boot, reached 1.0 GiB at 50 rounds. Before
  the boot a program can't make threads of its own (`MLton.Thread.switch` is unsupported), and calls from C reused
  one stack in the test, so U stays within a small multiple of the deepest stack [inferred from the code and the
  test]. The same rule applies to local collections after the boot, on `main` too.
- **Completeness against level 1.** Every run of level 1 before the boot with sizes given to its chunks lifts to a
  run of the cost layer, and of the space layer, with the same state and the counters as these layers define them,
  under the named hypotheses below. So the bounds hold for those runs: the work bound in full; the space bound with
  C counting every chunk added since the last collection, since that lifted run has no checks. The hypotheses
  aren't contradictory: a start satisfies them (one processor, `init_state 1`, every chunk a block).
  **With the calls labelled** (the hypothesis H_calls below: the trigger is evaluated where the runtime's calls
  open, a check that says "collect" is followed by the collection, and every chunk is added inside an open call,
  within its kind's budget), every such run lifts to the call layer, and to the space layer with a check at every
  call that opened with "don't collect". There C is exactly what the current call added after its check, so
  **C ≤ cs + 3·ca** and size(H) ≤ (1 + r)·S + (4/3)·U + m + cs + 3·ca for level-1 runs, with cs and ca caps on
  the chunks that call added. H_calls only labels a sized run (`lcrun_srun`), and a labelled run with a check
  exists (`calls_lift_run`). The labels are read in the code, not derived from level 1, which has no calls.
- **The IntInf chunk free.** With the free of an oversized IntInf chunk as a step: J1 to J5 hold after it, and the
  work and space bounds hold with A taken net of the frees.
- **What one runtime call adds (the bound on C).** With the runtime calls as steps, a check provably precedes every
  chunk added outside a collection, C is exactly what the current call added after its check, and that is at most
  one grown stack chunk and three counted chunks. So with every grown stack chunk ≤ cs and every counted chunk ≤ ca:
  **C ≤ cs + 3·ca**, and size(H) ≤ (1 + r)·S + (4/3)·U + m + cs + 3·ca. Level-1 runs get the same bound through
  the call-labelled lift (above).
- **The layers aren't vacuous:** initial states exist, and runs reach a collection the policy starts and an IntInf
  call that frees its chunk.
- **Proof hygiene:** 14 theorems in the first layer and 41 in the extensions, all closed under the global context;
  none uses level 1's classical lemma; no `Admitted`, `admit`, `Axiom` or `Parameter`; `make check` fails
  otherwise.

| Written proof | Rocq | Statement, briefly |
|---|---|---|
| 7.2 Lemma 1 | `S8_collection_cost` | a collection with L ≤ size(H) costs B·cost ≤ B·(c0 + cG·G) + (B·cL + cK)·size(H) |
| 7.2 Lemma 2 | `S8_policy_collection_paid` | a collection the policy starts costs B·m·cost ≤ κ·a, and m ≤ 4a |
| 7.2 Theorem (total) | `S8_total_work` | in every run: B·m·W ≤ κ·A |
| 7.2 "at most 4A/m" | `S8_collection_count` | m·N ≤ 4·A, N the collections the policy started |
| (the potential) | `S8_counter_le_allocated` | the counter never exceeds A |
| (whole run) | `S8_run_work` | B·m·(work − forced) ≤ B·m·cS·M + κ·A, M the other steps |
| 7.2 L3 | `L3_forced_unbounded` | a forced collection is a step from any state, charged apart, changes neither A nor W, and empties the counter |
| (layers) | `yreach_xreach` | every run of the space layer is a run of the cost layer |
| 7.2 Space | `S8_space` | 3rd·size(H) ≤ 3(rd + rn)·S + 4rd·U + 3rd·m + 3rd·C |
| 7.2 Space | `S8_space_accounting` | size(H) ≤ S + a + U |
| 7.2 Space, the peak | `S8_space_peak` | from-space plus to-space ≤ the bound + S′ |
| (not vacuous) | `xinit_exists`, `policy_collection_reachable`, `space_run_reachable` | an initial state; a run to a collection the policy starts, in both layers |

The extensions:

| Part | Rocq (`file`) | Statement, briefly |
|---|---|---|
| completeness | `chunks_monotone`, `chunks_monotone_keep` (`Complete.v`) | a level-1 step before the boot that isn't a collection keeps every chunk of H and adds at most one (exactly one for `SExtend`, `SAllocLarge`, `SCopyEnd`, `SGrowStack`), and changes the counter only in the five steps that count |
| completeness | `hlink_sum_unique` | any two lists of H's chunks have the same size sum |
| completeness | `crun_reachable`, `srun_reachable` | a sized run is a level-1 run |
| completeness | `lift_cost`, `lift_cost_bounds` | every sized run of level 1 is a run of the cost layer with A its counter's rises; so m·N ≤ 4A, counter ≤ A, B·m·W ≤ κ·A |
| completeness | `lift_space`, `lift_space_bound` | the same for the space layer, with the two space hypotheses; so the space bound holds (r ≥ 1) |
| completeness | `crun_init_exists` | a start satisfies the hypotheses (one processor, `init_state 1`, every chunk a block) |
| IntInf free | `inv_ifree` (`IntInf.v`) | J1 to J5 hold after the free |
| IntInf free | `xreach_ixreach`, `yreach_iyreach` | every run of the cost (space) layer is one of the layer with the free |
| IntInf free | `S8F_total_work`, `S8F_collection_count`, `S8F_counter_le_allocated` | with frees, A net of them: B·m·W ≤ κ·A, m·N ≤ 4A, counter ≤ A |
| IntInf free | `S8F_space`, `S8F_space_accounting` | with frees: the space bound, and size(H) ≤ S + a + U |
| IntInf free | `S8_space_equality` | without frees, in every state of the space layer: size(H) = S + a + U |
| IntInf free | `free_breaks_equality` | with a free allowed anywhere, a two-step run where size(H) + 1 = S + a + U |
| calls | `zreach_iyreach` (`Calls.v`) | every run of the call layer is a run of the space layer with the free, so all its bounds hold |
| calls | `calls_check_precedes` | a chunk added to H is added in an open call, after its check, unless it is the to-space of the collection that opens the call |
| calls | `calls_C_exact` | C is exactly the sum of the chunks the current call added after its check |
| calls | `calls_budget`, `calls_add_count` | those chunks fit the call kind's budget: at most 4, at most one a grown stack's |
| calls | `calls_C_bound`, `calls_C_bound_uniform` | C ≤ the caps of the budget; with caps cs and ca, C ≤ cs + 3·ca |
| calls | `S8_space_calls`, `S8_space_calls_caps` | the space bound with C replaced by the call's additions, and by cs + 3·ca |
| calls | `calls_space_equality` | under the call structure, with the free: size(H) = S + a + U in every state |
| calls | `calls_intinf_run` | a run: a check opens an IntInf call, `HM_HH_extend` adds an m + B chunk, the epilogue frees it, the call returns with C = m + B, the counter and A (net) back to 0, size(H) = 2B |
| call-labelled lift | `zstep_ystep`, `zreach_C_exact` (`CallLift.v`) | a step of the call layer that makes no free is a step of the space layer or none; C is the current call's additions (`calls_C_exact` without the premise r ≥ 1) |
| call-labelled lift | `lcrun_srun` | a level-1 run labelled with calls (H_calls) is a sized run (`srun`): the labels add no step |
| call-labelled lift | `lift_calls` | every such run is a run of the call layer and of the space layer, with a check wherever a call opened with "don't collect", no free, the same state and sizes, and the call's kind, budget left and additions as labelled |
| call-labelled lift | `lift_calls_C`, `lift_calls_space` | so in the space layer C is exactly the current call's additions, which fit its kind's budget, and size(H) ≤ (1 + r)·S + (4/3)·U + m + those additions |
| call-labelled lift | `lift_calls_space_caps`, `lcrun_adds_in_H`, `lift_calls_space_caps_now` | with caps cs, ca on the chunks the current call added (as labelled, or as they are now: they are still in H at the same size): C ≤ cs + 3·ca and size(H) ≤ (1 + r)·S + (4/3)·U + m + cs + 3·ca |
| call-labelled lift | `calls_lift_run` | H_calls isn't contradictory: from the start, a `GC_collect` call opens with a check that says "don't collect", `HM_HH_extend` adds an m + B chunk, the call returns; lifted, C = m + B and the space bound holds with it |

## What is assumed

- **What level 1 can't say, since it has no sizes.** In `Cost.v` and `Space.v` these are premises of the layers'
  steps. For the lift (`Complete.v`) they are named hypotheses of a sized run, on a sizing `sz s c` (the bytes of
  chunk c in state s), each kept to what the layer's step needs. They add no step beyond level 1's (`crun_reachable`); they fix
  only what level 1 leaves free: sizes, the finiteness of H's chunks, the counted bytes, the survivor count:
  - `HZ_fin`: H has finitely many chunks at the start and after each collection. Level 1 doesn't bound the
    chunk table at the start, and its collection's to-space is any set of fresh chunks; every other step adds at
    most one chunk (proved, `chunks_monotone`).
  - `HZ_blocks` (at the start) and `HZ_new` (each chunk a step adds): every chunk is at least a block.
  - `HZ_keep`: a chunk's size doesn't change while it stays in H.
  - `HZ_surv`: a collection's survivors fit in H before it (level 1's survivor count is any number).
  - `HZ_policy`: only for a collection labelled as the policy's: the trigger holds. Any collection may be labelled
    forced, so every run lifts; the label only decides which collections W counts.
  - space only: `HZ_count` (a counted chunk raises the counter by its size; `SAlloc` and `SCopyCurrent` count
    nothing) and `HZ_surv_after` (the survivors fit in H after the collection).
- **r ≥ 1** for the space bounds (`rd <= rn`); the code enforces it (`init.c:427`).
- **The cost of a collection** is an abstract linear function, c0 + cL·L + cG·G + cK·K, read off
  `HM_HHC_collectLocal` (Lemma 1 of the written proof), not derived from the code. A survivor's copy is charged per
  byte, its scan included. The model has no notion of time.
- **The IntInf free** (`IntInf.v`) is a change of level 1's state outside level 1's steps. Its precondition: the
  chunk freed is H's and holds several objects, and the thread goes on in another such chunk of H. The free
  costs cS.
- **The call structure** (`Calls.v`) is the C as read: each kind's budget of chunk additions is the reading of the
  code (table below), not derived from level 1, which has no calls. Calls don't nest (one ensure per runtime call,
  read in the code). A call's kind is chosen when it opens. The caps cs and ca are hypotheses on the call's chunks:
  a grown stack's chunk is the new stack in whole blocks, a counted chunk the request in whole blocks (inferred: the
  block allocator wasn't read). For a large sequence or an IntInf result the request is the object, so ca isn't
  bounded by S.
- **H_calls, the calls on a level-1 run** (`CallLift.v`, `lcrun`): ghost labels mark where the runtime's calls
  open and return; they are no steps of level 1. (a) A call opens only when none is open, either with the check
  saying "don't collect" in that state (`HZ_check`: the trigger fails for the running thread and size(H)), or with a
  collection as the step (the policy's, with `HZ_policy`, or a forced one in a `GC_collect` call); a collection
  happens only there. (b) A step that adds a chunk to H happens only in an open call whose kind's budget still
  allows its label. (c) Any other step may happen anywhere. (d) The sizing hypotheses of `srun`, unchanged. Nothing
  bounds how long a call stays open or which kind opens. The code: the trigger is evaluated only at the start of
  `HM_ensureHierarchicalHeapAssurances` (`local-heap.c:91-94`); before the boot the root heap can be collected
  (`hierarchical-heap.c:1365-1370`), so a "collect" answer runs the collection at once (`local-heap.c:96-103`, the
  only call of `HM_HHC_collectLocal`); every chunk added to H before the boot is added after an ensure, within
  the budget of its call kind (the table below). `HM_HH_getRoot` (`hierarchical-heap.c:1076`) is an ensure that
  table doesn't list; it adds nothing after its ensure, so it labels as `KCollect` (whether it runs before the
  boot wasn't checked).

## What is not proved (yet)

- **The span.** Before the boot one pthread runs (the written proof's A1), so a collection adds as much to the span
  as to the work; that isn't a cost question in this model.
- **The lift into the layers with the free.** Level 1 has no free, so there is nothing to lift from; the
  call-labelled lift (`lift_calls`) gives runs of the call layer that make no free.
- **That level 1's runs obey H_calls.** Level 1 has no calls, so the labelling is a hypothesis read in the code,
  not a theorem; a sized run where the trigger says "collect" and a chunk is then added without a collection is a
  run of `srun` with no labelling (inferred, not proved here).
- **Whether a copy's fourth chunk can happen.** The budget of `GC_copyThread` allows a block crossing after the new
  stack's own chunk (`new-object.c:132`, then `:33-44`); the reading doesn't show that this case is reached. It is
  the only kind with three counted chunks: without it the uniform bound would be cs + 2·ca.
- **S′ against the live data** at that collection (S′ ≤ L plus a chunk of slack for ordinary objects, a block per
  live stack, a chunk per large sequence), which needs object sizes per chunk.
- **Not modelled:** the rounding of `ratio * L′` in double; the bytes a step that isn't a collection copies
  (`copyStack`, a grown stack), which are mutator work; the keep branch of the IntInf epilogue
  (`int-inf.c:226-234`): its own changes (the chunk stays, maybe marked single-object; the thread goes back to
  `prev`) change neither the counter nor size(H) (read in the code); its extend when there is no `prev` (`:232`) is
  the budget's second extend (`KIntInf`, below).

## Findings

- **The work bound holds as written**, with the constants made exact: W ≤ 4(cL + cK/B)·A + 4(c0 + cG·G)·A/m, at
  most 4A/m collections. Lemma 2's two facts (size(H) ≤ 4a, a ≥ m/4) are exactly the trigger's tests at
  `hierarchical-heap.c:1395-1403`; the proof uses neither the ratio test (`:1383-1384`) nor the size test
  (`:1419-1420`). The fixed cost per
  collection c0 adds a term in A/m, which the written O(A + G·A/m) absorbs.
- **The written proof's space sentence (7.2, "Space") uses one S for two collections.** It says that during a
  collection the to-space adds the next S, for "at most about (r + 2)·S + m (plus 4u/3)". What is proved: at a
  check that says "don't collect", size(H) ≤ (1 + r)·S + (4/3)·U + m, S the survivors of the **last** collection;
  at the next collection's peak, from-space plus to-space ≤ that + C + **S′**, S′ the survivors of **that**
  collection. So (r + 2)·S + m holds when the live data doesn't grow (S′ ≤ S), and (r + 2)·max(S, S′) + m in
  general, plus 4U/3 and C. The part before the collection agrees with the written S + u + max(r·L′, (S + u)/3, m);
  its four cases are the trigger's four tests, and it needs r ≥ 1/3 (the code enforces r ≥ 1). The written proof
  marked the constant as inferred; it is now proved, in this form.
- **C was bounded too low in an earlier reading** ("a stack chunk and an allocation chunk, or a large sequence's
  own chunk"). One call adds, after its check, the ensure's grown stack chunk and allocation chunk
  (`local-heap.c:126-155`), **and then** what its caller adds (read in the code):
  - a large sequence, its own chunk (`sequence-allocate.c:94`, then `:100`): all three;
  - a small sequence, a second allocation chunk (`:69`);
  - a copy, the new thread's stack chunk (`new-object.c:117`);
  - an IntInf primitive, the epilogue's chunk (`int-inf.c:210` or `:232`).

  Proved: at most one grown stack chunk and three counted chunks (three only for a copy, through its one
  inferred budget entry; two otherwise), so C ≤ cs + 3·ca.
- **A net of the IntInf free is right**, and what the free takes off is what the counter lost, min(chunk size, a)
  (`int-inf.c:222-223`), not the chunk's size. With it the work bounds still hold, which is stronger than with A
  gross. The two coincide when the chunk freed was counted since the last collection, which the call structure
  guarantees; the written proof's "less a freed IntInf chunk" is that case.
- **size(H) = S + a + U is an equality**, not only a bound: without frees in every state of the space layer, and
  with frees under the call structure. Not with a free allowed anywhere: a free of a chunk not counted since the last
  collection lowers size(H) by its size and the counter by less (`free_breaks_equality`).
- No other disagreement, and no gap in the code found.

## How the model relates to the C

Files are under `runtime/gc/` at 7ecbbee07.

| Model | C |
|---|---|
| the trigger `policy`: rn·L′ ≤ rd·a, m ≤ 4a, size ≤ 4a, m ≤ size | `HM_HH_desiredCollectionScope` (`hierarchical-heap.c:1372-1440`) before the boot (no deque, the root heap, scope 0, no ancestor): the tests at `:1383-1387`, `:1395-1403` (budget 4a), `:1419-1420`; a and L′ the running thread's two counters; r = 8 and m = 1 MiB by default (`init.c:549-550`), r ≥ 1 (`init.c:427`) |
| a policy collection must pass `policy`; a forced one passes nothing | `local-heap.c:91-96`: scope 0 when forced, else the trigger's result; forced is `GC_collect`'s `force` (`MLton.GC.collect`) |
| size(H) = `hsz`: the sizes of the chunks whose level head is H | `HM_getChunkListSize(HM_HH_getChunkList(hh))` (`chunk.c:472-475`) |
| every chunk ≥ B, sizes fixed while a chunk stays | chunks are whole blocks |
| `ccost L K = c0 + cL·L + cG·G + cK·K` | `HM_HHC_collectLocal`: set-up for one depth (`hierarchical-heap-collection.c:380-427`), roots and G slots (`:499-625`), the copy or relink and scan of each survivor (`:664-702`, `:1103-1200`), one free per chunk of H (`:779-791`), one record retired (`:793`), the zip (`:876`) |
| L, the survivors | `bytesMoved + bytesCopied` (`hierarchical-heap-collection.c:972-973`; `:1149`, `:1198`) |
| A, the counter's rises | `HM_HH_addRecentBytesAllocated` of a chunk's size (`hierarchical-heap.c:664`, `new-object.c:124-125`) |
| U, uncounted chunks | `growStackCurrent`'s chunk (`garbage-collection.c:73-94`) |
| `YCheck`, the trigger saying "don't collect", resets C | `HM_ensureHierarchicalHeapAssurances` (`local-heap.c:91-96`), before every chunk the runtime adds |
| `chunks_monotone`: four steps add one chunk each | `hierarchical-heap.c:635` (`HM_HH_extend`), `sequence-allocate.c:100`, `new-object.c:296` (via `:117`), `garbage-collection.c:85` |
| `HZ_count`: `SAlloc`, `SCopyCurrent` count nothing | `newObject` (`new-object.c:15-61`) and `newThread` (`:168-170`) don't call `HM_HH_addRecentBytesAllocated` directly (`newObject`'s block-crossing extend, `:40`, is an `SExtend`); `HM_HH_updateValues` counts only statistics (`hierarchical-heap.c:1284-1303`) |
| `ifree`, the IntInf free | `leaveOversizedChunk` (`int-inf.c:174-254`): the chunk before (`:207-209`) or a fresh one (`:210`), the copy (`:212-218`), the counter (`:221-223`), the unlink and free (`:224-225`) |
| `zstep`: a call opens with a check or a collection; chunks only while open, within the kind's budget; return | `local-heap.c:91-103` (the check, or the forced or policy collection), `:126-138` (grow), `:143-155` (extend) |
| `KCollect`, `KSwitch`: grow + extend | `garbage-collection.c:190`, `switch-thread.c:217` (nothing after the ensure adds a chunk) |
| `KSeqSmall`: grow + extend + extend | `sequence-allocate.c:58`, then `:66-72` |
| `KSeqLarge`: grow + extend + the sequence's chunk | `sequence-allocate.c:94`, then `:100` |
| `KCopy`: grow + extend + the new stack's chunk + one more extend | `new-object.c:104`, `:117` (`newStackInOwnChunk`, `:284-320`); the last for `newObject`'s block crossing (`:33-44`), inferred: not shown reachable on this path |
| `KCopyCurrent`: grow + extend + extend | `copy-thread.c:22`, then `newThread`; `newStack`'s `newObject` may cross a block (`new-object.c:40`) |
| `KIntInf`: grow + extend + extend, and the free of a chunk this call counted, once | the last runtime call before the primitive (`GC_collect`, or `GC_switchToThread` when a handler ran first, `garbage-collection.c:159-168`), then `int-inf.c:210` or `:232`, and `:219-225`; that the epilogue adds or frees only right after such a call is inferred (`enter_leave.c:31-51`, `int-inf.c:160-167`) |
| nothing else adds a chunk to H before the boot | every other `HM_HH_extend` and chunk allocation into a heap's list is after the boot (`hierarchical-heap.c:421`, `:742`, `switch-thread.c:115`, `handler.c:372`, `new-object.c:207-212`, `HM_HH_forceLeftHeap` and `forceNewChunk` at `hierarchical-heap.c:669-722`, used by the scheduler only), at the start (`init-world.c:105`, `:113`), in the collection's to-space (`hierarchical-heap-collection.c:903`), or dead (`copyStackOfThread`, `hierarchical-heap.c:1020`, no caller) |

The rows are read in the code unless marked inferred.

## Building it

```
make            # builds and checks ../depth0-optE-rocq first, then these files, writes both logs, runs the check
make clean      # this folder's build products only
```

`make` runs `make check` in `../depth0-optE-rocq` first, so the two folders must sit side by side. A clean build of
both takes about 11 s (about 6 s for this folder with level 1 built). It needs **Rocq 9.3.0** and its Stdlib only.
`ROCQ` selects the compiler, e.g. `make ROCQ="opam exec --switch=myswitch -- rocq compile"`; it is passed on to
level 1's build.

## Files

| File | What |
|---|---|
| `Cost.v` | the ghost account of H's chunks, the trigger (`policy`), the cost model (`ccost`), the cost layer's steps (`xstep`, `xreach`), the potential, and the work theorems |
| `Space.v` | the space layer: the cost layer plus S, U and C, the check as a step, and the space theorems |
| `CostSanity.v` | the layers aren't vacuous: an initial state, and a two-step run (one counted chunk, then a collection the policy starts) in both layers, for any constants |
| `Assumptions.v` | `Print Assumptions` for the 14 theorems |
| `Complete.v` | the chunk-monotonicity lemma, sized runs of level 1 (`crun`, `srun`) with the named hypotheses `HZ_*`, and their lift to the cost and space layers |
| `IntInf.v` | the IntInf free on level 1's state (`ifree`), J1 to J5 after it, the layers with the free (`ixstep`, `iystep`), their bounds, the equality without frees, and the counterexample with them |
| `Calls.v` | the runtime calls as steps over the space layer with the free (`zstep`), C as the call's additions, its bound, the space bound with it, the equality, and a run |
| `CallLift.v` | the call-labelled lift: level-1 runs labelled with calls (`lcrun`, H_calls), their lift into the call layer and into the space layer with the checks, and the space bound with C ≤ cs + 3·ca for them |
| `AssumptionsExt.v` | `Print Assumptions` for the 41 theorems of the extensions |
| `stackgrow/` | the stack-growth test on E's build and `main`: two SML programs, a C file, the results (2026-12-03) |

---

I used AI coding assistants (large language models) to help make these checks and write this text. I've verified it myself and reviewed it.
