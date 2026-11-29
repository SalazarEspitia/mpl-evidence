(** * Which axioms the theorems of the extension rest on: the model with freed cells
    (CodeR, DefsR, SpecR, ClosedR), the join (Join), the killer's wait (Wait).  `make`
    prints this into assumptionsR.log and `make check` requires every one to be closed
    under the global context (NOTE.md).  Names are qualified: SpecR's lemmas have the
    names of Spec's. *)

From WC Require SpecR ClosedR Join Wait.

Print Assumptions WC.SpecR.new_chunk_spec.
Print Assumptions WC.SpecR.field_read_spec.
Print Assumptions WC.SpecR.cell_of_spec.
Print Assumptions WC.SpecR.permit_take.
Print Assumptions WC.SpecR.cell_read_rlx_spec.
Print Assumptions WC.SpecR.cell_load_spec.
Print Assumptions WC.SpecR.cell_cas_spec.
Print Assumptions WC.SpecR.cell_faa.
Print Assumptions WC.SpecR.free_cell_spec.
Print Assumptions WC.SpecR.new_entry_spec.
Print Assumptions WC.SpecR.lease_spec.
Print Assumptions WC.SpecR.release_spec.
Print Assumptions WC.SpecR.hdr_read_spec.
Print Assumptions WC.SpecR.hdr_cas_spec.
Print Assumptions WC.SpecR.use_entry_spec.
Print Assumptions WC.SpecR.mark_spec.
Print Assumptions WC.SpecR.es_add_spec.
Print Assumptions WC.SpecR.chunk_write_spec.
Print Assumptions WC.SpecR.read_latest.
Print Assumptions WC.SpecR.cell_kill_cas_spec.
Print Assumptions WC.SpecR.dying_loop_spec.
Print Assumptions WC.SpecR.free_chunk_spec.
Print Assumptions WC.SpecR.killer_excludes_adders.
Print Assumptions WC.ClosedR.client_wp.
Print Assumptions WC.ClosedR.client_safe.
Print Assumptions WC.ClosedR.client_free_cell_is_free.
Print Assumptions WC.Join.join_commit.
Print Assumptions WC.Join.join_arrive_spec.
Print Assumptions WC.Join.join_alloc.
Print Assumptions WC.Join.use_slot_spec.
Print Assumptions WC.Join.join_continue_spec.
Print Assumptions WC.Join.join_side_spec.
Print Assumptions WC.Join.join_client_wp.
Print Assumptions WC.Join.join_client_safe.
Print Assumptions WC.Wait.wait_terminates.
Print Assumptions WC.Wait.starve_valid.
Print Assumptions WC.Wait.wait_can_starve.
