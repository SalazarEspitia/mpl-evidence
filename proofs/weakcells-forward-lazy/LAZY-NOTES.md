# Lazy steals, objects of a third thread's heap, and depth 0: the three gaps of WALK-NOTES.md

2026-12-03. Follows [`WALK-NOTES.md`](WALK-NOTES.md), whose "What remains" lists the three gaps. Marks: **[V]**
checked (by Rocq, or read in the code at the line given); **[I]** inferred, not checked by a machine. Depths: 1 is
the root heap, larger is deeper, 0 is the global heap. dX is the depth of an object's heap, L the depth of the list
that holds its entry, u the walk's depth, fd(a, b) the depth of the fork that separates threads a and b.

Code read: `fork/try-parclear-no-lgc` a4e8dce65 for the scheduler, the deque and the promotion
(`Scheduler.sml`, `abp-deque.c`, `thread.c`, `stack.c`); `fork/fix-entangled-unpin-depth` 358949955 for
`decheck.c`, `assign.c`, `init.c`, `hierarchical-heap-collection.c`, `local-heap.c`; `fork/gc-depth0-one-heap`
561d10e69 for design E. Nothing was built or run in MPL, and `check.py` was not changed or run.

## Results

| gap | result |
|---|---|
| 1. lazy steals | **Closed in the model.** `sched_sf` is now a theorem of a model of the deque (`lazy_sched_sf`), and the walk's theorems hold with lazy steals (`lemma_S_lazy`, `out_not_copied_lazy`, `deep_not_copied_lazy`, `P2_*_lazy`). [V: Rocq] They hold for **any** choice of the promoted frame. Promoting a younger frame breaks the scheduler, not the collector (`young_double_run`, `young_stuck`). [V: Rocq, for the model's run] At a4e8dce65 the release build cannot make that choice: the flag is used in assertions only. [V: code] |
| 2. third thread's heap | **Yes, such an entry can be deeper than the fork** between its thread and the object's owner (`third_deep_entry`). [V: Rocq] **The theorems hold under one premise** (ENT, below): the object is already pinned at or below the fork between the root's owner and its own owner. [V: Rocq] **Without the premise a run breaks P2** (`third_S_fails`, `third_P2_fails`). [V: Rocq] The premise is what the read barrier gives for any entangled pointer; it is not proved here. [I] |
| 3. depth 0 | **Closed in the model, with A4 as a premise.** Chunks of depth 0, the skipped cap, no local collection of depth 0 after the boot, design E's collection before the boot: the invariant and the walk's theorems hold (`lazy_inv`, `depth0_stays`). [V: Rocq] The code claims are confirmed at the lines below. [V: code] |

`make check`: **71 of 71** theorems closed under the global context (the 47 earlier ones and 24 new), no `Admitted`,
`admit`, `Axiom` or `Parameter`; `rocqchk -o` on `Lazy`, `Walk` and `Assumptions`: "Modules were successfully
checked", `Axioms: <none>`. [V]

**The 47 earlier theorems keep their statements.** Seven of them mention `Inv` (`inv_init`, `inv_step`,
`inv_reachable`, `inv_stepc`, `inv_reachablec`, `inv_stepw`, `inv_reachablew`), and `Inv`'s definition changed
(next section), so those seven say something slightly different: same text, a more general invariant. The other 40
(P2, lemma S, F, the runs, `out_not_copied`, `deep_not_copied`, `DC_step`, ...) don't mention it and are the same
statements. The proofs in `Theorems.v` and `Cap.v` changed in five lines each (a weaker premise of the collection
lemmas, `pre_weak`).

## What changed in the invariant

`Invariant.v`, `Preserve.v`:

- `chunk_ok`: a chunk's depth is at least 0 (was 1).
- `good` (the depth facts of an entry) is one of three cases:
  - `goodA`: the case of `Walk.v`, word for word;
  - `goodB` (gap 2): the object belongs to another thread, is concurrent for the entry's thread (dX > fd), and is
    **pinned at or below fd**; the entry's depth is at least the unpin depth and at most its thread's depth. The
    entry's depth is otherwise free: it may be deeper than fd. The owner can't unpin the object while the two
    threads are apart (the unpin depth is below the object's depth and stays so across the owner's joins); when
    the two threads join each other the object is at the joined depth, the entry is at most there, and the entry
    is `goodA` again (`good_join_B`);
  - depth 0 (gap 3): nothing is required of an entry for an object of depth 0.
