(** * Which axioms the A4 layer's theorems rest on.  `make` prints this into
    assumptions-a4.log and fails unless every one is closed under the global context. *)

From D0E Require Import Model Invariant Preserve Theorems Sanity Checker A4 A4Sanity.

(* the layer's runs are level-1 runs *)
Print Assumptions xstep_base.
Print Assumptions xreach_reachable.
(* part 2: the checker's state before the boot (with the clause a5) *)
Print Assumptions A4_thread_states.
Print Assumptions A4_handover_receiver_bogus.
Print Assumptions A4_chunk_labels.
Print Assumptions A4_decheck_ok.
Print Assumptions A4_read_decheck_ok.
(* part 1: no suspect before the boot (from part 2 and J2) *)
Print Assumptions A4_no_suspects.
(* without the clause a5 *)
Print Assumptions A4_read_depth_guard.
Print Assumptions A4_read_changes_nothing.
Print Assumptions A4_no_suspects_without_a5.
(* level 1's theorems on the layer, statements unchanged *)
Print Assumptions X_S1_invariant.
Print Assumptions X_J1.
Print Assumptions X_J1_unique_holder.
Print Assumptions X_J2.
Print Assumptions X_J2_only_through_current.
Print Assumptions X_J3.
Print Assumptions X_J4.
Print Assumptions X_J5.
Print Assumptions X_S2_switch_hands_over.
Print Assumptions X_S4_collect_only_before_boot.
Print Assumptions X_S4_root_heap_collectable.
Print Assumptions X_S4_root_set_complete.
Print Assumptions X_S5_boot_moment.
Print Assumptions X_new_steps_keep_phase.
Print Assumptions X_reachable_running.
Print Assumptions X_beforeBoot_prefix.
Print Assumptions X_others_never_before_boot.
Print Assumptions X_cur_changes_only_by_switch.
Print Assumptions X_S3_copy_before_boot.
Print Assumptions X_S3_collection_inside_copy.
Print Assumptions X_S5_no_handover_after_boot.
Print Assumptions X_S5_no_root_collection_after_boot.
Print Assumptions X_S5_copy_after_boot_has_heap.
Print Assumptions X_S6_no_lazy_heap_before_boot.
(* the layer is not vacuous; what the clause a5 is for *)
Print Assumptions xinit_exists.
Print Assumptions run_root_label.
Print Assumptions decheck_can_fail_without_a5.
