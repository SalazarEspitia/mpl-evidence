# ENT, the walk's premise: a pointer layer, two holes in the code, and what is left to prove

2026-12-04. Follows [`LAZY-NOTES.md`](LAZY-NOTES.md), whose gap 2 left one premise, ENT: an object that a walk
reaches in a third thread's heap is already pinned at or below the fork between the walk root's owner and its own
owner (`ent_pinned`, `Lazy.v`). This folder is a copy of `weakcells-forward-lazy` with one new file, `Ptr.v`. Marks:
**[V]** checked (by Rocq, or read in the code at the line given); **[I]** inferred, not checked by a machine.
Depths: 1 is the root heap, larger is deeper. fd(a, b) is the depth of the fork that separates threads a and b.

Code read: upstream `main` ad125186b, and `fork/fix-entangled-unpin-depth` 358949955 for `decheck.c` (the cap of
fork PR 50); the lines below are the same on both unless said. `assign.c`, `decheck.c`, `pin.c`,
`entanglement-suspects.c`, `hierarchical-heap-collection.c`; the join's clear in `Scheduler.sml` at
`fork/try-parclear-no-lgc` a4e8dce65. Nothing was built or run in MPL.

## Results

| question | result |
|---|---|
| Is ENT a theorem? | **ENT follows from a pointer invariant** (`ent_of_inv`), and so does "no collection copies what another thread holds" (`no_copy_of_inv`). [V: Rocq] **That the invariant holds in every run is not proved**, and with the code **it does not**: |
| Is ENT true of the code? | **No.** A run of the code reaches a walk whose reached object is pinned deeper than the fork (`ent_false_code`). The same step lets a thread hold an object of a concurrent heap pinned too deep, which a collection then copies while the thread holds it (`hole_root`, `hole_copy`, `hole_dangling`). [V: Rocq, in the model] **Hole 1**, below. |
| Does one fix close it? | The fix of hole 1 blocks that run (`fix_blocks`). [V: Rocq] **A second hole** breaks the same invariant with the fix in: a `PIN_DOWN` pin downgrades a `PIN_ANY` object, the clear drops its suspect bit, and a concurrent thread reads its field with no barrier (`hole2_root`, `hole2_copy`, `hole2_dangling`, `hole2_breaks_inv_R`). [V: Rocq, in the model] With a second fix the clear keeps the bit in that run (`fix2_keeps_suspect`). [V: Rocq] **Correction (2026-12-04): the second fix as first stated is unsound.** It closes hole 2's run but opens another, 13 steps long, which main's code does not have (`fix2-check/`). [V: bounded checker] A sound fix walks the closure again at the lower depth, or keeps two depths (under hole 2). |
| Do the holes happen in MPL? | Not tested: no MPL program was run. Each step of the two runs was read at the lines given below [V: code]; that real programs can schedule them is [I]. The holes need entanglement through a mutable object and a local collection while the reader still holds the old address. |

`make check`: **86 of 86** theorems closed under the global context (the 71 of `weakcells-forward-lazy` and 15
new), no `Admitted`, `admit`, `Axiom` or `Parameter`; `rocqchk -o` on `Ptr`, `Lazy` and `Assumptions`: "Modules
were successfully checked", `Axioms: <none>`. [V]

**The 71 earlier theorems are unchanged, in statement and proof:** no earlier `.v` file was edited. `Makefile`
(`Ptr.v` in the build, `NTHM = 86`) and `Assumptions.v` (15 lines added) are the only other changes.

## The pointer layer (`Ptr.v`)