- The collection lemmas take a premise `collect_pre'` that allows, in place of the scope rule, "no entry exists"
  (for design E's collection before the boot).

The ownership clause of `Walk.v` ("the entry's thread owns the object, or min(L, dX) <= fd") is false for the
`goodB` entries; what replaces it there is the pin.

## Gap 1: lazy steals

### The code [V unless marked]

- **A `par` does not fork.** The frame waits on the stack. A promotion (`doSpawn`, `Scheduler.sml:587-651`) makes
  it a fork at the thread's current depth: the right side is pushed on the deque's bottom with that depth
  (`:636`) and the thread goes one deeper (`:637`). Promotions come from the heartbeat handler (`:885-890`) and
  from the start of a `par`'s body when a token is spare (`tryPromoteNow`, `:1069-1080`, `:1101`).
- **The promoted frame is always the oldest promotable one.** `GC_HH_findNextPromotableFrame`
  (`thread.c:386-409`) and `GC_HH_forkThread` (`:454-`, the frame at `:499`) both call
  `getPromoStackOldestPromotableFrame` (`stack.c:338-360`). The `youngestOptimization` flag reaches C
  (`ssa2-to-rssa.fun:1734-1741`) but the parameter is `ARG_USED_FOR_ASSERT` (`thread.c:388`, `:456`): it is read
  in assertions only (`:405`, `:506`, `:527`). **So a release build promotes the oldest frame whatever the flag
  says.** What a release build does not check is (i) the token invariant under which the scheduler passes the
  flag (`assertTokenInvariants`, `Scheduler.sml:222-235`), which doesn't matter for the choice, and (ii) that the
  promo stack's first promotable frame is the stack's oldest (`assert(pframe == findPromotableFrame(...))`,
  `thread.c:404`, `:505`; a release build prints a warning if it had to skip two frames, `stack.c:352-355`). The
  task's worry, "the youngest path is checked only by a debug assertion", applies to (ii) and to any later change
  that makes the flag select the frame, not to this commit's release build.
- **A thief takes the deque's top** (`ABP_deque_try_pop_top`, `abp-deque.c:110-142`): the lowest index, and the
  index is the depth (`pushBot` at `bot`, which is the current depth: `setDepth`, `:145-189`,
  `Scheduler.sml:1323`, `:1346`, `:1372`). The thief's thread starts at depth + 1 with its own, empty deque
  (`Scheduler.sml:1366-1374`).
- **The join pops the bottom** (`syncEndAtomic`, `Scheduler.sml:772-868`): if `popDiscard` succeeds (`:793`) the
  right side was not stolen, the thread joins alone (`:798-799`) and clears depth - 1 (`:805`); if it fails the
  thread waits for the right side's thread and joins with it (`:826-838`, `:848`, `:860`). The join does not
  compare the popped entry with the frame.
- **A thread changes worker only with an empty deque.** [I] A thread suspended for a concurrent collection is
  pushed on the bottom of its worker's deque (`Scheduler.sml:1277`) and a thief can take it only after everything
  above it; `setDepth` dies on a non-empty deque (`abp-deque.c:160-168`). This is why the model gives each thread
  its own deque.

### The model (`Lazy.v`)

A layer over the model's state: per thread, the deque `dq t` (the depths of its entries, top first) and the frames
`fr t` (oldest first; `None` unpromoted, `Some k` promoted when the thread was at depth k); and a `boot` flag.

| step | what | code |
|---|---|---|
| `L_spork` | a `par`: a new unpromoted frame; no fork | `Scheduler.sml:1091-1102` |
| `L_seq` | the youngest frame ends unpromoted | (no scheduler call) |
| `L_promote` | an unpromoted frame allowed by the policy `pol` becomes a fork at the thread's depth: the path grows by `false`, the depth is pushed on the deque's bottom | `:587-651`, `thread.c:454-` |
| `L_steal` | the deque's top: a new thread on the right side of that fork, **whatever depth the owner is at** | `abp-deque.c:110-142`, `Scheduler.sml:1366-1374` |
| `L_join_fast` | the youngest frame is promoted and the pop succeeds: the model's `SJoinLocal` | `Scheduler.sml:793-805` |
| `L_join_slow` | the pop fails (empty deque): the model's `SJoinSteal` with the thread on the right side of this frame's fork | `:826-862` |
| `L_base` | every step of `Walk.v` that is not a fork or a join, the walk with **no premise** (`sched_any`) | |

`pol` is `pol_oldest` (no unpromoted frame is older: the code) or `pol_any`.

**The deque's invariant** (`LQ`, proved for every step, `lstep_inv`). For each thread there is a depth a, the
deque's top: the deque holds exactly the depths a .. cur - 1; every fork of the thread's path at depths 1 .. a - 1
has a thread on its other side; no fork at depth a or deeper has; the thread is on the left side of the forks at
depths a .. cur - 1.

From it [V: Rocq]:

- `lazy_sched_sf`: `sched_sf` holds at every thread of every reachable state. The premise of `Walk.v` is gone;
  what replaces it is the model of the deque.
- `fast_join_alone` (inside `lstep_inv`): a successful pop means that the fork at the thread's depth has nobody
  on its other side, so `L_join_fast` is a join of the model. The step itself asks only for the pop.
- `steal_enabled`: whenever a deque is not empty its top can be stolen; the shape `L_steal` asks of the owner's
  path is no restriction.
- `lazy_inv`, `P2_entry_lazy`, `lemma_S_lazy`, `P2_copySuspect_lazy`, `out_not_copied_lazy`,
  `deep_not_copied_lazy`: the invariant and the walk's theorems, for any `pol`.
- `lazy_frames`, `fast_join_own` (`pol_oldest` only): the promoted frames are the oldest frames and are the
  thread's deepest forks, so the entry a join pops is its own frame's.

**Run, not vacuous** (`lazy_steal_depths`, `lazy_deep_entry`): W promotes two frames (depth 3, deque [1, 2]); only
then two thieves take depth 1 and then depth 2; the walk leaves an entry at depth 2 for an object at depth 1.

### What breaks if a promotion takes a younger frame (`pol_any`)

Not the steal order: the deque is indexed by depth whichever frame is promoted, thieves still take the shallowest
fork, `LQ` and all the theorems above hold (`lazy_inv` is for any `pol`). [V: Rocq] What breaks is the match
between frames and forks:

1. W has two frames, older O and younger Y (Y is inside O's body). Y is promoted first: the fork of depth 1. Then
   O: the fork of depth 2. The nesting is now the wrong way round.
2. A thief takes the deque's top, depth 1: Y's right side. The deque holds depth 2, O's right side.
3. Y ends. Its join pops the bottom and succeeds, with O's entry. By the code's rule Y's right side was not
   stolen, so W runs it in sequence: **it runs twice** (`young_double_run`: the step is enabled while the thief
   holds that right side). [V: Rocq for the state and the step; I for "runs twice", the model has no code to run]
4. O is left with an empty deque, and nobody holds its right side (the entry was discarded): the fast join needs
   a pop, the slow join waits for a thread that never comes. **W never passes O's join** (`young_stuck`: neither
   join step is enabled in that state). [V for that state; I that it stays so]

If both entries are stolen instead, the slow joins merge the thieves in the wrong order: O's thief, at depth 3, is
joined when W is at depth 2, which leaves a heap deeper than its thread. [I: code reading, not modelled; the
model's `L_join_slow` refuses that join]

So oldest-first is a requirement of the scheduler's own correctness (each right side run once, joins in nesting
order). The collector's invariants don't depend on it.

## Gap 2: objects the root reaches in a third thread's heap

### The code [V unless marked]

`make_entangled` (`decheck.c:384-458`) pins a reached object only if it is not already `PIN_ANY` at or below the
walk's depth (`:408`), but it **lists a mutable object whenever its suspect bit is clear** (`:448-451`), at depth u
of the current thread's chain, with no test on the object's heap. So for an object A of a third thread Z, reached
by reader W through a root in R's heap:

- u <= fd(W, R) (the cap). If W and R are closer to each other than to Z, then fd(W, Z) = fd(R, Z) < fd(W, R), and
  u can be larger than fd(W, Z): **the entry is deeper than the fork between its thread and the object's owner.**
  The clause of `Walk.v`'s invariant fails.
- That entry is in W's chain. Z's collections don't walk it. It is safe only as long as Z can't copy A.

**The premise ENT.** R's heap holds a pointer to A, an object that is concurrent for R. Such a pointer comes from
an entangled read by R (or by a thread whose heap R's inherits), and `manage_entangled` pins what it reads as
`PIN_ANY` at `lcaHeapDepth` = fd(R, Z) or less (`decheck.c:484-519`), or from a walk, which pins what it reaches
(`:412`, `:422`). So A is pinned at or below fd(R, Z). [I: this is MaPLe's entanglement invariant, "an object
reached through an entangled pointer is pinned at or below the fork"; the model has no pointers, so it can't state
who holds a pointer to what, and ENT is a guard of the step] With ENT, the new unpin depth min(old, u) is at most
min(fd(R, Z), fd(W, R)) <= fd(W, Z), which is `goodB`.

**In the code the entry is probably not even added.** [I] While R (or the thread that read A for it) is apart
from Z, its own entry for A stays in its chain (a list of depth L is cleared at the join to depth L, and L <=
fd(R, Z) means R and Z have joined), so A's suspect bit is set and `:448` adds nothing. The model has no suspect
bit and adds the entry always, which is the stronger result.

### The model

`L_walk3` (read barriers) and `L_walk3wb` (the write barrier's entangled branch): `W_walk` and `W_walkwb` with the
reached object any live object, under a guard `ent`:

- `ent_pinned` (ENT): the object is pinned at some depth <= fd(the root's owner, the object's owner).
- `ent_any`: no guard.

With `ent_pinned` [V: Rocq]: `lstep_inv`, and so every theorem of gap 1's list; `other_thread_not_copied` (no
collection copies an object that has an entry of another thread); `third_deep_entry` (a reachable state with an
entry at depth 2 of W's chain for an object of Z's heap at depth 2, the fork between W and Z at depth 1).

With `ent_any` [V: Rocq]: `third_depths`, `third_S_fails`, `third_P2_fails`. The run: Z steals W's fork of depth
1, R its fork of depth 2; Z allocates A at depth 2, unpinned; R's root at depth 3 points to A; W's walk (u = 2)
pins A at 2 and lists it at depth 2 of W's chain; Z collects depth 2 and copies A; W's entry is at a forwarding
pointer in a live chunk.

**The change of `weakcells-forward-walkfix` (list a reached object at min(u, dX)) does not cover this case.** In the
run above u = dX, so the change leaves the step as it is, and the run is a run with the change too. [I: by
reading that folder's notes; not built there] The third-thread case rests on ENT with or without that change. With
ENT, both are safe.

## Gap 3: depth 0

### The code claims, checked [V]

| claim | where |
|---|---|
| `min-collection-depth` must be > 0, default 2 | `init.c:482-486`, `:556` (358949955) |
| a local collection's shallowest depth is at least `max(desiredScope, thread->minLocalCollectionDepth, ...)`, and `desiredScope` is at least 1 | `hierarchical-heap-collection.c:255-257`, `local-heap.c:89-90` |
| a collection whose shallowest depth would be 0 is skipped | `hierarchical-heap-collection.c:266` |
| before the deque is registered (before the boot) there is no local collection at all on main | `:224` |
| the cap by the source's depth is skipped for a source at depth 0 | `decheck.c:489-491` |
| the read barrier does nothing for a holder at depth 0 | `assign.c:47` |
| the write barrier adds no entry for a destination at depth 0 | `assign.c:208` |
| the write barrier's entangled branch is not taken for a destination at depth 0, but its source may be at depth 0: this is where the skipped cap applies | `assign.c:213-217` |
| a chunk of depth 0 is labelled with the root's id or the bogus id, and `decheck` passes for both, so no read barrier calls `manage_entangled` on a depth-0 object | `decheck.c:35-50`, `chunk.c:109`, `hierarchical-heap.c:646-649`, `decheck.c:599-605` ([I] for "the root's id is ordered for everyone", computed by hand from `:295-318`) |
| the concurrent collection moves chunks between lists, not objects | `concurrent-collection.c:217-226`, `:364-381` ([I] for the rest of that file) |
| **design E** (561d10e69): the root heap is collected only if `HM_HH_canCollectRootHeap`: no deque, before the boot, thread at depth 0, heap at depth 0 | `hierarchical-heap.c:1368-1373`, `:1338-1340`; `local-heap.c:91-103` |
| E: otherwise a shallowest depth of 0 is skipped as on main | `hierarchical-heap-collection.c:286` |
| E: "before the boot" ends for good when the original thread leaves depth 0 or at `Parallel_init` | `hierarchical-heap.c:1326-1340`, `thread.c:75`, `parallel.c:5-11` |
| E: the collection asserts that nothing is remembered at depth 0 | `hierarchical-heap-collection.c:328-331` |
| the boot: the original thread goes from depth 0 to 1 | `Scheduler.sml:1415-1417` (a4e8dce65) |

### The model

- `Z_alloc0`: a new chunk of depth 0, any label, by any thread, at any time (more than the code does: [I] nothing
  was found that allocates at depth 0 after the boot).
- `Z_ent0`: for an object of depth 0, a pin with **any** unpin depth and an entry at **any** depth of any thread's
  chain. This covers the skipped cap (`decheck.c:489-491`: for a bogus label `lcaHeapDepth` is arbitrary, and only
  the thread's depth bounds it) and the walk reaching a depth-0 object from any root. `W_walk` of `Walk.v` reaches
  depth-0 objects too (they are ancestor data for everyone).
- **No local collection of depth 0 after the boot** is `scope_ok`'s `1 <= m` in `Model.v`, unchanged.
  `depth0_out_of_scope`: no collection copies or unpins an object of depth 0. `depth0_stays`: after the boot, in
  every step of the layer, an object of depth 0 stays at its address.
- `Z_collect0`: design E's collection, depths 0 .. cur, allowed only while `boot = false` and under **A4**, here
  "no entry exists" (`ents = []`). `inv_collect0`: with no entry, the collection keeps the invariant whatever its
  scope is.
- `Z_boot`: the flag. Promotions and steals need it.

**A4 is a premise.** `Z_collect0` is guarded by it: a run in which E collects depth 0 while an entry exists is
not a run of this model, and the theorems say nothing about it. A4 ("before the boot nothing is entangled and
there is no suspect") is being proved separately in `proofs/depth0-a4/`; this folder doesn't depend on that proof
and doesn't check it.

**One more premise, P0.** [I] An immutable object of depth 0 points only to objects of depth 0 (everything it
could point to when it was allocated, before the boot, was at depth 0). So a walk from a depth-0 root reaches only
depth-0 objects, which `Z_ent0` covers. A walk from a depth-0 root to a deeper object with the cap skipped is not
a step of the model.

## Premises, before and after

| premise | `weakcells-forward-walk` | here |
|---|---|---|
| steal order (`sched_sf`, or `sf_steal` for `DC_step`) | a premise | **a theorem** of the deque's model (`lazy_sched_sf`) |
| steals happen at the fork | built in | **gone**: a fork is stolen at any later time (`L_steal`) |
| the deque holds a thread's unstolen forks by depth, thieves take the top, the join pops the bottom | read in the code | **modelled** (`dq`, `LQ`); per-thread deque and no thread migration are [I] |
| a promotion takes the oldest frame | not in the model | modelled; needed only for `fast_join_own`, not for the safety theorems |
| the reached object is in the chain of the root's owner or an ancestor heap | a premise of the step | **dropped**; replaced for the other objects by **ENT** (pinned at or below the fork between the root's owner and the object's owner) |
| depth >= 1 everywhere | built in | **gone**: depth 0 exists; **A4** for E's collection before the boot; **P0** |
| atomic steps, sequential consistency, the weak-cells design for a freed chunk, barriers and scope read by hand | as in `README.md` | the same |
| the walk's root is concurrent data (read) or ordered data (write) | [I] | the same |

## What remains

| item | estimate |
|---|---|
| **ENT as a theorem.** Needs who-points-to-whom in the model: a pointer layer over the heap, the read barrier as the only way to get a concurrent pointer, and the suspect bit. | 3 to 5 days, +/- 2 |
| **The suspect bit.** With it, `L_walk3`'s entry is probably unreachable for a concurrent third-thread object (above). Small once the pointer layer exists; alone, about 1 day. | 1 day, +/- 0.5 |
| **P0** and "nothing allocates at depth 0 after the boot": a code search and, if wanted, a depth-0 root in the walk step. | 0.5 day, +/- 0.5 |
| **A4**: in `proofs/depth0-a4/`, not here. | (other work) |
| **Thread migration** (a suspended thread stolen as a continuation) and the per-worker deque: the model has one deque per thread. A worker layer would make "a thread changes worker only with an empty deque" a theorem. | 1 to 2 days, +/- 1 |
| **`check.py`** has no promotion step and two depths; a lazy-steal scenario there would be a second, independent check of gap 1. Not done. | 1 day, +/- 0.5 |
| **A test** in MPL for the promotion order: an assertion-free probe that counts, at each join, whether the popped entry is the joining frame's (it must always be). Not written; no MPL run was made. | 0.5 day, +/- 0.5 |
| Issue 287, weak memory, upstream main's counts, the concurrent collection: outside this model, as in WALK-NOTES.md. | unchanged |

## How to check

```
cd proofs/weakcells-forward-lazy
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
rocqchk -o -Q . WCF WCF.Lazy WCF.Walk WCF.Assumptions
```

Rocq 9.3.0. `make` ends with "closed under the global context: 71 of 71 (expected 71)" and "check: OK";
`rocqchk` with "Modules were successfully checked" and `Axioms: <none>`. Both take about a minute each on a shared
machine (light jobs; the machine was shared and busy when they ran here).

## Files

| file | what |
|---|---|
| `Lazy.v` | new: the layer, the three gaps' steps, `LQ`, the theorems and the runs |
| `Invariant.v` | changed: `chunk_ok` (depth 0), `good` in three cases (`goodA`, `goodB`, depth 0) and their lemmas |
| `Preserve.v` | changed: the lemmas on `good` for the new cases (`good_join_B` is new), `collect_pre'` |
| `Theorems.v`, `Cap.v` | 5 lines each: `pre_weak` at the collection lemmas |
| `Walk.v` | 2 lines: the depth-0 case in `inv_walk_entry` |
| `Model.v`, `Runs.v` | unchanged |
| `Assumptions.v`, `Makefile` | 71 theorems; `Lazy.v` in the build |
| `README.md` | a pointer to this file; `WALK-NOTES.md`, `checkpy/` as copied |

The 24 new theorems, as `Assumptions.v` lists them: `lstep_inv`, `lazy_inv`; `lazy_sched_sf`, `steal_enabled`,
`P2_entry_lazy`, `lemma_S_lazy`, `P2_copySuspect_lazy`, `out_not_copied_lazy`, `deep_not_copied_lazy`, `lstep_FR`,
`lazy_frames`, `fast_join_own`, `lazy_steal_depths`, `lazy_deep_entry`; `young_not_oldest`, `young_double_run`,
`young_stuck`; `other_thread_not_copied`, `third_depths`, `third_S_fails`, `third_P2_fails`, `third_deep_entry`;
`depth0_out_of_scope`, `depth0_stays`.
