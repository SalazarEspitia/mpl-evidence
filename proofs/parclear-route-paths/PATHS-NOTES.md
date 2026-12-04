# `rocq/` with task paths and the barriers' depth rules (2026-12-03)

Working copy: `proofs/parclear-route-paths/`, from `proofs/parclear-route-multi/` (see `MULTI-NOTES.md` there and
here). Only `rocq/` changed, plus the banner in `README.md`. Tags: **[V]**
checked here (the build, a file and line, a command), **[I]** inferred.

Code lines: `decheck.c`, `assign.c` at 358949955 (SalazarEspitia/mpl PR 50, upstream PR 293: the cap);
`hierarchical-heap.c` at 8fc581924; `S.sml` = `basis-library/schedulers/spork/Scheduler.sml` and `thread.c` at
a4e8dce65; the others as in `MULTI-NOTES.md`.

## Result

- **T1 is a theorem, both clauses** (`Paths.v`, `T1_holds`, `T1_reach`) **[V]**: whenever thread `t` is at depth
  `d` with a clear of depth `d` on top of its stack, every entry of `t`'s list at `d` points into a chunk of
  `t`'s own chain of depth `<= d`. `STake` no longer has it as a premise.
- **Lemma S is a theorem, for every thread's collection** (`lemma_S`) **[V]**: an entry into a chunk in a
  collection's from-space (owned by the collector, depth `>= m`) is in a list the collection walks (the
  collector's, at depth `>= m`) or is shallower than `m`. So the multi model's free premise ("no list entry of any
  thread into the chunk") follows from two narrower ones (`free_premise`), and `SGcFree` now keeps only those:
  **isPinnedInFreedChunk** (no entry of a walked list) and **G** (no list entry shallower than the chunk).
- **Both hold only for the adds the model allows** **[V]**. Two adds outside them break T1's first clause (the
  chunk is the thread's own), each in a run from a state where the invariant holds (`RunsPaths.v`):
  - without PR 293's cap (issue 270's write): `nocap_T1_fails`;
  - **with** the cap, make_entangled's walk (`decheck.c:384-457`), which lists every mutable object it reaches
    at the root's unpin depth (`:449-450`), whatever that object's heap: `walk_T1_owner_fails`. In that run the
    depth clause holds. So the code at 358949955 has an add the model leaves out, and T1's ownership clause is
    false for the code **[I]** (the run is in the model; that the code takes these steps is my reading of
    `decheck.c`, not a program run). The window there is still safe by another argument (below) **[I]**.
- The 49 theorems of the multi model are still proved (59 in all). One statement changed: `inv_init` takes the
  paths invariant as one more hypothesis. The others read the same, but `Inv` and `step` mean something else now
  (below).

## What was added

**State** (`Model.v`): each thread has a path `pth : list bool`, one bit per level above it: the side of each
fork the task is on (`true` = the stolen side). The separating fork of two threads is
`sepd a b = 1 + lcp (pth a) (pth b)` (`Model.v:146`), lcaHeapDepth of their tasks (`decheck.c:272-291`). An
object of chunk `c` is **ordered** for thread `k` if `c` is `k`'s or no deeper than `sepd k (co c)`
(`Model.v:150`).

**Step premises**, all added at the end of the constructor (`Model.v:279-459`):

| Step | Added premise | Code |
|---|---|---|
| `SAlloc` | `k <= td t`: no heap deeper than its thread | `hierarchical-heap.c:572` |
| `SAdd` | `add_ok`: the adder runs; an ordered object at most at its own depth (the write barrier's down-pointer branch, `assign.c:173`, `:208-210`; the capped entangled branch, `decheck.c:484-492`, `:517-526`), or a concurrent object at most at the separating fork (the entangled read, `decheck.c:484`, `:526`) | as cited |
| `SMoveList` | the list depth only goes down (`L' <= L`) | `es.c:59-64`, `thread.c:270`, `:345` |
| `STake` | replaces T1: `td t = d`, the take is at the thread's depth | `S.sml:805`, `:860`, `:999` |
| `SGcMove` | the to-space chunk is the collector's | `hhc.c:375-380` |
| `SGcFree` | replaces "no list entry into the chunk" with isPinnedInFreedChunk and G | `hhc.c:1170-1190`; G: `hhc.c:1062-1069`, `:1327`, `pin.c:169-184` |
| `SUnfork` | the level's chunks are promoted first; depths start at 1 | `thread.c:270-271` |
| `SSteal` | `1 <= F`; a stolen task's own forks are below the fork it was stolen at | `S.sml:1346`, `:1372` |
| `SJoin` | the joined level's chunks are promoted first | `thread.c:345-346` |

A steal gives the thief the parent's path down to the fork, then `true` (`spath`, `Model.v:243`;
`decheckFork`, `S.sml:603`, `:636`); a fork or unfork cuts or pads the path to the new depth.