A state of `Lazy.v` (`lstate`: the model's state, the deques, the frames) plus [V: Rocq, definitions]:

| part | what | code |
|---|---|---|
| `ed` | pointer fields, (holder, target) by address; a write adds one | `assign.c:98-226` |
| `rt t` | thread t's roots (stack, registers) | |
| `mu`, `su`, `pk` | mutable; the suspect bit; the pin type (`PIN_ANY` or `PIN_DOWN`) | `entanglement-suspects.c:5-44`, `pin.c:82-133` |

The steps (`pstep`): Lazy.v's scheduler steps (boot, spork, promotion, steal, the two joins), with the roots a thief
and a join hand over; allocation with fields from the thread's roots; the entry lists' own steps (the base model's
`step` when only entries change) and frees; the clear's successful CAS (`P_unsus`); three reads; five branches of
the write barrier; the local collection. The base model's pins and entries that come from no pointer (`SPin`,
`SEnt1`, `SWBE`, the walks of `Walk.v`/`Lazy.v`) are not steps here: **every pin and entry comes from a barrier**.

Modelling choices, each from the code [V: code at the line]:

- **Reads.** No barrier for an immutable holder, a holder that is not a suspect, or a holder of depth 0
  (`assign.c:47`). With the barrier: nothing if `decheck` passes (`:52`), else `manage_entangled` (`:66`).
- **`manage_entangled`** (`decheck.c:461-534`): depth `lcaHeapDepth(reader, label)` (`:484`) capped by the source's
  depth and the thread's (`:485-493` at 358949955; `cap` of `Cap.v`); nothing for an object pinned at 0
  (`:494-497`); the walk unless the object is `PIN_ANY` at or below the depth (`:490-492`, `:499-513`); else only
  `ES_add` (`:515-519`).
- **`make_entangled`** (`decheck.c:384-458`, inductive `mkE`): skip with `ES_add` if `PIN_ANY` at or below u
  (`:408`, `:432-434`, `:448-452`); a mutable object is pinned `PIN_ANY` at min(old, u) (`:412`) and listed; an
  immutable one has its fields walked at u or its own lower unpin depth (`:416-421`), then is pinned (`:422`).
- **Pins** (`pinObjectInfo`, `pin.c:56-133`): the unpin depth is min(old, new) (`:91-99`); the type becomes the one
  asked for when the depth went down, else the larger of the two (`:103`, `maxPT` `:24-31`).
- **`ES_add`** (`entanglement-suspects.c:97-108`): a mutable object whose suspect bit is clear is marked and listed.
- **The write barrier** (`assign.c:98-226`), destination h, source c: same heap, nothing (`:168`); up pointer
  (`:182-187`); down pointer: c pinned `PIN_DOWN` at h's depth (`:189-190`), h listed if its depth is not 0 and it
  is not a suspect (`:208-211`); c ordered for the writer and h not: `manage_entangled(c, label(h))` (`:213-220`);
  **c not ordered for the writer: `traverseAndCheck` (`:222-224`), an empty function without `ASSERT`
  (`decheck.c:367-374`): nothing.**
- **The clear** (`entanglement-suspects.c:59-73`, `:282-293`): an object is "not ready" only if it is `PIN_ANY` with
  unpin depth below the list's depth; otherwise the CAS clears its suspect bit and the entry goes.
- **The collection** updates its own thread's roots and the fields of its own chain's objects; another thread's
  roots keep the old address. Its precondition is the base model's `collect_pre` (copy only unpinnable objects of
  the scope; `hierarchical-heap-collection.c:1272-1277`, `:1602`, `:1818-1834` for the unpins).

Two places are parameters (`fixes`): `fx_lb` (the last branch) and `fx_pk` (the pin type); `code` has neither.

### The invariant, and what follows

- `pcl ps h e`: e is reachable from h with no barrier on the way (every holder on the path is immutable, not a
  suspect, or of depth 0).
- `INV_O`: for live h and e with `pcl h e`, e is at depth <= `lcad h e` (the depth of the common ancestor of their
  heaps) or pinned at or above it.
- `INV_R`: for an active thread V, what it reaches from its roots with no barrier is at depth <= fd(V, owner) or
  pinned at or above that.

`ent_of_inv` [V: Rocq]: `INV_O` gives ENT for every object a walk from r reaches outside the chain of r's owner.
`no_copy_of_inv` [V: Rocq]: `INV_R` and `Inv` give that no collection of thread T copies an object another active
thread reaches from its roots with no barrier (via `scope_fd`).

