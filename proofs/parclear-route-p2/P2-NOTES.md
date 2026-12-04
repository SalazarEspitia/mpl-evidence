# P2 in the Rocq model: objects, headers, forwarding pointers (2026-12-03)

Working copy: `proofs/parclear-route-p2/rocq/`. Base: `proofs/parclear-route/` as published (36 theorems).
Tags: **[V]** checked (build, file:line, command); **[I]** inferred.

## Result

- **P2 is proved without bounds for main + the route** (`route = keep = true`), under A1, T1, the free
  premise and C4: every entry is at the header of the object it was made for, except an entry of a list the
  running collection walks, between that collection's copy and its `copySuspect`, which is at the pointer
  that leads to the object's copy. [V]
- **The early restore is refuted** (three runs), and **P2 fails on main** (two runs). [V]
- **The 36 old theorems are re-proved with their statements unchanged.** [V] Two old steps have a new
  premise (below).
- Build: **57 of 57 theorems closed under the global context**, no `Admitted`, `admit`, `Axiom` or
  `Parameter`; `rocqchk` reports no axioms. Clean build 6.7 s and 7.6 s wall (two runs, one core, machine
  shared with 4 to 5 other jobs). [V]
- Not touched: `README.md`, `check.py`, TLA+, `results/`, the scripts.

## What was added to the model (`rocq/Model.v`)

State:

| Addition | Where | What |
|---|---|---|
| `word` | `Model.v:46-54` | `WNone` (nothing allocated at the slot), `WObj o b p` (header: object `o`, a ghost; suspect bit `b`; pin `p`, `None` or `Some unpinDepth`), `WFwd n a` (forwarding pointer to chunk `n`, slot `a`) |
| `ea` in `entry` | `:56-60` | the slot. An entry's address is (`ec`, `ea`); `eo` and `eg` stay ghosts |
| `wd : nat -> nat -> word` in `state` | `:85` | the word at (chunk, slot). One word per object: no fields, no pointers between objects |
| `clr`, `clear_st` | `:102-109`, `:158-161` | what a clear's CAS writes: bit 30 off on a header; any other word left as it is |
| `hdr`, `at_object` | `:349-351` | `at_object s e`: the word at the entry's address is `WObj (eo e) _ _` |

Steps, 18 before, 21 now. New ones are last in `step`, so the old proofs' cases keep their order:

