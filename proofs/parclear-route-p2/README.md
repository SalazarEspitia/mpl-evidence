# `proofs/parclear-route/`: the parallel join clear's window, PR 278's counts and the maintainer's proposal

Three models of how MPL clears suspect entries at a join, for the third path of MPLLang/mpl issue
[261](https://github.com/MPLLang/mpl/issues/261) (the parallel join clear), in two versions of the runtime:

- **PR 278** ([MPLLang/mpl pull 278](https://github.com/MPLLang/mpl/pull/278), merged; upstream `main` 8fc581924):
  each chunk counts the suspect entries that point into it (`chunk->numSuspects`), and a concurrent collection
  keeps any unmarked chunk whose count isn't zero.
- **The route**: the maintainer's proposal in issue 261 (the comment of 2026-11-30), as we implemented it on the
  fork branch `try-parclear-no-lgc` (SalazarEspitia/mpl a4e8dce65, on 8fc581924). `maybeParClearSuspectsAtDepth`
  raises the thread's `minLocalCollectionDepth` (here: the **floor**) to max(old, d+1) before it takes the list of
  depth d, and restores it after `deleteClearSet`. So the thread can't collect depth d locally while entries of that
  depth are out of their list.

**The window.** A join with more than 10,000 suspects clears them in parallel: `ES_takeClearSet` moves the list out
of the heap, grains read each entry's header and clear its suspect bit with a CAS, and a commit puts the "not
ready" entries back. On `main`, a local collection of the same thread can run between the take and the commit. It
doesn't see the entries (they are out of the list), so it frees or forwards their objects, and the grains then read
and write that memory. [`parallel-clear-nolgc/`](../../findings/parallel-clear-nolgc/) has the runs (main crashes on Linux,
the route doesn't); this folder has the models. Their verdicts were posted in the
[reply on issue 261](https://github.com/MPLLang/mpl/issues/261#issuecomment-7292038638).

**Status.** Machine-checked within the bounds and under the assumptions below; made 2026-11-30; rerun and reviewed
2026-12-01 (see [Review status](#review-status)); the Rocq model extended on 2026-12-03 with words, the
collection's phases and the suspect bit (`P2-NOTES.md`). The models are of the protocol, written by hand from the C and
SML at the commits above with line numbers at each step; nothing here is extracted from the code, and the memory
is sequentially consistent. They are not a proof that the runtime is correct.

## The three artifacts, and why each exists

| Artifact | Level | Checker | Why it exists |
|---|---|---|---|
| `check.py` | **words**: headers (object, suspect bit, pin and unpin depth), forwarding pointers, blocks reused as chunks, counts, lists, the serial and parallel clears step by step, local collections, concurrent collections, frees deferred to EBR, an entangled reader, the last join | its own breadth-first search (Python 3, standard library); every interleaving within a preset's bounds | It finds things: each failing property comes with a shortest trace of code-level steps. It has 11 variants of the runtime (main, the route, and mutants of each) over 9 scenarios, so it also says which parts of the design are needed. |
| `ParClearRoute.tla`, `cfg/` | **chunks**: one object per chunk; one clear at depth 2; local collections; another heap that reuses blocks and is swept by a concurrent collection | TLC 2.19 | A second model, written apart from `check.py` in another formalism, to catch a mistake in the first one's hand-made checker or encoding. It repeats the verdicts it can express and adds nothing new. |
| `rocq/` | **entries and words**: an entry is (object, chunk, generation, slot, where it is); one word per slot (a header with suspect bit and pin, or a forwarding pointer); a grain holds the word it read; T's collection copies objects, then runs its suspects pass, then ends; no fields, no pointers between objects | Rocq 9.3.0, standard library only | It removes the bounds: any number of chunks, entries, objects, depths, threads that add entries, and nested clears. It proves invariants, and with them the properties about entries, counts, headers and the suspect bit. It can't find a new failure, and its collection steps carry premises (the assumptions below). |

No one of the three covers what the other two do. The claim "the route closes the window" is: model-checked at
word level within bounds (`check.py`), cross-checked within smaller bounds (TLC), and proved without bounds at
entry level under assumptions (Rocq).

`check.py` is in Python only because it was the fastest way to write a checker whose state has structure (words
inside blocks, frames, ghost generations) and whose transitions carry code line numbers into the traces. Nothing
depends on the language: the same model could be written in TLA+, Promela or Murphi, or as a C or Rust search,
which would be 10 to 100 times faster. The price of a hand-made checker is that it is itself unverified, which is
what the TLC model is for.

## What each shows

Lines are at 8fc581924 (`es.c` = `runtime/gc/entanglement-suspects.c`, `hhc.c` =
`hierarchical-heap-collection.c`, `cc.c` = `concurrent-collection.c`); `S.sml` =
`basis-library/schedulers/spork/Scheduler.sml` at a4e8dce65.

| Property | main (PR 278) | main + the route |
|---|---|---|
| **P1**: no clear, grain or `copySuspect` follows an entry whose chunk is freed or reused | **fails** in 4 steps (`window.main`; TLC `main-p1`; Rocq `main_window_P1`) | holds: proved (`P1_reach`); model-checked in all 9 scenarios; TLC `route-all` |
| **P2**: the word under an entry is its object's header (no CAS of bit 30 on a forwarding pointer) | **fails**: a grain reads a forwarding pointer in 4 steps and clears its bit 30 in 5, on a chunk that is never freed (`pinned.main`; Rocq `main_window_P2`, `main_stray_cas`) | holds: proved (`P2_window`, `clear_on_header`, `clear_flips_bit`); model-checked (`check.py`) |
| **The suspect bit**: every entry's object has it set; one entry per object; a clear turns it off only for an object whose entry it removes | **fails**: the stray CAS clears another object's bit, whose entry stays in its list (Rocq `main_bit_lost`) | holds: proved (`suspect_bit`, `one_entry_per_object`, `clear_flips_bit`) |
| **The grain's decision**: "not ready" exactly when the header it read is pinned below the clear's depth, to the output of the unpin depth; the CAS fails exactly when the header changed, and the grain reads again | n/a: the grain may read a forwarding pointer (P2) | holds: proved (`grain_decides`, `grain_cas`, `out_shallower`; a run with a failed CAS, `route_retry_out`) |
| **F1**: `copySuspect` follows only a forwarding pointer the running collection wrote | not stated for main in Rocq | holds: proved (`F_copySuspect`, `F_current`); fails with an early restore (below) |
| Every free sees count 0 (the debug assertion in `HM_freeChunkWithInfo`, `chunk.c:189`) | **fails** in 3 steps (`window.main`; TLC `main-freezero`; Rocq `main_free_nonzero`) | holds: proved for frees by the thread's collection and by a concurrent collection (`lgc_free_zero`, `cc_free_no_entry`); model-checked for those and for EBR's frees |
| A chunk's count is the number of entries into it; no count goes below zero | **fails** (`drift2.main`, 6 steps: below zero, which wraps in the release runtime; TLC `main-countneg`) | holds: proved (`count_exact`, `no_underflow`) |
| A concurrent collection never frees a chunk under a live entry | **fails** in 9 steps, on a chunk the window never touched (`drift.main`; TLC `main-cc`; Rocq `main_drift_cc`) | holds: proved (`cc_free_no_entry`); model-checked with a concurrent collection of depth d during the window (`ccd`) |
| The floor: at least d+1 while anything of a clear at depth d is out; restored in order; back at its base after the last call | n/a | holds: proved (`floor_nested`, `floor_lifo`, `floor_restored`); model-checked with nested clears (`nest`) |
| No deadlock | holds | holds: model-checked (`check.py` only) |

What the mutants show (all `check.py`; each fails with a trace, in the bounds):

- **The route needs PR 278.** Without the counts, a concurrent collection of depth d during the window frees a
  chunk under a clear-set entry (`route-nokeep`; TLC `nokeep-cc`; Rocq `nokeep_cc`).
- **The floor must go up before the take** (`route-setafter`: P1 in 5 steps; TLC `setafter-p1`).
- **It must come down only after the commit.** An early restore lets a collection copy an object whose entry is
  still in a grain's output, when that entry sits deeper than its object; the next collection follows a stale
  forwarding pointer (`solo.route-early`, 13 steps; Rocq `early_restore_P2`, `early_restore_F1`,
  `early_restore_F1_stale`: the pointer was written by the collection before). The only source of such an entry in the model is the write
  barrier's entangled branch (`assign.c:217`) at 8fc581924.
- **Issue 260's fix (`isPinnedInFreedChunk`) is still needed** with the route (`route-nostop`).
- **The collector must keep objects pinned below their depth** (assumption G below; `route-noG` fails).
- **An exception between the set and the restore** loses no safety property but leaves the floor raised for good,
  and leaves the lost entries counted, so every concurrent collection keeps their chunks (`route-exn`). Three
  handler designs are modelled; see [Exceptions](#exceptions).

### Exceptions

`rocq/Exn.v` and the variants `route-exn`, `route-exnh`, `route-exnr`. The route at a4e8dce65 has no handler.
A handler that restores the floor and re-raises **unless the call's clear set is out** (restore before the take or
after the commit; keep the floor otherwise) is proved to keep every safety theorem, to restore the floor exactly
when no set was lost, and to keep the floor above every lost set's depth for good (`exn_reach`, `exn_inv`, the
`exn_*` forms of the theorems above, `exn_handler_restore`, `exn_handler_base`, `exn_floor_stays`). A handler that
always restores is refuted: a collection then frees a lost entry's chunk with a nonzero count
(`exn_early_restore_free_nonzero`; `route-exnr`). The handler exists as a local branch that was tested with a
forced exception; it isn't on the fork yet, and nothing between the set and the restore raises today as far as we
can read. `Exn.v` takes four facts about the scheduler as premises (X1 to X4, in its header): where a call can
start, that a call commits only after its grains returned, that an exception leaves every nested call, and that a
call takes once.

## Bounds

- **`check.py`**: depths 1 and 2 only; three actors (T, the thread that clears; H, one helper that runs stolen
  grains, the concurrent collection's sweep and EBR's frees; E, one thread concurrent with T until T's last join);
  4 or 5 blocks of 2 words; 2 to 4 objects; per scenario at most 2 local collections, 2 parallel clears, 1 serial
  clear, 2 nested calls, 2 drops of a reference. 99 checks (9 scenarios x 11 variants), all exhaustive; the
  largest, `mixed.main`, has 1,126,454 states. A local collection is one atomic step; a grain or a serial clear is
  two steps per entry (read, then CAS).
- **TLC**: 4 chunks, 2 objects of the clearing thread, 1 of another heap, 3 local collections, 2 drops; one clear
  depth; the commit, delete and restore are one step. `route-all`: 36,290 distinct states.
- **Rocq**: no bounds on chunks, entries, objects, depths, lists or nesting. One thread (T) collects locally; other
  threads add, move and clear entries of their own lists, allocate, and pin; a concurrent collection may free any
  chunk whose count is zero. One word per object (its header), no fields. Every step is atomic; a grain's read and
  its CAS are separate steps, the serial clear's are one.
- **All three**: sequentially consistent memory.

What could raise the bounds, and what limits them:

- The published run isn't near any machine limit: all 99 checks take about 2 minutes on one core and under 0.5 GB
  (about 70,000 states per second on a quiet core). Budgets, blocks, words and objects are
  dictionary entries in `PRESETS`. Raising them multiplies the states. In runs of the review on `mixed` with
  the route (240,076 states as published): a third local collection gives 559,086, a third parallel clear 329,124,
  a second drop 695,844, a second entangled read 969,156 (and then 5 blocks no longer suffice); all four together
  pass 6 million, where the run was stopped (1.8 GB). `mixed.main` with a third collection has 3.9 million. None of
  these showed a new failure with the route. At about 0.3 kB per state the search has room for some tens of
  millions of states in 16 GB, which is one or two more budget units, not more.
- What the budgets can't change is the model's shape: two depths, two processors that hold grains, one concurrent
  thread, written into the state's layout. Depth 3 (a thief's or a nested fork's own collection at d+1, a clear set
  that points deeper than d) needs the model rewritten around a list of depths; that is days of work and a state
  space that needs symmetry reduction (objects and blocks are interchangeable up to the "lowest free block" rule)
  or a compiled checker to stay exhaustive.
- More of the same never gives "for any number": that is what the Rocq model is for. Its own limit is the level
  (entries, no words) and its premises, not size.

## Assumptions

What the models assume and don't check. "Main today" is upstream `main` at 8fc581924, the models' base. Since then `main` has
changed in one runtime file only: [PR 288](https://github.com/MPLLang/mpl/pull/288), an acquire load in
`mergeCompletedCCs`, which is not a step of these models. The route
itself is not on `main`. The last column: what changes if the upstream PRs open on 2026-12-01 are merged
([293](https://github.com/MPLLang/mpl/pull/293) for issue 270, [291](https://github.com/MPLLang/mpl/pull/291) for
issue 285, [290](https://github.com/MPLLang/mpl/pull/290) for issue 286,
[292](https://github.com/MPLLang/mpl/pull/292) for issue 281, [276](https://github.com/MPLLang/mpl/pull/276) for
issue 269). Issue [287](https://github.com/MPLLang/mpl/issues/287) has no PR.

| | Assumption | Where it is in the models | On main today | If those PRs merge |
|---|---|---|---|---|
| **A1** | An entry is added only for an object whose chunk is live, and stays live during the add | Rocq: premise of `SAdd` (also at word level: the add is at the object's current header). `check.py`: adds are for reachable objects, which no collector frees, and the entangled read is one atomic step | Holds for the write barrier's adds (code reading). **Fails** for an entangled read or a failed pointer CAS that races the owner's local collection: issue 287, reproduced on macOS arm64. For an object the owner's collection relocated out of a retired chunk it also rests on EBR (below) | **Still fails**: none of the PRs addresses issue 287 |
| **T1** | When the clear takes the list of depth d, its entries point only into the thread's heaps at depth d or shallower | Rocq: premise of `STake`. `check.py`: built in (two depths) | Holds when no heap is deeper than its thread (code reading of the joins). **Fails** after the write of issue [270](https://github.com/MPLLang/mpl/issues/270), which makes such a heap | PR 293 caps the depth that write uses, which removes the only known cause. T1 then holds as far as we know; it is still read from the code, not proved |
| **Free premise** (issue 260's fix, lemma S, **G**) | A local collection frees no chunk that a list entry points into. For the lists it walks: `copySuspect` with `isPinnedInFreedChunk`. For the others: an object it copies has no entry there (lemma S of the weak-cells forward model, `proofs/weakcells-forward/`), and it keeps every object pinned below its depth (G) | Rocq: premise of `SGcFree`, and lemma S's half also of `SGcCopy`. `check.py`: the walked half is modelled (`route-nostop` drops it); G is built into the collection's choices (`route-noG` drops it); lemma S isn't assumed there (an entry left on a copied or freed object would fail `Stale`) | The walked half is on main ([PR 277](https://github.com/MPLLang/mpl/pull/277)). G holds by code reading for one collection taken as atomic, given that the remembered set has an entry for every such object, which nobody has proved. **G fails** when a pin races the collection (issue 287's runs show it) | **Unchanged**. PR 291 changes the same collector function for a lost store, not for a free |
| **C4** | Only the clearing thread's own collections free or move chunks of its heaps; thieves and the clear's own forks collect depth d+1 and deeper | Built in: the only local collections in all three models are T's | Holds by code reading (deque, scopes, heap ownership, the signal handler's copy of the floor); needs "no heap deeper than its thread" | PR 293 removes the known exception (issue 270) |
| **Collectors are otherwise right** | No collector frees a reachable object; a concurrent collection's bookkeeping is sound | `check.py`: reachability is a ghost the program can only drop. Rocq: a concurrent collection frees only at count 0 (and may free anything else, which is more than the code does) | Assumed. Known faults in the concurrent collection's bookkeeping: issue 281 (the write barrier pushes into a freed root list), and the stale read PR 288 fixed | PR 292 fixes issue 281. Still an assumption |
| **Atomic, sequentially consistent steps** | All three | Not given by the C: see [Weak memory](#beyond-sequential-consistency) | **Unchanged** by the open PRs |
| **EBR protects readers** | `check.py`: E's entangled read is atomic, on the object's current copy | **Not established**: see [EBR](#ebr) | **Unchanged**; the fix is on the fork (fork PR 51), not in upstream's runtime |
| **X1 to X4** (exceptions) | Premises in `Exn.v` | Read from the scheduler at a4e8dce65; no model of the scheduler | n/a (the route and its handler aren't on main) |

**The Rocq model's other premises** (each step's premises are in `rocq/Model.v` with their code lines; the list
and its history are in `P2-NOTES.md`):

| Premise | Status |
|---|---|
| `SGcEnd`: the pass leaves no walked entry at a forwarding pointer | **a theorem** since 2026-12-03 (`pass_over`): the collection has a copy phase and a suspects pass, and ends only when the lists it walks are empty. Still read from the code: that the loop at `hhc.c:677-693` visits every entry of those lists, and that all copies come before it |
| `SGcCopy`: no entry at the copied address is in a to-space list | a theorem (`copy_no_tospace_entry`) |
| `SGcMove`: the forwarding pointer under the entry leads to a live to-space chunk | a theorem (`copySuspect_follows`, `F_copySuspect`) |
| `SAdd`: only when the suspect bit is off | assumed; `ES_add` stores an entry only when its mark set the bit (`es.c:100-104`) |
| `SHdr`: a pin or unpin never clears the suspect bit | assumed; the pin and unpin CASes keep the other bits, and the only writes of the bit off are the clears' CASes (`es.c:67-68`, `:288-289`) |
| `SGcCopy`: the copy has the original's suspect bit | assumed; the copy copies the header |
| `SAllocObj`: a fresh object name | a naming convention for the model's ghost objects |
| A1, T1, C4, the free premise with lemma S and G; X1 to X4 | assumed, as in the table above |

PRs 276 and 290 change no assumption. PR 276 replaces the recursion in the walk an entangled read does (the models
have that read as one step on one object); PR 290 fixes a NULL dereference in the debug runtime on the
`assign.c:217` path. PR 293 has a second effect on these models: with its cap by the source object's depth, the
write barrier's entangled branch can no longer leave an entry deeper than its object (for objects outside the
global heap), which is the shape the early-restore failure needs. With that step turned off in `check.py` (a run of the review, not a published variant), `solo.route-early` holds and
no scenario has a safety failure under an early restore. That doesn't make an early restore safe: the walk an
entangled read does through immutable objects adds entries at the first object's depth for the mutable objects it
reaches (`decheck.c:417-421`, `:448-451`), and whether one of those can be shallower than that depth was not
checked. The order "restore after the commit" stays the requirement.

So if all of them merged, and the route with them: T1 and C4 would hold as far as we know, and **A1 and G would
still fail on `main` in the pattern of issue 287**, with or without the parallel clear. The models say nothing
about runs in which an entangled read races its owner's collection.

## EBR

MPL frees two kinds of memory through epoch-based reclamation: from-space chunks whose object a local collection
relocated while another thread may still hold the old address (`hmEBR`), and the union-find records that give a
chunk's heap and depth (`hhEBR`).

- **The clearing thread's side doesn't rest on EBR.** In `check.py` a retired chunk is freed by the helper at any
  later step, with no condition, and the properties are checked at that free (`FreeLive@EBR`, `FreeZero@EBR`). A
  free that comes too early is just an earlier free there. The Rocq model has the free inside the collection.
- **The entangled reader's steps do.** E's read (pin, mark suspect, count, add an entry) is one atomic step on the
  object's current copy, and each add computes the object's heap depth, which in the C is a walk of the union-find
  records. That is what EBR is there to make safe: a reader in the middle of a read barrier may hold an address in
  a retired chunk. So A1 for entangled adds, and every step that asks for an object's depth, assume EBR.
- **The result of 2026-12-01.** A GenMC model of `ebr.c` with two processors (`proofs/ebr-genmc/`, published
  beside this folder) finds that EBR can free too early: `hmEBR` under ARMv8 (not under x86-64's TSO), and `hhEBR`
  under both in the model, after a concurrent collection leaves its quiescent state. On x86-64 as compiled (clang),
  the collector's later seq_cst `CC_DONE` store is a full barrier that hides the `hhEBR` case, so there it is latent;
  on AArch64 that store orders nothing after it. The window is a single pending store or early load that must
  outlast two or three epoch advances. It hasn't been seen in an MPL program, and no crash has been tied to it, but
  it does happen on hardware: a stress test of `ebr.c` alone (2026-12-02; `proofs/ebr-genmc/`, "How likely it is")
  detects an early free on arm64 in both shapes, and on x86-64 in the store-buffering shape (`hhEBR`'s; the test
  has no `CC_DONE` store after the leave). A fix (ordering on a few loads and stores in `ebr.c`) is on the fork as
  fork PR 51; with it the stress test never detects one. It isn't in upstream's runtime.
- **Bearing on this folder.** Until that fix is in, the entangled-reader steps of these models (E's read in
  `check.py`; `SAdd` by another thread in Rocq, through A1) stand on a property of EBR that a model contradicts on
  ARMv8 for chunks and for the union-find records (on x86-64, for the records, only latently). The verdicts for the clearing thread's own
  steps (the window, the counts, the floor) don't change. This tag was added by the 2026-12-01 review; the sources'
  comments don't carry it.

## Beyond sequential consistency

All three models interleave atomic steps over one shared memory. The C runs on x86-64 (TSO) and AArch64, and is
compiled under C11's rules. Three ways to cover that, with rough costs (estimates, not measurements):

| Way | What it would give | Cost | Status |
|---|---|---|---|
| **A data-race argument plus atomics**: list every shared location the modelled steps touch and who can access it concurrently; where every access is a seq_cst atomic or is ordered by one, C11 guarantees sequentially consistent behaviour, and the models carry over as they are | The models' verdicts on real hardware, for the steps that pass the audit. Cheapest, and it finds real races | Days to audit and review; then one-line changes in the runtime for each racy access (atomic loads), each a PR | An audit was done (private notes; not in this repository): the counts are atomic read-modify-writes read by a seq_cst load, and the fork, the join and the free-to-reuse path hand over by release/acquire. Racy: the plain header reads that seed each CAS (harmless as compiled, undefined in C11), the plain `ccstate` loads (the one in `mergeCompletedCCs` is fixed by PR 288), EBR (above), and the publication of a new object to an entangled reader (AArch64) |
| **GenMC** on a C litmus model of the window: the count's increments and decrements against the concurrent collection's load and free, the hand-over of the clear set through the deque, the header read and CAS | Every execution of that small C program under RC11, ARMv8 and TSO, for 2 or 3 threads; counterexamples when an ordering is too weak | 1 to 3 days per pattern for someone who has done one (the EBR model is of this kind); a week or more to check functions of the real `entanglement-suspects.c` with stubs. Bounded: few threads, short loops | Litmus tests of the release/acquire patterns exist with the audit; none of the whole window |
| **Iris/gpfsl proof**, as [`../weakcells-gpfsl/`](../weakcells-gpfsl/) does for weak cells | A proof under a C11 model (ORC11) for any number of threads: no access through an entry after its chunk's free, with the count as the witness | Weeks: a new ghost-state design (the count as a counter of entry tokens, the floor as thread-local state, the clear set's hand-over); the hand-over through the deque isn't modelled even in the weak-cells proof; ORC11 has no seq_cst accesses | Not started |

The floor itself needs none of this: it is a field of the thread, written and read by that thread or by a signal
handler on the same processor.

## Gaps, how each could be filled, and which kind

Kinds: **(i)** fixable, at a cost, and deferred; **(ii)** not fixable within this approach (it needs a different
kind of artifact, or a fix in the runtime); **(iii)** overlooked: found by the 2026-12-01 review, not stated by
the models' original notes.

| Gap | How to fill it | Kind |
|---|---|---|
| Sequential consistency only | The table above | (ii) for these models; (i) with another artifact |
| `check.py` and TLC have two depths, three actors, small budgets | Rewrite `check.py` around a list of depths and a set of threads, with symmetry reduction or a compiled checker; or rely on Rocq for the unbounded part | (i) |
| The Rocq model has words since 2026-12-03 (P2, the suspect bit and the grain's decision are proved), but not: what the stray CAS does to a forwarding pointer (bit 30 of an address; main only), the serial clear's own pin test and failed CAS (free choices in the model), keep or drop decided by the pin in `copySuspect`, `PIN_DOWN`, objects' fields, the last join's merge. These are model-checked in bounds only, or not at all | Extend the Rocq model; estimates in `P2-NOTES.md` (hours to half a day each) | (i) |
| Rocq proves "every entry is valid" in a system where only T collects locally. Entries of other threads' lists, against those threads' own collections, are outside it; the same theorem with the roles swapped covers each thread, but the composition of several collecting threads isn't mechanized | A model with any number of collecting threads, each with its own floor and its own chain | (iii) for the wording; (i) to fill |
| Rocq has no deferred free: a retired chunk is freed inside the collection. `check.py` has it (EBR frees at any later step) | A retire step and a later free in Rocq, with "no entry points into a retired chunk" in the invariant | (i) |
| A1, T1, the free premise and C4 are premises. No variant drops A1, T1 or C4 to show what breaks without them (only G and issue 260's fix have such a variant) | A1: one line (let E add for an unreachable object; drop `SAdd`'s premise). T1 and C4: need depth 3 and a second collecting thread | (i); (iii) that it wasn't said |
| A local collection is one atomic step, so a pin or an add that races it (issue 287) can't happen in the models | A model with the collection in phases (remembered-set walk, copy, suspects pass, frees) and the read barrier in steps; this is a model of issue 287's fix, not of the clear | (ii) for the claim on main (the runtime fails there); (i) once there is a fix to model |
| G's other half: the remembered set has an entry for every object pinned below its depth | Add remembered sets, both pin kinds and region pins to the weak-cells forward model; a moderate extension | (i) |
| The entangled reader's steps assume EBR | Fix EBR (being prepared), then check the fix in the GenMC model; composing that model with these isn't planned | (ii) here; fixed elsewhere |
| The scheduler facts (X1 to X4; thieves start at d+1; who writes the floor) are read from the code | A model of the spork scheduler's fork, join and exception paths | (i) |
| `check.py`'s scenario `mixed` never takes its `assign.c:217` step (its only ancestor object is already a suspect), in any variant; only `solo` exercises that shape, without a concurrent thread. With the counts, the concurrent collection of the ancestor heap in `mixed` and `pinned` never frees (the keep rule holds every chunk it could) | A scenario with the ancestor object not yet a suspect and E present. The review ran `mixed` from such a start: the step then occurs (1,897 transitions with the route) and no property fails with the route, but that run hits the 5-block bound, so it isn't exhaustive and isn't among the published checks | (iii) |
| TLC: one clear depth, no outputs, no serial clear, no EBR, no exception; deadlock check off | By design (a cross-check); cheap to extend, little to gain | (i) |
| The checker itself: `check.py` is unverified; states are compared by a 96-bit digest (a collision would hide a state; about 10^-17 for a million states) | TLC covers part of it; a port of the word-level model to TLA+ would cover the rest | (i) |
| The models follow the code by hand, with line numbers; nothing is extracted or run against the C | GenMC on the real functions (above) | (ii) |
| No time: the route's slow debug runs (in `parallel-clear-nolgc/`) aren't explained here | Measurement, not a model | (ii) |
| Not modelled at all: other schedulers, `PIN_DOWN`, remembered sets, large-object chunk moves, the entries' move when a concurrent collection splits a heap, the debug runtime's walks | Each is an addition to `check.py` | (i) |

## What it led to

- **Count drift under PR 278.** On main, an uncount through a stale entry lands on whatever chunk now holds the
  block. So a count can go below zero (it wraps in the release runtime, and every concurrent collection then keeps
  that chunk), or another chunk's count reaches zero early and a concurrent collection frees it under a live
  entry: issue 261's failure, on a chunk the window never touched. A review of PR 278 had inferred this; the models
  gave the traces (`drift.main`, `drift2.main`, TLC `main-cc`, Rocq `main_drift_cc`). It went into the reply on
  issue 261. On macOS, main's probe summed counts of about 52 x 2^32 over 4,477 chunks and the route's 0, which
  fits wrapped counts; that link isn't confirmed directly.
- **The order of the set and the restore**, stated in the same reply: before the take, after the commit.
- **The exception window and its handler** (above): the handler's condition "unless the set is out" came from the
  refuted always-restore design.
- **The assumptions, written down and checked against the code** one by one. That work did not find issue 270 or
  issue 287 (both were found earlier or separately, by checking another proof's assumptions and by reviewing a
  design for issue 274); it showed that issue 270 is exactly where T1 fails and issue 287 exactly where A1 and G
  fail, and so what the models' verdicts don't cover on main.
- **The data-race audit**, because the models assume sequential consistency. It listed EBR's plain epoch and
  announcement accesses as racy; the GenMC model of EBR and the 2026-12-01 result came from that row. It also put
  the plain `ccstate` load in `mergeCompletedCCs`, found earlier the same day from another review, on the path of
  a concurrent collection of depth d during the window; that load is fixed by PR 288 (merged 2026-12-01).

## How to run

```
./runall.sh          # check.py (99 checks), TLC (8 configurations), the Rocq build and check, results/SUMMARY.txt
./runpy.sh "window drift" "main route"     # some scenarios x variants
python3 -I check.py --preset drift --variant main      # one check, with its traces (under a second)
TLC="java -Xmx2g -cp /path/to/tla2tools.jar tlc2.TLC" ./runtlc.sh route-all
(cd rocq && make)    # ROCQ="opam exec --switch=S -- rocq compile" picks a switch (for runall.sh, set ROCQ in the environment)
```

Needs: Python 3 (standard library); TLC 2.19 (`tla2tools.jar` of TLA+ 1.7.4, a Java runtime), as a `tlc` command or
through `TLC`; Rocq 9.3.0 with its standard library, as a `rocq` command or through `ROCQ`. `make` in `rocq/`
builds, prints the assumptions of the 77 theorems to `assumptions.log`, and fails unless all 77 are closed under the global context and no source has
`Admitted`, `admit`, `Axiom` or `Parameter`.

Measured on macOS arm64 (an M5 Pro), with the machine shared: `./runall.sh` took 2 min 13 s beside one other job
and 5 min 9 s beside nine; at most about 0.5 GB of memory in one process. The largest check, `mixed.main`, takes 16
to 36 s; the Rocq build about 4 s (36 theorems; about 9 s with 77, shared machine, 2026-12-03). The full outputs go to
`out/` (not kept in the repository); `results/` has the tables of the published run and a few traces.

## Files

| File | What |
|---|---|
| `check.py` | the word-level model and its search; `PRESETS` (scenarios), `VARIANTS`; `--help` |
| `ParClearRoute.tla`, `cfg/*.cfg` | the chunk-level model and its 8 configurations (`route-all`: every invariant; `main-*`, `setafter-p1`, `nokeep-cc`: one failing invariant each; `nokeep-p1`: the window's invariants without the counts) |
| `rocq/Model.v` | places of an entry, words, the state, the 24 kinds of step with their code lines, the parameters `route` and `keep` |
| `rocq/Invariant.v` | the invariant `Inv` and its preservation (`inv_step`, `inv_reach`) |
| `rocq/Theorems.v` | `P1_reach`, `count_exact`, `no_underflow`, `window_out_of_scope`, `lgc_free_zero`, `cc_free_no_entry`, `floor_nested`, `floor_lifo`, `floor_restored`, `inv_init` |
| `rocq/Runs.v` | runs that fail on main (`main_window_P1`, `main_free_nonzero`, `main_drift_cc`) and without PR 278 (`nokeep_cc`); runs of the route that show the theorems aren't vacuous (`route_run`, `route_window_floor`) |
| `rocq/Exn.v` | exceptions: no handler, the handler, the always-restore handler (20 theorems, with `exn_P2`, `exn_P2_window`) |
| `rocq/Words.v` | the word invariant `WInv` and P2: `P2_reach`, `P2_window`, `P2_idle`, `P2_list`, `P2_unwalked`, `P2_tospace`, `clear_on_header`, `F_copySuspect`, `copySuspect_follows`, `copy_not_in_window`, `pass_over` |
| `rocq/Suspects.v` | the phases (`PInv`, `copy_no_tospace_entry`), the suspect bit (`SInv`, `suspect_bit`, `one_entry_per_object`, `clear_flips_bit`), the grain's decision (`grain_decides`, `grain_cas`, `out_shallower`, the run `route_retry_out`), F1 with collection numbers (`FInv`, `F_current`) |
| `rocq/WordRuns.v` | runs with words: on main (`main_window_P2`, `main_stray_cas`, `main_bit_lost`), with the route (`route_window_gc`, `early_start_route_P2`), with an early restore (`early_restore_P2`, `early_restore_F1`, `early_restore_F1_stale`, `early_restore_follow`) |
| `rocq/Assumptions.v`, `rocq/Makefile` | `Print Assumptions` for the 77 theorems; the build and its check |
| `runall.sh`, `runpy.sh`, `runtlc.sh`, `summary.sh` | the runs |
| `results/SUMMARY.txt` | one line per check: states, and "holds" or the properties that fail; TLC's table; the Rocq check |
| `results/py-table.txt`, `results/tlc-table.txt` | per check: states, transitions, depth, each failing property with its first failure; TLC's verdicts |
| `results/traces/` | the shortest traces behind the table above: `window.main`, `pinned.main`, `drift.main`, `drift2.main`, `solo.route-early`, `window.route-setafter`, `ccd.route-nokeep`, `pinned.route-noG`, `pinned.route-nostop`, `window.route-exn`, `window.route-exnr` |

In `check.py`'s output a scenario is a "preset". The variants: `base` (before PR 278), `main`, `route`,
`route-nokeep`, `route-setafter`, `route-early`, `route-exn` (an exception, no handler), `route-exnh` (the
handler), `route-exnr` (always restore), `route-noG`, `route-nostop`. The scenarios: `window` (the clear with two
collections, a thief, a drop), `drift` and `drift2` (block reuse by another heap or by a second collection),
`pinned` (an object pinned by E's read, the "not ready" path, the shallower list, the last join, the clear at depth
1), `mixed` (adds, E's read, both clears, retries, the join), `ccd` (a concurrent collection of depth d during the
window), `ccj` (after the join), `nest` (the clear called again from a join inside it), `solo` (no E, so T may
collect depth 1: an entry deeper than its object).

## Review status

- **Machine-checked within bounds**: 99 of 99 `check.py` checks exhaustive, 8 TLC configurations, 77 of 77 Rocq
  theorems closed under the global context (`rocqchk`: no axioms).
- **Rerun and reviewed on 2026-12-01** by an independent reviewer (an AI coding assistant, a large language
  model, working from the sources, the code at the two commits and the project's notes): the three checks reproduced the 2026-11-30 results (the
  same verdicts and the same state counts for all 99 checks and for TLC's two complete runs; 36 of 36). The review
  read the models against this README's claims and added: the EBR tag, the two columns on `main` and the open PRs,
  the gaps table with its kinds, and the three items marked (iii). It removed one unused dictionary from
  `check.py`'s search (no change in any result) and replaced machine-specific paths in the scripts.
- **Extended on 2026-12-03** (the Rocq model only: words, phases, the suspect bit, the grain's decision; 36 to 77
  theorems; see `P2-NOTES.md`). Of the 36 published statements, two changed in form only (`main_window_P1`,
  `route_window_floor`: a held entry carries the word read). `check.py` and TLC were rerun unchanged: the same
  verdicts, and the same counts for all 99 checks and TLC's two complete runs; TLC's six failing configurations
  stop after other numbers of states (it runs two workers). Not yet reviewed independently.
- **Not reviewed by the maintainers**, and not checked line by line against the C by a second person.
- The models and this text were written with AI coding assistants (large language models); the repository's
  owner reviews them before they are published.