## Hole 1: the write barrier's last branch [V: Rocq for the run; V: code for each step]

Threads: 0 (root task, then L1, then T), 1 (U), 2 (Z). U steals the fork of depth 1 and holds h (depth 1); Z
steals the fork of depth 2 and holds g (depth 2).

1. Z allocates a = `ref _` (depth 3) and writes it into g: a down pointer; a is pinned `PIN_DOWN` at 2, g becomes a
   suspect (`assign.c:189-211`).
2. T reads g: entangled; `manage_entangled` pins a `PIN_ANY` at 2 = fd(T, Z) and lists it (`decheck.c:484`, `:412`,
   `:448-451`).
3. **T writes a into h.** a is not ordered for T (`assign.c:174`), so the last branch: nothing (`:222-224`). h is
   ordered for U and not a suspect.
4. U reads h with no barrier (`assign.c:47`) and holds a: Z's heap, fd(U, Z) = 1, pinned at 2 (`hole_root`).
5. T and Z join; a is at depth 2, pinned at 2: unpinnable. L1 collects depth 2 and copies a (`hole_copy`); U holds
   a forwarding pointer in a freed chunk (`hole_dangling`).

ENT itself fails one step on (`ent_false_code`): U allocates the tuple r = (a) and writes it into h (down pointer,
h becomes a suspect); T reads r from h, `manage_entangled` walks r and reaches a, which is outside the chain of r's
owner U and pinned at 2 > fd(U, Z) = 1. The invariant breaks at step 3 (`code_breaks_inv_O`) and step 4
(`code_breaks_inv_R`).

In a debug build the same write runs `traverseAndCheck(s, &src, src, NULL)`, which dereferences `NULL`
(`decheck.c:342`): that is upstream issue 286 (fork PR 46 / upstream PR 290 fix only the debug check). [V: code] So
the release build does nothing at this branch and the debug build crashes there; neither keeps the invariant.

**Fix 1 (`fx_lb`):** treat the branch like the entangled branch, `manage_entangled(src, label(dst))`, with the depth
also capped by the destination's depth (a label can be longer than its heap's depth after joins; the capped depth
is the common ancestor's). In the run, a is pinned at 1 at step 3; after the join it is at depth 2 with unpin
depth 1, not unpinnable, and no collection can copy it (`fix_blocks`). [V: Rocq]

## Hole 2: the pin type and the clear [V: Rocq for the run; V: code for each step]

Threads: 0 (root task, then L1, L2, A), 1 (B), 2 (V), 3 (R). B steals the fork of depth 1; V steals the fork of
depth 2 and holds h' (depth 2); R steals the fork of depth 3 and holds g (depth 3). A is at depth 4.

1. A allocates c, x = `ref c`, and writes x into h': down pointer, x pinned `PIN_DOWN` at 2, h' a suspect. A
   allocates t = (x) and writes it into g: t pinned `PIN_DOWN` at 3, g a suspect (`assign.c:189-211`).
2. R reads g: entangled at depth 3; the walk pins t at 3 and its field x `PIN_ANY` at min(2, 3) = 2
   (`decheck.c:412`, `:416-422`; `pin.c:91-99`, `:103` keeps `PIN_ANY` as the larger type), and lists x at depth 3
   (`:448-452`).
3. V reads h': entangled; x is `PIN_ANY` at 2 = fd(V, A), so `manage_entangled` only tries `ES_add` (x is already a
   suspect: nothing) (`decheck.c:490-492`, `:515-519`). **V holds x**, correctly pinned.
4. **A writes x into h** (depth 1): a down pointer, `pinObject(x, 1, PIN_DOWN)` (`assign.c:190`). The unpin depth
   goes down (2 to 1), so the type becomes the one asked for: **x is now `PIN_DOWN`** (`pin.c:103`).
5. A and R join at depth 3; the clear of depth 3 takes x's entry. x is `PIN_DOWN`, so not "not ready"
   (`entanglement-suspects.c:59`, or `:282` for the parallel clear), and the CAS **clears x's suspect bit**
   (`:67-73`, `:288-293`).
