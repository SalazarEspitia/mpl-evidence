(** * The closed client of Closed.v, for the model with freed cells (CodeR.v, SpecR.v).
    The client is the same text; its functions are CodeR's, so here a cell is freed too:
    by the chunk's killer if no entry is left, or by the user whose lease finds the cell
    dead and drops the last reference.  [client_safe] then also says that no access to a
    cell word races with, or follows, the cell's free.

    The rest of this comment is Closed.v's:

    One thread makes a chunk, makes a suspect entry on it, and forks a thread that uses
    the entry (lease, header reads and CASes, release); then, at the same time, frees the
    chunk.  This is the shape of MPLLang/mpl#261 (an entry used after a collector freed
    its chunk), with the free racing with the use.  [client_safe] is the adequacy of the
    specifications in Spec.v for it: in every ORC11 execution every thread either has
    finished or can take a step; a use after free or a data race on the chunk would be a
    stuck thread. *)

From iris.algebra Require Import gset.
From iris.proofmode Require Import proofmode.
From iris.program_logic Require Import adequacy.
From gpfsl.base_logic Require Import adequacy.
From gpfsl.logic Require Import proofmode lifting atomics view_invariants atomic_cmra.
From WC Require Import SpecR.

Require Import iris.prelude.options.

Definition client : expr :=
  let: "ch" := new_chunk [] in
  let: "c" := new_entry ["ch"] in
  Fork (use_entry ["ch"; "c"]) ;;
  free_chunk ["ch"].

Definition clientΣ : gFunctors := #[noprolΣ; atomicΣ; view_invΣ; wcΣ].

Lemma client_wp `{!noprolG Σ, !atomicG Σ, !view_invG Σ, !wcG Σ} tid :
  ⊢ WP client @ tid; ⊤ {{ _, True }}.
Proof.
  iMod (own_alloc (GSet {[0%nat]})) as (γP) "P"; [done|].
  iAssert (ProcTok 1 γP 0) with "[P]" as "Pt"; [iSplit; [iPureIntro; lia|done]|].
  rewrite /client.
  wp_apply (new_chunk_spec 1 γP with "[//]"). iIntros (ch χ) "[CA H†]". wp_let.
  wp_apply (new_entry_spec 1 γP with "CA"). iIntros (c κ) "[CA En]". wp_let.
  wp_apply (wp_fork with "[En Pt]"); [done|..].
  { iIntros "!>" (tid').
    wp_apply (use_entry_spec 1 γP with "[$En $Pt]"). by iIntros. }
  iIntros "_". wp_seq.
  wp_apply (free_chunk_spec 1 ltac:(lia) γP with "[$CA $H†]"). by iIntros.
Qed.

Theorem client_safe :
  adequate NotStuck (client at init_tview) (mkGB ∅ ∅ ∅) (λ _ _, True).
Proof.
  apply (noprol_adequacy' clientΣ client (λ _, True)). intros ? tid. iIntros "_".
  iApply wp_mono; [|iApply client_wp]. done.
Qed.

(** The functions of [client] are CodeR's: its cell free is a real deallocation. *)
Lemma client_free_cell_is_free : free_cell = (λ: ["c"], Free #1 "c")%V.
Proof. done. Qed.