**Invariant** (`Paths.v:176`, `PInv`), on top of the multi model's (renamed `Inv0`): a running thread's path has
one bit per level; no running thread's path is a prefix of another's; a stolen task's path is its parent's down
to the fork, then `true`, and the parent's bit there is `false`; a thread's own forks keep it on the `false`
side; the deque: a running thread on the stolen side of one of `t`'s own forks descends from a running thief of
that fork; no heap deeper than its thread; lists belong to running threads; **the lists' depth discipline**: an
entry of `k`'s list at `L` points into `k`'s chain, or `L <= sepd k (co c)`. `Inv = Inv0 /\ PInv` (`Paths.v:913`).

**The proofs** **[V]**. `scope_below_forks` (C4 in the form of `proofs/weakcells-forward`): a collection of `t`
with minimum `m` claims only depths below every fork that separates `t` from another running thread. It comes
from the multi model's deque rule (`scope_ok`) and the paths: the first bit where two paths differ is either
`t`'s own fork, whose other side has a running thief, or a fork above the one `t` was stolen at. Then:

- T1: the entry's chunk is `t`'s (done: depth `<= td t = d`), or `d <= sepd t (co c)`, but `sepd` of two running
  threads is below each one's depth: impossible.
- Lemma S: an entry of another thread `k` into `t`'s chunk at `L >= m` has `L <= sepd k t < m`: impossible.

`Invariant.v`'s `inv0_step` takes the two as facts about the state (`T1fact`, `Sfact`); `Paths.v`'s `pinv_step`
keeps `PInv` (one lemma per thread step: fork, unfork, steal, join; one generic lemma for the 18 others); `inv_step`
puts them together.

## Statements: what changed

- `inv_init` (`Theorems.v:11`): one more hypothesis, `PInv s`. Needed: the start state must satisfy the new
  invariant.
- `inv_step`, `inv_reach`: same text, moved to `Paths.v` (they need `PInv`); `Inv` now includes `PInv`.
- `window_floor` and the accessors `i_valid` .. `i_depth`: same text, now in `Paths.v`.
- `XTake` (`Exn.v`): its T1 premise is replaced by `td T = fd f`, as in `STake`. The 18 exception theorems read
  the same.
- Every theorem about all runs is about **fewer runs** than in the multi model, because of the premises above.
  The ones that restrict the code's behaviour (not just name a fact of it) are:
  - `SAdd`: the walk is not in the model (above);
  - `STake`: a heartbeat promotion between the floor's set and the take (the multi model allowed it) is no longer
    a run. Between `setMinLocalCollectionDepth` and `takeClearSetAtDepth` (`S.sml:997-999`) there is no fork
    point, so I expect no promotion there **[I]**. Mechanising it needs a per-frame "taken" flag (below).
    `route_window_collections` therefore promotes T **after** its take; it reaches the same state.

## Runs