6. **V reads x's field with no barrier** (`assign.c:47`) and holds c: A's heap, depth 3, unpinned, fd(V, A) = 2
   (`hole2_root`). A collects depth 3 and copies c (x stays, pinned at 1; its field is updated) (`hole2_copy`); V
   holds the old address (`hole2_dangling`).

The run has no write of the last branch, so it is a run with fix 1 too (`hole2_breaks_inv_R`: for any `fx_lb`,
`INV_R` fails). [V: Rocq]

**Fix 2 (`fx_pk`), as first stated:** the pin type only goes up (a `PIN_DOWN` request on a `PIN_ANY` object keeps
`PIN_ANY` and lowers the depth). In the run, at the clear x is `PIN_ANY` at 1 < 3, so the clear moves it to the list
of depth 1 (`entanglement-suspects.c:59-66`) and V's read of its field goes through the barrier
(`fix2_keeps_suspect`: the guard of `P_unsus` is true for that entry). [V: Rocq] That theorem stays true: it is
about this run only. ~~Why `pin.c:103` downgrades at all is not documented in the code; the down pointer's own need
(`PIN_DOWN` at 1: x may not move while h points to it) is met by `PIN_ANY` at 1 too, which is the stronger pin.
[I]~~ Whether anything relies on the downgrade (for example, a collection that unpins `PIN_DOWN` objects
differently from `PIN_ANY` ones) was not checked. [I]

**Correction (2026-12-04): fix 2 as first stated is unsound, and the struck sentence above is wrong.** `PIN_ANY` at
1 is not only a stronger pin of x: it also says that what is read from x with no barrier is pinned at 1, and
`manage_entangled` trusts that and skips the walk. A down-pointer store lowers the depth without walking anything,
so keeping `PIN_ANY` claims a closure at the lower depth that no walk pinned there. The run below breaks the
collection's safety with fix 2 as first stated, on `main` with fix 1 (the run has no write of the last branch, so
fix 1 changes nothing in it); `main` itself passes it. The run is replayed in a bounded checker of a smaller model
than `Ptr.v` (one pointer field per object, one pin per object as in the header), now in
[`fix2-check/`](fix2-check/) with the command and its output. [V: bounded checker, replay; V:
code for each step] It is not a Rocq theorem: `Ptr.v` has no run of it.

The run, 13 steps of the checker (scenario `fix2`). Depths as in hole 2 (MPL's: the main task's heap is 1; the run
makes nothing at depth 0). The main task M forks A and B (depth 2); A forks T and Z (depth 3); each fork's two sides
run as separate tasks, as after a steal.

1. M allocates r = `ref _` (depth 1); B holds r. A allocates h = `ref _` (depth 2); Z holds h.
2. T allocates y, an immutable object, and c = (y) (depth 3), and writes c into h: a down pointer, c pinned
   `PIN_DOWN` at 2, h a suspect (`assign.c:189-190`, `:208-211`).
3. Z reads h: entangled at fd(Z, T) = 2 (`assign.c:47`, `:52`, `:66`; `decheck.c:484`). c is not `PIN_ANY`, so
   the walk runs (`decheck.c:490-492`, `:499-508`): y is pinned `PIN_ANY` at 2, then c (`:414-422`). Z holds c,
   correctly pinned with its closure.
4. **T writes c into r** (depth 1): a down pointer, `pinObject(c, 1, PIN_DOWN)` (`assign.c:189-190`). On `main`
   the depth goes down (2 to 1), so c becomes `PIN_DOWN` at 1 (`pin.c:103`). **With fix 2 as first stated, c stays
   `PIN_ANY`, now at 1, and y is untouched: `PIN_ANY` at 2.** r becomes a suspect (`assign.c:208-211`).
5. B reads r: entangled at fd(B, T) = 1. With fix 2, c is `PIN_ANY` at 1, so `manage` is false
   (`decheck.c:490-492`): no walk, and `ES_add` does nothing for an immutable object (`:515-519`). B holds c.
