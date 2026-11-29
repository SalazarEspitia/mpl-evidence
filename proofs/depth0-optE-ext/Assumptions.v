(** * Which axioms the theorems rest on (`make` prints this into assumptions.log). *)
From D0X Require Import Weak Ebr.
Print Assumptions L1_collect_keeps_weak_targets.
Print Assumptions L1_weak_get_never_none.
Print Assumptions S7_no_chunk_leads_to_retired.
Print Assumptions S7_retired_unreachable.
Print Assumptions collect_retires.
