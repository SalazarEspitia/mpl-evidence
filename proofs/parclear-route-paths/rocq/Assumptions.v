(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and fails
    unless every theorem below is closed under the global context. *)

From PCR Require Import Model Invariant Paths Theorems Runs Exn RunsPaths.

(* the invariant, for all threads *)
Print Assumptions inv_step.
Print Assumptions inv_reach.
Print Assumptions inv_init.
(* what it gives, with the route, PR 278 and ownership *)
Print Assumptions P1_reach.
Print Assumptions count_exact.
Print Assumptions no_underflow.
Print Assumptions window_out_of_scope.
Print Assumptions window_below_own_scope.
Print Assumptions lgc_free_zero.
Print Assumptions cc_free_no_entry.
Print Assumptions free_zero_step.
(* C4, from ownership and the scope rules *)
Print Assumptions C4_window_own.
Print Assumptions C4_thief_scope.
Print Assumptions C4_clear_thief.
Print Assumptions C4_thief_depth.
Print Assumptions C4_parent_scope.
Print Assumptions C4_own_fork_scope.
Print Assumptions own_change.
(* the floors, one per thread *)
Print Assumptions floor_nested.
Print Assumptions floor_lifo.
Print Assumptions floor_restored.
Print Assumptions floor_private.
(* runs *)
Print Assumptions main_window_P1.
Print Assumptions main_free_nonzero.
Print Assumptions main_drift_cc.
Print Assumptions nokeep_cc.
Print Assumptions noC4_window_P1.
Print Assumptions route_run.
Print Assumptions route_window_floor.
Print Assumptions route_window_collections.
Print Assumptions route_multi_run.
(* exceptions between the floor's set and its restore (Exn.v) *)
Print Assumptions exn_reach.
Print Assumptions exn_inv.
Print Assumptions exn_P1.
Print Assumptions exn_count_exact.
Print Assumptions exn_no_underflow.
Print Assumptions exn_window_out_of_scope.
Print Assumptions exn_lgc_free_zero.
Print Assumptions exn_cc_free_no_entry.
Print Assumptions exn_floor_nested.
Print Assumptions exn_abandoned_stay.
Print Assumptions exn_floor_stays.
Print Assumptions exn_abandon_floor.
Print Assumptions exn_handler_abandon.
Print Assumptions exn_handler_restore.
Print Assumptions exn_handler_base.
Print Assumptions exn_restore_run.
Print Assumptions exn_keep_run.
Print Assumptions exn_early_restore_free_nonzero.
(* the paths and the barriers' depth rules (Paths.v): T1 and lemma S derived *)
Print Assumptions pinv_step.
Print Assumptions T1_holds.
Print Assumptions T1_reach.
Print Assumptions scope_below_forks.
Print Assumptions lemma_S.
Print Assumptions free_premise.
Print Assumptions chunk_depth.
Print Assumptions list_discipline.
(* where T1 breaks: no cap; the capped walk (RunsPaths.v) *)
Print Assumptions nocap_T1_fails.
Print Assumptions walk_T1_owner_fails.
