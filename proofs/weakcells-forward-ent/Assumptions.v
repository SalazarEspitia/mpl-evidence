(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and fails
    unless every theorem below is closed under the global context. *)

From WCF Require Import Model Invariant Preserve Theorems Runs Cap Walk Lazy Ptr.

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
(* lazy steals, third-thread objects, depth 0 (Lazy.v, added on 2026-12-03): the invariant *)
Print Assumptions lstep_inv.
Print Assumptions lazy_inv.
(* gap 1: sched_sf from the deque, the walk's theorems, frames *)
Print Assumptions lazy_sched_sf.
Print Assumptions steal_enabled.
Print Assumptions P2_entry_lazy.
Print Assumptions lemma_S_lazy.
Print Assumptions P2_copySuspect_lazy.
Print Assumptions out_not_copied_lazy.
Print Assumptions deep_not_copied_lazy.
Print Assumptions lstep_FR.
Print Assumptions lazy_frames.
Print Assumptions fast_join_own.
Print Assumptions lazy_steal_depths.
Print Assumptions lazy_deep_entry.
(* gap 1: promotion of a younger frame *)
Print Assumptions young_not_oldest.
Print Assumptions young_double_run.
Print Assumptions young_stuck.
(* gap 2: objects of a third thread's heap *)
Print Assumptions other_thread_not_copied.
Print Assumptions third_depths.
Print Assumptions third_S_fails.
Print Assumptions third_P2_fails.
Print Assumptions third_deep_entry.
(* gap 3: depth 0 *)
Print Assumptions depth0_out_of_scope.
Print Assumptions depth0_stays.
(* Ptr.v: the pointer layer; ENT and the collection's safety from the pointer invariant *)
Print Assumptions ent_of_inv.
Print Assumptions no_copy_of_inv.
(* Ptr.v: hole 1, the code's run (the write barrier's last branch, assign.c:222-224) *)
Print Assumptions hole_depths.
Print Assumptions hole_root.
Print Assumptions hole_copy.
Print Assumptions hole_dangling.
Print Assumptions code_breaks_inv_O.
Print Assumptions code_breaks_inv_R.
Print Assumptions ent_false_code.
(* Ptr.v: the same run with the first fix *)
Print Assumptions fix_blocks.
(* Ptr.v: hole 2, the pin type (pin.c:103) and the clear (entanglement-suspects.c:59) *)
Print Assumptions hole2_root.
Print Assumptions hole2_copy.
Print Assumptions hole2_dangling.
Print Assumptions hole2_breaks_inv_R.
Print Assumptions fix2_keeps_suspect.
