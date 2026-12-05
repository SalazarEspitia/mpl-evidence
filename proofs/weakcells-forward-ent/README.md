# `proofs/weakcells-forward/`: suspect lists and local collections, the forwarding case

A Rocq model of MaPLe's **suspect lists** and **local collections**, with the proof that a suspect entry always
refers to the object it was made for, including when a local collection has moved the object and left a
forwarding pointer behind. This is "level 1": a model of the design, sequentially consistent, one atomic step at a
time. It isn't a proof of the C code; the link to the code is the table in "How the model relates to the C".

**The design.** A suspect entry is the address of an object that an entangled task may still reach, kept in a list
of a heap. Local collections copy objects and must retarget the entries of the objects they move (`copySuspect`).
The model follows SalazarEspitia/mpl [PR 36](https://github.com/SalazarEspitia/mpl/pull/36) (branch
`cc-suspects-weakcells`, the weak-cells design for MPLLang/mpl issues
[260](https://github.com/MPLLang/mpl/issues/260) and [261](https://github.com/MPLLang/mpl/issues/261)) at
**a10b92dc1**, which is on MPLLang/mpl main 300aaf276. The barriers, the joins, the clears and the collection's
scope are upstream `main`'s code; the weak cells add what happens to an entry whose chunk was freed.

**Working copy, 2026-12-03 (`weakcells-forward-walk`).** This copy adds `make_entangled`'s walk as a step
(`Walk.v`, gap 3 below) and generalizes the invariant so that an entry may be deeper than its object when the
forks between the two depths are stolen (`Invariant.v`: `stolen`, `good`; `Preserve.v` follows). The check is now
47 theorems. [`WALK-NOTES.md`](WALK-NOTES.md) has the question, the code reading, the theorems and what remains;
the rest of this README describes the model before that change (its 29 theorems still hold, unchanged in
statement).

**Working copy, 2026-12-03 (`weakcells-forward-lazy`).** This copy of `weakcells-forward-walk` adds `Lazy.v`: lazy
steals (spork's promotions and the deque), the walk's entry for objects of a third thread's heap, and depth 0 (the
global heap). `Invariant.v`'s `good` has three cases now (`goodA`, the earlier one; `goodB`; depth 0), `chunk_ok`
allows depth 0, and `Preserve.v` follows. The check is 71 theorems: the 47 earlier ones with their statements
unchanged, and 24 new. [`LAZY-NOTES.md`](LAZY-NOTES.md) has the results, the code reading and what remains.

**2026-12-04 (`weakcells-forward-ent`).** This copy of `weakcells-forward-lazy` adds `Ptr.v`, a
pointer layer (pointer fields, each thread's roots, the suspect bit, the pin type; every pin and entry comes from a
barrier), to look at the premise ENT of `Lazy.v`. ENT follows from a pointer invariant, but the code breaks that
invariant in two ways (the write barrier's last branch, `assign.c:222-224`; a `PIN_DOWN` pin that downgrades a
`PIN_ANY` object, `pin.c:103`, before the clear). The check is 86 theorems: the 71 earlier ones, unchanged, and 15
new. [`ENT-NOTES.md`](ENT-NOTES.md) has the results, the runs and what remains. **Correction (2026-12-04):** the
second of its two proposed fixes, as first stated (the pin type only goes up), is unsound; `ENT-NOTES.md` has the
run, the sound forms, and [`fix2-check/`](fix2-check/) the checker that finds it.

**Status (2026-12-03).** Upstream `main` didn't take weak cells. It has per-chunk counts of suspect entries
instead (a concurrent collection keeps any chunk whose count isn't zero), and fork PR 36 now conflicts with it.
This model still says something about `main`. The barriers, the joins, the clears and the collection's scope were
`main`'s code at 300aaf276; since then `main` has added the counts to the clears and to `copySuspect`, which this
model doesn't have. Its lemma S is a premise of [`../parclear-route/`](../parclear-route/) (its "Free premise"),
whose models are of `main` with the counts. Two later results bear on
gap 6 below: issue [287](https://github.com/MPLLang/mpl/issues/287), an entangled read racing its owner's local
collection, which the model's atomic steps exclude; and [`../ebr-genmc/`](../ebr-genmc/), which finds that EBR can
free too early (in a model, and on hardware in a stress test of `ebr.c` alone; not seen in an MPL program).

**Where it sits.** [`../weakcells-gpfsl/`](../weakcells-gpfsl/) proves the weak cells' memory safety (P1) under
C11. It leaves one case of "the entry is the right object" (P2) open: `copySuspect` meeting a forwarding pointer.
If an **earlier** collection wrote that pointer, the entry would be retargeted to a stale copy, or to a freed
chunk. That case is called **F1**. A written proof (made by reading the code; not in this repository) excludes F1
by an invariant **F** ("a forwarding pointer that `copySuspect` meets was written by the running collection"),
which it derives from a scope lemma **S** ("when a collection forwards an object, every entry for it is in a list
that collection walks, or in the input of a taken clear set"). S rested on two facts about the scheduler and the
entanglement checker, **C4** and **D1**, of which D1 was inferred. This folder mechanizes F, S, C4 and D1.

## What is proved

For every reachable state of the model, with any number of threads, chunks, objects and entries:

- **P2.** An entry whose chunk isn't freed, anywhere but in a taken clear set's input, is at the header of the
  object it was made for, and no other address holds that object. This covers the serial clear's read and its CAS,
  the entry put back after a failed CAS, and the second half of an entangled read's add. In a taken clear set's
  input an entry is at its object's header or at a forwarding pointer, which the clear drops and never follows.
- **Lemma S.** When a local collection copies an object, every entry for that address is in a list of the
  collecting thread's chain at the object's depth, which the collection's suspects pass walks, or in a taken clear
  set's input.
- **F, and P2 at a forwarding pointer.** When `copySuspect` meets a forwarding pointer, the running collection
  wrote it, the scope test passes (its drop branch is never taken), and the pointer leads to the object's copy:
  the same object, unpinned, in a live chunk of the collecting thread, and the only address that holds the object
  after the collection. So F1 isn't reachable.
- **C4.** A collection's scope lies strictly below (deeper than) the fork that separates its thread from any other
  active thread. It follows from the model's scope rule and the shape of the fork tree.
- **D1.** For a live chunk deeper than the fork that separates its owner from a reader, `lcaHeapDepth(reader's
  path, chunk's label)` is that fork's depth. It follows from an invariant on chunk labels. (This is the form the
  proof needs, called D1' in the notes; D1 as first worded, "an object of a concurrent task lies deeper than the
  common ancestor's heap", is false for objects allocated in the parent's chunk, harmlessly.)

**All of this is under one hypothesis on the write barrier** (`wb_sound`): the unpin depth that its entangled
branch computes is at most the depth of the heap that holds the source object. The code at a10b92dc1 doesn't
satisfy it, and the depth cap proposed upstream does. See "The write barrier's entangled branch" below.

| Written proof | Rocq | Statement, briefly |
|---|---|---|
| the invariant | `inv_init`, `inv_step`, `inv_reachable` (`Preserve.v`) | `Inv` holds at the start and after every step, so in every reachable state |
| P2, every use but `copySuspect`'s follow | `P2_entry` | an entry outside a taken clear set whose chunk isn't freed is at its object's header, the object's only address |
| the taken clear set | `P2_clear_set` | in a taken set's input: the object's header, or a forwarding pointer |
| the entangled add | `A1c_entangled_add` | an entangled read's add lands on the header of the object it pinned |
| lemma S | `lemma_S` | when a collection copies an object, each entry for it is walked by that collection, or is in a taken set's input |
| F, P2 at F1 | `P2_copySuspect` | a forwarding pointer met by `copySuspect` is the running collection's; the scope test passes; the target is the object's one live copy |
| C4 | `C4` | `scope_ok s T m` gives `fd s T x < m` for every other active thread `x` |
| D1 | `D1` | `lca (path t) (label c) = fd t (owner c)` when the chunk is deeper than that fork |
| issue 270's place | `wb270_beyond_source` | an unpin depth deeper than the writing thread is deeper than the source object too |
| the same, named | `P2_entry_bounded`, `P2_copySuspect_bounded`, `lemma_S_bounded`, `wb_bounded_sound` | the theorems for the rule `wb_bounded`, which has no write above its source |
| the code's rule | `S_fails_code`, `F1_code`, `P2_fails_code`, `F1_freed_code`, `run_write_depths`, `run_write_not_bounded` (`Runs.v`) | a run of the model with the barrier as coded, in which S fails, then F1 happens |
| not vacuous | `nonvacuous` | with `wb_bounded`: a collection forwards an object, keeps its chunk, and `copySuspect` follows the pointer it just wrote to the copy |
| the depth cap | `inv_stepc`, `inv_reachablec`, `P2_entry_cap`, `lemma_S_cap`, `P2_copySuspect_cap`, `cap_read_noop`, `cap_run` (`Cap.v`) | the same theorems when the write's depth is capped as upstream PR 293 does; the cap changes nothing for the read barriers; the run's write, capped, puts its entry at the object's depth |

**Proof hygiene.** `Print Assumptions` is run on 29 theorems, and all 29 are closed under the global context: no
axiom, no classical logic. No source file contains `Admitted`, `admit`, `Axiom` or `Parameter`. `make check` fails
otherwise.

## The model in brief

Identities are natural numbers and every table is a total function, so nothing bounds the sizes. A state has:

- the **active threads** with their paths: one bit per fork, `false` for the side that forked. A thread's depth
  is its path's length plus one. These are `decheck`'s task ids without the dag depth;
- the **chunks**: owner thread, heap depth, `Live`, `Retired` (handed to EBR, memory still there) or `Dead`
  (freed), and a label, which is the path of the thread that made the chunk;
- the **word at each address**: nothing, a header (an object identity, and unpinned or pinned with an unpin
  depth), or a forwarding pointer tagged with the number of the collection that wrote it;
- every **entry** with where it is: in a list of a thread's chain at a depth; held by a serial clear between its
  read and its CAS; held by an entangled read between its pin and its add; in a taken clear set's input; or in a
  grain's output for an unpin depth;
- two counters (collections so far, fresh identities), which are ghosts.

`fd t x` is the depth of the fork that separates threads `t` and `x`. There are 20 kinds of step (`Model.v`):
allocation, forks (stolen or not), joins (which move the child's chunks and lists into the parent's chain and
promote the joined level), the write barrier's down-pointer entry, a pin, the read barriers' entangled add in two
halves, the write barrier's entangled add, the serial clear, the parallel clear (take, grain, commit), a free by
anyone, and a **local collection**. A collection of thread `T` over depths `m` to `T`'s depth copies any chosen set
of objects (each in a live chunk of `T` in the range, and unpinned or pinned with an unpin depth at least its own
depth), unpins another chosen set, frees, retires or keeps each from-space chunk as it likes, and then runs
`copySuspect` over every list of `T`'s chain at depth `m` or deeper: a dead chunk drops the entry, a header keeps
it, a forwarding pointer is followed if `suspectChunkInFromSpace` passes and dropped otherwise.

**The invariant** says, for every entry in thread `K`'s chain at depth `L`, for an object at depth `dX` in owner
`T`'s chain, whose chunk isn't freed:

- `L <= dX`: no entry is in a list deeper than its object;
- if `L = dX`: `K = T`, or the object is data of an ancestor of `K` (`dX <= fd K T`);
- if `L < dX`: the object is pinned with an unpin depth at most `L`, and `K = T` or `L <= fd K T`;
- a grain's output is always strictly above its object (`L < dX`).

S follows. An object that a collection may copy has an unpin depth at least `dX` or none, so it has no entry with
`L < dX`. An entry with `L = dX` in another thread's list would need `dX <= fd K T`, and C4 puts the collection's
scope strictly below that fork. An entry at `dX` in `T`'s own list is walked; a held one would mean `T` is in the
middle of a clear or an add, not collecting; and an output would be above `dX`.

## What is assumed

| Assumption | In the model |
|---|---|
| **The write barrier's entangled branch computes an unpin depth at most the source's heap depth** (`wb_sound`) | a hypothesis of every theorem but the runs. It can't be derived: the code takes the depth from two chunk labels, neither of them the writer's, and a label can be older than the heap level its objects are in now. The capped rule of `Cap.v` satisfies it by construction |
| The scope rule: a collection claims depth `d` only if no active thread is on the other side of its thread's fork at `d` | built in (`scope_ok`). In the code: one more level per successful pop of the deque's bottom, and a stolen entry can't be popped (`hierarchical-heap-collection.c:231-263`, `local-scope.c:7-16`). Read in the code, not proved. The other limits on the scope only shrink it. The model's rule is *weaker* than the scheduler's (see "The counterexample") |
| The read barriers take the entangled branch exactly for concurrent data: an object of another thread's chain, deeper than the fork that separates the two | a precondition of `SEnt1`. In the code this is `decheckIsOrdered` (`decheck.c:295-318`). Read in the code, not proved |
| A chunk's label is the path of the thread that made it; a to-space chunk takes the old chunk's label; a join promotes a chunk by one level into an ancestor's heap | built into the allocation, collection and join steps. D1 is proved from it |
| An entry whose chunk is freed is dropped at its next use | built in. This is P1, proved in [`../weakcells-gpfsl/`](../weakcells-gpfsl/); the two proofs are joined by this sentence, not by a theorem |
| Each step is atomic, and memory is sequentially consistent | built in |
| When a thread joins back to depth F, no grain output of its clear set is outstanding for depth F or deeper | a precondition of the joins (`out_ok`). The clear commits its outputs before its thread goes on (`Scheduler.sml:1014-1023`), and the joins inside the clear are at the clear's depth, while its outputs are for shallower depths |
| A thread in the middle of a clear's read and CAS, or of an entangled read's pin and add, doesn't start a collection | a precondition of the collection (`busy`) |

Everything else is left free, which only adds behaviours: which objects a collection copies (the model has no
pointers, so reachability isn't a constraint), when the parallel clear is used, when a collection or a free
happens, which pins are made.

## The write barrier's entangled branch

When a task stores a pointer to an object X that is ordered for it into a mutable object D that a concurrent task
allocated, the write barrier calls `manage_entangled(X, label(D))` (`assign.c:213-217`). The unpin depth is `u =
lcaHeapDepth(label(D), label(X))` (`decheck.c:486`), and the entry goes to the writer's chain at depth `u`
(`:516-519`) or at X's lower unpin depth. A label is a task of the past: after joins X sits in a shallow heap,
and a later task can have the path X's allocator had. Then `u` is deeper than X's heap.

**Is "the barrier as coded fails" a wrong assumption of the model, or a bug in the code?** The barrier is modelled
as the code computes it, and what the model flags is in the code. The run that shows it is not a run of the code.
In detail:

- *In the code, checked by runs:* entries above their object are made. A probe build of `main` counted 45,000
  such entries per round (object and unpin depth 2, entry at depth 3) in a test program written from the model's
  run. And when `u` exceeds the writer's own depth, the runtime fails by itself: this is MPLLang/mpl
  [issue 270](https://github.com/MPLLang/mpl/issues/270) (a heap deeper than its thread, then a lost join or a
  crash), reproduced on macOS and Linux; see [`../../findings/write-barrier-depth/`](../../findings/write-barrier-depth/).
- *In the model, machine-checked:* with the barrier as coded (`wb_code`) the invariant's first clause fails, and a
  run reaches F1 with `u` = 3, the source at depth 2 and the writer at depth 4, so within the writer's depth
  (`F1_code`, `run_write_depths`). Bounding `u` by the writer's depth isn't enough for the proof; bounding it by
  the source's depth is (`wb_sound`).
- *The gap between the two:* see the next section. The model's run needs a schedule that MaPLe's scheduler
  doesn't produce, so it doesn't show that the code at a10b92dc1 reaches F1.

**The depth cap.** SalazarEspitia/mpl [PR 50](https://github.com/SalazarEspitia/mpl/pull/50), proposed upstream
as MPLLang/mpl [PR 293](https://github.com/MPLLang/mpl/pull/293) (commit 358949955, on main 8fc581924), changes
`manage_entangled` to use `min(lcaHeapDepth(...), the source's heap depth, the thread's depth)`, the first cap
skipped for a source at depth 0. That gives `u <=` the source's depth, which is `wb_sound`. `Cap.v` adds the
capped write as a step and proves the invariant, P2, lemma S and F for it (`inv_reachablec`, `P2_entry_cap`,
`lemma_S_cap`, `P2_copySuspect_cap`); for the read barriers, which call the same function, the cap changes
nothing (`cap_read_noop`). What this does and doesn't establish:

- the model is of PR 36's runtime and the fix is written on `main`. The patch applies to a10b92dc1 unchanged
  (`git apply --check`); the combination wasn't built or run;
- the cap is on the object `manage_entangled` is called with. The objects `make_entangled` then reaches through
  an immutable object are pinned and listed at that depth without a look at their own heap's depth, and one of
  them can be shallower. The model doesn't have this walk (gap 3 below), so the theorems say nothing about it,
  with or without the cap;
- a source at depth 0 isn't capped by its depth. The model has no depth 0. By default no local collection reaches
  depths 0 and 1 (`minLocalDepth` is 2, `init.c:556`), so an entry above such an object can't lead to F1 (read in
  the code, not modelled).

## The counterexample, and why it isn't a run of the code

`Runs.v` (threads: W the root, R2 and Y stolen right sides):

1. W forks, R2 steals the right side; both are at depth 3. W allocates X at depth 3.
2. R2 reads X through entanglement: X is pinned with unpin depth 2, the fork's depth, and listed at depth 2.
3. R2 joins. W is at depth 2, X is promoted to depth 2, still pinned at 2. The clear at depth 2 drops the entry.
4. W forks again, not stolen, to depth 3, and again, stolen by Y, to depth 4. Y allocates D.
5. W stores X into D. X is ordered for W and D isn't, so the entangled branch runs with the two labels:
   `u` = 3. X is already pinned at 2, so the entry goes to depth 3 of W's chain, above X.
6. Y joins; W is at depth 3. The clear at depth 3 is parallel: it takes the list, and a grain finds X pinned at
   2 < 3, "not ready", and puts the entry in its output for depth 2.
7. While the output is out, W collects depths 2 to 3. X's unpin depth 2 is at least its depth 2, so X is unpinned
   and copied, and its chunk retired. The entry is in no list the collection walks: **lemma S fails**
   (`S_fails_code`).
8. The commit puts the entry in W's list at depth 2, at the old forwarding pointer, in a retired chunk that still
   passes the scope test.
9. W's next collection of depths 2 to 3 copies X's copy again, and `copySuspect` meets the old pointer: it was
   written by the earlier collection and its target is itself forwarded now (**F1**, `F1_code`). After the
   collection an entry in a heap's list is at a forwarding pointer (`P2_fails_code`). In a variant
   (`F1_freed_code`) the target's chunk was freed in between.

Step 7 needs W to collect depth 2 while its fork at depth 3 was stolen (step 4): the fork at depth 2 unstolen,
the deeper one stolen. The model's scope rule allows that. MaPLe's scheduler doesn't: a promotion pushes the right
side at the bottom of the deque, thieves take the top, so a thread's stolen forks are always its shallowest ones,
and the collector's pop of the fork at depth 2 fails. A test program written from the run (2026-11-29, `main`
300aaf276, release and debug, and a probe build that forces a collection inside the window) reached steps 1 to 6
in every round and step 7 never: in 96 forced collections the collector stopped at depth 3, 58 times because the
pop failed and 38 because of a concurrent collection registered at depth 2. The argument that step 7 can't happen
for entries made by this branch, while `u` stays within the writer's depth, is on paper, each step read in the
code; it isn't mechanized (gap 2), and the test program and its probe aren't in this repository.

So: the model's run shows that the *proof* needs the bound, and that the comment in `copySuspect` gives a wrong
reason (Findings). It doesn't show that the code reaches F1.

## What it led to

- **Issue 270** was found while checking D1 against the code for the written proof (2026-11-26), three days
  before this model: at `assign.c:217` the depth comes from two labels and can exceed the writer's depth. The
  model added which bound the proof needs: the source's heap depth, not the writer's. The fix is PR 50 on the
  fork, upstream PR 293 (open on 2026-12-01); its patch came from an outside review, and caps by both depths.
  Runs: [`../../findings/write-barrier-depth/`](../../findings/write-barrier-depth/) and
  [`../../findings/write-barrier-depth-fix/`](../../findings/write-barrier-depth-fix/).
- **Issue 285, the lost store.** The test program written to try the model's run on the real scheduler gave
  wrong results that had nothing to do with suspect lists: a local collection's write-back of a forwarded field
  overwrote a store another task had just made into a pinned array. That is MPLLang/mpl
  [issue 285](https://github.com/MPLLang/mpl/issues/285), fixed by upstream
  [PR 291](https://github.com/MPLLang/mpl/pull/291) (fork PR 43; open on 2026-12-01). Runs:
  [`../../findings/lost-store/`](../../findings/lost-store/).
- **The runtime's epoch-based reclamation (EBR).** A separate GenMC model of `ebr.c` (2026-12-01, two
  processors) found executions under ARMv8's memory model in which a retired chunk is freed while a reader is
  still inside it. That doesn't touch the theorems here: a retired chunk may be freed at any moment in this model
  (`SFree`), so an early free is just an earlier free, and an entry whose chunk is freed is dropped. What it
  touches is an assumption: steps are atomic, so a reader that is inside a retired chunk when it is freed isn't a
  state of this model (gap 6).

## What is not proved, and how each gap could be filled

Kinds: **(i)** can be filled in this model, deferred for its cost; **(ii)** can't be filled by this kind of
model, and what would be needed; **(iii)** not attempted.

| # | Gap | How it could be filled | Kind |
|---|---|---|---|
| 1 | **The C code.** The steps, the scope rule and the barriers' conditions were read off the code by hand | a verification of the runtime's C (VST, RefinedC or an Iris model of the C), which is a different project. A cheap partial substitute: run-time checks of the invariant's clauses in a debug build (in `ES_add` and the grain: the entry's depth against its object's heap depth), run over the test suite | (ii) |
| 2 | **The scheduler is weaker than MaPLe's**, so the model can't tell whether the code, with the barrier as it is and `u` within the writer's depth, reaches F1. That rests on a paper argument and a probe | give each thread its deque (which of its forks are stolen; a steal takes the shallowest), then prove S for `wb_code` with `u <=` the writer's depth, or find a run. The invariant must then admit entries above their object, so `Invariant.v` and `Preserve.v` are redone: about as much proof again (roughly 1,100 lines), and the result isn't known in advance. Not needed for the capped rule | (i) |
| 3 | **`make_entangled`'s walk** through immutable objects (`decheck.c:417-422`) isn't a step. It lists every mutable object it reaches at the root's depth, in the current thread's chain, and such an object can be in an ancestor's heap above that depth: an entry above its object, the shape of the run's step 5, from a read barrier too, and with the depth cap too | add the step. The invariant's `L <= dX` then fails as stated, so this needs gap 2's scheduler (to show such an entry is never parked by a grain and then copied), or a change in the code: a cap per reached object, or a "not ready" test in the grain that compares with the object's own depth. A probe that counts entries above their object by the site that made them would say how often it happens | (i), with 2; it was listed as unchecked, not tried |
| 4 | **Issue 270's over-depth** (`u` deeper than the writer, without the cap): the model's join promotes only the joined level, while the release runtime merges the over-deep head heap one level down | model `HM_HH_getHeapAtDepth`'s and `HM_HH_promoteChunks`' release paths. A few hundred lines; of little use, since the runtime fails there before any suspect entry matters, and the cap removes the case | (i) |
| 5 | **Weak memory and the cell protocol.** P1 is [`../weakcells-gpfsl/`](../weakcells-gpfsl/)'s; here it is one sentence ("a freed chunk's entry is dropped at its next use") | one development that has both, in gpfsl: the lists, depths and collections of this model as ghost state over the C11 specifications. Weeks | (ii) |
| 6 | **Atomic steps.** A collection (copying, unpinning, the suspects pass, the frees) is one step; so is a barrier's read of a header and its pin. A reader that follows a forwarding pointer through a retired chunk isn't modelled: it rests on EBR | split the collection into its phases with the barriers interleaved: several hundred lines, in this model (i). The reader inside retired memory needs a weak-memory model of EBR, which the GenMC model of `ebr.c` is (ii). Issue 287 is a race of this kind, between an entangled read's pin and add and the owner's collection; `../ebr-genmc/` finds that EBR can free too early | (i) and (ii) |
| 7 | **Two windows in the checker's ids** (a chunk made between the depth update and the id update at a fork, `Scheduler.sml:637-645`; the id of a just-stolen thread before it is set), the dag depth's wrap-around, exceptions, schedulers other than spork | read the generated code for the first window, or set the id before the depth in the scheduler; the others are steps to add | (iii) |
| 8 | **Left out of the state:** the concurrent collector beyond its frees (the split that moves a list to another heap record, heaps with a collection in their chain), remembered sets, the single-object chunk move, depth 0, and the difference between `PIN_DOWN` and `PIN_ANY` (merged, which only adds behaviours) | each is a step or a field to add; small to moderate | (i) |
| 9 | **No suspect is lost.** Every theorem says a kept entry is right; none says a needed entry is kept. Any entry may be dropped at any time (`SDrop`) | model the header's suspect bit and prove "bit set, chunk live: an entry exists, or the object is in a clear's hands". Moderate; `P2_copySuspect` already shows the collection's drop branch isn't taken | (iii) |

## Findings

- **The invariant `L <= dX` is the missing premise of the written proof.** Its case for the grains' outputs says
  "a list at depth D holds entries with `L <= dX`", citing the list of places where entries are made; that list
  has the write barrier's down-pointer entries and the read barriers' entries, but not the write barrier's
  entangled branch, which is the one place that can put an entry above its object. The mechanization needs the
  clause, and needs `wb_sound` to keep it.
- **A bound by the writer's depth isn't the right one.** The follow-up note on D1 said S still holds while `u`
  stays within the writer's depth, by an argument over the lists a collection walks. The argument misses the
  grains' outputs, which are in no list between the grain and the commit (`S_fails_code`). The conclusion may
  still hold for MaPLe's scheduler, by a different argument (gap 2).
- **The comment in `copySuspect`** at a10b92dc1 (`hierarchical-heap-collection.c:1238-1241`) says the entries a
  parallel clear puts back "are of objects pinned below the clear's depth, which can't be unpinned, and so copied,
  before the commit". The grain's test is "unpin depth below the *clear's* depth" (`entanglement-suspects.c:544`);
  an object can't be unpinned when its unpin depth is below *its own* depth (`pin.c:175`). The two differ exactly
  for an entry above its object.
- **Agreements:** D1 in the form the proof needs follows from the labels; C4 follows from the scope rule; retired
  chunks pass the scope test, as the written proof says; the serial clear's re-store after a failed CAS is safe
  under the invariant; the scope test's drop branch is never taken under the invariant.
- **Options for the code, besides the cap** (not evaluated; collection policy is the maintainers'): make the
  grain's "not ready" test also compare with the object's heap depth; or make `copySuspect` independent of S, with
  a per-collection mark on its own forwarding pointers.

## How the model relates to the C

Steps are in `Model.v`; files are under `runtime/gc/` at a10b92dc1 unless noted, and `Scheduler.sml` is
`basis-library/schedulers/spork/Scheduler.sml`.

| Step (`Model.v`) | C and SML |
|---|---|
| `SAlloc`, `SAllocIn` | `HM_HH_extend` (`hierarchical-heap.c:615-665`, the label `:626-650`); allocation in the current chunk |
| `SForkLocal`, `SForkSteal` | `doSpawn`, `doSpawnFunc` (`Scheduler.sml:602-645`, `:692-745`), the steal (`:1339-1367`), `decheckFork` (`decheck.c:102-113`) |
| `SJoinLocal`, `SJoinSteal` | `syncEndAtomic` (`Scheduler.sml:780-866`): `popDiscard` and `joinIntoParentBeforeFastClone`, or `joinIntoParent`; `HM_HH_merge`, `HM_HH_zip` (`hierarchical-heap.c:200-241`, `:310-345`), `HM_HH_promoteChunks` (`:364-413`) |
| `SWB` | the write barrier's down-pointer branch, an entry for the destination at its depth (`assign.c:172-210`) |
| `SPin` | `pinObject`, `pinObjectInfo` (`pin.c:82-133`) |
| `SEnt1`, `SEnt2` | `manage_entangled` from the read barriers (`assign.c:28`, `:66`; `decheck.c:463-525`; `make_entangled` on the object itself, `:384-460`) |
| `SWBE` | `manage_entangled(src, label(dst))` (`assign.c:213-217`); in `Cap.v`, `C_WBE` is the same with the cap of 358949955 (`decheck.c:485-492` there) |
| `SDrop`, `SClearRead`, `SClearMove`, `SClearRestore` | `clear_suspect` (`entanglement-suspects.c:265-323`): a dead cell `:277`, a forwarding pointer `:289-294`, not ready `:296-302`, the CAS `:306-317` |
| `STake`, `SGrainOut`, `SDrop` from the input, `SCommit` | `ES_takeClearSet` (`:464-503`), `clear_suspect_par_safe` (`:514-569`), `ES_commitFinishedClearSetGrain` (`:608-623`), `maybeParClearSuspectsAtDepth` (`Scheduler.sml:988-1024`) |
| `SCollect` | `HM_HHC_collectLocal` (`hierarchical-heap-collection.c:199-`): the scope `:231-263`, `relocateObject` `:1050-1153`, the unpin `:1327` and `tryUnpinWithDepth` (`pin.c:169-184`), the suspects pass `:677-693`, `copySuspect` `:1195-1281`, `suspectChunkInFromSpace` `:1167-1186`, frees and retires `:735-748`, kept chunks `:794-805` |
| `SFree` | `HM_freeChunkWithInfo` (`chunk.c:180-219`), from the concurrent collector's sweep, EBR (`ebr.c:68`) or a collection |
| `lca`, `fd` | `lcaHeapDepth` (`decheck.c:273-291`) |

## Building it

```
make            # builds, writes assumptions.log, runs the check
make clean
```

It needs **Rocq 9.3.0** and its Stdlib only (no std++, no Iris); it was built with OCaml 5.4.1 on macOS arm64.
`ROCQ` selects the compiler, e.g. `make ROCQ="opam exec --switch=myswitch -- rocq compile"`. A clean build with
the check takes about 5 s. `make check` prints "closed under the global context: 29 of 29 (expected 29)" and
"check: OK".

## Files

| File | What |
|---|---|
| `Model.v` | the state, the 20 kinds of step, the start `s0`, `reachable`. The write barrier's entangled branch takes a parameter `wbok`: `wb_code` is the code (no restriction), `wb_bounded` allows only a depth at most the source's |
| `Invariant.v` | the invariant `Inv` (paths, chunks, freshness, uniqueness, every entry's facts) and the lemmas on paths it rests on |
| `Preserve.v` | every step keeps `Inv` under `wb_sound`: `inv_step`, `inv_reachable`; lemma S's core (`collect_entry_at_copy`) and F's (`collect_follow`) |
| `Theorems.v` | P2, F, lemma S, C4, D1, `wb270_beyond_source` |
| `Runs.v` | the run with `wb_code` (S fails, then F1; the variant with the target freed), and the run with `wb_bounded` that shows the theorems aren't vacuous |
| `Cap.v` | the capped write as a step, the theorems for it, and the run's write under the cap. Added in the review of 2026-12-01 |
| `Assumptions.v` | `Print Assumptions` for the 29 theorems |

## Review status

Machine-checked by Rocq: the theorems hold of the model as stated. Made on 2026-11-29. Reviewed on 2026-12-01 by a second, independent AI reviewer, who rebuilt it from clean (22 of 22 closed
then; 29 of 29 with `Cap.v`), read the model and every statement against the code at a10b92dc1 and at 358949955,
added `Cap.v`, and wrote the sections on the counterexample and the gaps. Nobody outside this work has reviewed
it, the MaPLe maintainers included, and the model was checked against the C only by reading the cited lines.

---

I used AI coding assistants (large language models) to help make the model and write this text. I've verified it myself and reviewed it.
