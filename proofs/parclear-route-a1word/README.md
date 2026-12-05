# `parclear-route-a1word/`: assumption A1 at word level, the entangled read against the local collection

[`../parclear-route-p2/`](../parclear-route-p2/) assumes A1: when an entry is added, the word at its address is
the object's header (the second premise of `SAdd` in its `rocq/Model.v`). This folder models the protocol meant to
guarantee that, the reader's entangled read barrier against the owner's local collection, on upstream main
ad125186b and with fork PR 52 (branch `fix-src-acq-window`, 26ac51fac; upstream issue 287), in Rocq, an
explicit-state Python checker and GenMC. The full account, with every theorem, premise and run, is
[`NOTES.md`](NOTES.md).

## What is shown

- **With fork PR 52, every add and every pin is on the object's current copy [V, Rocq]:** `A1_add`, `A1_pin`,
  `A1_pinned` and `reader_live`, from any initial state, through an inductive invariant (30 clauses) preserved
  by every step. 17 theorems, closed under the global context, no axioms (`rocqchk` agrees).
- **On main it fails two ways [V, Rocq runs]:** an add lands on a forwarding pointer that the root relocation
  stored over the pinned header (`main_add_on_forwarded`), and issue 287's shape, where decheck, the pin and the
  add work on a freed chunk (`main_decheck_on_freed`, `main_add_on_freed`). Runs with the fix show the theorems
  are not vacuous (`fix_add_after_forwarding`, `fix_issue287_schedule`, `fix_waits`).
- **Connection to P2 [V for single steps, I for runs]:** at every add, P2's `SAdd` step is enabled and writes the
  same word (`add_is_SAdd`); the same for the pin and P2's `SHdr` (`pin_is_SHdr`). That a whole run of this
  protocol maps to a P2 run is **not** mechanized.
- **Python cross-check [V]:** `check.py` checks the property and every clause of the invariant on every reachable
  state: with the fix 55,152 states (3 addresses) and 507,360 (4), all holding; main fails in both.
- **Weak memory [V, GenMC v0.20.0, bounded]:** with fork PR 52 and atomic header accesses, no error under RC11,
  TSO, ARMv8 or IMM; on main both failing shapes fail under all four. With the header loads plain, as in the code
  today, the concurrent-relocation shape has a C11 data race.

## What it assumes

The scope is narrow, and the premises matter (`NOTES.md`, "Premises"):

- **One reader, one object, one field, one collection at a time.** Only the entangled reader's own add of that
  one object is covered.
- **The container stays pinned, remembered and a suspect**, so every read of its field takes the slow path; reads
  of non-suspect containers are not modelled, and no third task writes the field.
- **EBR is correct:** a retired chunk is freed only after the reader passes a quiescent point (EBR itself is
  [`../ebr-genmc/`](../ebr-genmc/)).
- **Atomic grain under SC** in Rocq and Python: the walk, the copy and the free are each one step. Weak memory is
  the GenMC part only.

## What it leaves out

- The concurrent collector (it marks and frees but does not move objects; its wait under fork PR 52 is not in
  this model).
- More readers, objects or fields; unpin depths, `ES_clear` and unpinning, promotion, decheck's fast paths for
  other heaps.
- The whole-run link to P2's model and to the other models' A1 premise: it holds per step here, not as a
  mechanized simulation.

## Tool and how to rerun

Rocq 9.3.0 and its Stdlib; Python 3; GenMC v0.20.0.

```
cd proofs/parclear-route-a1word/rocq
make clean && make      # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
# expect: "P2Model.v: same as ...", "closed under the global context: 17 of 17", "check: OK"
rocqchk -o -Q . A1W A1W.P2Model A1W.Protocol A1W.Inv A1W.Runs A1W.Connect
cd ../genmc && zsh run.sh        # GENMC=path picks the binary
cd .. && python3 check.py 3 6 inv; python3 check.py 4 6 inv
```

`rocq/P2Model.v` is a verbatim copy of `../parclear-route-p2/rocq/Model.v`, and `make check` fails if the two
differ. The 4-address run of `check.py` on main takes several minutes. No MPL program was run.

---

I used AI coding assistants (large language models) to help make the models and write this text. I've verified them myself and reviewed them.
