(** * Which axioms the extensions rest on (Complete.v, IntInf.v, Calls.v).  `make` prints this
    into assumptions-ext.log and fails unless every theorem is closed under the global context. *)

From D0C Require Import Complete IntInf Calls.

(* Goal 1: the layers are complete against level 1 *)
Print Assumptions chunks_monotone.
Print Assumptions chunks_monotone_keep.
Print Assumptions hlink_sum_unique.
Print Assumptions crun_reachable.
Print Assumptions srun_reachable.
Print Assumptions lift_cost.
Print Assumptions lift_cost_bounds.
Print Assumptions lift_space.
Print Assumptions lift_space_bound.
Print Assumptions crun_init_exists.
(* Goal 3: the IntInf free *)
Print Assumptions inv_ifree.
Print Assumptions xreach_ixreach.
Print Assumptions S8F_total_work.
Print Assumptions S8F_collection_count.
Print Assumptions S8F_counter_le_allocated.
Print Assumptions yreach_iyreach.
Print Assumptions S8F_space.
Print Assumptions S8F_space_accounting.
Print Assumptions S8_space_equality.
Print Assumptions free_breaks_equality.
(* Goal 2: the call structure and the bound on C *)
Print Assumptions zreach_iyreach.
Print Assumptions calls_C_exact.
Print Assumptions calls_budget.
Print Assumptions calls_check_precedes.
Print Assumptions calls_C_bound.
Print Assumptions calls_C_bound_uniform.
Print Assumptions calls_add_count.
Print Assumptions S8_space_calls.
Print Assumptions S8_space_calls_caps.
Print Assumptions calls_space_equality.
Print Assumptions calls_intinf_run.
