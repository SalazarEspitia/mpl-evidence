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

## What is proved

- **P1, memory safety of the entries.** No access through a suspect entry reaches a chunk's memory after the chunk
  is freed, for any number of threads, chunks, cells and entries, under C11. This holds whichever collector frees
  the chunk, whichever list holds the entry and whenever the clear runs, the parallel clear included. In ORC11 an
  access racing with the free, or after it, makes the thread stuck, and the specifications rule that out.
- **The memory-model part of P2.** A successful lease is on the chunk incarnation the entry was made for.
- **A closed program is safe.** One thread makes a chunk and an entry, forks a thread that uses the entry, and
  frees the chunk at the same time. The program is `adequate NotStuck` in ORC11, so there is no use after free and
  no data race (`client_safe`).
- **Proof hygiene:** 20 theorems, all closed under the global context, with no axioms (not even gpfsl's or
  Iris's) and no `Admitted`. `make check` fails otherwise.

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

- **I1: a cell is freed only after every thread's last access to it.** The model never frees a published cell
  (`free_cell` is a no-op there), so recycled cells aren't covered. P1 in the C rests on I1 too: a recycled cell
  could in principle let a lease succeed on another chunk's cell. The counting I1 rests on is proved: references =
  entries + 1 while the chunk lives, and leases = the set of lease holders.
- **P2's forwarding case:** an entry must never follow a stale forwarding pointer left by an earlier collection.
  That's a property of the collectors' scopes and the fork-join discipline, not of the memory model.
- **That the killer's wait terminates:** Iris proves safety, not termination.
- **Two preconditions:**
  - that a thread adding an entry holds part of the chunk;
  - that entries pass between threads only through a synchronization (the scheduler's joins and steals).

## How the model relates to the C

| Model (`Code.v`) | C (`runtime/gc/` at c08f29257) |
|---|---|
| `cell_of` | `ES_cellOf`, `entanglement-suspects.c:68-87` |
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

## Building it

```
make            # builds, writes assumptions.log, runs the check
make clean
```

A clean build with the check takes about 50 s. It needs:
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
| `opam/` | the local opam repository with the gpfsl recipe |
