(** Every theorem of Depth.v, with its assumptions: all must be closed under the global
    context ([make check] counts them). *)
From F50 Require Import Depth.
Print Assumptions lca_same.
Print Assumptions cap_is_heap_lca.
Print Assumptions cap_le_u0.
Print Assumptions cap_le_cur.
Print Assumptions cap_le_src.
Print Assumptions wb_cap_exact.
Print Assumptions wb_thread_cap_redundant.
Print Assumptions read_cap_noop.
Print Assumptions i270_main.
Print Assumptions i270_cap.
Print Assumptions i270_thread_cap_only.
Print Assumptions main_ge_heap_lca.
Print Assumptions fix1_exact.
Print Assumptions fix1_le_heap_lca.
Print Assumptions fix1_commutes.
Print Assumptions fix1_needs_dst.
Print Assumptions adds_le.
Print Assumptions manage_adds_le.
Print Assumptions manage_cap_within_thread.
Print Assumptions chain_inv.
Print Assumptions chain_inv_reach.
Print Assumptions alloc_at_cur.
Print Assumptions jp_not_in_left_scope.
Print Assumptions i270_chain_main.
Print Assumptions i270_chain_cap.
