# `proofs/depth0-optE-ext/`: design E before the boot, weak pointers and heap records

Two extensions of the level-1 model of **design E** for MPLLang/mpl issue
[115](https://github.com/MPLLang/mpl/issues/115), in [`../depth0-optE-rocq/`](../depth0-optE-rocq/) (read its README
first). Each covers an item the level-1 model leaves out:
- **weak pointers as their own kind** (the written proof's limit L1), as theorems of the level-1 model;
- **the heap records' reclamation before the boot** (the part of claim S7 that is about E), as a small model of
  its own.

The level-1 model isn't changed: `Weak.v` imports its modules, and no theorem of it is restated or weakened.

**Design E.** Until the scheduler boots, only one pthread runs SML code and no deque exists. In that phase the
program keeps a single heap H at depth 0. The running thread holds it, and every thread switch hands it to the
next thread. Threads made before the boot have no heap of their own, and the local collector collects H like a
leaf heap. The code is SalazarEspitia/mpl [PR 34](https://github.com/SalazarEspitia/mpl/pull/34) (branch
`gc-depth0-one-heap`), a prototype. The model follows E at 7ecbbee07; the PR's current tip (561d10e69) is the same
commits rebased onto MPLLang/mpl main 5677a3830, and in the files cited here only the `GC_state s` arguments that
upstream's PRs 263 and 264 added differ (265 and 266 were already in b15d33857), with line numbers moved by up to seven lines. The line numbers below are
7ecbbee07's. Checked against upstream `main` ad125186b on 2026-12-03: see
[`../depth0-optE-rocq/`](../depth0-optE-rocq/), "Which commit".

The written proofs cited are design E's (`depth0-optE-proof.md`, sections 7.1 and 7.2) and that of option 1, the
other design that collects the root heap before the boot (SalazarEspitia/mpl
[PR 35](https://github.com/SalazarEspitia/mpl/pull/35); `depth0-opt1-proof.md`, lemma 4.2, which E's 7.1 takes
over). Neither is in this repository; each label is explained where it's used.

## What is proved

- **L1, weak pointers are strong before the boot.** In a reachable state, a collection of H keeps the target of
  every weak pointer of an object reachable from the roots, and the weak field still holds it. Before the boot,
  the target of a weak pointer of a live object is live, so `MLton.Weak.get` never returns `NONE` then
  (inferred: `MLton.Weak` itself isn't modelled).
- **S7, the part that is E's: no grace period is needed.** In every reachable state of the heap-record model,
  every record that a live chunk's level head leads to, through any number of parent links, is live. So after a
  collection of H no chunk leads to the record it retired, and a processor that reads level heads afterwards
  can't reach it, whatever the epochs say.
- **The model isn't vacuous:** a collection does retire the previous dependant record.
- **Proof hygiene:** 5 theorems, all closed under the global context; no `Admitted`, `admit`, `Axiom` or
  `Parameter`; `make check` fails otherwise.

| Written proof | Rocq | Statement, briefly |
|---|---|---|
| E 7.2 L1, first half | `L1_collect_keeps_weak_targets` | in a reachable state, a collection of H keeps the target of every weak pointer of a reachable object, and the weak field still holds it |
| E 7.2 L1, second half | `L1_weak_get_never_none` | before the boot, in every reachable state, the target of a weak pointer of a live object is live |
| E 7.1 (option 1's 4.2) | `S7_no_chunk_leads_to_retired` | in every reachable state of `Ebr.v`'s model, every record a live chunk's level head leads to is live |
| E 7.1 (option 1's 4.2) | `S7_retired_unreachable` | after a collection of H, no chunk leads to the dependant it retired |
| (not vacuous) | `collect_retires` | a collection retires the previous dependant: live before, retired after |

## What is assumed

- **Weak pointers (`Weak.v`).** A weak pointer `wk a b` (weak object `a`, its weak field holding `b`) is also a
  pointer of the level-1 model (`weak_ok`). This is E's behaviour, not a simplification: every scan the
  collection of H makes traces a weak object's field as a strong pointer (`skipWeaks = FALSE`;
  `hierarchical-heap-collection.c:1898-1903`, `:1132`, `:2055-2063`; `foreach.c:156-163`; read in the code). The
  model can't derive it, since level 1 has one kind of pointer. Beyond that, the theorems rest on level 1's own
  hypothesis `0 < P` and on its theorems.
- **Heap records (`Ebr.v`).** Its steps are the C as read, at `hierarchical-heap-collection.c`:
  - the mutator adds a chunk to H (`HM_HH_extend`) and touches no record;
  - a collection of H makes a fresh to-space record; every chunk whose level head leads to H is freed
    (`:779-791`) or relinked to the to-space (a single-object chunk, `:1141-1143`), and fresh to-space chunks are
    made;
  - the to-space is zipped under H, which keeps H's record (`:876`);
  - the previous dependant is retired (`:793`).
  H is record 0, the other processors' initial heaps are records 1 to P-1, and nothing retires those before the
  boot. No chunk is kept for a pinned object, since nothing is pinned before the boot (level 1's J3).

## What is not proved (yet)

- **Weak pointers:** the weak object's layout and `MLton.Weak` itself; the concurrent collector, which runs only
  after the boot. After the boot weak objects are unsupported, as on `main`: a local collection that reaches one
  stops the program (`hierarchical-heap-collection.c:1898-1906`, `:1132-1134`, `:1435-1437` at 7ecbbee07).
- **Heap records:** the reclamation protocol itself (epochs, announcements, the quiescent bit, the reader's two
  loads on ARM). E's start-up wait uses it too: `Proc_waitForInitialization` enters and leaves a quiescent state
  around a fence (`processor.c:27`, `:43-44` at 7ecbbee07). The protocol's own ordering on `main` is the subject of
  SalazarEspitia/mpl [PR 51](https://github.com/SalazarEspitia/mpl/pull/51) (open), which shows in GenMC that
  `ebr.c`'s plain loads and stores can let a retired object be freed while in use, and adds a fence at every
  quiescent exit; with it, the fence at E's wait becomes redundant, not wrong. Whatever the protocol does, the claim
  here stands: S7 needs no grace period for records. `Ebr.v` shows only the part option 1's lemma 4.2 adds for E: a record is
  retired only when no chunk can lead to it. A reader that took a record pointer *before* the retirement and still
  holds it is the reclamation protocol's job; before the boot a waiting processor holds none (option 1's 4.1).
- Path compression in the union-find isn't modelled (it only shortens paths among live records).
- Both are models of the design; the link to the code is the line references above.

## Findings

- **No disagreement with the written proofs.** `S7_retired_unreachable` needs exactly the facts option 1's 4.2
  lists: H's chunks and its dependant's are all freed or relinked to the new to-space, and the zip keeps H's
  record, so H is never the one retired.

## How the model relates to the C

Files are under `runtime/gc/` at 7ecbbee07.

| Model | C |
|---|---|
| `wk`, `weak_ok` (`Weak.v`) | a weak object's field, traced as strong in a collection of H: `hierarchical-heap-collection.c:1898-1903`, `:1132`, `:2055-2063`; `foreach.c:156-163` |
| the level-1 collection (`../depth0-optE-rocq/`, `SCollect`) | `HM_HHC_collectLocal` with `rootHeap`; see that folder's table |
| `Ebr.v`: a chunk added to H | `HM_HH_extend` (`hierarchical-heap.c:615-665`) |
| `Ebr.v`: `collect`, chunks freed or relinked | `hierarchical-heap-collection.c:779-791` (freed), `:1141-1143` (relinked) |
| `Ebr.v`: the zip | `hierarchical-heap-collection.c:876` (`HM_HH_zip` keeps H's record) |
| `Ebr.v`: the retirement of the previous dependant | `hierarchical-heap-collection.c:793` |

## Building it

```
make            # builds and checks ../depth0-optE-rocq first, then these files, writes assumptions.log, runs the check
make clean      # this folder's build products only
```

`make` runs `make check` in `../depth0-optE-rocq` first, so the two folders must sit side by side. A clean build of
both takes about 6 s (about 1 s for this folder with level 1 built). It needs **Rocq 9.3.0** and its Stdlib only.
`ROCQ` selects the compiler, e.g. `make ROCQ="opam exec --switch=myswitch -- rocq compile"`; it is passed on to
level 1's build.

## Files

| File | What |
|---|---|
| `Weak.v` | weak pointers named as a subset of the level-1 model's pointers; L1's two statements |
| `Ebr.v` | a model of heap records (union-find parents, the collection's to-space record, the zip, the retirement of the previous dependant) and option 1's lemma 4.2 for E |
| `Assumptions.v` | `Print Assumptions` for the 5 theorems |

---

I used AI coding assistants (large language models) to help make the model and write this text. I've verified it myself and reviewed it.
