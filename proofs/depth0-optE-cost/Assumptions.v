(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and fails
    unless every theorem is closed under the global context. *)

From D0C Require Import Cost Space CostSanity.

(* S8, the work: Lemma 1, Lemma 2, the total, the count *)
Print Assumptions S8_collection_cost.
Print Assumptions S8_policy_collection_paid.
Print Assumptions S8_total_work.
Print Assumptions S8_collection_count.
Print Assumptions S8_counter_le_allocated.
Print Assumptions S8_run_work.
(* L3: forced collections *)
Print Assumptions L3_forced_unbounded.
(* S8, the space *)
Print Assumptions yreach_xreach.
Print Assumptions S8_space.
Print Assumptions S8_space_accounting.
Print Assumptions S8_space_peak.
(* the layers are not vacuous *)
Print Assumptions xinit_exists.
Print Assumptions policy_collection_reachable.
Print Assumptions space_run_reachable.
