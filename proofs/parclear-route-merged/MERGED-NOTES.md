# `rocq/` merged: any number of collecting threads, with words, forwarding and the suspect bit (2026-12-03)

Working copy: `proofs/parclear-route-merged/`, made from `proofs/parclear-route-multi/` (49 theorems, 22 steps),
with everything from `proofs/parclear-route-p2/` (77 theorems, 24 steps) brought in. Only `rocq/` changed, plus
the banner in `README.md` and this file. `check.py`, the TLA+ model and
`results/` are as in `parclear-route-multi/` and weren't rerun.

Tags: **[V]** checked here (the build, a file and line, a command); **[I]** inferred (code reading, or an
argument not mechanized). Code lines: `es.c`, `hhc.c`, `cc.c`, `chunk.c`, `hierarchical-heap.c`, `pin.c` at
8fc581924; `S.sml` = `basis-library/schedulers/spork/Scheduler.sml`, `thread.c`, `new-object.c` at a4e8dce65.
These are the same commits as in the two source notes.

## Result

- **One model with both extensions.** It has 28 kinds of step: multi's 22, then P2's 6 new ones. **Every
  theorem holds for every thread.** All threads clear, collect, copy objects, write forwarding pointers and run
  suspects passes, at the same time. [V]
- **92 of 92 theorems are closed under the global context:** multi's 49, P2's 41 not already in multi, and 2
  new runs. There is no `Admitted`, `admit`, `Axiom` or `Parameter` in any source file.
  `rocqchk -o -Q . PCR PCR.Words PCR.WordRuns PCR.Exn PCR.Suspects PCR.Runs PCR.Theorems` reports
  `Axioms: <none>`. [V]
- **P2 holds against every thread's collections.** Every entry is at the header of its object, or is pending.
  Pending means: the entry is in a list that its own thread's running collection walks, and it sits at the
  forwarding pointer that this collection wrote (`P2_reach`). An entry out of the lists, for any thread's
  clear, is always at its header (`P2_window`). The one-thread version could only say this against T's own
  collection. [V]
- **New run with two collecting threads** (`route_two_collections`, `route_two_collections_run`). Two clear
  sets are out (thread 1's at depth 2, T's at depth 2). T and a thief each collect depth 3 at the same time.
  Each copies an object whose entry is in its own walked list. At one point both collections have a pending
  entry at the pointer they wrote, while both clear-set entries are at their headers. Then each pass follows
  its own pointer and each collection frees its from-space chunk at count 0. Finally the thief's grain clears T's
  clear-set entry on its header. [V]
- **Statements:** 43 of multi's 49 are unchanged. The other 6 are runs whose places carry a word and whose
  entries carry a slot. Of P2's 41 theorems not in multi, 2 are unchanged and 39 changed. Most of the 39 gained
  a thread index in the obvious way (`base` dropped, `gc s` to `gc (thr s t)`, `PList 0 L` to `PList t L`). The
  section "Statements that changed in content" lists the other 14. [V by diff of the statements against both
  source folders]
- **Premises:** two premises were added and one was restored (section "Premises"). Everything else assumed in
  the two source models is still assumed, and no premise was dropped.

## What changed where

### State (`Model.v`)

