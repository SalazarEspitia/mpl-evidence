(** Print Assumptions for design S's theorems; [make check] requires every one closed under the
    global context. *)
From D0E Require Import Model Invariant Preserve Theorems Sanity.
From D0S Require Import SamModel SamSafety SamVsE SamCost SamSpace SamCostSanity SamComplete.

Print Assumptions sam_invariant.
Print Assumptions sam_one_heap.
Print Assumptions sam_switch_moves_nothing.
Print Assumptions sam_collect_only_in_phase.
Print Assumptions sam_root_heap_collectable.
Print Assumptions sam_collection_safe.
Print Assumptions sam_phase_prefix.
Print Assumptions sam_phase_end.
Print Assumptions sam_copy_ends_phase.
Print Assumptions sam_no_collection_after.
Print Assumptions sam_fragment_of_E.
Print Assumptions sam_J5.
Print Assumptions sam_phase_persists.
Print Assumptions E_copy_keeps_phase.
Print Assumptions S_copy_is_a_cliff.
Print Assumptions copy_run_E.
Print Assumptions copy_run_S.
Print Assumptions S8_collection_cost.
Print Assumptions S8_policy_collection_paid.
Print Assumptions S8_total_work.
Print Assumptions S8_collection_count.
Print Assumptions S8_counter_le_allocated.
Print Assumptions S8_run_work.
Print Assumptions L3_forced_unbounded.
Print Assumptions yreach_xreach.
Print Assumptions S8_space.
Print Assumptions S8_space_accounting.
Print Assumptions S8_space_peak.
Print Assumptions xinit_exists.
Print Assumptions policy_collection_reachable.
Print Assumptions space_run_reachable.
Print Assumptions chunks_monotone.
Print Assumptions lift_cost.
Print Assumptions lift_cost_bounds.
Print Assumptions lift_space.
Print Assumptions lift_space_bound.
Print Assumptions crun_init_exists.
