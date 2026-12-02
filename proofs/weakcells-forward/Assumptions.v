(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and fails
    unless every theorem below is closed under the global context. *)

From WCF Require Import Model Invariant Preserve Theorems Runs Cap.

(* the invariant *)
Print Assumptions inv_init.
Print Assumptions inv_step.
Print Assumptions inv_reachable.
Print Assumptions wb_bounded_sound.
(* P2, F, lemma S *)
Print Assumptions P2_entry.
Print Assumptions P2_clear_set.
Print Assumptions A1c_entangled_add.
Print Assumptions lemma_S.
Print Assumptions P2_copySuspect.
Print Assumptions P2_entry_bounded.
Print Assumptions P2_copySuspect_bounded.
Print Assumptions lemma_S_bounded.
(* the two facts, and upstream issue 270 *)
Print Assumptions C4.
Print Assumptions D1.
Print Assumptions wb270_beyond_source.
(* runs: the code's rule reaches F1; the bounded rule is not vacuous *)
Print Assumptions run_write_depths.
Print Assumptions run_write_not_bounded.
Print Assumptions S_fails_code.
Print Assumptions F1_code.
Print Assumptions P2_fails_code.
Print Assumptions F1_freed_code.
Print Assumptions nonvacuous.
(* the capped write barrier (Cap.v, added in the review of 2026-12-01) *)
Print Assumptions inv_stepc.
Print Assumptions inv_reachablec.
Print Assumptions cap_read_noop.
Print Assumptions P2_entry_cap.
Print Assumptions lemma_S_cap.
Print Assumptions P2_copySuspect_cap.
Print Assumptions cap_run.