| | multi | P2 | merged | Line |
|---|---|---|---|---|
| word at an address | none | `wd : nat -> nat -> word` (`WNone`, `WObj o b p`, `WFwd n a`) | as P2, a field of `state` | `:41`, `:122` |
| entry | `mkE eo ec eg ew` | `+ ea` (slot) | `mkE eo ec eg ew ea` | `:75` |
| places | `PList k L`, `PCS k d`, `PHeld k d`, `POut k d u` | `PList k L`, `PCS d`, `PHeld d w`, `POut d u`, `PTo k L` | `PList k L`, `PCS k d`, `PHeld k d w`, `POut k d u`, `PTo k L` | `:59` |
| pass begun, collection number | none | `gp`, `gcn` fields of the state (T's) | **fields of each thread record**: `mkT act par td tb floor stk gc gp gcn` | `:99` |
| whose pointer | none | `fw c a = n` (collection number) | `fw c a = (t, n)`: thread and that thread's collection number | `:122` |
| to-space of whose collection | `tosp c` with owner `co c` (`i_tosp`: in the owner's collection) | `tosp c` (T's) | as multi. `SGcCopy` copies only into a to-space chunk the collecting thread owns | |

`gp` and `gcn` sit in the thread record so that multi's `inv_set_thr` / `inv_same_thr` lemmas work unchanged
for the new steps. A thread's collection begins with `th_begin` (sets `gc`, clears `gp`, raises `gcn`). The pass
begins with `th_pass`, and the collection ends with `th_end`. [V]

### Steps (28; `Model.v:342-586`)

Multi's 22 come first, in multi's order. P2's new steps follow at the end, in P2's order: `SAllocObj`, `SHdr`,
`SGcCopy`, `SGcPass`, `SGcKeep`, `SGrainRetry`. Every new premise is the last premise of its step.

| Step | Change against multi | Code |
|---|---|---|
| `SAlloc` | new chunk's words are `WNone` (P2) | `chunk.c:95-115` |
| `SAdd s o c k L a b p` | P2's: the word is the object's header (A1 at word level); the bit was off; sets the bit | `es.c:97-108`, `:100-104` |
| `SMoveList`, `SClearList` | **new last premise `gc (thr s k) = None`**: not while the list's thread collects. P2 had it for T (`k <> 0 \/ gc s = None`); multi had dropped it | see Premises |
| `SClearList`, `SGrainClear` | the CAS writes `clr` of the word at the address (P2) | `es.c:68-70`, `:288-291` |
| `SGrainRead`, `SGrainClear`, `SGrainOut`, `SGrainRetry` | P2's word-level decision, with the clear's thread in the place | `es.c:277-303` |
| `SGcBegin` | `th_begin`: also `gp` false and `gcn + 1` | `hhc.c:229-264` |
| `SGcMove s t ...` | P2's premises (`WFwd n a'` under the entry, `gp t`), for thread `t`'s walked lists; the entry goes to `PTo t L` | `hhc.c:1202-1208`, `:1218-1224` |
| `SGcDrop` | `+ gp (thr s t) = true` | `hhc.c:1209-1216` |
| `SGcEnd s t m` | P2's premises for `t`: no entry left in `t`'s walked lists, `gp t`. Effect: `PTo t L` to `PList t L` for `t` only (`end_place t`), to-space flag off for `t`'s chunks, `th_end` | `hhc.c:677-693`, `:810-835` |
| `SAllocObj`, `SHdr` | P2's, unchanged (any thread) | `pin.c:57-133`, `:169-181` |
| `SGcCopy s t m c a o b p n a' b' p'` | P2's for thread `t`: lemma S says the list entries at the address are `PList t L` with `m <= L`. No to-space entry of any thread is at the address. **Two new last premises:** `own = true -> co s c = t` and `co s n = t` | `hhc.c:1712-1888`, `:1048-1140` |
| `SGcPass s t m` | P2's, for `t` | `hhc.c:665`, `:677` |
| `SGcKeep s t ...` | P2's, for `t`'s walked lists; entry to `PTo t L` | `hhc.c:1209-1224` |

`Exn.v`'s `XCommit` premise reads `forall w, ew e <> PHeld T (fd f) w` (P2's change with multi's thread). [V]

### Invariants

| Record | File | Change |
|---|---|---|
| `Inv` (multi, 8 clauses) | `Invariant.v:10` | **unchanged**. `inv_step` gains the 6 new step cases (3 through `inv_same_thr`, `SGcPass` through `inv_set_thr`, `SGcKeep` and `SGrainRetry` as list-place changes) and a `PTo` case wherever a place is split by cases. `SGcEnd` goes through `inv_set_thr`, then the new `inv_map_ents` with `end_place_same` (`:202`, `:213`) |
| `WInv` (P2) | `Words.v:44` | each entry `at_object` or `pend`. `pend s e := exists t, pendt s t e` (`:34-42`). `pendt` has P2's facts, plus thread `t`'s owners: `co (ec e) = t`, `co n = t` and `fw = (t, gcn t)` |
| `PInv` (P2) | `Suspects.v:28` | per thread: `gp t` only inside `t`'s collection; a `PTo k L` entry only while `gp k`; **new** `p_idle`: an inactive thread has no collection (for `SSteal`) |
| `SInv` (P2) | `Suspects.v:234` | as P2; `s_held` and `s_out` carry the clear's thread |
| `FInv` (P2) | `Suspects.v:855` | per thread. **Now a consequence of `WInv`** (`finv_winv`), because `pendt` carries the mark |

The word, phase, bit and mark invariants are separate records proved on top of `Inv` (they take `Inv true s` as a
hypothesis). Multi's notes planned this (its rule 4). [V]

**The key argument** (`winv_step`, case `SGcCopy`). Thread `t`'s collection copies the object at (`c`, `a`).
Suppose an entry at that address is out of the lists, for the clear of any thread `k`. Then
`window_out_of_scope` (multi) says that `c` is not (owned by `t` and at depth >= `m`). But `SGcCopy` has
`co c = t` (ownership) and `m <= cd c`, a contradiction. A list entry at that address is `t`'s walked entry by
lemma S, and it becomes `pendt t`. Entries pending on another thread `u` stay pending through `t`'s steps. They
survive `t`'s `SGcEnd` because they name `u`, survive `SJoin` because neither thread of a join is collecting,
and survive `SPromote` because a promotion doesn't happen during the owner's collection. [V]

### Files

| File | Lines | Change |
|---|---|---|
| `Model.v` | 600 | rewritten as above |
| `Invariant.v` | 750 | cases for the new steps, `PTo` bullets, `end_place_same`, `inv_map_ents`, `set_thr_tosp` with `wd`, `fw` |
| `Theorems.v` | 318 | `th_end` in `thr_gcend`; an `SGcPass` case in `step_thread`; statements unchanged |
| `Words.v` | 617 | P2's file with threads: `pendt`, `keep_fields` per field, `gc_keep_same`/`gc_keep_set`, the `keep*` tactics |
| `Runs.v` | 347 | multi's runs: states with words and slots, `SGcPass` before `SGcEnd`, `SAllocObj` before `SAdd`, an `SHdr` pin in `route_multi_run` so that its grain's "not ready" is decided by the header |
| `Exn.v` | 522 | multi's file with P2's `exn_P2`, `exn_P2_window` |
| `Suspects.v` | 886 | P2's file with threads (`PInv`, `SInv`, `FInv` above) |
| `WordRuns.v` | 530 | P2's runs on multi's states (T is thread 0), the two new runs, `fresh_obj2` |
| `Assumptions.v`, `Makefile` | | 92 theorems |

## Theorem map (old name to merged name)

**Every name is kept.** No theorem was renamed and none was dropped, so the map is the identity on names. The
table says what changed in each statement.

| Theorems | From | Statement in the merged model |
|---|---|---|
| `inv_step`, `inv_reach`, `inv_init`, `P1_reach`, `count_exact`, `no_underflow`, `window_out_of_scope`, `window_below_own_scope`, `lgc_free_zero`, `cc_free_no_entry`, `free_zero_step`, the 7 `C4_*`/`own_change`, the 4 `floor_*`, the 17 `exn_*` except `exn_keep_run`, `main_free_nonzero`, `main_drift_cc`, `nokeep_cc`, `route_run` (43) | multi | **unchanged** (also P2's copies of them have multi's statement) |
| `main_window_P1`, `noC4_window_P1`, `route_window_floor`, `route_window_collections`, `route_multi_run`, `exn_keep_run` (6) | multi | the place of a held entry carries the word read (`PHeld 0 2 (WObj 1 true None)`); entries carry slot `0` |
| `winv_init`, `sinv_init` (2) | P2 | unchanged |
| `winv_reach`, `P2_reach`, `P2_window`, `P2_unwalked`, `P2_tospace`, `exn_P2`, `exn_P2_window`, `pinv_step`, `pinv_reach`, `sinv_reach`, `suspect_bit`, `one_entry_per_object`, `grain_decides`, `grain_cas`, `out_shallower`, `copySuspect_follows`, `route_retry_out`, the runs of `WordRuns.v` except `early_restore_F1_stale` (8) | P2 | thread-indexed only: `base` gone (multi's per-thread `tb`), `reach route keep` to `reach route keep own`, `gc s` to `gc (thr s t)` for a quantified `t`, `PList 0 L` to `PList t L`, `fdepth` to `fwin` (thread, depth), `PHeld`/`POut` with the clear's thread, `stk s`/`floor s` to `thr s 0`'s |
| `P2_idle`, `P2_list`, `clear_on_header`, `clear_flips_bit`, `F_copySuspect`, `copy_not_in_window`, `pass_over`, `copy_no_tospace_entry`, `winv_step`, `sinv_step`, `finv_step`, `finv_reach`, `F_current`, `early_restore_F1_stale` | P2 | changed in content: next section |
| `route_two_collections`, `route_two_collections_run` | new | |

## Statements that changed in content, and why

| Theorem | Old (P2) | Merged | Why |
|---|---|---|---|
| `P2_idle` | `gc s = None` | `forall t, gc (thr s t) = None` | any thread's running collection may have pending entries. The per-thread form is `P2_list` |
| `P2_list`, `clear_on_header`, `clear_flips_bit` | the list is `k <> 0 \/ gc s = None` | `gc (thr s k) = None` | the same condition read per thread. Before: another thread's list (never collected) or T's while T isn't collecting. Now every thread collects, so it is "the list's thread isn't collecting". This matches the restored premise of `SMoveList`/`SClearList` |
| `F_copySuspect` | conclusion: P2's 5 facts | the same plus `co (ec e) = t /\ co n = t` | **stronger**: the pointer copySuspect follows is from `t`'s chunk into `t`'s to-space |
| `copy_not_in_window` | `gc s = Some m -> m <= cd (ec e) -> fdepth (ew e) = None` | adds the premise `co (ec e) = t` | without it the statement is false. Another thread's out-of-list entry may point into its own chunk at depth >= `m`. That chunk isn't in `t`'s from-space (ownership), so the case dropped is not a copy case |
| `pass_over` | at `t`'s `SGcEnd`, every entry `at_object` | `at_object s e \/ exists u, u <> t /\ pendt s u e` | when `t`'s pass ends, another thread `u` may be in its copy phase with entries pending on its own pointers. None is pending on `t` |
| `copy_no_tospace_entry` | `gp s = false -> no PTo k L` (any `k`) | `gp (thr s t) = false -> no PTo t L` | during `t`'s copy phase another thread may be in its pass with to-space entries. The other-thread half is lemma S, in `SGcCopy`'s premise (see Premises) |
| `winv_step`, `sinv_step` | `route = true -> ...` | `+ own = true` | the `SGcCopy` case uses ownership (the key argument) |
| `finv_step`, `finv_reach`, `F_current` | hypothesis `FInv s0`; mark `= gcn s` | no `FInv s0` hypothesis; mark `= (t, gcn (thr s t))`; `finv_step` for `route = keep = own = true` (was any `keep`) | `FInv` follows from `WInv` (the mark is in `pendt`), so it needs no start hypothesis. It is proved where `WInv` is |
| `early_restore_F1_stale` | `fw = 1` | `fw = (0, 1)` | the mark names the thread |

None of these weakens a claim that the source models made about the code. The changes either restate T's
special case per thread (`P2_idle`, `P2_list`, `clear_*`, `copy_no_tospace_entry`, `pass_over`), add facts
(`F_copySuspect`), or drop a hypothesis (`F_current`). `copy_not_in_window` drops only a case that no copy
can reach. [I: a reading of each pair of statements; there is no mechanized comparison]

## Runs

All are **[V]**. `s0` is multi's start: T and thread 1, object 1 at slot 0 of chunk 1, a suspect, its entry in
T's list.

| Run | Variant | What it shows |
|---|---|---|
| multi's 9 (`main_window_P1` ... `route_multi_run`) | | as in `MULTI-NOTES.md`, with words |
| `main_window_P2`, `main_stray_cas`, `main_bit_lost` | main | P2's runs from multi's `s0`. In `main_bit_lost` the second object is in thread 1's list |
| `route_window_gc` | route, T alone (`s0w`) | P2's: a collection of T inside its own window copies an object, follows the pointer, frees at count 0. The grain then clears on the header |
| `early_restore_P2`, `_F1`, `_F1_stale`, `_follow`, `early_start_route_P2` | early restore, T alone (`s0e`) | P2's. `estep`'s `EEarly` and `EFollow` take the thread |
| **`route_two_collections`** (new) | route, 3 threads | two clear sets out (T's, thread 1's), T and the thief collecting depth 3 at once. Each has copied an object, and each has a `pendt` entry for its own thread (`pendt s 0 ...`, `pendt s 2 ...`). Both clear-set entries are `at_object` |
| **`route_two_collections_run`** (new) | same | continued: both passes follow their own pointers, both from-space chunks are freed at count 0, both collections end (`fw` marks `(0,1)` and `(2,1)`). The thief's grain then clears T's entry on object 1's header |

The new run extends multi's `run_multi_window` (same first 10 steps; the collections now copy instead of freeing
straight away). It is the run the task asked for: two threads collecting while clear sets are out, with words in
play. It is one run. The theorem for all runs is `winv_step`.

## Premises (still assumed), with code lines

Nothing that the two source models assumed was dropped. The table lists every premise that remains, and marks
new or changed ones.

| Premise | In the model | Code | Status |
|---|---|---|---|
| **A1** (an add is on a live chunk, at the object's current header) | `SAdd`, `Model.v:357-361` | `es.c:97-108` | assumed [I]; fails on main in the pattern of issue 287 |
| An add stores only if its mark set the bit | `SAdd`'s last premise | `es.c:100-104` | read from the code (P2) |
| **T1** (the list `t` takes at `d` points into `t`'s own chunks of depth <= `d`) | `STake`, `:392-396` | `es.c:219-258`, `S.sml:999` | assumed; ownership clause [I] (multi) |
| **Free premise** (no list or to-space list entry of any thread points into a chunk a collection frees) | `SGcFree`, `:464-469` | walked lists: `isPinnedInFreedChunk`, `hhc.c:1170-1190`; others: lemma S and G | assumed (as before). Through `is_list` it now also covers to-space lists |
| **Lemma S at the copy** (every list entry at the copied address is in `t`'s walked lists) | `SGcCopy`, 9th premise, `:555-564` | `hhc.c:1712-1888` | assumed (P2) |
| No to-space entry of **another** thread at the copied address | `SGcCopy`, 12th premise | same | **assumed** (lemma S). P2 proved this premise redundant, and the merged model still proves the own-thread half (`copy_no_tospace_entry`). The other-thread half is new to state, because only now can another thread be in its pass while `t` copies |
| **Ownership of copies** (`own = true -> co c = t`) | `SGcCopy`, 13th premise (**new**) | the from-space is the current thread's heaps, `hhc.c:375-380`, `:413-415` | read from the code [I]. Same reading as multi's `SGcFree` rule. Needed for the key argument |
| **Copy into the collecting thread's own to-space** (`co n = t`) | `SGcCopy`, last premise (**new**) | `forwardHHObjptr`/`relocateObject` allocate in the collecting thread's to-space, `hhc.c:1712-1888`, `:1048-1140` | read from the code [I]. Needed so that a pending entry's copy is in `t`'s to-space, so it survives other threads' `SGcEnd` and joins |
| **Serial clear and list moves not during that thread's collection** | `SMoveList`, `SClearList`, last premise (**restored**, now per thread) | callers at 8fc581924: `HM_HH_zip` (`hierarchical-heap.c:240`), `HM_HH_clearSuspectsAtDepth` (`:357`), `HM_HH_promoteChunks` (`:408`, `:479`), `splitHeapForCC` (`:763`) | [I]: each runs on the thread that owns the heap, outside its local collection. Needed for two reasons. A serial clear during `t`'s collection could CAS a forwarding pointer under a pending entry. And a move during it could take a pending entry out of the walked depths. P2 had the premise for T and multi had dropped it, which multi could do because it had no words |
| The pass visits every walked entry before the end | `SGcEnd`'s "none left", `:476-481` | `hhc.c:677-693` | modelled reading [I]. What follows from it is proved (`pass_over`) |
| Copies before the pass | `SGcCopy`'s `gp = false`, `SGcPass` | `hhc.c:465-665` before `:677` | [I] (P2) |
| The copy keeps the suspect bit | `SGcCopy`'s `b' = b` | `hhc.c:1048-1140` | [I] (P2) |
| A set bit is never cleared by a pin change | `SHdr`, `:537-541` | `pin.c:57-133`, `:169-181` | [I] (P2) |
| Fresh object names | `SAllocObj` | none | a convention for ghost names |
| G (a collection keeps objects pinned below its depth) | inside the free premise | | assumed; fails on main (issues 282, 287) |
| Scheduler premises of `SSteal`, `SJoin`, `SUnfork`, `SPop`, and `scope_ok` | `:505-525`, `:429-434` | `S.sml:793-861`, `:1340-1374`, `abp-deque.c:110-142`, `thread.c:224-345` | read from the code [I] (multi) |
| `SPromote` not during the owner's collection | `:364-366` | hierarchical-heap.c merges | [I] (multi) |

C4 is as in multi. For clear-set entries it is derived (`C4_window_own`, `window_out_of_scope`). For list
entries it is still inside the free premise and lemma S.

## What remains, with estimates

| Item | Estimate |
|---|---|
| Derive lemma S, including its new other-thread to-space half (task paths, fork depths, the barriers; the invariant of `proofs/weakcells-forward/`, with PR 293's cap as a hypothesis) | 1 to 2 weeks [I] |
| Derive T1's two clauses (same model) | about a week, shared with the row above [I] |
| G | days; fails on main |
| Derive the "not during its own collection" premise of `SMoveList`/`SClearList` from a model of runtime calls | half a day, with a per-thread "in a runtime call" flag [I] |
| `gcn` restarts at 0 when a thread id is reused by `SSteal` (`th_new`). So the mark `(t, n)` tells collections apart only within one life of a thread id. `F_current` is still proved, and what carries "written by the running collection" is `pendt`. A global counter would make the mark unique | hours |
| Merge with `proofs/parclear-route-paths/` (the other agent's extension of multi). Both append steps after multi's 22, so the step list and `inv_step`'s positional cases will conflict at the end; new premises are last in both | half a day to a day [I], depending on what paths changes in `Inv` |
| P2's open items, unchanged: the stray CAS on a pointer (hours), the serial clear decided by its own header read (half a day), `PIN_DOWN` (hours), keep or drop decided by the pin (half a day), deferred frees (half a day) | as listed |
| Multi's open items, unchanged: a thread ending with a lost clear set (1 to 2 days), exceptions in several threads (half a day), a scheduler model (days) | as listed |
| A projection from the merged model to either source model, mechanized | about a day |
| `README.md` body and `results/SUMMARY.txt` still describe the published one-thread model; `check.py`/TLC not rerun (not required) | 1 hour for the text |

## How to check

```
cd proofs/parclear-route-merged/rocq
make clean
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
rocqchk -o -Q . PCR PCR.Words PCR.WordRuns PCR.Exn PCR.Suspects PCR.Runs PCR.Theorems
```

The last lines should be `closed under the global context: 92 of 92 (expected 92)` and `check: OK`, and
rocqchk should report `Axioms: <none>`. [V]

- **Timing.** The clean build took 20 s wall and rocqchk 14 to 17 s (queue history, one core each). The
  machine was shared, with 13 to 14 cores of other jobs running beside them. Rocq 9.3.0, switch `nml`. [V]
- **Statement comparison.** A scratch script (not kept), run in
  `proofs/`, printed every theorem in the two source folders' `Assumptions.v` whose statement differs here.
- **Two traps met while porting `WordRuns.v`:**
  - `fresh_obj` from `Runs.v` stops when a state has more layers of words, because `cbn` turns the tests into
    matches it no longer splits. `fresh_obj2` unfolds `updw` and splits without unfolding `Nat.eqb`.
  - `reflexivity` on `fw s 2 0 = (0, gcn (thr s 0))` ran for minutes: conversion compared two states
    structurally. `vm_compute` first fixes it.
