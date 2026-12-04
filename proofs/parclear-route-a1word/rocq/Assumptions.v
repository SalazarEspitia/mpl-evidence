(** Every theorem's assumptions: each must be "Closed under the global context" (make check). *)
From A1W Require Import Protocol Inv Runs Connect.

Print Assumptions inv_step.
Print Assumptions inv_init.
Print Assumptions inv_reach.
Print Assumptions A1_add.
Print Assumptions A1_pin.
Print Assumptions A1_pinned.
Print Assumptions reader_live.
Print Assumptions s_init_ok.
Print Assumptions main_add_on_forwarded.
Print Assumptions main_decheck_on_freed.
Print Assumptions main_add_on_freed.
Print Assumptions fix_add_after_forwarding.
Print Assumptions fix_issue287_schedule.
Print Assumptions fix_waits.
Print Assumptions add_is_SAdd.
Print Assumptions pin_is_SHdr.
Print Assumptions main_add_not_SAdd.
