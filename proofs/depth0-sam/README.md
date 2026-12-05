# `depth0-sam/`: the design the maintainer described on issue 115 (S), against design E

The maintainer's words on upstream issue 115 describe a mechanism: the local collector, run sequentially, at depth 0, only while no
scheduler runs, with a small change to the local GC code. This folder names the smallest design that meets that
mechanism literally, **S** (fork PR 23's design A without its scan of the other depth-0 heaps, plus one flag
write in `copyThreadWithHeap` that ends root-heap collections at the first thread copy), proves it in Rocq at the
level of design E's model ([`../depth0-optE-rocq/`](../depth0-optE-rocq/)), and compares it with E. The full
account, with the constraints, the comparison and every theorem, is [`SAM-NOTES.md`](SAM-NOTES.md).

## What is proved [V]

37 theorems, all closed under the global context (`SamModel.v` and the files below; table in `SAM-NOTES.md`,
section 5), all inside S's collecting phase (no `GC_copyThread` completed, no thread at depth 0 moved deeper by
`GC_HH_setDepth`, `Parallel_init` not run):

- **Safety:** design E's invariant J1-J5 plus a new clause K holds (`sam_invariant`, `sam_one_heap`); a switch
  moves nothing (`sam_switch_moves_nothing`); a collection frees only unreachable objects of the root heap and
  leaves no dangling pointer (`sam_collection_safe`).
- **The phase:** collections of the root heap happen only in it (`sam_collect_only_in_phase`); it never comes
  back, and the step that ends it is `GC_HH_setDepth`, `Parallel_init` or `GC_copyThread`
  (`sam_phase_prefix`, `sam_phase_end`, `sam_copy_ends_phase`, `sam_no_collection_after`).
- **Cost and space**, E's bounds for the collections the policy starts (`SamCost.v`, `SamSpace.v`,
  `SamComplete.v`), with E's hypotheses: the cost of a collection is an abstract linear function, the space bound
  needs r >= 1, and forced collections are not bounded (`L3_forced_unbounded`).
- **Not vacuous:** a start state, and a run of S that reaches a collection the policy starts.

## What it shows about programs [I]

A program that links the scheduler makes its C-call and signal handler threads at basis initialization, so S's
phase ends before the first line of user code and S never collects in such a program. S helps only programs with
no scheduler, no `_export`, no signal handler and no `MLton.Thread`. Something must handle the other depth-0 heaps
for the case issue 115 targets; `SAM-NOTES.md` (sections 3, 4 and 6) compares how designs A, B, D and E do it and
what each costs. That comparison is an argument from the code and the sketches, not a theorem.

## What it assumes

- E's assumptions that S keeps: A1 (one pthread runs SML code before `Parallel_init`), A2, A3, and A5's clauses
  that nothing switches to a `copyCurrent` prototype and that a deque is registered only after the boot.
- E's cost and space hypotheses (finitely many chunks, each at least a block, survivors within the root heap,
  the policy's trigger labelled; for space the counted bytes and r >= 1).
- E's level-1 limits: steps are atomic, a collection may happen between any two steps, stacks are one object,
  weak pointers are strong.

## What it leaves out

- The C: the code sketch `S-sketch.diff` (against 5677a3830) is not compiled or tested.
- What S does after the phase (the model allows any change there; no bound is claimed).
- Design D in any form; E's extensions for the IntInf chunk free and the call structure.

## Tool and how to rerun

Rocq 9.3.0 and its Stdlib. `e/` holds E's level-1 sources unchanged (this repository's `proofs/depth0-optE-rocq`
at 81e819316); `derive-cost.py` regenerates the four cost files from `proofs/depth0-optE-cost` at that commit.

```
cd proofs/depth0-sam
make            # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
```

Expected: "closed under the global context: 37 of 37 (expected 37)" and "check: OK"; `assumptions.log` is the
`Print Assumptions` output. A clean build takes under a minute. No MPL program was run.

---

I used AI coding assistants (large language models) to help make the model and write this text. I've verified it myself and reviewed it.