`Runs.v` (all 9, as in the multi model) **[V]**: the start state `s0` gives thread 0 the path `[false]` and thread
1 (stolen at 0's fork at depth 1) `[true]`; the free steps prove the two new premises; `route_window_collections`
reorders one fork as said above.

`RunsPaths.v` **[V]**, both from `sI` (thread 0 alone at depth 1), with `Inv true sI` proved:

- `nocap_T1_fails` (no cap): thread 0 allocates chunk 1 at depth 1 and forks; thread 1 steals (path `[true]`),
  forks at 2; thread 2 steals. Thread 1 lists an object of chunk 1 (ordered: depth 1) at depth 2, deeper than the
  object, as an uncapped stale label allows (`decheck.c:485-488` says why labels can be stale; labels are not
  modelled, so the add allows any depth up to the reader's). Thread 2 joins; thread 1 goes parallel at depth 2.
  `STake` is enabled and the state violates T1 (the chunk is thread 0's).
- `walk_T1_owner_fails` (with the cap): r forks at 1; y steals (`[true]`), allocates chunk 1 at depth 2, forks at
  2; w steals (`[true; true]`), forks at 3; v steals (`[true; true; true]`), allocates chunk 2 at depth 4. w reads
  an object of chunk 2 (unpin depth 3 = the lca, which the cap leaves), and the walk reaches a mutable object of
  y's chunk 1 (ordered for v: depth 2 is above the fork at 2), listed in w's heap at depth 3. Chunk 2 is promoted
  to 3, v joins w, w goes parallel at depth 3: `STake` is enabled, w's list at 3 has an entry into y's chunk
  (depth 2 <= 3), and the state violates T1.

Why the window is still safe in the walk's case **[I]**: the entry's chunk is y's, at a depth no deeper than the
fork that separates w from y; while w runs, y's collections are below that fork (`C4_parent_scope`), and w can
end only after its clear has returned (`SJoin` needs an empty stack). The model's window invariant (`j_window`:
the chunk under a clear-set entry is the clearing thread's) would have to be weakened to say this.

## Premises, before and after

| Premise | Multi model | Here |
|---|---|---|
| T1 (own chain, depth `<= d`) | premise of `STake` | **theorem** for adds by `add_ok`; false with the walk (run) |
| free premise (no list entry of any thread into the freed chunk) | premise of `SGcFree` | **theorem** from the two below and lemma S |
| lemma S | in words, behind the free premise | **theorem** `lemma_S` |
| isPinnedInFreedChunk | inside the free premise | premise of `SGcFree` (the collection's pass, words) |
| G (no list entry shallower than the chunk) | inside the free premise | premise of `SGcFree` (pins; another agent's work) |
| A1, scheduler premises of `SSteal`, `SJoin`, `SUnfork`, `SPop`, `scope_ok` | premises | premises, with the additions in the table above |

## What remains

| What | Why | Cost **[I]** |
|---|---|---|
| The walk in the model: an add like `WWalk` (`RunsPaths.v`) in `step`, with `j_window` weakened to "the clearing thread's chunk, or a chunk no deeper than a fork whose stolen side is the clearing thread's ancestor" and `C4_window_own` restated | the code has the walk; T1's ownership clause must go | 2 to 4 days |
| A promotion between the floor's set and the take: a per-frame "taken" flag, the take at `td >= d` | the multi model had these runs | half a day to a day, or a reading of the heartbeat points that rules them out |
| G | the last part of the free premise for other threads' lists | needs pins (another agent) |
| isPinnedInFreedChunk | the walked lists' part | words (parclear-route-p2) |
| A scheduler model for the premises of `SSteal`, `SJoin`, `SUnfork` and `scope_ok` | they are read from `S.sml`, not derived | days, as before |
| Exn with a promotion in the window | follows the take change | with the flag above |

## Build **[V]**

- `make ROCQ="opam exec --switch=nml -- rocq compile"` in `rocq/`, clean: **59 of 59** theorems closed under the
  global context; no `Admitted`, `admit`, `Axiom` or `Parameter` in any source; `check: OK`. Clean build 14 s
  wall in the queue's record (`paths/make-clean`, light, one core; up to 12 cores of other jobs beside it).
- `rocqchk -o -Q . PCR PCR.Model PCR.Invariant PCR.Paths PCR.Theorems PCR.Runs PCR.Exn PCR.RunsPaths`:
  `Axioms: <none>` (it lists `eq`, `eq_true`, `eq_dep` as inductives relying on indices not mattering, which is
  the standard library's).
- Rocq 9.3.0, switch `nml`. 3,561 lines in the eight `.v` files (2,219 in the multi model's six;
  `Paths.v` has 1,004, `RunsPaths.v` 166).
- Queue jobs, all `heavy-run --light --cores 1`, labels `paths/*`. Single-file builds through
  a scratch script, not kept.

## How to check

```
cd proofs/parclear-route-paths/rocq
make clean && make     # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
rocqchk -o -Q . PCR PCR.Model PCR.Invariant PCR.Paths PCR.Theorems PCR.Runs PCR.Exn PCR.RunsPaths
```

Then read `Model.v:279-459` (the steps; the new premises are the last of each constructor), `Paths.v:176`
(`PInv`), `Paths.v:950-1004` (the theorems), and `RunsPaths.v` (the two runs and their add relations).
