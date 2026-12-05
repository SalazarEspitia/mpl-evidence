# `proofs/weakcells-gpfsl/`: weak cells for suspect entries, proved under C11

A Rocq proof that the **weak-cells** design for stale suspect entries (MPLLang/mpl issues
[260](https://github.com/MPLLang/mpl/issues/260) and [261](https://github.com/MPLLang/mpl/issues/261), and the
parallel join clear) is memory safe under **C11's weak memory model**. It is verified in
[gpfsl](https://gitlab.mpi-sws.org/iris/gpfsl) (iRC11: Iris over ORC11, a model of C11's release, acquire and
relaxed accesses, with a race detector).

The design is SalazarEspitia/mpl PR 36 (`cc-suspects-weakcells`): each chunk that holds a suspect gets a "weak
cell", one atomic word with a dead bit, a lease count and a reference count. Entries become (object, cell),
freeing a chunk marks its cell dead, and every use of an entry first takes a lease on its cell, dropping the entry
if the cell is dead. The model follows the C at c08f29257. The PR's current tip (a10b92dc1, on MPLLang/mpl main
300aaf276) has the same weak-cells code; its rebases changed only the `GC_state s` arguments and comments.

**Status (2026-12-03).** Upstream `main` didn't take weak cells. It has per-chunk counts of suspect entries
instead (a concurrent collection keeps any chunk whose count isn't zero), and fork PR 36 now conflicts with it.
What this folder proves is about the weak cells, so it doesn't carry over to `main`. Its findings about `main`'s
own code (the first one, the plain header load) don't depend on weak cells. Two later results bear on the
assumption HH-A1 below: issue [287](https://github.com/MPLLang/mpl/issues/287) and
[`../ebr-genmc/`](../ebr-genmc/).

## What is proved

- **P1, memory safety of the entries.** No access through a suspect entry reaches a chunk's memory after the chunk
  is freed, for any number of threads, chunks, cells and entries, under C11. This holds whichever collector frees
  the chunk, whichever list holds the entry and whenever the clear runs, the parallel clear included. In ORC11 an
  access racing with the free, or after it, makes the thread stuck, and the specifications rule that out.
- **The memory-model part of P2.** A successful lease is on the chunk incarnation the entry was made for.
- **A closed program is safe.** One thread makes a chunk and an entry, forks a thread that uses the entry, and
  frees the chunk at the same time. The program is `adequate NotStuck` in ORC11, so there is no use after free and
  no data race (`client_safe`).
- **I1 under C11, with cells freed and recycled** (the extension, `CodeR.v` to `ClosedR.v`):
  - The model frees a published cell where the C does.
  - P1 and the specifications above still hold, with the same statements, checked mechanically.
  - A cell is freed only by the thread whose RMW left it dead with no lease and no reference, when no other thread
    holds an entry, a lease, a part of the chunk or an access in progress. The free comes after every other
    thread's last access to the cell, and no access follows it.
- **The join's hand-off** (`Join.v`): the scheduler's join counter, as a fetch-and-add, gives the second side to
  arrive both sides' resources: entries made by the other thread, and its part of the chunk. A fork-join program in
  which both sides add a suspect at once, and the second to arrive uses both entries and frees the chunk, is
  `adequate NotStuck`.
- **The killer's wait** (`Wait.v`, a transition system in plain Rocq):
  - the wait ends if only finitely many leases begin during it, every lease is released, and the killer is
    scheduled;
  - without the first condition there is an execution in which it never ends.
- **Proof hygiene:**
  - 20 theorems in level 2 and 37 in the extension, all closed under the global context;
  - no axioms (not even gpfsl's or Iris's) and no `Admitted`;
  - `make check` fails otherwise.

| Rocq | Statement, briefly |
|---|---|
| `new_chunk_spec` | a new chunk comes with all of the chunk and the right to free it |
| `field_read_spec` | an acquire load of the chunk's cell field returns NULL or the installed cell, with what it takes to use it |
| `cell_of_spec` | `ES_cellOf`, for a thread holding part of the chunk, returns the chunk's one cell; the loser of an install race really frees its unpublished cell |
| `cell_faa` | a fetch-and-add on a cell reads the newest message and moves resources with acquire and release order |
| `new_entry_spec` | `ES_newEntry` returns an entry, and its dead branch is never taken |
| `lease_spec`, `release_spec` | a lease succeeds and lends part of the chunk's header, or fails and drops the entry without touching chunk memory; a release gives the lent part back with release order |
| `hdr_read_spec`, `hdr_cas_spec` | a header read and a header CAS under a lease |
| `use_entry_spec` | any use of an entry (`clear_suspect`, `clear_suspect_par_safe`, `copySuspect`: lease, header reads and CASes, release) is safe while the chunk is freed at the same time; it holds no part of the chunk |
| `mark_spec`, `es_add_spec`, `chunk_write_spec` | `mark_suspect`, `ES_add`, and the owner's other header writes |
| `read_latest`, `cell_load_spec` | the owner's acquire load returns the newest value; the killer's loads of the cell word need no order |
| `cell_kill_cas_spec`, `dying_loop_spec` | the kill CAS succeeds only on a live cell with no lease, and takes back the cell's part of the header with acquire order; `ES_chunkDying` ends holding it (partial correctness) |
| `free_chunk_spec` | with all of the chunk, `HM_freeChunkWithInfo` (load, kill, release store of NULL, free) is safe |
| `client_wp`, `client_safe` | the closed program above is safe in ORC11 |

## What is not proved (yet)

- **A1, the adders' precondition, as a property of the heaps.** The model proves that an add needs a part of the
  chunk, that the free needs all of it, and that lending a part across a fork and getting it back at the join is
  sound. That each collector frees a chunk only after every add to it, in C11's happens-before sense, is stated as
  an assumption (HH-A1), with the reasons per call site. Proving it needs a model of the collectors' scopes, the
  CC's marking and EBR. Two later results bear on it:
  - Issue [287](https://github.com/MPLLang/mpl/issues/287) shows that it fails: an entangled read can add an entry
    for an object whose chunk the owner's local collection has freed. The read barrier is upstream's; PR 36 only
    adds a statistics counter to it (`decheck.c`).
  - [`../ebr-genmc/`](../ebr-genmc/): EBR, which the entangled readers' adds rely on, can free too early (in a
    model, and on hardware in a stress test of `ebr.c` alone; not seen in an MPL program). PR 36 doesn't have the
    fix, which is on the fork as fork PR 51 (its `ebr.c` change is the blocks' alignment, fork PR 39's).
- **Steals:** entries handed over through the deque aren't modelled; the join is.
- **The wait's first condition in MPL:** whether the clears that lease a dying chunk's cell begin only finitely
  many leases during the wait. Also assumed there: loads eventually read the newest value, which ORC11 doesn't
  give and C11 only recommends (7.17.3p16). The transition system's moves are read off the specifications, not
  derived from the Iris model.
- **P2's forwarding case:** an entry must never follow a stale forwarding pointer left by an earlier collection.
  That's a property of the collectors' scopes and the fork-join discipline, not of the memory model, and it isn't
  in this folder.

## How the model relates to the C

| Model (`Code.v`) | C (`runtime/gc/` at c08f29257) |
|---|---|
| `cell_of` | `ES_cellOf`, `entanglement-suspects.c:68-87` |
| `free_cell` (`CodeR.v`; a no-op in `Code.v`) | `ES_freeCell` on a published cell, `:122-123`, `:208-209` (and `:105-106`, unreachable) |
| `new_entry` | `ES_newEntry`, `:89-112` |
| `mark`, `es_add` | `mark_suspect`, `:223-252`; `ES_add`, `:334-348` |
| `lease`, `release` | `ES_lease`, `:114-133`; `ES_release`, `:170-177` |
| `use_entry` | `clear_suspect` `:265-323`, `clear_suspect_par_safe` `:514-569`, `copySuspect` (`hierarchical-heap-collection.c:1194-1279`) |
| `dying_loop`, `free_chunk` | `ES_chunkDying`, `:179-215`; `HM_freeChunkWithInfo`, `chunk.c:180-219` |

**What the model abstracts from the C:**
- ORC11 has no seq_cst accesses, so the C's seq_cst read-modify-writes are acq_rel here. That only removes
  synchronization, so every C11 execution of the C is one of the model's.
- Fetch-and-add is a CAS loop, as in gpfsl.
- Addresses aren't reused. An access to a freed location is stuck whatever would reuse it later, so P1 here gives
  P1 with reuse.
- An object's header is its chunk's second word, with one object per chunk.
- The lists, the collectors' decisions, the debug code and the statistics aren't modelled.

## Findings

- **`getHeader` under a lease is a plain load racing atomic header updates: a data race by C11's rules.**
  - **Where:** `getHeader(p)` at `entanglement-suspects.c:289`, `:531` and `hierarchical-heap-collection.c:1213`.
  - **What races with it:** other threads update the same header word with atomic read-modify-writes at the same
    time: the pin and unpin CASes, and `mark_suspect`'s `__sync_fetch_and_or` at `:226`.
  - **Scope:** this is upstream `main`'s code, not something weak cells add; the base runtime reads headers this
    way everywhere.
  - **In practice:** an aligned 8-byte load is atomic on x86-64 and AArch64, but by the C11 standard it's
    undefined behaviour.
  - **The fix:** `__atomic_load_n(&header, __ATOMIC_RELAXED)` makes the C match what the model assumes, at no
    cost on those platforms.
- **The killer's acquire loads need no ordering.** The loads of the cell word in `ES_chunkDying`
  (`entanglement-suspects.c:185`, `:196`) only supply the CAS's expected value; relaxed would do. acq_rel is
  enough elsewhere.
- **The cell word decodes correctly only with fewer than 2^23 concurrent leases on one cell.** The model assumes at
  most one lease per processor. The C checks the bound only with a debug assertion (`entanglement-suspects.c:118`).
- **`ES_newEntry`'s dead branch is unreachable** for a thread holding part of the chunk (`new_entry_spec`), as the
  code's comment at `:93-102` says.
- **The killer's wait needs more than "every lease ends".** Leases can begin while the killer waits (the dead bit
  is set only by the kill CAS, which needs zero leases), and two processors whose leases overlap can keep a lease
  held forever while every lease ends (`wait_can_starve`). It's a liveness caveat, not a safety one; the loop
  already yields after 100 tries (`entanglement-suspects.c:195`).
- **The cell pointer left dangling for a moment is harmless.** Between the killer's free of the cell (`:209`) and
  its NULL store (`:214`), the chunk's field points at a freed cell. Only adders dereference the field, and the
  killer holds the whole chunk then (`killer_excludes_adders`).
- **A1 is a happens-before condition.** The comment at `entanglement-suspects.h:69-74` says no collector is freeing
  the chunk "while this runs"; under C11 the free must also happen after the add, through a synchronization, or
  its writes race with the add's.
- **The join's hand-off needs only acq_rel** on the counter; the C's `__sync_fetch_and_add` is seq_cst.

## Building it

```
make            # builds, writes assumptions.log, runs the check
make clean
```

A clean build with the check takes about 2 min 10 s (level 2 alone, about 50 s). It needs:
- **Rocq 9.3.0**;
- **Iris** at dev snapshot 5b67fadf (dev.2026-07-19), with **std++** dec47225 (dev.2026-07-16);
- **gpfsl** at c9adc16039fc4bcb166f1a0a6dd6dd806a0d387e, which includes ORC11.

What was used:
- **gpfsl's recipe** is in `opam/`, as a local opam repository: add it with `opam repo add weakcells-pins
  file://$PWD/opam --this-switch`, then `opam install coq-gpfsl.dev.2026-07-20.0.c9adc160+rocq9.3`.
- **Its one change from upstream's recipe:** the Iris pin is relaxed to
  `rocq-iris dev.2026-07-19.0.5b67fadf+rocq9.3`. That's a local build of the same Iris snapshot with only its Rocq
  bound raised to 9.3; it isn't in a public opam repository, so build it from Iris 5b67fadf with that bound raised.
- **Untested:** gpfsl c9adc160 with its own pin (Iris 5b67fadf) on a Rocq version that snapshot supports should
  also work.

`ROCQ` selects the compiler, e.g. `make ROCQ="opam exec --switch=myswitch -- rocq compile"`.

## Files

| File | What |
|---|---|
| `Code.v` | the model of the code: cell install, entries, mark and add, lease, release, a use of an entry, the dying loop, the chunk free |
| `Defs.v` | the cell word's encoding; the ghost state; the invariants and predicates (`ChunkAlive`, `Entry`, `Lease`, `ProcTok`) |
| `Spec.v` | the specifications of every function, proved |
| `Closed.v` | the closed program and its safety |
| `Assumptions.v` | `Print Assumptions` for the 20 theorems |
| `CodeR.v`, `DefsR.v`, `SpecR.v`, `ClosedR.v` | the extension: the code with published cells freed; the invariants with a permit per access in progress; the specifications again, with the same statements; the closed program again |
| `Join.v` | the scheduler's join as a fetch-and-add hand-off, and a fork-join client |
| `Wait.v` | the killer's wait as a transition system: when it ends, and an execution where it doesn't |
| `AssumptionsR.v` | `Print Assumptions` for the extension's 37 theorems |
| `opam/` | the local opam repository with the gpfsl recipe |

---

I used AI coding assistants (large language models) to help make the model and write this text. I've verified it myself and reviewed it.
