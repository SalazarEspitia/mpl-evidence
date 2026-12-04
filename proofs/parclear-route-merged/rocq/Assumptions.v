(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and fails
    unless every theorem below is closed under the global context. *)

From PCR Require Import Model Invariant Theorems Words Runs Exn Suspects WordRuns.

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
(* words: P2 for every thread, with the route, PR 278 and ownership (Words.v) *)
Print Assumptions winv_step.
Print Assumptions winv_reach.
Print Assumptions winv_init.
Print Assumptions P2_reach.
Print Assumptions P2_window.
Print Assumptions P2_idle.
Print Assumptions P2_list.
Print Assumptions P2_unwalked.
Print Assumptions clear_on_header.
Print Assumptions F_copySuspect.
Print Assumptions copySuspect_follows.
Print Assumptions copy_not_in_window.
Print Assumptions exn_P2.
Print Assumptions exn_P2_window.
(* the collection's phases (Words.v, Suspects.v) *)
Print Assumptions pass_over.
Print Assumptions P2_tospace.
Print Assumptions pinv_step.
Print Assumptions pinv_reach.
Print Assumptions copy_no_tospace_entry.
(* the suspect bit (Suspects.v) *)
Print Assumptions sinv_step.
Print Assumptions sinv_reach.
Print Assumptions sinv_init.
Print Assumptions suspect_bit.
Print Assumptions one_entry_per_object.
Print Assumptions clear_flips_bit.
(* the grain's decision (Suspects.v) *)
Print Assumptions grain_decides.
Print Assumptions grain_cas.
Print Assumptions out_shallower.
Print Assumptions route_retry_out.
(* which collection wrote a forwarding pointer (Suspects.v) *)
Print Assumptions finv_step.
Print Assumptions finv_reach.
Print Assumptions F_current.
(* runs with words (WordRuns.v) *)
Print Assumptions main_window_P2.
Print Assumptions main_stray_cas.
Print Assumptions main_bit_lost.
Print Assumptions route_window_gc.
Print Assumptions early_restore_P2.
Print Assumptions early_restore_F1.
Print Assumptions early_restore_F1_stale.
Print Assumptions early_restore_follow.
Print Assumptions early_start_route_P2.
Print Assumptions route_two_collections.
Print Assumptions route_two_collections_run.