6. **B reads c's field with no barrier** (c is immutable) and holds y: T's heap, pinned at 2 > fd(B, T) = 1.
7. T and Z join; y is now at depth 2 with unpin depth 2, not pinned below its depth, so A's local collection may
   copy it (as in hole 1, step 5) while B holds the old address. The checker reports the violation here.

On `main`, step 5 finds c `PIN_DOWN` and walks at 1: y is pinned `PIN_ANY` at 1 (`decheck.c:420-422`) and survives
the join pinned below its depth. [V: bounded checker: `main` and `fix-lb` pass `fix2`, `fix-lb-pk` fails it after
step 13]

**Why `pin.c:103` downgrades.** With one depth and one type in the header, `PIN_ANY` at u means "the object and
its barrier-free closure stay until depth u", which only a walk at u makes true (`decheck.c:414-423`). When a
`PIN_DOWN` request lowers the depth, only the object is pinned at the new depth; the downgrade makes the header
claim just that, and the next entangled reader, finding `PIN_DOWN`, walks again (`decheck.c:490-492`). [V: checker,
the effect: `main` passes `fix2`] That this is why the line was written is [I]: the comment at `pin.c:101-102` says
what the line does, not why. The price is hole 2: the clear reads `PIN_DOWN` as ready and drops the suspect bit
while a concurrent thread still needs the barrier. With one depth and one type, neither choice at `pin.c:103` is
right.

**Sound forms of fix 2.**

| form | what | status |
|---|---|---|
| (a) one depth, a walk at the lower depth | a `PIN_DOWN` request that would lower the depth of a `PIN_ANY` object is done as a `PIN_ANY` request at the lower depth: `make_entangled` from that object (at `pin.c:103` and the down-pointer branch, `assign.c:189-206`). The type never goes down, and the depth never claims a closure no walk pinned. | [V: bounded checker] with fix 1 on `main`'s rules (`fix-lb-walk`) it passes hole 1, hole 2 and the run above; with the depth-0 special cases off too (`all-fixes`), the exhaustive searches in `fix2-check/` find no violation. Those bounds are small and don't reach 13 steps (fix 2 as first stated passes the smallest of them too), so they only say no short run breaks it. Not in Rocq. Cost [I]: a closure walk at such a store, where `main` changes one header. |
| (b) two depths | the header keeps "pinned alone until d" (`PIN_DOWN`'s meaning) and "pinned with its closure until a" (`PIN_ANY`'s); each only goes down; the unpin depth is min(d, a). A down-pointer store lowers d only; an entangled read lowers a, by a walk; the clear keeps the suspect bit while a is below the object's depth. | [V: Rocq, in a model not in this repository] the invariant of a redesign with two depths is inductive, and a leaf's collection moves nothing another task holds (12 theorems, no axioms). That model is of a design whose barriers differ from `main`'s elsewhere too, not of MPL's code. Whether the header has room for a second depth was not checked. [I] |

Neither form has been written as MPL code or run in MPL.

## Premises, before and after

| premise | `weakcells-forward-lazy` | here |
|---|---|---|
| ENT (`ent_pinned`) | a guard of the walk step | **false of the code** (`ent_false_code`); **follows from `INV_O`** (`ent_of_inv`) |
| `INV_O`, `INV_R` | not stated | stated; broken by the code (holes 1 and 2); not yet proved for the fixed layer |
| where pins and entries come from | free steps (`SPin`, `SEnt1`, `SWBE`, walks) | only barriers, in `Ptr.v` |
| the suspect bit, the pin type | not modelled | modelled (`su`, `pk`) |
| a thread's roots | not modelled | `rt`; a thief's roots are the owner's, none deeper than the fork (`P_steal`) [I: the closure of the stolen frame] |
| depth 0 after the boot | (gap 3) | no object of depth 0 is made in the runs; the depth-0 hole (finding 1b) is separate |
| atomic steps, sequential consistency | as before | the same |

## What remains

