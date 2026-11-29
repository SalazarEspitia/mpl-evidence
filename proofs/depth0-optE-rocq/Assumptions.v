(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and fails
    unless every theorem but [collect_enabled] is closed under the global context. *)

From D0E Require Import Model Invariant Preserve Theorems Sanity.

(* S1: J1-J5 *)
Print Assumptions S1_invariant.
Print Assumptions J1.
Print Assumptions J1_unique_holder.
Print Assumptions J2.
Print Assumptions J2_only_through_current.
Print Assumptions J3.
Print Assumptions J4.
Print Assumptions J5.
Print Assumptions inv_init.
Print Assumptions inv_step.
(* S2 *)
Print Assumptions S2_switch_hands_over.
Print Assumptions cur_changes_only_by_switch.
(* S3 *)
Print Assumptions S3_copy_before_boot.
Print Assumptions S3_collection_inside_copy.
(* S4 *)
Print Assumptions S4_collect_only_before_boot.
Print Assumptions S4_root_heap_collectable.
Print Assumptions S4_root_set_complete.
(* S5 *)
Print Assumptions beforeBoot_prefix.
Print Assumptions reachable_running.
Print Assumptions others_never_before_boot.
Print Assumptions S5_boot_moment.
Print Assumptions S5_no_handover_after_boot.
Print Assumptions S5_no_root_collection_after_boot.
Print Assumptions S5_copy_after_boot_has_heap.
(* S6 *)
Print Assumptions S6_no_lazy_heap_before_boot.
Print Assumptions S6_lazy_frame.
(* the model is not vacuous *)
Print Assumptions init_exists.
Print Assumptions run_switches.
(* uses classical logic, on purpose: deciding reachability in an arbitrary heap *)
Print Assumptions collect_enabled.