| Step | Code (8fc581924) | What |
|---|---|---|
| `SAllocObj` (new) | allocation at the chunk's frontier | a header, not pinned, not a suspect, at a slot that holds `WNone` in a live chunk |
| `SHdr` (new) | `pin.c:57-133` (pin), `:138`, `:169-181` (unpin), `es.c:9-35` (mark) | any thread changes a header's bits; it stays the header of the same object |
| `SGcCopy` (new) | `hhc.c:1712-1888` (`forwardHHObjptr`), `:1048-1140` (`relocateObject`; the pointer's store `:1134`/`:1138`) | T's collection copies an object of a from-space chunk in scope to a free slot of a live to-space chunk and overwrites the header with `WFwd`. Premise: lemma S (below) |
| `SAlloc` (changed) | `chunk.c:95-115` | the new chunk's words are `WNone` |
| `SAdd` (changed) | `es.c:97-108` | new premise: the word at the address is the object's header (A1 at word level). Sets the suspect bit |
| `SClearList`, `SGrainClear` (changed) | `es.c:68-70`, `:289-291` | the CAS writes `clr` of the word at the entry's address, whatever it is. No new premise |
| `SGcMove` (changed) | `hhc.c:1202-1208` | new premise: the word under the entry is `WFwd n a'`; the entry's new address is (`n`, `a'`). The four old premises on the two chunks are kept and proved redundant (`copySuspect_follows`) |
| `SGcEnd` (changed) | `hhc.c:677-693` | new premise: the suspects pass is over (no entry of a walked list is at a forwarding pointer) |

Unchanged: the other 12 steps, `Inv`, every state function's effect on the old fields.

**Premises, against the README's list.**

- **A1**, now also at word level: an add is at the object's current address. `check.py` has this built in
  (its adds and E's read are on the current copy). On main it fails in the pattern of issue 287, like A1. [I]
- **Free premise, its lemma-S half, now also at the copy**: when the collection copies an object, every
  *list* entry at its address is in a list that collection walks (`SGcCopy`'s last premise). This is the
  README's "an object it copies has no entry there (lemma S)" stated where it is used. Entries out of the
  lists are not in the premise: that case is proved (`copy_not_in_window`). G and `isPinnedInFreedChunk`
  stay in `SGcFree`'s premise as before.
- **T1, C4**: unchanged.
- **New, a fact about the collector**: `SGcEnd`'s premise, the pass visits every entry of the lists it
  walks. Code reading of `hhc.c:677-693`. [I]

**Over-approximations kept.** The model allows more than the C: an add when the bit is already set (so
several entries per object); a grain puts any entry in any output (the pin is not read); a collection copies
any object the premise allows, pinned or not; `SGcDrop` on any walked entry; the collection's copies, pass
and frees in any order.

## New theorems (`rocq/Words.v`, 431 lines)

All for `reach true true` (main + the route + PR 278) from a start with `Inv true base s0` and `WInv s0`.

| Theorem | In words |
|---|---|
| `winv_step`, `winv_reach`, `winv_init` | the word invariant `WInv` (each entry: `at_object` or `pend`) is kept by all 21 steps given `Inv`; it holds at a start where every entry is at its object |
| `P2_reach` | every entry is at its object's header, or is pending: in a list the running collection walks, in a from-space chunk in scope, at a pointer to a slot of a live to-space chunk that holds the header of the entry's object |
| **`P2_window`** | an entry out of the lists (clear set, held by a grain, output) is at its object's header, also while T collects. Covers the grain's read (`es.c:278`), its "not ready" test (`:279-285`) and its CAS (`:289`) |
| `P2_idle` | with no collection of T in progress, every entry of every list is at its object's header |
| `P2_list` | the serial clear's and the list moves' entries (another thread's list, or T's while T isn't collecting) are at their headers |
| `P2_unwalked` | entries of T's lists above the collection's scope are at their headers |
| **`clear_on_header`** | no CAS of bit 30 on a forwarding pointer: each successful clear (grain or serial) finds its object's header and leaves it with the suspect bit off and the pin unchanged |
| **`F_copySuspect`** | F: a forwarding pointer under a walked entry leads to a live to-space chunk's slot that holds the entry's object; the entry's chunk is from-space in scope. So `copySuspect` never follows a pointer of an earlier collection |
| `copySuspect_follows` | hence the forwarded branch is enabled with no test but "the word is a forwarding pointer", as in the C |
| `copy_not_in_window` | a collection has no chunk in scope that an out-of-list entry points into (from `window_out_of_scope`); this is why `SGcCopy`'s premise speaks of list entries only |
| `exn_P2`, `exn_P2_window` (`Exn.v`) | the same in exceptional runs (no handler, or the handler): a lost clear set's entries stay at their headers |

**The proof's one idea** is the README's proposal: at `SGcCopy`, an entry at the copied address that is out
of the lists would be in a chunk with depth >= m, and `window_out_of_scope` gives depth < m. A list entry
there is walked (the premise) and becomes pending; `SGcMove` moves it to the copy; `SGcEnd` requires none
left.

## Runs (`rocq/WordRuns.v`, 248 lines)

| Theorem | Variant | What it shows |
|---|---|---|
| `main_window_P2` | main, no route | `check.py`'s `pinned.main`: after the take, a collection at depth 2 copies the object and keeps the chunk; the grain holds a **valid** entry (P1 holds) at a forwarding pointer |
| `main_stray_cas` | main | the grain's CAS step is then enabled on that pointer; its uncount leaves the copy, still a suspect, with no entry and count 0 |
| `route_window_gc` | route | not vacuous: **a collection runs inside the window** at depth d+1, copies an object, `copySuspect` follows the pointer, the chunk is freed at count 0, and the grain's CAS then clears the bit of its object's header. No other model has words, forwarding and a collection beside a clear set (review finding 2) |
| **`early_restore_P2`** | route, floor restored before the commit | `check.py`'s `solo.route-early`: an entry deeper than its object (`assign.c:217`) goes to an output; early restore; a collection at depth 1 copies the object; the commit puts the entry in T's list. With no collection running, a valid entry of T's list is at a forwarding pointer |
| **`early_restore_F1`** | same | the next collection copies the object again and frees the first copy's chunk; the pointer under the entry leads into a freed chunk (F fails) |
| `early_restore_follow` | same | the C's order: `copySuspect` follows the stale pointer; the entry now points into a from-space chunk in scope with count 1, which the collection frees next [I: the free itself is not a step, `SGcFree`'s premise excludes it] |
| `early_start_route_P2` | route | from the same start without the early restore, P2 holds |

The early-restore relation `estep` is the route's `step` plus `EEarly` (floor back, frame kept) and
`EFollow` (`copySuspect` with no test but the pointer).

## What changed in the old files

| File | Change | Statements |
|---|---|---|
| `Invariant.v` | unfold list; `a'` in one term; three one-line cases for the new steps | `Inv`, `inv_step`, `inv_reach` unchanged |
| `Theorems.v` | unfold list in `floor_lifo` | all 10 unchanged |
| `Runs.v` | states have words; entries have a slot; `main_drift_cc` allocates object 2 before its add (the grain's stray CAS then clears *that* object's bit); `SGcEnd`'s premise | all 6 unchanged |
| `Exn.v` | import; unfold list; three cases; `exn_P2`, `exn_P2_window` added | 18 old unchanged |
| `Makefile`, `Assumptions.v` | `Words.v`, `WordRuns.v`; 57 theorems | |

**In what sense the old theorems are not weakened.** Same statements, over a step relation that has three
more steps and two more premises (`SAdd`: the header; `SGcEnd`: pass over). Both premises are true of the
code under the assumptions already listed. A reader who wants the old relation exactly: erase `wd` and `ea`
and every new run projects to an old run. [I: the projection is not mechanized]

## How it merges with a multi-thread version

- **Thread-independent, add as is**: `word`, `wd`, `ea`, `updw`, `clr`, `clear_st`, `SAllocObj`, `SHdr`,
  the word lemmas of `Words.v` (`wpres_*`, `copy_keep_*`, `keep_fields`).
- **Take a thread parameter**: `SGcCopy` (the collecting thread `t`; premise "list entries at the address
  are `PList t L` with `m <= L`"), `SGcMove`, `SGcEnd`, and `pend` (`exists t`, with `gc s t = Some m` and
  `ew e = PList t L`). `not_pend_at`'s side condition becomes "the entry's list is not one of a thread that
  is collecting".
- **The one lemma the multi-thread invariant must supply**: no entry out of the lists points into a chunk
  that is in the scope of *any* thread's running collection. For the clearing thread itself that is
  `window_out_of_scope`; for another thread it is C4 plus T1 (the set's entries are in the clearing thread's
  heaps at depth <= d; another thread's scope is its own chunks). `winv_step` uses it once, in `SGcCopy`.
- To-space marks (`tosp`) must say whose collection a chunk is to-space of, or `pend` must name it.
- **Order**: apply the multi-thread change to `Model.v` and `Invariant.v` first, then this one. New steps
  and new premises are last, so positional proof scripts gain cases at the end only.
- **Depth 3 in `check.py`**: independent. `route_window_gc` is the Rocq run it should reproduce.

## Not done, with estimates

| Item | Estimate |
|---|---|
| **Lemma S proved, not assumed** (needs task paths, fork depths, the barriers: the weak-cells forward model's invariants, with the cap of PR 293 as hypothesis) | 1 to 2 weeks |
| **G** (the collection keeps objects pinned below their depth; remembered sets) | days; fails on main (issues 282, 287) |
| **Suspect bit as an invariant** ("an entry's object has the bit set", one entry per object): needs `SAdd` only when the bit is off and a no-duplicates clause | 1 day |
| **"Not ready" decided by the header read** (the held entry carries the word; CAS failure and retry, `es.c:277-303`); a theorem on which output an entry goes to | 1 day; changes `place`, so `Invariant.v` and `Exn.v` cases |
| The stray CAS's effect on a pointer (bit 30 of the address) | hours; `clr` leaves non-headers alone |
| Deferred frees (EBR retire, then free) | half a day (README gap, unchanged) |
| Objects with fields and reachability (a copy is of a reachable object) | days; not needed for P2 |
| A ghost collection number in `WFwd`, to state F1 as "written by an earlier collection" | hours |
| The old-to-new projection mechanized | half a day |
| `README.md`: P2 row ("proved: `P2_window`, `clear_on_header`"), gaps row, files table, "36" to "57", 18 to 21 steps; `results/SUMMARY.txt` rerun | 1 hour |

## How to check

```
cd proofs/parclear-route-p2/rocq
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
```

Expected last lines: `closed under the global context: 57 of 57 (expected 57)`, `check: OK`. [V]
`rocqchk -o -Q . PCR PCR.Words PCR.WordRuns PCR.Exn`: `Axioms: <none>`. [V]
The originals of the seven changed files are those of the published `proofs/parclear-route/rocq/`.

---

# Second pass (2026-12-03): the collection's phases, the suspect bit, the grain's decision

Same folder, same base. The section above is the first pass and is left as it was written; where this one
differs, this one holds.

## Result

- **`SGcEnd`'s old premise is now a theorem.** The collection has phases (copy, then the suspects pass);
  `SGcEnd` is enabled only when the pass has emptied the lists it walks. That no walked entry is then at a
  forwarding pointer is proved (`pass_over`). [V]
- **The suspect bit is an invariant** (`SInv`, kept by all 24 steps): an entry's object has the bit set;
  one entry per object; a grain holds its object's header with the bit set; an output is shallower than its
  clear. [V]
- **The grain's "not ready" is decided by the header it read**, and a failed CAS makes it read again
  (`es.c:277-303`). Theorems on the decision, the CAS, and the output an entry goes to. [V]
- **F1 with a collection number**: the forwarding pointer under a walked entry was written by the running
  collection (`F_current`); with an early restore it was written by the one before (`early_restore_F1_stale`). [V]
- **Build: 77 of 77 theorems closed under the global context** (57 before, 20 added), no `Admitted`,
  `admit`, `Axiom` or `Parameter`; `rocqchk -o -Q . PCR PCR.Words PCR.WordRuns PCR.Exn PCR.Suspects`:
  `Axioms: <none>`. Clean build about 9 s wall (one run, one core, machine shared). [V]
- **5 statements changed** (2 of the 36 published, 3 of the 21 of the first pass); the other 52 are
  unchanged, and so is every lemma's statement (checked by diff against the copies in the scratchpad). [V]
- `README.md` and `results/` brought up to date (below). `check.py`, the TLA+ model and the scripts are not
  touched.

## What changed in the model (`rocq/Model.v`, 462 lines)

**Places.** `PHeld d` became `PHeld d w`: a grain holds the word it read. New `PTo k L`: an entry in the
to-space list of depth L, filled by the pass, merged into the thread's lists at the end (`hhc.c:810-835`).
`is_list` is true for `PList` and `PTo`, so `SGcFree`'s premise ("no list entry points into the chunk") now
also covers to-space lists. [V]

**State**, three fields added last: `gp` (the pass has begun), `gcn` (a ghost: collections begun, raised by
`SGcBegin`), `fw c a` (a ghost: the number of the collection that wrote the forwarding pointer at (c, a),
set by `SGcCopy`). [V]

**Steps: 21 before, 24 now.** New steps are last in `step`; new premises are last in their step.

| Step | Code (8fc581924) | Change |
|---|---|---|
| `SGcPass` (new) | `hhc.c:665` -> `:677` | the copy phase ends, the suspects pass begins (`gp` true) |
| `SGcKeep` (new) | `hhc.c:1209-1224` | `copySuspect`'s keep branch: a walked entry not at a forwarding pointer goes to the to-space list as it is. Before, it stayed in its list; now every walked entry leaves (moved, kept or dropped) |
| `SGrainRetry` (new) | `es.c:294-303` | the word read is ready, the word at the address is another one: the CAS fails, the grain reads again |
| `SGcMove` | `hhc.c:1202-1208`, `:1218-1224` | premise `gp` true; the entry goes to `PTo 0 L` (before: stayed `PList 0 L`) |
| `SGcDrop` | `hhc.c:1209-1216` | premise `gp` true |
| `SGcEnd` | `hhc.c:677-693`, `:810-835` | premises: `gp` true, and no entry left in a walked list. Old premise (no walked entry at a forwarding pointer) removed. Effect: `PTo` -> `PList`, `gp` false |
| `SGcCopy` | `hhc.c:1712-1888` | premises: `gp` false (copy phase); the copy's suspect bit is the original's; no entry at the address is in a to-space list (redundant: `copy_no_tospace_entry`) |
| `SGrainRead` | `es.c:278` | the entry goes to `PHeld d w` with the word at its address |
| `SGrainClear` | `es.c:279-291` | premises: the held word is ready (`ready`), and the word at the address has its bits (`same_bits`: the C compares bits, not the ghost object) |
| `SGrainOut` | `es.c:279-285` | premise: the held word is pinned below `d` with unpin depth `u` (`not_ready`). A word that is not a header (on main only) may go to any output below `d` |
| `SAdd` | `es.c:97-108` | premise: the bit is off (`ES_add` stores only when its mark set the bit, `:100-104`) |
| `SHdr` | `pin.c:57-133`, `:169-181` | premise: a set bit stays set (the pin CASes keep the other bits) |
| `SAllocObj` | | premise: the object's name is fresh (no header of it anywhere). A naming convention for ghosts |

`Exn.v`'s `XCommit` premise reads `forall w, ew e <> PHeld (fd f) w` (was `ew e <> PHeld (fd f)`): the
same condition with the new constructor. [V]

## New theorems (20)

| Theorem | File | In words |
|---|---|---|
| `pinv_step`, `pinv_reach` | `Suspects.v` | `PInv`: the pass runs only inside a collection; to-space entries exist only during the pass (any `route`, `keep`) |
| `copy_no_tospace_entry` | `Suspects.v` | so `SGcCopy`'s new last premise is redundant, on main as with the route |
| **`pass_over`** | `Words.v` | the old `SGcEnd` premise: once no walked list has an entry, every entry is at its object's header |
| `P2_tospace` | `Words.v` | to-space entries are at their objects' headers |
| `sinv_step`, `sinv_reach`, `sinv_init` | `Suspects.v` | `SInv` (five clauses, `Suspects.v:178-185`) is kept by all 24 steps given `Inv` and `WInv`, for main + the route |
| **`suspect_bit`** | `Suspects.v` | every entry's object has its suspect bit set (at the entry's address, or at the copy while the entry is pending) |
| **`one_entry_per_object`** | `Suspects.v` | no two entries for one object |
| **`clear_flips_bit`** | `Suspects.v` | each successful clear (grain or serial) finds bit 30 set and leaves it off, pin unchanged, and no other entry of the object remains |
| **`grain_decides`** | `Suspects.v` | the word a grain holds is its object's header, bit set; it is not ready for output `u` exactly when pinned (`PIN_ANY`) with unpin depth `u < d`; ready exactly otherwise |
| **`grain_cas`** | `Suspects.v` | the grain's CAS succeeds exactly when the header is the one it read; otherwise only the retry is enabled |
| `out_shallower` | `Suspects.v` | an entry in a grain's output `u` of a clear at depth `d` has `u < d` |
| `route_retry_out` | `Suspects.v` | a run (not vacuous): take, read, an entangled pin with unpin depth 1, the CAS fails, the grain reads again, output 1, commit, pop; the entry ends in T's list at depth 1 with its object still a suspect, and `SInv` holds |
| `finv_step`, `finv_reach` | `Suspects.v` | `FInv`: a pending entry's forwarding pointer was written by the running collection |
| **`F_current`** | `Suspects.v` | F1 with the number: `copySuspect` never follows a pointer an earlier collection wrote |
| `early_restore_F1_stale` | `WordRuns.v` | with the floor restored early: collection 2 runs, and the pointer under a walked entry was written by collection 1, into a freed chunk |
| **`main_bit_lost`** | `WordRuns.v` | on main, in `main_drift_cc`'s run: the grain's CAS succeeds on object 2's header (same bits as object 1's) and clears object 2's bit while its entry stays in thread 1's list. Ruled out with the route by `suspect_bit` |

`Suspects.v` is new (961 lines); `Words.v` 480 lines, `WordRuns.v` 353.

## Statements that changed, and why

| Theorem | Change | Why |
|---|---|---|
| `main_window_P1` (published), `route_window_floor` (published) | `PHeld 2` -> `PHeld 2 (WObj 1 true None)` | the place carries the word read |
| `main_window_P2` | `PHeld 2` -> `PHeld 2 (WFwd 2 0)` | same; it now says in the statement that the grain read a forwarding pointer |
| `clear_on_header` | `exists d, ew e = PHeld d` -> `exists d w, ew e = PHeld d w` | same |
| `copySuspect_follows` | adds `gp s = true`; the moved entry is at `PTo 0 L` (was `ew e`) | `SGcMove` runs in the pass and puts the entry in the to-space list |

The claims are the same: the two runs still end with a held entry that is invalid (P1) or at a forwarding
pointer (P2), and the two lemmas say what they said, of the new places. [I]

## Premises, before and after

| Premise | First pass | Now |
|---|---|---|
| `SGcEnd`: no walked entry at a forwarding pointer | premise [I: reading of `hhc.c:677-693`] | **theorem** (`pass_over`). What remains a code reading [I]: that the loop at `hhc.c:677-693` visits every entry of every list at depth >= m before the lists are freed (`:691`), which the model states as "`SGcEnd` only when none is left"; and that every copy is done before the pass (`hhc.c:465-665` before `:677`), which is `SGcCopy`'s `gp = false` and `SGcPass` |
| `SGcCopy`: no to-space entry at the address | (none) | added and proved redundant (`copy_no_tospace_entry`) |
| `SGcCopy`: the copy keeps the suspect bit | (none) | premise [I: the copy copies the header, `relocateObject`] |
| `SAdd`: the bit is off | (none; an over-approximation) | premise, matching `es.c:100-104` [V by reading] |
| `SHdr`: a set bit is never cleared | (none) | premise [I]. The only writes of the bit off are the clears' CASes (`es.c:67-68`, `:288-289`) [V by grep]; `pinObjectInfo` and `tryUnpinWithDepth` are CASes that keep the other bits; `unpinObject` (`pin.c:138-147`) is a plain store but has no callers [V by grep]; `ES_unmark` has no callers outside `es.c` [V by grep] |
| `SAllocObj`: fresh name | (none) | a convention for ghost names, not a claim about the code |
| A1, T1, C4, lemma S (`SGcCopy`, `SGcFree`), G | premises | **unchanged** |

**Over-approximations removed**: an add when the bit is set (several entries per object); a grain putting
any entry in any output (now decided by the header read, except for a word that isn't a header, which
`P2_window` rules out with the route); copies interleaved with the pass. **Kept**: `SHdr` may set the bit
(the C's only setter is `ES_add`'s mark); a collection copies any object the premise allows, pinned or not;
keep or drop is not decided by the pin (`SGcKeep`/`SGcDrop` on any walked entry at a header); frees in any
phase; the CAS may succeed on another object's header with the same bits (as in the C); the serial clear's
read, test and CAS are one step.

## Results rerun (2026-12-03)

`runall.sh` reran `check.py` (99 checks) and TLC (8 configurations); its Rocq step was rerun with
`ROCQ="opam exec --switch=nml -- rocq compile"` (the default `rocq` is not on this machine's PATH), then
`summary.sh`. Compared with the published `results/`: [V by diff]

- `check.py`: **identical** verdicts, state, transition and depth counts for all 99; only the timings differ.
- TLC: `route-all` and `nokeep-p1` (complete runs) **identical**. The six failing configurations give the same
  violated invariant, with other counts of states generated before the first violation (for example
  `setafter-p1` 411/284 against 398/275): TLC runs with `-workers 2`, and when it stops at a violation depends
  on scheduling. [I for the cause]
- `results/traces/`: identical.
- Rocq: `77 of 77 (expected 77)`, `check: OK`.

## How it merges with the multi-thread version (additions to the list above)

- `PHeld d w` and `PTo k L` take the thread like the other places (`PHeld k d w`); `PTo k L` has it already.
- `gp`, `gcn` and `fw` become per thread (`gp t`, `gcn t`), and `fw` records (thread, number).
  `PInv`, `FInv` and `pass_over` then quantify over the collecting thread.
- `SInv` is thread-independent except `s_out`, which is per clear.
- Order unchanged: the multi-thread change to `Model.v` and `Invariant.v` first; the new steps here are
  last, so the scripts gain cases at the end.

## Not done, with estimates

| Item | Estimate |
|---|---|
| The stray CAS on a forwarding pointer: clear bit 30 of the address and follow it (`clr` leaves non-headers alone; main only) | hours |
| The serial clear's "not ready" and failed CAS decided by its own header read (`es.c:47-80`; now `SMoveList` and `SClearList` choose freely) | half a day |
| `PIN_DOWN` (treated as ready by both clears) | hours |
| Keep or drop decided by the pin (`hhc.c:1209-1224`) | half a day; needs the collection's kept chunks |
| Lemma S proved, not assumed | 1 to 2 weeks (unchanged) |
| G | days (unchanged); fails on main |
| Deferred frees (EBR retire, then free) | half a day (unchanged) |
| The old-to-new projection mechanized (now also `gp`, `gcn`, `fw`, `PTo`, the word in `PHeld`) | about 1 day |

## How to check

```
cd proofs/parclear-route-p2/rocq
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
```

Expected last lines: `closed under the global context: 77 of 77 (expected 77)`, `check: OK`. [V]
`rocqchk -o -Q . PCR PCR.Words PCR.WordRuns PCR.Exn PCR.Suspects`: `Axioms: <none>`. [V]
The files as they were before this pass were kept in a scratch directory and are not published.
