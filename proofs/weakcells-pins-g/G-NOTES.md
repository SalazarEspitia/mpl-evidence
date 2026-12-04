# Assumption G: remembered sets and pin kinds (2026-12-03)

This folder is a copy of `weakcells-forward-walk/`. Everything there is unchanged. Two files are new: `Pins.v` (the
model and the proof) and `PinsRuns.v` (the runs). `Makefile` and `Assumptions.v` list them.

Tags: **[V]** means checked by Rocq in this folder. **[I]** means it comes from reading the code or is an inference,
and no machine has checked it.

Code references are to MaPLe main at 8fc581924. `hhc.c` is `runtime/gc/hierarchical-heap-collection.c`. Fork PR 45 is
`fork/fix-lgc-drop-pin-any` at 929cfa14d.

## Result

**G, as stated here.** An object is *pinned below its depth* (`pb`) when its unpin depth is less than the depth of
its heap; this is `hhc.c:1818`'s test.

- `G_collect` **[V]**: under PR 45's rule and the root rule `RFixed` (below), a local collection never copies such an
  object, never unpins it, and never frees its chunk. This holds whether the object is in the collection's scope or
  not.
- `G_pinned_live` **[V]**: in every reachable state, such an object's chunk is Live. No free of any kind frees it.
- `G_retired` **[V]**: no retired chunk (EBR's) holds such an object.

**G's other half (remembered-set completeness).**

- `G_other_half` **[V]**: every object pinned below its depth is reached from the remembered set (`kp`), in one of
  three ways:
  - an entangled entry, with the object `PIN_ANY`;
  - a down-pointer entry that the collection keeps;
  - a chain of the walk's edges from an object that is itself reached.
- `G_kept` **[V]**: a collection whose scope holds the object keeps it.
- `literal_completeness_fails` **[V]**: the literal form, "every such object has an entry", is false even with both
  fixes. The walk's non-root objects get no entry of their own (`decheck.c:410`, `:416`); they are kept through the
  root's entry and the scan.

**The rule matters.**

- `issue282` **[V]**: with main's rule (`FMain`, `hhc.c:1615`), G fails, whatever the root rule. This is issue 282.
- `root_no_entry` **[V]**: with PR 45's rule and the code's root rule (`RCode`), G also fails. This is a new
  candidate bug (below).
- The proof uses PR 45's rule in one case only: the walk reaching an object through a down pointer.
- It uses `RFixed` in one case only: a walk root that is already `PIN_ANY` and whose unpin depth is lowered.

All 60 printed theorems are closed under the global context. `rocqchk -o` on `WCF.Pins WCF.PinsRuns` reports
`Axioms: <none>`. No source file contains `Admitted`, `admit`, `Axiom` or `Parameter`, and nothing uses functional
extensionality.

## Model additions (Pins.v), with the code they model [I]

A state is Walk.v's state plus three things:

| Part | What it is | Code |
|---|---|---|
| `rs` | Remembered-set entries: `(object, Some f)` for a down pointer from depth `f`, `(object, None)` for an entangled entry. An entry lives in its object's heap and moves with it at joins, so the model stores no heap. | `assign.c:190-201`; `decheck.c:425-429`; `hhc.c:1402-1427` |
| `pk` | Pin kind: `true` for `PIN_ANY`, `false` for `PIN_DOWN`. | `pin.c:96-103`, `:117-119` |
| `ed` | A ghost: the walk's edges `(p, y)`, for "the walk reached `y` through a field of the immutable `p`". | `decheck.c:416-421` |

The steps:

- **`X_pindown`**: the write barrier's down pointer. The object is pinned `PIN_DOWN` at `min(old, f)` (`pin.c:96`).
  The kind becomes `PIN_DOWN` if the unpin depth goes down (`pin.c:103`). An entry is added if the header changed or
  `f` is the unpin depth (`assign.c:182-201`).
- **`X_root`**: the walk's root, pinned `PIN_ANY` at `min(old, u)`. The walk handles an object unless it is `PIN_ANY`
  at or below `u` (`managed`, `decheck.c:490`). An entry is added per the rule:
  - `RCode`: only when the pin kind changes, and not for `PIN_DOWN` at 1 (`decheck.c:410`, `:425`, `:505`);
  - `RFixed`: whenever the root is managed, except `PIN_DOWN` at 1. `RFixed` is a candidate change; it is not
    implemented anywhere.
- **`X_child`**: an object the walk reaches through a field of `p`. `p` was handled by the walk (pinned `PIN_ANY` at or
  below `v`). The step makes the object `PIN_ANY` at `min(old, v)`, records the edge, and adds no entry. The pointer is
  either up or internal (`AC`), or down, and then premise D below applies.
- **`X_collect`**: a local collection with Walk.v's free choices of copies, unpins and fate. Two things are new:
  - **It keeps what the code keeps.** Every chunk holding a `kept` object stays Live. `kept` covers:
    - phase 1's entries: entangled entries, and down-pointer entries that pass the filter (`hhc.c:1558-1640`);
    - the scan of kept objects, which keeps `PIN_ANY` objects in scope (`markAndAdd`, `hhc.c:1232-1331`; `PIN_DOWN`
      objects are left alone at `:1282`).

    The chunk-level keep comes from `hhc.c:1445` and `:805`. The filter is the only thing `frule` changes:
    - `FMain` keeps a down-pointer entry from `f` only if `f <= ud` (`hhc.c:1615`);
    - `FPR45` also keeps the object if it is `PIN_ANY` (PR 45's `LGC_markAndScan` at the dropping branch).
  - **The remembered set after the collection** (`rs_after`):
    - unchanged outside the scope;
    - in the scope, the surviving down-pointer entries (`hhc.c:1640`), plus one entangled entry per kept `PIN_ANY`
      object (`hhc.c:1410-1415`).
- **`X_free`**: any other free (the concurrent collection's sweep, EBR). It takes premise C.
- **Every other step** is one of Walk.v's, with `rs`, `pk` and `ed` unchanged.
- **`xstep_base`** **[V]**: every step is a step of Walk.v's system (`stepw sched_sf`), so all of Walk.v's theorems hold
  for the base state.

**Region pinning.** The code has none beyond the chunk level. A chunk with any kept object is moved whole to the
pinned list (`hhc.c:1445`, `:805`). The model's per-chunk `fate` covers this **[I]**.

**Pins and atomicity.** Pins are atomic with the read, so issue 287 is excluded, as the task allows. Collections are
one atomic step, as in every model here.

## Premises, before and after

**Before** (parclear-route's README, "Free premise" row): G was assumed. It held by code reading for one atomic
collection, "given that the remembered set has an entry for every such object, which nobody has proved".

**After:** G is proved **[V]** under these premises:

- **A. Atomicity.** A collection is one step, and a pin is atomic with its read (issue 287 excluded).
- **C. Other frees.** A free other than the local collection's frees no chunk that holds an object pinned below its
  depth (`X_free`).
  - For EBR this follows from G itself: a retired chunk holds none (`G_retired` **[V]**).
  - For the concurrent collection it is assumed. `CC_tryUnpinOrKeepPinned` (`concurrent-collection.c` around
    600-700) is not modelled.
- **D. Down pointers.** When the walk goes through a down pointer, the object it reaches already has a
  remembered-set entry (`X_child`'s second case) **[I]**.
  - The usual source is the down pointer's own entry (`assign.c:192`).
  - This is not checked for every order of events. `assign.c:192` adds no entry when the pin fails and `dd` is not
    the unpin depth. A case where D fails would need an object pinned lower first by a walk, with no entry.
- **The walk's shape.** The walk covers pointers that are up, internal, or down with premise D. A pointer into a third
  thread's heap is not covered, the same gap as in Walk.v.
- **Rules.** `FPR45` and `RFixed`.

What G needs from the remembered set is `kp`, not "every pinned object has an entry".

## Runs (PinsRuns.v) [V]

Threads 0, 1 and 2. Each run builds a concrete reachable state of Pins.v's system.

**(a) `issue282`, with `FMain` and either root rule.** This is issue 282's sequence: the walk lowers the unpin depth,
the entry is forgotten, and the object is freed.

1. Thread 1 (depth 2) allocates V, then forks locally and allocates Y (depth 3).
2. A down pointer from depth 2 pins Y `PIN_DOWN` at 2, with entry `(Y, from 2)`.
3. Thread 0 reads V. The walk's root is V (`PIN_ANY` at 1, with an entry), and through V's down pointer it reaches Y,
   which becomes `PIN_ANY` at 1. Y has no new entry.
4. Thread 1 collects depth 3. The filter at `:1615` drops Y's entry (2 > 1). Nothing else keeps Y.
5. Y's chunk is freed while Y is pinned at 1, below its depth 3.

`pr45_keeps`: in the same state, PR 45's rule keeps Y. That state is reachable under `FPR45`/`RFixed`, where G holds.

**(b) `root_no_entry`, with `FPR45` and `RCode`.**

1. Thread 2 (depth 3) allocates P and Y.
2. Thread 1 reads P. The walk pins P `PIN_ANY` at 2 with an entry, and reaches Y through an internal pointer: Y is
   `PIN_ANY` at 2, with no entry.
3. Thread 0 reads Y directly. Y is now the walk's root and is lowered to 1. Y is already `PIN_ANY`, so `pinChange` is
   false and no entry is added (`decheck.c:425`).
4. Threads 1 and 2 join, and P and Y move to depth 2. P is now unpinnable (2 >= 2). The collection drops P's entry
   (`hhc.c:1569`/`:1602`) and frees Y's chunk while Y is pinned at 1 < 2.

**(c) `literal_completeness_fails`.** After step (b)2, Y is pinned below its depth and has no entry, under
`FPR45`/`RFixed`.

### Is (b) a real bug? [I]

Not confirmed. The model has no pointers. In the code, Y also survives if a kept object reaches it. So the code-level
run needs two more conditions:

- the object through which thread 0 reached Y no longer points to Y;
- Y shares no chunk with a kept object.

The model allows both. No MPL program was run.

**A candidate fix** is `RFixed`: in `make_entangled`, add the root's entangled entry whenever the root is managed, not
only when `pinChange` (`decheck.c:425`). It is not implemented, and it would need its own review and test.

## What this gives parclear-route's free premise

**What it gives.** `free_unwalked` **[V]** covers an entry of a suspect list, other than a taken clear set's input
(`KCS`), that meets two conditions:

- it is in a list the collection does not walk;
- its object is in the collection's scope.

For such an entry, the object is pinned below its depth (Invariant.v's `good`, with C4), and the collection keeps the
object's chunk.

This is the "lists it does not walk" half of `SGcFree`'s premise in `parclear-route-multi/rocq/Model.v:298-313`, for
pinned objects. The other part of that half is lemma S: an object the collection copies has no entry there. Lemma S is
proved in weakcells-forward and weakcells-forward-walk, and holds here through `xreach_base`.

**Under what conditions.** It holds under `FPR45` and `RFixed`, with premises A, C and D. With main's rule it does
not hold (issue 282).

**What it does not cover:**

- entries in a clear set, a grain or an output (the window), which this model does not cover either;
- entries whose object is outside the scope, which no collection here frees.

## What carrying it into parclear-route-multi needs (not done)

1. **Bring the state and the keep rule over.** Move `rs`, `pk` and `ed`, and the keep rule (`kept`, `rs_after`), into
   parclear-route-multi's state and its `SGcFree`, or prove a simulation between the two models. Estimate: 1-2 days.
   - parclear-route-multi has counts, phases (`gc (thr s t) = Some m`, `SGcDrop`, `SGcEnd`) and per-thread lists, but
     no pin depths or remembered sets.
   - A simulation is likely easier than a merge: map each `SGcFree` of a chunk to a Pins.v collection whose `fate`
     frees it.
   - The main obligation is that Pins.v's atomic collection matches multi's phased one (premise A). That needs
     multi's from-space choice tied to `in_from` and its free tied to `kept`.
2. **Replace the free premise.** Swap `SGcFree`'s premise for "the chunk holds no `kept` object", and derive the old
   premise for unwalked lists from `free_unwalked` plus lemma S. Estimate: half a day to a day once step 1 is done.
3. **Make the remaining premises explicit.** Keep or discharge C (concurrent collection) and D. Discharging C needs a
   model of `CC_tryUnpinOrKeepPinned`; estimate 1-2 days. D needs a closer reading of `assign.c:182-201` against
   walk-lowered objects; estimate half a day, possibly with a further run.
4. **Decide `RFixed`.** On main the root's rule is `RCode`, so G fails there (run (b)). The merge should either carry
   `RFixed` as a stated assumption or wait for a fix.

## How to check

```
cd proofs/weakcells-pins-g
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
rocqchk -silent -o -Q . WCF WCF.Pins WCF.PinsRuns
```

- `make` prints "closed under the global context: 60 of 60" and "check: OK".
- `rocqchk` prints `Axioms: <none>`.

Both ran on 2026-12-03 as shared light jobs, each under a minute, with Rocq 9.3.0 (switch `nml93`).
