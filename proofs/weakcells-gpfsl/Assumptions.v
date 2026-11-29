(** * Which axioms the theorems rest on.  `make` prints this into assumptions.log and
    `make check` compares the axioms named there with the expected list (NOTE.md). *)

From WC Require Import Code Defs Spec Closed.

Print Assumptions new_chunk_spec.
Print Assumptions field_read_spec.
Print Assumptions cell_of_spec.
Print Assumptions cell_faa.
Print Assumptions new_entry_spec.
Print Assumptions lease_spec.
Print Assumptions release_spec.
Print Assumptions hdr_read_spec.
Print Assumptions hdr_cas_spec.
Print Assumptions use_entry_spec.
Print Assumptions mark_spec.
Print Assumptions es_add_spec.
Print Assumptions chunk_write_spec.
Print Assumptions read_latest.
Print Assumptions cell_load_spec.
Print Assumptions cell_kill_cas_spec.
Print Assumptions dying_loop_spec.
Print Assumptions free_chunk_spec.
Print Assumptions client_wp.
Print Assumptions client_safe.
