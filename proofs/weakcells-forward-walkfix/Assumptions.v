(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and fails
    unless every theorem below is closed under the global context. *)

From WCF Require Import Model Invariant Preserve Theorems Runs Cap Walk.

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
(* make_entangled's walk (Walk.v, added on 2026-12-03) *)
Print Assumptions inv_stepw.
Print Assumptions inv_reachablew.
Print Assumptions capwb_le_fork.
Print Assumptions P2_entry_walk.
Print Assumptions lemma_S_walk.
Print Assumptions P2_copySuspect_walk.
Print Assumptions out_not_copied.
Print Assumptions deep_not_copied.
(* the premise as an invariant of runs where thieves take the shallowest fork first *)
Print Assumptions DC_step.
Print Assumptions sf_runs.
Print Assumptions out_not_copied_sf.
Print Assumptions walk_deep_entry.
(* without the premise: the walk alone reaches F1 *)
Print Assumptions walk_depths.
Print Assumptions walk_not_sf.
Print Assumptions walk_deep_any.
Print Assumptions S_fails_walk.
Print Assumptions F1_walk.
Print Assumptions P2_fails_walk.
(* change (a): the walk lists a reached object at min(u, its depth) (Fix.v, 2026-12-03) *)
From WCF Require Fix FixB FixB2.
Print Assumptions Fix.inv_stepa.
Print Assumptions Fix.inv_reachablea.
Print Assumptions Fix.shallow_stepa.
Print Assumptions Fix.shallow_reachablea.
Print Assumptions Fix.depth_a.
Print Assumptions Fix.P2_entry_a.
Print Assumptions Fix.lemma_S_a.
Print Assumptions Fix.P2_copySuspect_a.
Print Assumptions Fix.out_not_copied_a.
Print Assumptions Fix.deep_not_copied_a.
Print Assumptions Fix.no_deep_a.
Print Assumptions Fix.S_walk_blocked_a.
Print Assumptions Fix.F1_walk_blocked_a.
Print Assumptions Fix.P2_walk_blocked_a.
Print Assumptions Fix.fixa_run.
(* change (b), first reading: the grain clears an entry deeper than its object (FixB.v) *)
Print Assumptions FixB.inv_stepb.
Print Assumptions FixB.inv_reachableb.
Print Assumptions FixB.depth_b.
Print Assumptions FixB.P2_entry_b.
Print Assumptions FixB.lemma_S_b.
Print Assumptions FixB.P2_copySuspect_b.
Print Assumptions FixB.out_not_copied_b.
Print Assumptions FixB.S_walk_blocked_b.
Print Assumptions FixB.F1_walk_blocked_b.
Print Assumptions FixB.P2_walk_blocked_b.
Print Assumptions FixB.stepb_not_bad.
Print Assumptions FixB.walk_grain_blocked_b.
Print Assumptions FixB.deep_copied_b.
(* change (b), second reading: the grain holds the object back to its own depth (FixB2.v) *)
Print Assumptions FixB2.rz9.
Print Assumptions FixB2.S_fails_b2.
