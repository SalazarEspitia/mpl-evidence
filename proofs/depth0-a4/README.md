# `depth0-a4/`: assumption A4 of design E as theorems

A Rocq layer on design E's level-1 model ([`../depth0-optE-rocq/`](../depth0-optE-rocq/)) that adds the read
barrier, the entanglement checker's state and the suspect bits, and proves what design E's proofs had assumed as
A4: before the boot there is no entanglement, suspect or pin. Design E's code is fork PR 34 (branch
`gc-depth0-one-heap`, head 561d10e69); file:line references are at that commit. The full account, with every
statement, run and code reading, is [`A4-NOTES.md`](A4-NOTES.md).

## What is proved [V]

- **Before the boot `decheck` succeeds for every reader and every chunk** (`A4_decheck_ok`,
  `A4_read_decheck_ok`), whatever the sync depths and whether or not entanglement is managed: the running thread
  has the root's checker state, every other thread object `DECHECK_BOGUS_TID`, every chunk one of the two. The
  assertion at `switch-thread.c:80` holds before the boot (`A4_handover_receiver_bogus`).
- **Before the boot no object is a suspect** (`A4_no_suspects`).
- **Without the new clause `a5`** (below) the read barrier still returns at its first test before the boot
  (`A4_read_depth_guard`, `A4_read_changes_nothing`), and there is still no suspect
  (`A4_no_suspects_without_a5`). So A4's safety part (nothing pinned, remembered or made a suspect) needs no
  assumption beyond level 1's; `a5` is needed only for "decheck would also say yes".
- **Level 1's theorems keep their statements on the new layer** (S1, J1-J5, S2-S6 and the run lemmas), lifted
  through `xreach_reachable`.
- **Not vacuous:** `run_root_label` (a run through a thread copy and a switch), `xinit_exists`; and
  `decheck_can_fail_without_a5`, a two-processor run in which `decheck` fails when `a5` is dropped.

## What it assumes

- Design E's level-1 assumptions A1, A3 and A5, unchanged.
- **`a5`**: before the boot nothing calls `MLton.Thread.Disentanglement.decheckSetTid` or `decheckJoin`. It is
  needed by six theorems (`A4_thread_states`, `A4_handover_receiver_bogus`, `A4_chunk_labels`, `A4_decheck_ok`,
  `A4_read_decheck_ok`, `A4_no_suspects`) and by none of the lifted level-1 theorems. That the basis respects it
  is a code reading [I] (`A4-NOTES.md`, "Premises, before and after").
- Steps are atomic, as in level 1; arithmetic is on naturals (the C's `uint32` while depths stay below 2^32).

## What it leaves out

- The step-to-C correspondence is a code reading [I].
- The concurrent collector and main's `ES_countSuspect` assertion (`chunk.c:189`) are not modelled.
- **Completeness of the lift is not proved:** that every level-1 run is the projection of a run of this layer.
  Without it, a level-1 run could in principle have no counterpart here, and the theorems would say nothing
  about it.
- The entangled outcome, the write barrier's suspect set, the sync depths and the initial chunk labels are
  over-approximated (which only makes the theorems stronger).

## Tool and how to rerun

Rocq 9.3.0 and its Stdlib.

```
cd proofs/depth0-a4
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
rocqchk -silent -o -Q . D0E D0E.Model D0E.Invariant D0E.Preserve D0E.Theorems D0E.Sanity D0E.Checker D0E.A4 D0E.A4Sanity
```

`make` prints `level 1: ... 28 of 29`, `A4 layer: ... 38 of 38` and `check: OK`, and fails if an A4-layer theorem
depends on an axiom or a source contains `Admitted`, `admit`, `Axiom` or `Parameter`. `rocqchk` lists only
`ClassicalEpsilon.constructive_indefinite_description` and `Classical_Prop.classic`, both from level 1's
`Sanity.v`. A clean build takes under a minute.

---

I used AI coding assistants (large language models) to help make the model and write this text. I've verified it myself and reviewed it.
