# `make_entangled`'s walk and the route's floor: does the restore have to come after the commit?

2026-12-03. Marks: **[V]** checked (by Rocq, by a run of `check.py`, or read in the code at the line given);
**[I]** inferred, not checked by a machine. Depths: 1 is the root heap, larger is deeper. "An entry deeper than
its object" means the entry's list depth L is larger than the depth dX of the object's heap (L > dX); the READMEs
of `weakcells-forward` and `parclear-route` call this "an entry above its object".

Code read: `fork/fix-entangled-unpin-depth` 358949955 (fork PR 50, the cap; on main 8fc581924) for `decheck.c`
and `assign.c`; `fork/try-parclear-no-lgc` a4e8dce65 (the route) for the scheduler, the deque, the clear and the
collector. `decheck.c:384-458` is the same text on upstream main ad125186b.

## The answer

1. **Yes, with the cap in, the walk still makes an entry deeper than its object.** [V: code reading; Rocq
   `walk_deep_entry`, in a run MaPLe's scheduler allows] The cap bounds the walk's depth by the root's heap depth
   and the thread's depth. It doesn't look at the objects the walk reaches, and an immutable root can point up to
   a mutable object in a shallower heap. The invariant "L <= dX" of `weakcells-forward` is false with the walk.

2. **That entry can be parked in a grain's output while its object is copyable** (object at depth dX, unpin depth
   lowered to a value in dX .. L-1 by a second walk, entry in the list of depth L). [V: Rocq run `w10`; `check.py`
   `solo-walk`]

3. **Whether a collection can then copy the object depends on the scheduler, not on the heap.**
   - With no restriction on which forks are stolen, an early restore fails: the walk alone reaches F1
     (`S_fails_walk`, `F1_walk`, `P2_fails_walk`; `check.py` `solo-walk.route-early`, 14 steps). [V] The run needs
     a thread whose fork at depth 2 is stolen while its fork at depth 1 is not.
   - MaPLe's deque doesn't produce that order: a thief takes a thread's shallowest fork first
     (`abp-deque.c:110-142`). [V: code reading] With that as a premise (the stolen forks on the reader's path are
     closed downwards), the generalized invariant holds and **no collection copies an object that has an entry in
     a grain's output** (`out_not_copied`, `out_not_copied_sf`), nor one that has an entry deeper than it
     (`deep_not_copied`). [V: Rocq] So for this source an early restore is safe in the model.

