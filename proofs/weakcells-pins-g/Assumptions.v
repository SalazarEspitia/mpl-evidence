(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and fails
    unless every theorem below is closed under the global context. *)

From WCF Require Import Model Invariant Preserve Theorems Runs Cap Walk Pins PinsRuns.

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
(* remembered sets, pin kinds and G (Pins.v, PinsRuns.v, added on 2026-12-03) *)
Print Assumptions xstep_base.
Print Assumptions xreach_base.
Print Assumptions xinv_reach.
Print Assumptions G_pinned_live.
Print Assumptions G_other_half.
Print Assumptions G_kept.
Print Assumptions G_collect.
Print Assumptions G_retired.
Print Assumptions free_unwalked.
Print Assumptions issue282.
Print Assumptions pr45_keeps.
Print Assumptions root_no_entry.
Print Assumptions literal_completeness_fails.
(* the guarded root rule RGuard (fix-root-entry-rfixed after its review, added on 2026-12-04) *)
Print Assumptions guard_root_heap.
Print Assumptions guard_adds_b.
