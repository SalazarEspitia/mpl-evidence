# Removing the walk's dependence on the steal order: two candidate changes

2026-12-03. Follows [`WALK-NOTES.md`](WALK-NOTES.md). Marks: **[V]** checked (by Rocq, by a run of `check.py`, or
read in the code at the line given); **[I]** inferred, not checked by a machine. Depths: 1 is the root heap, larger
is deeper. dX is the depth of the object's heap, L the depth of the list that holds its entry, u the walk's depth,
D the depth being cleared.

Code read: `fork/fix-entangled-unpin-depth` 358949955 (fork PR 50) for `decheck.c`, `entanglement-suspects.c`,
`chunk.c` and `Scheduler.sml`. Nothing was built or run in MPL.

**Update, 2026-12-04.** The hazard below was then reproduced in MPL, by a test program that is not in this
repository: on main ad125186b the reader's write was lost in 200 of 200 rounds per run (a probe counted each step).
Change (a) is now the fork branch `fix-walk-list-depth` (c9184d549),
[fork PR 55](https://github.com/SalazarEspitia/mpl/pull/55), and removes it: 0 of 3,200 rounds; a variant with a gap
of two depths, 0 of 1,000. The program, the commands and the counts are in that PR ("How to reproduce", "Testing").
An independent review of the branch corrected two points of these notes and added one, each marked below in italics:
why X stays in place during the walk, the depth-0 exception, and the space the longer entry keeps. This model is of
main at 300aaf276 with fork PR 36's weak cells: it has no per-chunk suspect counts, which ad125186b has.

## Result

1. **Change (a) works in the model, with no premise on the scheduler.** (a): `make_entangled` lists a reached
   mutable object at `min(u, dX)` and leaves its pin as it is. Rocq proves the old depth fact "L <= dX" again
   (`shallow_reachablea`, `depth_a`). From it follow lemma S, P2, `out_not_copied` and `deep_not_copied`, all with
   no premise on the steal order. Walk.v's failing runs (`S_fails_walk`, `F1_walk`, `P2_fails_walk`) are blocked
   (`S_walk_blocked_a`, `F1_walk_blocked_a`, `P2_walk_blocked_a`). [V: Rocq] In `check.py`, `solo-walk.route-early`
   failed with F1 in 14 steps; under (a) every property holds. [V: check.py]
2. **Change (b), read literally, is wrong for the runtime.** Reading (b1): the grain treats an entry as "not
   ready" only if `ud < min(D, dX)`. The model's collection is safe under it. Rocq proves lemma S in a weaker
   form, P2 and `out_not_copied`, all with no premise; Walk.v's runs are blocked. [V: Rocq] But
   `deep_not_copied` is false (`deep_copied_b`). And in the code, (b1) clears the suspect bit of an object in a
   heap shallower than the list, earlier than the code does today. That is the read hazard below. [I: code
   reading; the model has no reads]
3. **Reading (b2) keeps the suspect bit but still needs the scheduler.** (b2): the grain also holds back an
   object above the clear, to the output for `min(ud, dX)`. Lemma S and `out_not_copied` are false under it with
   no premise (`S_fails_b2`). [V: Rocq; `check.py` `solo-walk.route-early` with b2 fails with F1 in 13 steps]
4. **Recommendation: (a).** `SKETCH.diff` has it: 5 lines in `decheck.c`, plus a comment. Its cost is one
   `HM_getObjptrDepth` per newly listed mutable object. That does not change the walk's asymptotic work or span,
   and the pins do not change. The entry, and with it the suspect bit, lives until the join at dX. The correctness
   argument requires exactly that. [I for the cost; V for the model]

## The code reading: what the entry and the pin are for

**The entry and the suspect bit.** An entry in a heap's suspect list keeps the object's suspect bit set until a
join clears that list. That happens at the join whose new depth is the list's depth
(`Scheduler.sml:980-1027` → `ES_clear`/`clear_suspect` `entanglement-suspects.c:56-76`, or the grains
`clear_suspect_par_safe` `:269-303` when there are more than 10,000 suspects, `Scheduler.sml:989`). [V] The read
barrier checks a loaded value only if the holder is a suspect (`assign.c:36-72`, `ES_contains`). [V, as read
for WALK-NOTES.md] So a suspect bit must stay set for as long as a thread that is concurrent with the object's
heap can read the object. The heap's depth is dX. Anyone who holds X and is separated from X's owner by a fork at
a depth in dX .. u-1 is concurrent until that fork joins.

**The pin.** `pinObjectInfo(..., unpinDepth, PIN_ANY, ...)` (`decheck.c:412`, `:422`) keeps the object from being
moved by a local collection while a concurrent reader holds it. It is unpinnable once `ud >= dX`
(`tryUnpinWithDepth`, `pin.c:175`). So for a reached object with dX < u, the walk's pin is vacuous for any
collection that includes depth dX. [V: code] Such a collection needs no stolen fork at dX or below on the
collector's path, which is what the route's floor protects. [I, as in WALK-NOTES.md]

**The hazard in the code today** [I: code reading when written; reproduced 2026-12-04, see the update above]. In the code today the walk lists X (dX = 1) at
u = 2. The entry is then cleared at the join of depth 2. `clear_suspect` sees `ud = 2`, which is not `< 2`, so it
CASes the suspect bit off. That happens while the fork at depth 1 may still be open. Meanwhile, the down-pointer
write barrier adds X only if X is not already a suspect (`assign.c`, `if (dd > 0 && !ES_contains(NULL, dst))`).
So the walk's entry at depth 2 takes the place of the entry at depth 1 that the write barrier would have made.
A concrete case:

- X is at depth 1, and the fork at depth 1 is stolen by R. The left side forks LL and LR at depth 2.
- LR builds `T = (0, X)` and `obj = ref T`, and stores `obj` into an array.
- LL reads `arr[0]` and then `!obj`. The walk from T at u = 2 pins X at 2 and lists it at 2.
- LR writes `X := Y`, with Y at depth 3. X is already a suspect, so no entry is made at depth 1.
- The join at depth 2 clears X's suspect bit.
- R reads `!X = Y` with no check, then `Y.f = Z` with no check. A local collection by the owner may then move Z
  under R.

Under (a) the walk lists X at depth 1, so the bit stays set until the join at depth 1. This was a reading of the
code; a probe and a test program later showed every step (update above).

**(a) is right for the runtime** [I]:
- The entry goes to `HM_HH_getHeapAtDepth(thread, min(u, dX))`. That depth is at most the thread's current depth,
  so the heap is in the reader's own chain. It is created if missing, as it is today for u.
- dX is stable while the reader runs:
  - If dX <= u, X's heap is a common ancestor of the reader and the owner. It merges upward only at a join that
    waits for the reader.
  - If dX > u, the min is u and nothing changes.
- X is pinned at that point (`assert(isPinned(new_ptr))`, `:439`), so `HM_getObjptrDepth(new_ptr)` reads the
  chunk the object stays in. *Corrected 2026-12-04 (the branch's review): the pin is not the reason, since it is at u >= dX,
  which a collection of dX treats as unpinnable (`tryUnpinWithDepth`; "vacuous" above). X stays in place during the
  walk because no local collection includes depth dX while the stolen fork at u is open, and the concurrent
  collector doesn't move objects. The entry goes to the reader's own chain at dX (for a thief, a fresh heap merged
  into X's chain at the joins), and the joins carry it to the dX-join. "X's heap is a common ancestor" holds for an
  object reached without an earlier entanglement; one reached through an earlier entanglement may be on another
  branch, its depth read while that branch joins, but the list depth is still at most u, so its bit is never
  cleared earlier than without (a).*
- The pin is left unchanged, at `min(old, u)`. Lowering it to dX would change nothing for a mutable object: both
  values are `>= dX`, so both are unpinnable, and the clear's test gives the same answer at D = dX. It would
  matter only if applied to immutable objects. There it feeds `:420`'s depth for the recursion and could keep
  objects of a third thread pinned longer.
- For depth 0 (the global heap) the sketch keeps u, as PR 50 does for the root (`:489-491`). *Added 2026-12-04
  (the branch's review): in the C code the suspect bit of a depth-0 object has no effect, since the barriers never manage a
  read through a depth-0 holder (`assign.c:18`, `:47`, `:208` at ad125186b), so the early clear there loses
  nothing; the depth-0 hazard is that exemption, with or without a walk.*

**(b) as stated is wrong for the runtime** [I]. The grain's test is `pinType == PIN_ANY && ud < lenOutput`
(`entanglement-suspects.c:282`). Comparing also with dX leaves two choices:
- **(b1)** Not ready only if `ud < min(D, dX)`. For an entry deeper than X with `dX <= ud < D`, the code today
  moves the entry to `output[ud]` and keeps the bit. (b1) clears the bit instead, so it widens the hazard above.
  It also changes only the parallel clear: the serial clear (`:59`) still uses `ud < D`. And it costs a depth
  lookup for every suspect in every grain.
- **(b2)** Also not ready if `dX < D`, with output at `min(ud, dX)`. This keeps the bit, but only in the grain.
  The serial clear, used up to 10,000 suspects, would need the same change. It also costs a lookup per suspect.
  The model shows it still needs restore-after-commit (or the steal order), because an object held back to
  `output[dX]` with `ud >= dX` is copyable while its entry is out.

## Models

All in this folder, built on Walk.v's model. Walk.v's runs are reused as written.

| file | what |
|---|---|
| `Fix.v` | (a): `stepa` is Cap.v's steps plus the walk (`A_walk`, `A_walkwb`) with the entry at `Nat.min u dX`, the pin unchanged, and no `sched` premise. `Shallow`: every entry at an object's header has L <= dX, and a grain output has L < dX. Run `x5..x7`: Walk.v's walk under (a) |
| `InvB.v`, `PreserveB.v` | copies of `Invariant.v` and `Preserve.v` with a different `good`. Ownership is up to `min(L, dX)`; a pin at most L when L < dX; L at most the thread's depth; a grain's output strictly above the object. No clause on stolen forks |
| `FixB.v` | (b1): `stepb` is the steps of Cap.v with the grain steps that output at `ud >= dX` excluded (`grain_bad`), plus the walk as the code has it (entry at u, no `sched`) |
| `FixB2.v` | (b2): grain outputs at `ud > dX` are excluded, and `B2_grainobj` adds the hold-back to `output[dX]` |

The model has no reads and no suspect bit. The read hazard is therefore outside it, and gap 9 of `README.md` ("no
suspect is lost") stays open.

## Theorems (77 in `Assumptions.v`, all closed under the global context) [V: Rocq]

- **(a)**: `inv_stepa`, `inv_reachablea`, `shallow_stepa`, `shallow_reachablea`. Then the depth invariant
  `depth_a`, which replaces Walk.v's weakened "L <= dX": L <= dX, and a grain output is strictly above dX. Then
  `no_deep_a` (no entry outside a taken clear set is deeper than its object), `P2_entry_a`, `lemma_S_a` (entries
  at the copied object's depth, in a walked list), `P2_copySuspect_a`, `out_not_copied_a`, `deep_not_copied_a`.
  Then the blocked runs `S_walk_blocked_a`, `F1_walk_blocked_a`, `P2_walk_blocked_a`. Last, `fixa_run`: in Walk.v's
  run the cap is still 2 and X is at depth 1, the entry lands in the list at depth 1, and the collection of depths
  1..2 walks it. So lemma S is not vacuous.
- **(b1)**: `inv_stepb`, `inv_reachableb`, `depth_b` (a grain output is below dX; L is at most the thread's depth),
  `P2_entry_b`, `lemma_S_b` (only dX <= L, in a walked list), `P2_copySuspect_b`, `out_not_copied_b`, the blocked
  runs `S_walk_blocked_b`, `F1_walk_blocked_b`, `P2_walk_blocked_b`, and `stepb_not_bad`. Then
  `walk_grain_blocked_b`: the step `w9 → w10` is excluded. Last, the counterexample `deep_copied_b`: after the
  walk and E's join (`y7`), the collection of depths 1..2 copies X while its entry is at depth 2.
- **(b2)**: `rz9`, `S_fails_b2`: the run w1..w6 (walk), E's join, the take at depth 2, and the grain holding X back
  to `output[1]`. Then the collection of depths 1..2 copies X with its entry out and not walked.

`rocqchk -o` on `Walk`, `Fix`, `FixB`, `FixB2` and `Assumptions`: "Modules were successfully checked", `Axioms:
<none>`. [V] No `Admitted`, `admit`, `Axiom` or `Parameter` in any source (`make check`). [V] Clean build and check
took 15.7 s wall, as a light job on a shared machine with other jobs running.

## `check.py` (`checkpy/`) [V]

`check.py` is `check-walk.diff` applied to `parclear-route/check.py`, with a `--fix none|a|b1|b2` option added
(`check-fix.diff`). Its change (b) applies to the grain only, as in the code. `run-fix.sh` runs 9 preset/variant
pairs × 4 settings, and `results-fix.txt` has all 36 results. All runs are exhaustive, and none took over 2 s.

| preset.variant | none | a | b1 | b2 |
|---|---|---|---|---|
| `solo-walk.route-early` | F1 etc. (14 steps) | **holds** | holds | F1 etc. (13 steps) |
| `solo-walk.route`, `e-walk.route`, `solo.route`, `window.*`, `solo-none.route-early` | holds | holds | holds | holds |
| `e-walk.route-early` | only `WindowFloor` | same | same | same |
| `solo.route-early` | fails as published | fails | holds | fails |

- `WindowFloor` is the early restore itself, not a safety failure.
- `solo` has the uncapped write barrier (`assign.c:217`, before PR 50) as its source, not the walk. PR 50's cap
  bounds that write's entry by the object's depth (Cap.v, `cap_le_source`), so it is not a case for (a). (b1)
  passes it because it clears instead of parking.

## Cost of (a)

- **Work** [I]: one `HM_getObjptrDepth(new_ptr)` for each mutable object the walk newly lists. It sits inside the
  existing `!ES_contains` branch, so it does not run for objects that are already suspects. Immutable objects
  never pay it.
  - The function masks the pointer to its chunk and follows the chunk's union-find `levelHead` chain to the
    representative (`chunk.c:509-519`, `:658-660`). The chain has no path compression in this variant, so its
    length is the number of level merges not yet compressed, usually 1-2.
  - The same call already runs once per managed root (`decheck.c:489`).
  - The walk already does a pin CAS and an `ES_add` store per such object, so the added work is a constant
    factor on the read barrier's slow path. The walk's work stays O(objects reached).
- **Span**: unchanged. The walk is sequential inside one read barrier, and (a) adds O(1) to each step. [I]
- **Space** [I]:
  - No pin changes. So no object is unpinned later, and no local or concurrent collection reclaims less.
    Entries are not roots: `copySuspect` drops an unreached unpinned one.
  - The entry word (one `objptr` in a suspect chunk) lives in the list at dX until the join at dX, instead of
    until the join at u. The object's suspect bit lives as long. During that time, reads from X through
    `Assignable_readBarrier` take the `decheck` path. That is the cost of correctness, not overhead.
  - A collection that includes depth dX walks one more entry, as it would for the write barrier's entry.
  - The chunk's suspect count (upstream main's PR 278) stays above zero longer. A chunk holding a pinned or live
    suspect is not freed in either case. *Added 2026-12-04 (the branch's review): if X dies before the dX-join, its chunk is
    still kept from a concurrent collection until then (`concurrent-collection.c:1030` at ad125186b), where without
    (a) it was released at the u-join: at most one chunk per listed object, as for the write barrier's entries.*
- **Under MaPLe's cost model**: (a) adds O(1) work per entangled object listed and no span. That cost is charged
  to the reading task's entanglement management, which is already outside the disentangled bounds. [I]

## What remains

- **A test.** *Done 2026-12-04 (update at the top): reproduced on main, removed by (a).* When written: no MPL
  program was run. The hazard in the code today and the effect of (a) were both found by
  reading the code. A probe would test them:
  - In `make_entangled`, count entries with `unpinDepth > HM_getObjptrDepth(new_ptr)`.
  - In `clear_suspect`/`clear_suspect_par_safe`, count bits cleared for objects whose depth is below D.
  - Run it over the entanglement tests, then build the program sketched above as a regression test.
- **Upstream main.** The sketch is against `fork/fix-entangled-unpin-depth` (PR 50). Upstream main ad125186b has
  the same `make_entangled` text (WALK-NOTES.md), so the change carries over, but this was not applied there.
- **Objects of a third thread** reached by the walk (dX > u): unchanged by (a) and still not examined
  (WALK-NOTES.md).
- **Lazy steals, weak memory, issue 287, upstream's counts in Rocq**: as in WALK-NOTES.md.
- **The serial clear** is not changed by any option here. Under (a) it does not need to change. [I]

## How to check

```
cd proofs/weakcells-forward-walkfix
make check      # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
rocqchk -o -Q . WCF WCF.Fix WCF.FixB WCF.FixB2 WCF.Walk WCF.Assumptions
sh checkpy/run-fix.sh
```

`make check` expects 77 closed theorems. `SKETCH.diff` applies with `git apply` to `runtime/gc/decheck.c` at
358949955 (checked against a copy of that file). [V]