4. **So: the route does not need restore-after-commit because of the walk, provided the steal order holds. I
   would still keep the restore after the commit.** The safety of an early restore would rest on a property of
   the scheduler (and on the model's other premises, below) instead of on the floor, which the thread itself
   controls; the commit is a short serial loop, so the later restore costs nothing measurable [I]; and the same
   steal-order argument, not the cap, is what would make it safe.

A side result [I]: the published failure `solo.route-early` (source `assign.c:217`) has the same shape, a thread
that collects depth 1 while it had a stolen fork at depth 2. The entangled write needs a destination of a
concurrent thread, so a stolen fork on the writer's path, and the steal order then gives a stolen fork at depth 1
as well. If that is right, `parclear-route`'s "it must come down only after the commit" is a requirement of its
model's scheduler (any steal order), not of MaPLe's. Not mechanized for the uncapped write.

## The code argument

**The read barrier's precondition.** `Assignable_readBarrier` (`assign.c:36-72`) calls `manage_entangled` on the
value it loaded only if the holder is a suspect outside the global heap (`:47`) and `decheck` fails on the value
(`:52`): the chunk's label is not ordered for the reader (`decheck.c:295-318`). The unstolen right side of a fork
runs after the join, at the parent's depth (`Scheduler.sml:794-815`, then `g ()`), so an unordered label means a
fork with a thief on the other side, still unjoined. [I: the same premise as the model's `SEnt1` and its D1]

**The depth the walk uses.** `manage_entangled` computes `unpinDepth = lcaHeapDepth(reader, allocator)`
(`decheck.c:484`), caps it by the root's heap depth unless that is 0, and by `currentDepth` (`:489-492`). If the
root must be managed, the walk starts at `newUnpinDepth = min(root's unpin depth, unpinDepth)` or `unpinDepth`
(`:509`, `:517`). [V]

**The walk.** `make_entangled` (`:384-458`), for an object that is not yet `PIN_ANY` at or below the depth
(`:408`):
- immutable: recurse into every field (`:416-421`, `trueObjptrPredicateClosure`: no test on the field's heap or
  depth), with the depth lowered to the object's own unpin depth if it is pinned lower (`:420`), then pin it
  (`:422`);
- mutable: pin it at `min(old, unpinDepth)` (`:412`; `pin.c:99-104`, no test on the object's depth);
- then, mutable and not a suspect: `ES_add` to `HM_HH_getHeapAtDepth(current thread, unpinDepth)` (`:448-451`).

Nothing compares `unpinDepth` with the reached object's depth. [V] The same walk runs from the write barrier's
entangled branch when the source is immutable (`assign.c:217`). [V]

**A reachable case.** [I: built from the code, not run] The root task (depth 1) allocates an array `arr` and a
ref `r`, and forks; L (depth 2) forks into LL and LR (depth 3), LR stolen.
1. LR allocates the tuple `T = (0, r)` (an up pointer to `r`) and `obj = ref T` in its heap, and stores `obj`
   into `arr`: `obj` is pinned `PIN_DOWN` at 1 (`assign.c:189-190`).
2. LL reads `arr[0]` and gets `obj` (entangled; `obj` pinned at 1, listed at depth 1). LL reads `!obj`: the
   holder `obj` is a suspect at depth 3, `T` is unordered, `lcaHeapDepth` is 2, the cap gives min(2, 3, 3) = 2,
   `T` is unpinned, so the walk runs at depth 2 and reaches `r` at depth 1: **`r` pinned at 2, entry in LL's
   list of depth 2.**
3. LR stores a second tuple `T' = (1, r)` directly into `arr` (`T'` pinned `PIN_DOWN` at 1); LL reads it: the walk
   runs at min(1, 2) = 1 (`:509`), `r` is `PIN_ANY` at 2 > 1, so its unpin depth becomes 1 (`:408`, `:412`); it is
   a suspect, so no new entry (`:448`).
4. At the join of LL and LR the clear of depth 2 (`Scheduler.sml:805`, `:860`) finds `r` "not ready"
   (`PIN_ANY`, 1 < 2; `entanglement-suspects.c`, `clear_suspect_par_safe`) and moves the entry to the output for
   depth 1. `r` itself is unpinnable by a collection that has depth 1 in scope (unpin depth 1 >= its depth 1;
   `hierarchical-heap-collection.c:1272-1277`, `:1818`).

**Why the collection of depth 1 can't run there.** The thread collects depths `minDepth .. currentDepth`, one
more level per successful pop of its deque's bottom (`hierarchical-heap-collection.c:259`, `local-scope.c:7-16`).
The deque is indexed by depth (`bot` is the current depth, `:233`), holds the unstolen forks at depths
`top .. bot-1`, and a steal takes index `top` (`abp-deque.c:110-142`). LR was stolen at depth 2, so the fork at
depth 1 had been stolen before; it stays unjoined while L's subtree runs, and the pop at depth 1 fails. [V: code
reading for the deque; I: for forks of ancestor threads on the path, by induction over the steals, which is
`DC_step` in the model]

In general: the walk's depth u is at most the depth F of a stolen, unjoined fork on the reader's path (the fork
that separates it from the root's owner); with the steal order, every fork at depths 1 .. F-1 of that path is
stolen too; those at depths dX .. u-1 stay so while the entry is deeper than its object (a join only shortens
that range); so the entry's thread can't collect depth dX, and no other thread owns that heap's collection.

## What was mechanized

**Rocq** (`make check`: 47 of 47 closed under the global context; no `Admitted`, `admit`, `Axiom`, `Parameter`).
[V]

- `Invariant.v`: `stolen s t d` (the fork of t's path at depth d has a thread on its other side); `good` is
  generalized: an entry may be deeper than its object if every fork of its thread at depths dX .. L-1 is stolen;
  a grain's output may be at or below its object's depth if the fork at dX is stolen. `Preserve.v` is adapted
  (joins: `j_stolen_J`, `j_stolen_nJ`, `good_join`; collections: `collect_entry_at_copy` uses
  `scope_not_stolen`). The 29 earlier theorems are unchanged in statement and still hold.
- `Walk.v`:
  - the steps `W_walk` (read barriers) and `W_walkwb` (the write barrier's entangled branch), on top of
    `Cap.v`'s capped write: any depth `u <=` the capped depth of the root; the reached object is any live object
    in the chain of the root's owner or in an ancestor heap of it; it is pinned at `min(old, u)` and gets an
    entry at depth u of the current thread's chain;
  - with the premise `sched_sf` at the walk (stolen forks of the thread's path closed downwards):
    `inv_stepw`, `inv_reachablew`, `P2_entry_walk`, `lemma_S_walk`, `P2_copySuspect_walk`, `out_not_copied`,
    `deep_not_copied`; `capwb_le_fork` (the write's capped depth is at most the fork that separates the writer
    from the destination's owner);
  - the premise as an invariant: `DC_step` (kept by every step when a steal happens only if every fork of the
    forking thread's path is already stolen), `sf_runs` and `out_not_copied_sf` (in such runs the walk needs no
    premise), `walk_deep_entry` (such a run with an entry at depth 2 for an object at depth 1: not vacuous, and
    "L <= dX" is false there);
  - without the premise: `walk_depths`, `walk_not_sf`, `walk_deep_any`, `S_fails_walk`, `F1_walk`,
    `P2_fails_walk`: a 13-step run with no entangled write, in which a collection copies X while X's entry is in
    a grain's output, and the next collection's `copySuspect` follows the stale forwarding pointer.

**`check.py`** (a copy of `parclear-route`'s with a `walk` step and a `walkpin` step; `checkpy/check-walk.diff`,
`checkpy/results.txt`, `checkpy/solo-walk.route-early.txt`). [V] All exhaustive:

| scenario | variant | result |
|---|---|---|
| `solo` (as published, `assign.c:217` on) | `route-early` | fails as published (5,494 states) |
| `solo-none` (neither source) | `route-early` | every property holds |
| `solo-walk` (the walk, `assign.c:217` off) | `route-early` | **fails**: F1 in 14 steps, and the count and free properties (12,434 states) |
| `solo-walk` | `route` | every property holds |
| `e-walk` (the same with E, so the fork at depth 1 is stolen) | `route-early` | holds, except `WindowFloor`, which is the early restore itself (87,952 states) |
| `e-walk` | `route` | every property holds |

`solo` is the steal order the deque doesn't produce (T's fork at depth 1 unstolen, with a stolen fork below it
that the walk needs); `check.py` has two depths and doesn't model that fork.

## Premises

- The model's level and premises as in `README.md`: atomic steps, sequential consistency, the weak-cells design
  for a freed chunk (upstream main has counts instead), barriers and scope read from the code by hand.
- The root of a read barrier's walk is concurrent data (another thread's heap, deeper than the separating fork);
  the write barrier's source is ordered for the writer. [I, as `SEnt1` and `C_WBE`]
- The reached object is in the chain of the root's owner or in an ancestor heap of it. [I: what a pointer stored
  at allocation can refer to without entanglement]
- The steal order (`sf_steal`): read in `abp-deque.c`; not a model of the scheduler.

## What remains

- **Lazy steals.** The model steals at the fork; MaPLe steals a fork later, while its owner is deeper. The
  stored facts ("the forks at dX .. L-1 are stolen") only become truer, but the model as a whole doesn't have the
  interval between a fork and its steal (README gap 2).
- **Objects the root reaches in a third thread's heap** (an entangled pointer inside the root): pinned by `SPin`,
  their entry is not a step. Such an entry can be deeper than the fork between its thread and the object's
  owner, which the invariant's ownership clause excludes. Not examined.
- **The global heap.** The cap is skipped for a root at depth 0 (`decheck.c:490`); the model has no depth 0.
- **Issue 287** (a read's pin and add racing the owner's collection) and weak memory: outside the atomic model.
- **Upstream main's counts** and the concurrent collection aren't in this model; `check.py` has them at two
  depths only.
- **A test.** The reachable case above was not run. A probe in `ES_add` and in the grain that compares the
  entry's depth with `HM_getObjptrDepth` would count such entries by site.
- **A change in the code** would remove the dependence on the scheduler: in `make_entangled`, list a reached
  object at `min(unpinDepth, its own depth)`, or have the grain's "not ready" test compare with the object's own
  depth. Neither was modelled.

## Files

| file | what |
|---|---|
| `Invariant.v`, `Preserve.v` | changed: `stolen`, the generalized `good`, and the proofs that use it |
| `Walk.v` | new: the walk, the premise, the theorems and the two runs |
| `Assumptions.v`, `Makefile` | 47 theorems; `Walk.v` in the build |
| `checkpy/` | the diff against `parclear-route/check.py` (origin/main of mpl-evidence), `run.sh`, the results table, one full output |
| `README.md` | a pointer to this file at the top; otherwise as it was |

Build: `make ROCQ="opam exec --switch=nml93 -- rocq compile"` (Rocq 9.3.0), under a minute on a shared machine, as a light job.
