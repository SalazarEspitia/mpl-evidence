(** Print Assumptions for the theorems; [make check] requires every one closed under the
    global context. *)
From F5 Require Import Model Safety Objects Pr5 Cost Designs Sanity.

(* every design *)
Print Assumptions reach_TW.
Print Assumptions reach_OW.
Print Assumptions fix_moves_nothing.
Print Assumptions fix_keeps_chunk_depths.
Print Assumptions step_is_main_then_fixup.
Print Assumptions pr5_fixup_shape.
Print Assumptions root_object_fixed.
Print Assumptions depth0_and_window_objects_root.
Print Assumptions deep_object_stays_deep.
Print Assumptions settled_forever.
(* Fix 2, Fix 1 *)
Print Assumptions reach_NoExp.
Print Assumptions resume_settles.
Print Assumptions resume_off_depth0.
Print Assumptions reach_BornDeep.
Print Assumptions post_window_object_never_root.
Print Assumptions skip_only_root_born.
Print Assumptions post_window_object_barriered.
Print Assumptions skipped_object_fixed.
(* cost *)
Print Assumptions reach_CI.
Print Assumptions pr5_tests.
Print Assumptions no_switch_test.
Print Assumptions reach_WI.
Print Assumptions reach_KI.
Print Assumptions once_per_thread.
Print Assumptions depth0_thread_untouched.
(* the other designs *)
Print Assumptions sdx_no_window.
Print Assumptions sdx_never_exposed.
Print Assumptions sdx_all_deep.
Print Assumptions reach_nm_WL.
Print Assumptions leaf_equiv.
Print Assumptions copy_settles.
(* runs *)
Print Assumptions run_main_std.
Print Assumptions run_pr5_std.
Print Assumptions run_leaf_std.
Print Assumptions run_basis.
Print Assumptions run_sdx_std.
Print Assumptions run_cpx_std.
Print Assumptions run_sdx_reorder.
Print Assumptions run_pr5_reorder.
Print Assumptions run_pr5_fill.
Print Assumptions run_main_fill.
Print Assumptions run_pr5_reorder_fill.
Print Assumptions run_fix1_collect.
Print Assumptions run_pr5_collect.
Print Assumptions run_main_collect.
Print Assumptions run_pr5_sched.
Print Assumptions run_main_sched.
Print Assumptions run_leaf_merge.
Print Assumptions run_pr5_merge.
Print Assumptions run_all_labels.
