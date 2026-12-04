# `rocq/` with any number of collecting threads (2026-12-03)

Working copy: `proofs/parclear-route-multi/`, from `proofs/parclear-route/` as published on mpl-evidence. Only
`rocq/` changed (all six `.v` files and the `Makefile`'s count), plus a banner in `README.md`.
Tags: **[V]** checked here (the build, a file and line, a command), **[I]** inferred.

Code lines: `es.c`, `hhc.c`, `cc.c`, `chunk.c` as in the README (8fc581924); `S.sml` =
`basis-library/schedulers/spork/Scheduler.sml`, `thread.c`, `new-object.c`, `local-scope.c`, `abp-deque.c` at
a4e8dce65.

## Result in one paragraph

The model now has a table of threads. Each has its own depth, floor, stack of nested parallel clears and local
collection; each chunk has an owner (the thread whose chain holds its heap); threads fork, are stolen and join.
One invariant covers every thread, and the published theorems (P1, exact counts, no underflow, frees at count
zero, the floor theorems, and the 18 exception theorems) are proved in that system, so every thread is the
"clearing thread" at once and all of them collect. **[V]** C4 is no longer built in: with collections by every
thread in the model, "no thread's collection has the chunk under a clear-set entry in its from-space" is a
theorem (`window_out_of_scope`), from the floor for the clearing thread and from ownership for every other one.
What it rests on moved to two places that are stated below and are still premises: T1 now says in Rocq what it
always said in words (the list points into the thread's **own** heaps), and the model's ownership and scope
rules are read from the code, not extracted.

## The state (`Model.v`)

| | Was | Now | Line |
|---|---|---|---|
| place of an entry | `PList k L`, `PCS d`, `PHeld d`, `POut d u` (the last three T's) | `PList k L`, `PCS k d`, `PHeld k d`, `POut k d u`: every thread has clear sets | `:39` |
| `fdepth` | the clear's depth | `fwin`: the clear's thread and depth | `:46` |
| thread | fields `stk`, `floor`, `gc` of the state, for T | a record per thread: `act`, `par` (ghost: stolen from which thread at which fork depth), `td` (currentDepth), `tb` (ghost: the floor outside any clear, minLocalDepth at creation), `floor`, `stk`, `gc` | `:71` |
| state | `live gen cnt cd tosp ents stk floor gc` | `live gen cnt cd co tosp ents thr`; `co c` = owner of chunk `c`; `thr : nat -> thread` | `:88` |
| scope from the deque | none | `scope_ok s t m`: `m` is deeper than the fork `t` was stolen at and than every fork of `t` whose stolen side is active | `:161` |
| parameters of `step` | `route`, `keep` | `route`, `keep`, `own` (`own = false`: a collection may free another chain's chunk; only for the run that drops C4) | `:213` |
| `base` | a parameter of `Inv` | gone; per thread, the ghost `tb` | |

## The steps (22; `Model.v:213-360`)

The 18 published steps, indexed by thread, and 4 new ones. "Premise" = a fact from outside the model.

| Step | Change against the published model | Code |
|---|---|---|
| `SAlloc s n t k b` | by an active thread `t`; the chunk's owner is `t`; to-space (`b`) only inside `t`'s collection | `chunk.c:95-115` |
| `SAdd` | unchanged: any thread, any list, any live chunk of any thread (premise A1) | `es.c:97-108` |
| `SPromote` | not during the owner's collection | hierarchical-heap.c merges |
| `SMoveList`, `SClearList` | the condition "not T during its collection" is dropped for every thread: more runs, same theorems | `es.c:59-64`, `:68-70`, `:76` |
| `SPush s t d` | thread `t`; raises `t`'s floor | `S.sml:997-998` |
| `STake s t d f r` | premise **T1**: every entry of `t`'s list at `d` points into a chunk **owned by `t`** of depth <= `d` | `es.c:219-258`, `S.sml:999` |
| `SGrainRead/Clear/Out` | the clear set's thread is in the place; any processor takes the step | `es.c:278-291` |
| `SCommit s t f r`, `SPop s t f r` | thread `t`; `SPop`'s premise as before, per thread | `es.c:344-361`, `S.sml:1027-1029` |
| `SGcBegin s t m` | `floor t <= m <= td t` and `scope_ok s t m` | `hhc.c:229-263`, `local-scope.c:7-16` |
| `SGcMove`, `SGcDrop` | `t`'s walked lists (`PList t L`, `m <= L`) | `hhc.c:1202-1216` |
| `SGcFree s t c m` | `own = true -> co c = t` (the from-space is the collecting thread's chain); **free premise** over the lists of **all** threads | `hhc.c:375-380`, `:735-747` |
| `SGcEnd s t m` | clears the to-space flag of `t`'s chunks | |
| `SCcFree` | unchanged | `cc.c:1027-1033`, `:1071` |
| **`SFork s t`** | `t` one level deeper: its own fork or a heartbeat's promotion, anywhere outside a collection, also between the set and the restore | `S.sml:637`, `:737` |
| **`SUnfork s t k`** | back one level at an unstolen fork; not past the fork `t` was stolen at nor past one whose stolen side is active | `S.sml:793-803` |
| **`SSteal s p x F b`** | a fresh thread `x` at depth `F+1`, `par = (p, F)`, floor and base `b`, no clear, no collection, owning nothing; `F < td p`; `F` is above `p`'s collection in progress | `abp-deque.c:110-142`, `S.sml:1340-1374`, `thread.c:224-253`, `new-object.c:119`, `:216` |
| **`SJoin s p x F`** | `x`'s chunks and lists become `p`'s, `p` back to depth `F`, `x` inactive. Premises (scheduler): `x` has no clear in progress, is at its starting depth, has no active stolen task of its own; neither is collecting; `p` was not stolen at or below `F` | `S.sml:806-861`, `thread.c:279-345` |

Two things the code reading changed in the design **[V]**:

- A thief's floor is **not** d+1. A new thread gets `minLocalDepth` (`new-object.c:119`, `:216`). What keeps a
  thief at d+1 and deeper is its deque (`Queue.setDepth myQueue (depth+1)`, `S.sml:1346`, `:1372`), so the model
  has it as `scope_ok`, not as a floor.
- The join waits until no processor runs the child (`thread.c:301-308`) and then merges; that is `SJoin`'s
  "`x` is not collecting".

## The invariant (`Invariant.v:11-36`), for all threads

1. `i_valid`: every entry is valid.
2. `i_count`: a live chunk's count is the number of entries into it.
3. `i_window`: an entry out of the lists for `t`'s clear at `d` points into a chunk **owned by `t`**, of depth
   <= `d`, and `t` has a clear at `d` in progress.
4. `i_floor`: each thread's floor is what its own stack made it.
5. `i_gc`: a collection of `t` with minimum `m` has `floor t <= m <= td t` and `scope_ok s t m`.
6. `i_tosp`: a to-space chunk is live and in its owner's collection.
7. `i_idle`: an inactive thread has no clear and no collection.
8. `i_depth`: a stolen task is deeper than its fork.

`inv_step` (`:303`): every step keeps it, with `route = keep = own = true`. Two lemmas carry the structure:
`inv_same_thr` (`:276`, the 14 steps that change no thread record: only clauses 1, 2, 3, 6 to show) and
`inv_set_thr` (`:228`, the 7 steps that change one thread's record). `SJoin` is proved directly. **[V]**

## The theorems, in words (`Theorems.v`)

All for every thread `t` and every reachable state from a state satisfying `Inv`; premises in the last column.

| Theorem | Says | Rests on |
|---|---|---|
| `P1_reach` | every entry of every thread points into a live chunk of the generation it was made in | A1, T1, free premise, `SPop`'s and `SJoin`'s premises |
| `count_exact`, `no_underflow` | counts are exact; no uncount below zero | same |
| `window_out_of_scope` | for an entry out of the lists for `t`'s clear and **any** thread `x` collecting with minimum `m`: the entry's chunk is not (owned by `x` and at depth >= `m`) | invariant |
| `window_below_own_scope` | the one-thread form: `t`'s own collection claims only depths below the chunk | invariant |
| `lgc_free_zero` | a free by any thread's collection sees count 0 and no entry | the free premise for list entries |
| `cc_free_no_entry` | a concurrent collection frees only chunks no entry points into | PR 278's rule |
| `free_zero_step` (new) | every step that frees a chunk, by anyone, frees it at count 0 with no entry of any thread into it | same |
| `floor_nested`, `floor_lifo`, `floor_restored` | per thread: the floor is at least d+1 for every clear on its stack; a pop restores the value its push read; with an empty stack the floor is the thread's base | none |
| `floor_private` (new) | a step that leaves a running thread's stack as it is leaves its floor as it is (no other thread writes it) | none |
| `inv_init` | a state with list entries only, exact counts, no clear and no collection satisfies `Inv` | |

### C4

Published: "Only the clearing thread's own collections free or move chunks of its heaps; thieves and the clear's
own forks collect depth d+1 and deeper", built in (T was the only collector).

| Part of C4 | Now | How |
|---|---|---|
| a collection frees only chunks of its own chain | a rule of the model (`SGcFree`: `co c = t`), read from `hhc.c:375-380` | **[I]** from the code; not derived |
| the chunk under a clear-set entry of `t` is in `t`'s chain, and stays there | **theorem** `C4_window_own` | T1's ownership clause at the take; then by the invariant: ownership changes only in `SJoin` (theorem `own_change`), and a thread with a clear in progress doesn't end |
| so no other thread's collection has it in its from-space | **theorem** `window_out_of_scope` (the case `x <> t`) | the two rows above |
| thieves collect d+1 and deeper | **theorems** `C4_thief_scope`, `C4_thief_depth`, `C4_clear_thief` | `scope_ok` (the deque), kept through steals and joins. `C4_clear_thief` protects the clear set from the clear's own thieves **without** ownership |
| the clear's own forks collect d+1 and deeper | **theorem** `C4_own_fork_scope` | the floor |
| a thread doesn't collect at or above a fork whose stolen side runs | **theorem** `C4_parent_scope` | `scope_ok` |
| C4 is needed | **run** `noC4_window_P1` (`own = false`): T's floor is 3, its sibling at depth 2 collects depth 2 and frees the chunk under a held entry | first variant that drops C4 (a gap the README lists) |

So C4 for **clear-set entries** is derived. Two honest limits:

- **T1 carries more than before in Rocq.** The published premise was `cd <= d`; here it is `co = t /\ cd <= d`.
  The README's wording of T1 ("the thread's heaps") already said so; the one-thread model could not express it.
  Why it should hold **[I]**: entries for another thread's objects sit at list depths at most the fork that
  separates the two threads, which is above `t`'s depth (the depth invariant of `proofs/weakcells-forward/`).
  It is not derived here.
- **C4 for list entries is still inside the free premise.** `SGcFree` assumes no list entry of any thread points
  into the freed chunk. For another thread's list that is lemma S and G, as before. The model's scope rule is the
  fact lemma S needs (`C4_parent_scope`), but the entries-only model has no pins and no depth discipline for
  adds, so it can't derive it.

## Runs (`Runs.v`), all **[V]**

Start `s0`: thread 0 (T, root, depth 2, floor 1), thread 1 (stolen at T's fork at depth 1, depth 2), chunk 1 in
T's heap at depth 2 with one counted entry in T's list at depth 2.

- `main_window_P1`, `main_free_nonzero`, `main_drift_cc`, `nokeep_cc`, `route_run`, `route_window_floor`: the
  published runs in the new model (`main_drift_cc`'s other thread is now thread 1 with its own chunk and list).
- `noC4_window_P1`: above.
- `route_window_collections` (new): thread 1 has its own clear set out at depth 2; T raises its floor, **is
  promoted to depth 3 before the take** (`S.sml:637`), takes; thread 2 steals T's fork at depth 2. With both
  sets out, T allocates at depth 3, collects depth 3 and frees; the thief allocates at depth 3, collects depth 3
  and frees; the thief's grain reads T's entry. Chunks 1 and 4 stay; both floors are 3. This is the case the
  2026-12-03 review found missing from `check.py` and TLC (no collection inside a window): here it is one run
  plus the theorem for all runs, at entry level.
- `route_multi_run` (new): the same to the end: the grain clears, the thief ends and T joins it, both threads
  commit and restore their floors to 1.

## Exceptions (`Exn.v`)

The 18 theorems, restated: one thread `T` (any thread) has the exception; every other thread takes the normal
steps, its own clears and collections included. Not done: exceptions in two threads in one run (the stack
argument is per thread, so I expect it to go through with `xn`, `xp` as tables **[I]**), and a thread that ends
after losing a set (below).

## Build **[V]**

- `make ROCQ="opam exec --switch=nml -- rocq compile"` in `rocq/`, clean: **49 of 49** theorems closed under the
  global context; no `Admitted`, `admit`, `Axiom` or `Parameter` in any source; `check: OK`.
- Time: 6 s, 6 s and 9 s wall for the three clean builds with the check, all on a shared machine (first two: a
  15-core job and two or three light jobs beside it; last: a 3-core job and two light jobs).
- Rocq 9.3.0, switch `nml` (not modified). 2,219 lines in the six `.v` files (1,686 published).
- Queue jobs, all `heavy-run --light --cores 1 --est "0 h 1 min +/- 0 h 1 min"`, label prefix `parclear-multi/`:
  `rocq-model-inv` twice (first: `Invariant.v:620`, a `subst` that picked the wrong equation in the join case;
  second: OK), `rocq-thms` once (OK), `rocq-runs` twice (first: `Runs.v:84`, an `injection ... as` with one name
  too many; second: OK), `rocq-exn` once (OK), `rocq-make` three times (48 of 48; then 49 of 49 after
  `C4_clear_thief`; then again after a comment fix). Scripts: two small
  wrappers in a scratch directory, not kept.

## What the model allows beyond the code (stronger theorems), and what it leaves out

- Allowed beyond: any thread adds to any list; list moves and serial clears at any time; a take twice; a
  collection may claim any depth `m <= td` that its floor and `scope_ok` allow (the code also needs the deque's
  bottom to be the thread's depth, `hhc.c:233`, and stops at a level with a concurrent collection); `SFork` needs
  no reason; chunks may be deeper than their thread.
- Left out, as before: objects and words, deferred frees, the collection in phases, weak memory.
- Left out, new: `SUnfork` and `SJoin` change depth and ownership only; the promotion of the joined heap is the
  separate `SPromote`, and the move of the joined lists to the shallower depth is `SMoveList`. A join in two
  steps like this is more runs, not fewer **[I]**.
- "The one-thread model is this model with one thread that never takes the four new steps": **[I]**, by reading
  the two step relations side by side; there is no simulation theorem.

## Not done, and cost

| What | Why it matters | Cost |
|---|---|---|
| Derive T1's two clauses (own chain, depth <= d) | it is the premise everything in the window rests on | Needs adds with the write barrier's and the entangled read's depth rules, task paths, and "no heap deeper than its thread": the invariant of `proofs/weakcells-forward/` (about 1,100 lines there). Merging the two models: about a week **[I]**. T1 fails on main after issue 270's write, so it can only be derived for a model with PR 293's cap |
| Derive the free premise for other threads' lists | the other half of C4 | lemma S plus G; needs pins and remembered sets; blocked on issue 282 for main (review finding 4) |
| A thread that ends with a lost clear set (review finding 5) | `SJoin` requires an empty stack, so an abandoned call's thread never joins here; in the runtime it does, and the lost entries' chunks come under the parent's floor | a `SJoin` variant that moves abandoned frames to the parent, or a proof that the handler design forbids it: 1 to 2 days |
| Exceptions in several threads at once | completeness | half a day **[I]** |
| A scheduler model for the premises of `SSteal`, `SJoin`, `SUnfork`, `SPop` and `scope_ok` | they are read from `Scheduler.sml` and the deque | days (the README's estimate for X1 to X4 stands) |
| A variant without T1's ownership clause | to show it is needed, as `noC4_window_P1` does for C4 | an hour: one more parameter and one run |
| README, `results/SUMMARY.txt` | still describe the one-thread model | when this is merged |

## Merging with the other extensions

**Objects and headers in Rocq** (words, forwarding, P2). The thread structure and the word structure touch
different fields, so the merge is mechanical if it follows these rules **[I]**:

1. *State.* Add the word tables (address to chunk, word at an address, whatever the other version has) as new
   fields of `state`. Here every proof goes through the named builders (`alloc_st`, `set_ents`, `set_thr`,
   `join_st`, ...) and `set_thr_tosp` (`Invariant.v:197`), so a longer `mkS` means editing those definitions and
   the two literal states in `Runs.v`, not the proofs.
2. *Steps.* Index each step of the other version that was T's by a thread `t`: `gc s` becomes `gc (thr s t)`,
   `floor s` becomes `floor (thr s t)`, `stk s` becomes `stk (thr s t)`; `PList 0 L` becomes `PList t L`;
   `PCS d`, `PHeld d`, `POut d u` get the thread; `fdepth` becomes `fwin`. A collection step that copies or
   forwards an object of chunk `c` gets `co s c = t` beside `m <= cd s c`.
3. *The key lemma.* Where the other version uses `window_out_of_scope base s e d m` (`cd s (ec e) < m`), use
   `window_below_own_scope` for the clearing thread and `window_out_of_scope` (or `C4_window_own`) for every
   other collector. P2's argument, "no collection has the entry's chunk in scope, so the word under it is still
   its header", then holds against all threads' collections, which the one-thread version could not say.
4. *Invariant.* Keep the word clauses in a second record proved on top of `Inv` (taking `Inv true s` as a
   hypothesis), so `inv_step` here is reused as it is. The four new steps and the seven thread-record steps
   change no word, so each word clause needs one line for them (the fields it reads are unchanged); `SJoin`
   changes `co` and list places only.
5. *Order.* Apply this version first (it restructures the state), then port the word steps onto it. About a day
   for someone who knows either proof **[I]**.

**A third depth in `check.py`.** Independent of `rocq/`. Its new scenario (T at d+1 collecting beside its clear
set, a thief collecting at d+1) is the bounded, word-level counterpart of `route_window_collections`,
`C4_own_fork_scope` and `C4_thief_scope`. If it adds a second collecting thread at the clear's depth, the
variant to add there is the one `noC4_window_P1` shows here. The README's bounds paragraph should then cite
both.