| item | estimate |
|---|---|
| **`INV_O` and `INV_R` hold in every run of the layer with both fixes** (correction, 2026-12-04: with fix 2 in a sound form, (a) or (b) under hole 2; as first stated it breaks them) (then ENT and the collection's safety are theorems). The invariant needs more clauses to be inductive: a `PIN_ANY` closure (what a `PIN_ANY` object at ud reaches with no barrier is at or above ud: the walk pins the immutable part, the suspect bit guards the mutable part), "a suspect stays a suspect while some thread concurrent for it can read it" (ties the suspect bit to the entries and to the clear's depth), and the facts of `Inv`/`LQ` jointly; each of the 21 step cases then needs its proof, the walk by induction on `mkE`. | 3 to 5 days, +/- 2 |
| **A projection of `pstep` onto `Lazy.v`'s steps**, so that the 71 theorems apply to runs of this layer (each pin and entry of the layer is a base step, the walk an `L_walk3` with ENT discharged). | 1 day, +/- 0.5 |
| **More holes.** The search here was by hand, for runs of a few steps. An exhaustive search (`checkpy/`, or a small model checker over the layer) for runs that break `INV_O`/`INV_R` with both fixes would say whether two fixes are enough before the 3 to 5 days are spent. (2026-12-04: the run that breaks fix 2 as first stated was found by hand and replayed in a smaller checker, `fix2-check/`, whose searches are too small to reach it.) | 1 day, +/- 0.5 |
| **Tests in MPL** for holes 1 and 2 (a program that schedules the runs, with a debug check for a forwarding pointer at a read) and the fixes as code. Not written; no MPL program was run. | 1 to 2 days, +/- 1 |
| Depth 0 (finding 1b), issue 287, weak memory, the concurrent collection: outside this layer. | unchanged |

## How to check

```
cd proofs/weakcells-forward-ent
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
rocqchk -o -Q . WCF WCF.Ptr WCF.Lazy WCF.Assumptions
```

Rocq 9.3.0. `make` ends with "closed under the global context: 86 of 86 (expected 86)" and "check: OK";
`rocqchk` with "Modules were successfully checked" and `Axioms: <none>`. Times here (light jobs on a shared, busy
machine, 2026-12-04): the clean build from zero .vo files 54 s wall (29 s user), `Ptr.v` alone about 10 s of it;
`rocqchk` 25 s wall (21 s user).

A note for later edits of `Ptr.v`: every run state is written as the literal output of its step, and the checks on
states are done by `vm_compute` on the goal, never in a hypothesis and never by `reflexivity` between two different
state terms. The kernel checks a `vm_compute` in a hypothesis, and a `reflexivity` between unequal-looking states,
by lazy conversion with no sharing, which was exponential in the run's length: two first builds were stopped after
3 and 4 CPU minutes for that reason (`ent_set`, `no_out_b`, `not_busy_b` replace the patterns that caused it).

## Files

| file | what |
|---|---|
| `Ptr.v` | new: the pointer layer, the invariant, `ent_of_inv`, `no_copy_of_inv`, the runs of holes 1 and 2 and of the fixes |
| `Assumptions.v`, `Makefile` | 86 theorems; `Ptr.v` in the build |
| `Model.v` ... `Lazy.v`, `README.md`, `LAZY-NOTES.md`, `WALK-NOTES.md`, `checkpy/` | as copied from `weakcells-forward-lazy` (README has a pointer to this file) |
| `fix2-check/` | added 2026-12-04: the bounded checker that finds fix 2 as first stated unsound, its run script, output and `README.md` |

The 15 new theorems, as `Assumptions.v` lists them: `ent_of_inv`, `no_copy_of_inv`; `hole_depths`, `hole_root`,
`hole_copy`, `hole_dangling`, `code_breaks_inv_O`, `code_breaks_inv_R`, `ent_false_code`; `fix_blocks`;
`hole2_root`, `hole2_copy`, `hole2_dangling`, `hole2_breaks_inv_R`, `fix2_keeps_suspect`.
