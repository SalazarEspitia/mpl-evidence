(** * The specifications of the cell protocol with freed cells (CodeR.v), and their
    proofs.  A copy of Spec.v; what changes is the cell's side: the creation of a cell
    ([cell_of_spec]), the permits and the accesses under them ([permit_take],
    [cell_read_rlx_spec], [cell_load_spec], [cell_cas_spec], [cell_faa]), the free of a
    cell ([free_cell_spec]), and their users ([new_entry_spec], [lease_spec],
    [release_spec], [cell_kill_cas_spec], [dying_loop_spec], [free_chunk_spec]).  The
    statements of the specifications a client uses (new_chunk, cell_of, new_entry, lease,
    release, use_entry, mark, es_add, chunk_write, free_chunk) are those of Spec.v, word
    for word. *)

From iris.algebra Require Import auth frac dfrac numbers gset.
From iris.bi Require Import fractional.
From iris.proofmode Require Import proofmode.
From gpfsl.base_logic Require Import frame_instances.
From iris.bi.lib Require Import atomic.
From gpfsl.logic Require Import proofmode lifting atomics invariants view_invariants logatom.
From WC Require Export DefsR.

Require Import iris.prelude.options.

Section ghost.
Context `{!noprolG Σ, !atomicG Σ, !view_invG Σ, !wcG Σ}.
Local Notation vProp := (vProp Σ).

(** ** Ghost updates *)
Lemma entry_alloc κ E : (⎡ own (cl_R κ) (● E) ⎤ : vProp) ==∗ ⎡ own (cl_R κ) (● (S E)) ⎤ ∗ ⎡ own (cl_R κ) (◯ 1%nat) ⎤.
Proof.
  iIntros "A". iMod (own_update with "A") as "[$ $]"; last done.
  apply auth_update_alloc, (nat_local_update _ 0%nat). lia.
Qed.

Lemma entry_dealloc κ E :
  (⎡ own (cl_R κ) (● E) ⎤ : vProp) -∗ ⎡ own (cl_R κ) (◯ 1%nat) ⎤ ==∗ ∃ E', ⌜E = S E'⌝ ∗ ⎡ own (cl_R κ) (● E') ⎤.
Proof.
  iIntros "A F". iCombine "A F" as "AF". iDestruct (own_valid with "AF") as %Hv.
  apply auth_both_valid_discrete in Hv as [Hle _].
  apply nat_included in Hle. destruct E as [|E']; [lia|].
  iMod (own_update with "AF") as "A".
  { apply auth_update_dealloc, (nat_local_update _ _ E' 0). lia. }
  iModIntro. iExists E'. by iFrame.
Qed.

Lemma lease_alloc κ S p : p ∉ S →
  (⎡ own (cl_L κ) (● GSet S) ⎤ : vProp) ==∗
  ⎡ own (cl_L κ) (● GSet ({[p]} ∪ S)) ⎤ ∗ ⎡ own (cl_L κ) (◯ GSet {[p]}) ⎤.
Proof.
  intros Hp. iIntros "A". iMod (own_update with "A") as "[$ $]"; last done.
  apply auth_update_alloc, gset_disj_alloc_empty_local_update. set_solver.
Qed.

Lemma lease_dealloc κ S p :
  (⎡ own (cl_L κ) (● GSet S) ⎤ : vProp) -∗ ⎡ own (cl_L κ) (◯ GSet {[p]}) ⎤ ==∗
  ⌜p ∈ S⌝ ∗ ⎡ own (cl_L κ) (● GSet (S ∖ {[p]})) ⎤.
Proof.
  iIntros "A F". iCombine "A F" as "AF". iDestruct (own_valid with "AF") as %Hv.
  apply auth_both_valid_discrete in Hv as [Hle _].
  apply gset_disj_included in Hle.
  iMod (own_update with "AF") as "A".
  { apply auth_update_dealloc, gset_disj_dealloc_local_update. }
  iModIntro. iSplit; [iPureIntro; set_solver|done].
Qed.

Lemma lent_first κ (q : Qp) : (q ≤ 1)%Qp →
  (⎡ own (cl_Q κ) (● None) ⎤ : vProp) ==∗
  ⎡ own (cl_Q κ) (● Some (q, 1%positive)) ⎤ ∗ ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤.
Proof.
  intros Hq. iIntros "A". iMod (own_update with "A") as "[$ $]"; last done.
  apply auth_update_alloc, alloc_option_local_update. split; [by apply frac_valid|done].
Qed.

Lemma lent_more κ (q Q : Qp) (n : positive) : (q + Q ≤ 1)%Qp →
  (⎡ own (cl_Q κ) (● Some (Q, n)) ⎤ : vProp) ==∗
  ⎡ own (cl_Q κ) (● Some ((q + Q)%Qp, (1 + n)%positive)) ⎤ ∗
  ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤.
Proof.
  intros Hq. iIntros "A". iMod (own_update with "A") as "[$ $]"; last done.
  apply auth_update_alloc.
  have -> : Some ((q + Q)%Qp, (1 + n)%positive) = Some (q, 1%positive) ⋅ Some (Q, n) by done.
  have -> : (Some (q, 1%positive) : optionUR (prodR fracR positiveR))
            = Some (q, 1%positive) ⋅ ε by done.
  apply op_local_update_discrete. intros _. split; [by apply frac_valid|done].
Qed.

Lemma lent_return κ (q Q : Qp) (n : positive) :
  (⎡ own (cl_Q κ) (● Some (Q, n)) ⎤ : vProp) -∗ ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤ ==∗
  (⌜Q = q ∧ n = 1%positive⌝ ∗ ⎡ own (cl_Q κ) (● None) ⎤) ∨
  (∃ Q' : Qp, ⌜Q = (q + Q')%Qp ∧ (1 < n)%positive⌝ ∗
     ⎡ own (cl_Q κ) (● Some (Q', (n - 1)%positive)) ⎤).
Proof.
  iIntros "A F". iCombine "A F" as "AF". iDestruct (own_valid with "AF") as %Hv.
  apply auth_both_valid_discrete in Hv as [Hle _].
  apply Some_included in Hle as [Heq|Hle].
  - destruct Heq as [Hq Hn]. simpl in Hq, Hn.
    apply leibniz_equiv in Hq. apply leibniz_equiv in Hn. subst Q n.
    iMod (own_update with "AF") as "A".
    { apply auth_update_dealloc.
      have -> : (Some (q, 1%positive) : optionUR (prodR fracR positiveR))
                = Some (q, 1%positive) ⋅ None by done.
      apply cancel_local_update_unit. apply _. }
    iModIntro. iLeft. by iFrame.
  - apply prod_included in Hle as [Hq Hn]. simpl in Hq, Hn.
    apply frac_included in Hq. apply pos_included in Hn.
    apply Qp.lt_sum in Hq as [Q' ->].
    iMod (own_update with "AF") as "A".
    { apply auth_update_dealloc.
      have -> : Some ((q + Q')%Qp, n) = Some (q, 1%positive) ⋅ Some (Q', (n - 1)%positive).
      { rewrite -Some_op -pair_op frac_op pos_op_add. do 2 f_equal. lia. }
      apply cancel_local_update_unit. apply _. }
    iModIntro. iRight. iExists Q'. by iFrame.
Qed.

Lemma frac_full_excl γ (q : Qp) : (⎡ own γ 1%Qp ⎤ : vProp) -∗ ⎡ own γ q ⎤ -∗ (False : vProp).
Proof.
  iIntros "A B". iCombine "A B" gives %Hv. by apply exclusive_l in Hv; [|apply _].
Qed.

Lemma lent_dead_contra κ (q : Qp) :
  (⎡ own (cl_Q κ) (● None) ⎤ : vProp) -∗ ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤ -∗ False.
Proof.
  iIntros "A F". iCombine "A F" gives %Hv.
  apply auth_both_valid_discrete in Hv as [Hle _].
  by apply option_included in Hle as [Hle|(?&?&_&Hle&_)].
Qed.

Lemma dfrac_alive_dead γ : (⎡ own γ (DfracOwn 1) ⎤ : vProp) -∗ ⎡ own γ DfracDiscarded ⎤ -∗ (False : vProp).
Proof. iIntros "A B". iCombine "A B" gives %Hv. by apply dfrac_valid_own_discarded in Hv. Qed.

Lemma qp_half_le (q : Qp) : (q / 2 ≤ q)%Qp.
Proof. etrans; [apply (Qp.le_add_l (q/2) (q/2))|]. by rewrite Qp.div_2. Qed.
Lemma qp_half_le_1 : (1 / 2 ≤ 1)%Qp.
Proof. etrans; [apply (Qp.le_add_l (1/2) (1/2))|]. by rewrite Qp.half_half. Qed.

Lemma size_add_lease (Sl : gset nat) p : p ∉ Sl → size ({[p]} ∪ Sl) = S (size Sl).
Proof. intros. rewrite size_union; [|set_solver]. by rewrite size_singleton. Qed.
Lemma size_del_lease (Sl : gset nat) p : p ∈ Sl → size Sl = S (size (Sl ∖ {[p]})).
Proof.
  intros Hp. rewrite size_difference; [|set_solver]. rewrite size_singleton.
  have : size Sl ≠ 0%nat by (intros ?%size_empty_iff; set_solver). lia.
Qed.

End ghost.

Section spec.
Context `{!noprolG Σ, !atomicG Σ, !view_invG Σ, !wcG Σ}.
Context (NP : nat) (HNP : (Z.of_nat NP < 2^23)%Z) (γP : gname).
Local Notation vProp := (vProp Σ).
Local Notation ProcTok := (ProcTok NP γP).
Local Notation CellInv := (CellInv NP γP).
Local Notation CellHandle := (CellHandle NP γP).
Local Notation FieldInv := (FieldInv NP γP).
Local Notation ChunkInv := (ChunkInv NP γP).
Local Notation ChunkAlive := (ChunkAlive NP γP).
Local Notation Entry := (Entry NP γP).
Local Notation Lease := (Lease NP γP).


(** ** HM_initializeChunk *)
Lemma new_chunk_spec tid :
  {{{ True }}} new_chunk [] @ tid; ⊤
  {{{ (ch : loc) χ, RET #ch; ChunkAlive ch χ 1 ∗ ⎡ † ch … 2 ⎤ }}}.
Proof.
  iIntros (Φ) "_ Post". iApply wp_fupd. wp_lam.
  wp_alloc ch as "Hm" "Hch" "H†". wp_let.
  rewrite own_loc_na_vec_cons own_loc_na_vec_singleton.
  iDestruct "Hch" as "[Hf Hh]".
  rewrite -{1}(shift_0 ch).
  wp_write. wp_op. wp_write. rewrite shift_0.
  iMod (AtomicPtsTo_CON_from_na with "Hf") as (γf tf Vf) "(_ & #Sf & Af)".
  iMod (AtomicPtsTo_CON_from_na with "Hh") as (γh th Vh) "(_ & #Sh & Ah)".
  iMod (view_inv_alloc (fieldN ch)) as (νf) "Allocf".
  iMod (view_inv_alloc (hdrN ch)) as (νh) "Alloch".
  iMod (own_alloc (1%Qp : fracR)) as (γa) "Ha"; [done|].
  set χ := ChunkNames γf γh νf νh γa.
  iMod ("Alloch" $! (HdrInv ch χ) with "[Ah]") as "[#Ih Th]".
  { iNext. iExists _. iFrame "Ah". iPureIntro.
    intros t v Hv. apply fmap_Some in Hv as [[??] [Hv ->]].
    apply lookup_singleton_Some in Hv as [_ Hv]. inversion Hv. by eexists. }
  iDestruct (view_tok_split_unit νh (1/2) (1/2) with "[Th]") as "[Th Th']".
  { by rewrite Qp.half_half. }
  iMod ("Allocf" $! (FieldInv ch χ) with "[Af Th']") as "[#If Tf]".
  { iNext. iExists _, tf, tf. iFrame "Af". iSplit.
    - iPureIntro. split; [apply interval_singleton|].
      intros t v V Hv. apply lookup_singleton_Some in Hv as [_ Hv]. inversion Hv. by left.
    - iLeft. iFrame "Th'". iPureIntro.
      intros t v V Hv. apply lookup_singleton_Some in Hv as [_ Hv]. by inversion Hv. }
  iApply ("Post" $! ch χ). iFrame "H† Ha Tf Th".
  iIntros "!>". iSplit; [by iSplit|]. iSplit; by iExists _.
Qed.


(** ** Reading the field ([suspectCell], acquire). *)
Lemma field_read_spec ch χ q ζ' tid :
  {{{ view_tok (cn_vf χ) q ∗ ChunkInv ch χ ∗ ch sn⊒{cn_f χ} ζ' }}}
    !ᵃᶜ #ch @ tid; ⊤
  {{{ v ζ'', RET v; view_tok (cn_vf χ) q ∗ ch sn⊒{cn_f χ} ζ'' ∗ ⌜ζ' ⊆ ζ''⌝ ∗
      ((⌜v = #0 ∧ ∀ t w V, ζ' !! t = Some (w, V) → w = #0⌝)
       ∨ ∃ (c : loc) κ, ⌜v = #c⌝ ∗ CellHandle χ c κ) }}}.
Proof.
  iIntros (Φ) "(Tf & #[If Ih] & #Sf) Post".
  iInv "If" with "Tf" as (Vb) "FI" "Close".
  rewrite view_join_later.
  iDestruct "FI" as (ζ t0 tm) "(>At & >%HF & FS)".
  destruct HF as [INT VALS].
  iDestruct (view_join_to_view_at with "At") as (V1) "[#sV1 At]".
  wp_apply (AtomicSeen_acquire_read with "[$Sf $At $sV1]"); [solve_ndisj|].
  iIntros (t' v' V' V'' ζ'') "(%F & #sV'' & #Sf'' & At)".
  destruct F as ([SUB1 SUB2] & Ht' & NE1 & NE2 & LeV).
  have Ht'z : ζ !! t' = Some (v', V') by eapply lookup_weaken.
  iDestruct (view_at_elim with "sV'' Sf''") as "Sf2".
  (* the state of the field, kept for the closing *)
  iAssert ((⌜∀ t v V, ζ !! t = Some (v, V) → v = #0⌝ ∗ <obj> view_tok (cn_vh χ) (1/2))
           ∨ (∃ (c : loc) κ (Vc : view), ⌜ζ !! tm = Some (#c, Vc)
                         ∧ ∀ t v V, (t < tm)%positive → ζ !! t = Some (v, V) → v = #0⌝ ∗
                       @{Vc} CellHandle χ c κ))%I with "[FS]" as "FS".
  { rewrite view_join_or view_join_objective_iff.
    iDestruct "FS" as "[$|FS]"; iRight. by rewrite view_join_objective_iff. }
  iDestruct "FS" as "[[%Hall Hh]|FS]".
  - (* no cell installed: the value is NULL, and so is everything in [ζ'] *)
    have -> : v' = #0 by eapply Hall.
    iMod ("Close" with "[At Hh]") as "Tf".
    { iNext. iExists ζ, t0, tm. iSplitL "At".
      { iApply (view_join_intro_at with "[At] sV''").
        iApply (view_at_mono_2 with "At"). solve_lat. }
      iSplit; [done|]. iLeft. iSplit; [done|]. by iApply view_join_intro_current. }
    iModIntro. iApply "Post". iFrame "Tf Sf2". iSplit; [done|]. iLeft. iPureIntro.
    split; [done|]. intros t w V Hw. eapply Hall, lookup_weaken; [exact Hw|].
    by etrans.
  - iDestruct "FS" as (c κ Vc) "[%Hc #CH]".
    destruct Hc as [Hc Hold].
    have Lt' : (t' ≤ tm)%positive by apply (interval_latest _ _ _ INT); eexists.
    iMod ("Close" with "[At]") as "Tf".
    { iNext. iExists ζ, t0, tm. iSplitL "At".
      { iApply (view_join_intro_at with "[At] sV''").
        iApply (view_at_mono_2 with "At"). solve_lat. }
      iSplit; [done|]. iRight. iExists c, κ, Vc. iSplit; [done|].
      by iApply view_join_intro_current. }
    iModIntro. iApply "Post". iFrame "Tf Sf2". iSplit; [done|].
    destruct (decide (t' = tm)) as [->|NEt].
    + rewrite Hc in Ht'z. injection Ht'z as <- <-.
      iRight. iExists c, κ. iSplit; [done|].
      iApply (view_at_elim with "[] CH"). iApply (monPred_in_mono with "sV''"). simpl.
      solve_lat.
    + have Hlt : (t' < tm)%positive by lia.
      have Hv0 : v' = #0 by exact (Hold t' v' V' Hlt Ht'z).
      iLeft. iPureIntro. split; [done|].
      (* every message of [ζ'] is no later than [t'] < tm *)
      intros t w V Hw. apply (Hold t w V).
      * have : (t ≤ t')%positive by apply NE1; rewrite Hw; eexists.
        lia.
      * eapply lookup_weaken; [exact Hw|]. by etrans.
Qed.



Lemma cell_of_spec ch χ q tid :
  {{{ ChunkAlive ch χ q }}} cell_of [ #ch ] @ tid; ⊤
  {{{ (c : loc) κ, RET #c; ChunkAlive ch χ q ∗ CellHandle χ c κ }}}.
Proof.
  iIntros (Φ) "(Ha & Tf & Th & #CI & #Sf & #Sh) Post".
  iDestruct "Sf" as (ζ0) "Sf0".
  wp_lam. wp_bind (!ᵃᶜ _)%E.
  wp_apply (field_read_spec with "[$Tf $CI $Sf0]").
  iIntros (v ζ1) "(Tf & #Sf1 & %SUB01 & [[%Hv _]|Hc])"; last first.
  { iDestruct "Hc" as (c κ ->) "#CH". wp_let. wp_op. wp_if.
    iApply ("Post" $! c κ). by iFrame "∗#". }
  subst v. wp_let. wp_op. wp_if.
  wp_alloc fresh as "Hm" "Hc" "H†". wp_let.
  rewrite own_loc_na_vec_singleton.
  wp_write.
  (* the cell becomes atomic before it is published; its points-to holds at the view
     of its first message [Vc], which every later RMW's message includes *)
  iMod (AtomicPtsToX_from_na_cofinite_view _ _ ∅ ∅ with "[] Hc") as (γc tc Vc) "(_ & #sVc & SWS & SW)".
  { iApply monPred_in_bot. }
  iAssert (@{Vc} AtomicPtsTo fresh γc {[tc := (#REF, Vc)]} SingleWriter)%I with "[SW]" as "SW".
  { rewrite AtomicPtsTo_eq /AtomicPtsTo_def view_at_exist. by iExists tc. }
  iDestruct (AtomicPtsTo_SW_to_CON with "SW SWS") as "[Ac SY]".
  iDestruct (view_at_elim with "sVc SY") as "SY".
  iDestruct (AtomicSync_AtomicSeen with "SY") as "#Sc".
  wp_bind (CAS _ _ _ _ _ _)%E.
  iDestruct "CI" as "[If Ih]".
  iInv "If" with "Tf" as (Vb) "FI" "Close".
  rewrite view_join_later.
  iDestruct "FI" as (ζ t0 tm) "(>At & >%HF & FS)".
  destruct HF as [INT VALS].
  iDestruct (view_join_to_view_at with "At") as (V1) "[#sV1 At]".
  iDestruct (view_at_intro_incl with "Sc sV1") as (V2) "(#sV2 & %LeV12 & Sc2)".
  wp_apply (AtomicSeen_CON_CAS _ _ _ _ AcqRel Relaxed AcqRel (LitInt 0) #fresh tid ∅
              emp%I V2 (Vb ⊔ V1) with "[$Sf1 $At $sV2]"); [done|done|done|solve_ndisj|..].
  { intros t w _ Hw. apply fmap_Some in Hw as [[w' Vw'] [Hw ->]]. simpl.
    destruct (VALS _ _ _ Hw) as [->|[c' ->]].
    - exists (LitInt 0). split; [done|constructor].
    - exists (LitLoc c'). split; [done|constructor]. }
  all: try (iSplit; [done|]; iSplit; [done|]; by iModIntro).
  iIntros (b t' v' Vr V'' ζ'' ζn) "(%F & #sV'' & #Sf'' & At & _ & CASE)".
  destruct F as ([SUB1 SUB2] & Ht' & NE1 & LeV2).
  iAssert ((⌜∀ t v V, ζ !! t = Some (v, V) → v = #0⌝ ∗ <obj> view_tok (cn_vh χ) (1/2))
           ∨ (∃ (c : loc) κ (Vc : view), ⌜ζ !! tm = Some (#c, Vc)
                         ∧ ∀ t v V, (t < tm)%positive → ζ !! t = Some (v, V) → v = #0⌝ ∗
                       @{Vc} CellHandle χ c κ))%I with "[FS]" as "FS".
  { rewrite view_join_or view_join_objective_iff.
    iDestruct "FS" as "[$|FS]"; iRight. by rewrite view_join_objective_iff. }
  iDestruct "CASE" as "[[%Hf _]|[%Hs HVw]]".
  - (* the CAS failed: another cell is installed; free ours and read the field again *)
    destruct Hf as (-> & Hne & ->).
    iMod ("Close" with "[At FS]") as "Tf".
    { iNext. iExists ζ, t0, tm. iSplitL "At".
      { iApply (view_join_intro_at with "[At] sV''").
        iApply (view_at_mono_2 with "At"). solve_lat. }
      iSplit; [done|]. iDestruct "FS" as "[[% Hh]|FS]".
      - iLeft. iSplit; [done|]. by iApply view_join_intro_current.
      - iRight. iDestruct "FS" as (c κ Vc') "[% CH]". iExists c, κ, Vc'.
        iSplit; [done|]. by iApply view_join_intro_current. }
    iModIntro. wp_if.
    iApply wp_hist_inv; [done|]. iIntros "#HINV".
    iDestruct (view_at_elim with "sVc Ac") as "Ac".
    iMod (AtomicPtsTo_to_na with "HINV Ac") as (tx vx) "[Hc _]"; [solve_ndisj|].
    rewrite -own_loc_na_vec_singleton.
    wp_free; [done|].
    iDestruct (view_at_elim with "sV'' Sf''") as "Sf2".
    wp_apply (field_read_spec with "[$Tf $Sf2]"); [by iSplit|].
    iIntros (v ζ3) "(Tf & _ & _ & [[%Hv %Hall]|Hc])".
    + (* impossible: [ζ''] holds a message that is not NULL *)
      exfalso. have Hz := Hall _ _ _ Ht'. injection Hz as Hz. subst v'.
      inversion Hne; congruence.
    + iDestruct "Hc" as (c κ ->) "#CH".
      iApply ("Post" $! c κ). iFrame "Ha Tf Th CH". iSplit; [by iSplit|].
      iSplit; [by iExists _|done].
  - (* the CAS succeeded: no cell was installed; install ours *)
    destruct Hs as [-> ->].
    iDestruct "HVw" as (Vw) "[%Hw [Sw _]]".
    destruct Hw as (Hfresh & -> & Hnew & LeVrw & _ & _ & _ & LeVw).
    have Htz : ζ !! t' = Some (#(LitInt 0), Vr) by eapply rmw_read_in.
    have Et : t' = tm := interval_rmw _ _ _ _ _ INT Htz Hfresh. subst t'.
    have Htm : is_Some (ζ !! tm) by eexists.
    iDestruct "FS" as "[[%Hall Hh]|FS]"; last first.
    { iDestruct "FS" as (c κ Vc') "[%Hc _]". exfalso. destruct Hc as [Hc _].
      rewrite Htz in Hc. by injection Hc. }
    iMod (own_alloc (● (0%nat : natUR))) as (γR) "AR"; [by apply auth_auth_valid|].
    iMod (own_alloc (● (GSet ∅ : gset_disjUR nat))) as (γL) "AL"; [by apply auth_auth_valid|].
    iMod (own_alloc (● (None : optionUR (prodR fracR positiveR)))) as (γQ) "AQ";
      [by apply auth_auth_valid|].
    iMod (own_alloc (DfracOwn 1)) as (γD) "AD"; [done|].
    iMod ghost_map_alloc_empty as (γM) "AM".
    set κ := CellNames γc γR γL γQ γD γM.
    iMod (inv_alloc (cellN fresh) _ (CellInv χ fresh κ) with "[Ac AR AL AQ AD AM Hh H†]") as "#Icell".
    { iNext. iExists false, ∅, 0%nat, ∅. rewrite big_sepS_empty big_sepM_empty.
      iFrame "AL AR AM". iSplitR; [done|]. iLeft.
      iExists _, tc, tc, Vc, Vc. rewrite size_empty /cell_res /cell_lent.
      iFrame "Ac H† AQ AD". iSplit.
      - iPureIntro. split; [apply interval_singleton|]. split.
        + intros t w Hw. apply fmap_Some in Hw as [[??] [Hw ->]].
          apply lookup_singleton_Some in Hw as [_ Hw]. inversion Hw. by eexists.
        + split.
          * rewrite lookup_singleton_eq. do 3 f_equal; rewrite /wenc /enc /REF; simpl; lia.
          * rewrite joinm_empty. solve_lat.
      - by iApply view_at_objectively. }
    iMod ("Close" with "[At Sc2]") as "Tf".
    { iNext. iExists _, t0, (tm + 1)%positive. iSplitL "At".
      { iApply (view_join_intro_at with "[At] sV''").
        iApply (view_at_mono_2 with "At"). solve_lat. }
      iSplit.
      - iPureIntro. split; [by apply interval_insert|].
        intros t w V Hw. destruct (decide (t = (tm + 1)%positive)) as [->|NEt].
        + rewrite lookup_insert_eq in Hw. injection Hw as <- _. right. by eexists.
        + rewrite lookup_insert_ne in Hw; [|done]. left. by eapply Hall.
      - iRight. iExists fresh, κ, Vw. iApply view_join_intro_current. iSplit.
        + iPureIntro. split; [by rewrite lookup_insert_eq|].
          intros t w V Lt Hw. rewrite lookup_insert_ne in Hw; [|lia]. by eapply Hall.
        + iSplit; [by rewrite view_at_objective_iff|]. iExists _.
          iApply (view_at_mono_2 with "Sc2"). solve_lat. }
    iModIntro. wp_if.
    iApply ("Post" $! fresh κ). iFrame "Ha Tf Th".
    iSplit; [iSplit; [by iSplit|]; iSplit; [by iExists _|done]|].
    iSplit; [done|by iExists _].
Qed.



(** ** Permits, and the accesses to a cell word under a permit *)
Definition CellGhost (κ : cell_names) (S : gset nat) (E : nat) : vProp :=
  (⎡ own (cl_L κ) (● GSet S) ⎤ ∗ ([∗ set] p ∈ S, ProcTok p) ∗ ⎡ own (cl_R κ) (● E) ⎤)%I.

(** A deposit is incompatible with the freed state. *)
Lemma dep_freed_false χ κ k V :
  Dep χ κ k -∗ ⎡ own (cl_R κ) (● 0%nat) ⎤ -∗ cell_res χ κ true 0 V -∗ False.
Proof.
  destruct k as [q|]; simpl.
  - iIntros "Ha _ (Ha1 & _)". iApply (frac_full_excl with "Ha1 Ha").
  - iIntros "Er AR _". iCombine "AR Er" gives %Hv.
    apply auth_both_valid_discrete in Hv as [Hle _]. apply nat_included in Hle.
    clear -Hle. lia.
Qed.

(** So when the state is "dead, no lease, no entry", no permit is out. *)
Lemma deps_freed χ κ (m : permit_map) V :
  ([∗ map] x ∈ m, Dep χ κ x.2) -∗ ⎡ own (cl_R κ) (● 0%nat) ⎤ -∗ cell_res χ κ true 0 V -∗
  ⌜m = ∅⌝ ∗ ⎡ own (cl_R κ) (● 0%nat) ⎤ ∗ cell_res χ κ true 0 V.
Proof.
  iIntros "DM AR CR". destruct (decide (m = ∅)) as [->|Hne]; [by iFrame|].
  apply map_choose in Hne as [j [x Hj]].
  iDestruct (big_sepM_lookup with "DM") as "D"; [exact Hj|].
  iDestruct (dep_freed_false with "D AR CR") as %[].
Qed.

(** Taking a permit, against a deposit, at a view the thread has seen. *)
Lemma permit_take χ c κ k V E :
  ↑cellN c ⊆ E →
  ⊒V -∗ CellHandle χ c κ -∗ Dep χ κ k ={E}=∗ ∃ i, Permit κ i V k.
Proof.
  iIntros (?) "#sV #[Ic _] D".
  iInv "Ic" as (d S E' m) "(>AL & >PT & >AR & >AP & >DM & >ST)" "Close".
  iDestruct "ST" as "[ST|[%Hf CR]]"; last first.
  { destruct Hf as (-> & -> & -> & ->). iDestruct (dep_freed_false with "D AR CR") as %[]. }
  set i := fresh (dom m).
  have Hi : m !! i = None by apply not_elem_of_dom, is_fresh.
  iMod (ghost_map_insert i (V, k) with "AP") as "[AP Pi]"; [done|].
  iMod ("Close" with "[-Pi]") as "_".
  { iNext. iExists d, S, E', (<[i:=(V, k)]> m). iFrame "AL PT AR AP".
    iSplitL "DM D"; [rewrite big_sepM_insert //; iFrame|].
    iLeft. iDestruct "ST" as (ζ t0 tm Vb Vm) "(At & H† & %HI & CR)".
    destruct HI as (INT & INTO & Htm & LeVb).
    iExists ζ, t0, tm, Vb, Vm. iFrame "At H† CR". iPureIntro. split_and!; [done..|].
    have := joinm_insert_fresh_le m i (V, k) Hi. solve_lat. }
  iModIntro. iExists i. by iFrame "Pi sV".
Qed.

(** The relaxed read of a CAS loop, under a permit: the permit's view goes up. *)
Lemma cell_read_rlx_spec χ c κ i V k tid :
  {{{ CellHandle χ c κ ∗ Permit κ i V k }}} !ʳˡˣ #c @ tid; ⊤
  {{{ (z : Z) V', RET #z; ⌜V ⊑ V'⌝ ∗ Permit κ i V' k }}}.
Proof.
  iIntros (Φ) "(#[Ic Sc] & [Pi #sV]) Post". iDestruct "Sc" as (ζc) "Sc".
  iInv "Ic" as (d S E m) "(>AL & >PT & >AR & >AP & >DM & >ST)" "Close".
  iDestruct (ghost_map_lookup with "AP Pi") as %Hi.
  iDestruct "ST" as "[ST|[%Hf _]]"; last first.
  { destruct Hf as (_ & _ & _ & ->). by rewrite lookup_empty in Hi. }
  iDestruct "ST" as (ζ t0 tm Vb Vm) "(At & H† & %HI & CR)".
  destruct HI as (INT & INTO & Htm & LeVb).
  wp_apply (AtomicSeen_relaxed_read with "[$Sc $At $sV]"); [solve_ndisj|].
  iIntros (t' v' V' V'' ζ'') "(%F & #sV'' & _ & _ & At)".
  destruct F as ([SUB1 SUB2] & Ht' & _ & _ & LeV).
  have [z ->] : ∃ z : Z, v' = #z.
  { apply (INTO t'). by rewrite (lookup_weaken _ _ _ _ Ht' SUB2). }
  iMod (ghost_map_update (V'', k) with "AP Pi") as "[AP Pi]".
  iMod ("Close" with "[-Pi Post]") as "_".
  { iNext. iExists d, S, E, (<[i:=(V'', k)]> m). iFrame "AL PT AR AP".
    iSplitL "DM"; [by rewrite big_sepM_insert_override|].
    iLeft. iExists ζ, t0, tm, (Vb ⊔ V''), Vm. iFrame "At H† CR". iPureIntro.
    split_and!; [done..|]. rewrite joinm_insert_eq. rewrite (joinm_delete m i _ Hi) in LeVb.
    simpl in *. solve_lat. }
  iModIntro. iApply ("Post" $! z V''). iSplit; [done|]. by iFrame "Pi sV''".
Qed.

(** The killer's acquire loads (entanglement-suspects.c:185, :196), under its permit. *)
Lemma cell_load_spec χ c κ i V k tid :
  {{{ CellHandle χ c κ ∗ Permit κ i V k }}} !ᵃᶜ #c @ tid; ⊤
  {{{ (z : Z) V', RET #z; ⌜V ⊑ V'⌝ ∗ Permit κ i V' k }}}.
Proof.
  iIntros (Φ) "(#[Ic Sc] & [Pi #sV]) Post". iDestruct "Sc" as (ζc) "Sc".
  iInv "Ic" as (d S E m) "(>AL & >PT & >AR & >AP & >DM & >ST)" "Close".
  iDestruct (ghost_map_lookup with "AP Pi") as %Hi.
  iDestruct "ST" as "[ST|[%Hf _]]"; last first.
  { destruct Hf as (_ & _ & _ & ->). by rewrite lookup_empty in Hi. }
  iDestruct "ST" as (ζ t0 tm Vb Vm) "(At & H† & %HI & CR)".
  destruct HI as (INT & INTO & Htm & LeVb).
  wp_apply (AtomicSeen_acquire_read with "[$Sc $At $sV]"); [solve_ndisj|].
  iIntros (t' v' V' V'' ζ'') "(%F & #sV'' & _ & At)".
  destruct F as ([SUB1 SUB2] & Ht' & _ & _ & LeV).
  have [z ->] : ∃ z : Z, v' = #z.
  { apply (INTO t'). by rewrite (lookup_weaken _ _ _ _ Ht' SUB2). }
  iMod (ghost_map_update (V'', k) with "AP Pi") as "[AP Pi]".
  iMod ("Close" with "[-Pi Post]") as "_".
  { iNext. iExists d, S, E, (<[i:=(V'', k)]> m). iFrame "AL PT AR AP".
    iSplitL "DM"; [by rewrite big_sepM_insert_override|].
    iLeft. iExists ζ, t0, tm, (Vb ⊔ V''), Vm. iFrame "At H† CR". iPureIntro.
    split_and!; [done..|]. rewrite joinm_insert_eq. rewrite (joinm_delete m i _ Hi) in LeVb.
    simpl in *. solve_lat. }
  iModIntro. iApply ("Post" $! z V''). iSplit; [iPureIntro; solve_lat|]. by iFrame "Pi sV''".
Qed.

(** What a successful CAS on a cell may do: [w] is the word it reads (the newest, as
    every write after the first is an RMW), [wn] the word it writes; the resources [R]
    the thread put at its permit's view and its deposit go in, the new state and the
    resources stored at the new message's view come out, with [Q] for the thread. *)
Definition CasCommit (χ : chunk_names) (c : loc) (κ : cell_names) (k : option Qp)
    (w wn : Z) (R Q : vProp) : vProp :=
  (∀ (d : bool) (S : gset nat) (E : nat) (Vm Vw : view),
     ⌜wenc d S E = w⌝ -∗ ⌜Vm ⊑ Vw⌝ -∗ @{Vw} R -∗ Dep χ κ k -∗ CellGhost κ S E -∗
     cell_res χ κ d (size S) Vm ={⊤ ∖ ↑cellN c}=∗
     ∃ (d' : bool) (S' : gset nat) (E' : nat), ⌜wn = wenc d' S' E'⌝ ∗
       CellGhost κ S' E' ∗ cell_res χ κ d' (size S') Vw ∗ @{Vw} Q)%I.

Lemma int_only_insert (ζ : absHist) t (z : Z) V :
  int_only_hist ζ → int_only_hist (<[t := (#z, V)]> ζ).
Proof.
  intros INTO t' v Hv. apply fmap_Some in Hv as [[??] [Hv ->]].
  destruct (decide (t' = t)) as [->|NE].
  - rewrite lookup_insert_eq in Hv. injection Hv as <- _. by eexists.
  - rewrite lookup_insert_ne in Hv; [|done]. apply (INTO t'). by rewrite Hv.
Qed.

(** One CAS on a cell word, under a permit.  It fails (the permit's view goes up, [R]
    comes back), or it succeeds: the permit is given back and its deposit goes to the
    commit, and if the new word is "dead, no lease, no reference" (the integer 1) the
    invariant goes to the freed state and the thread gets the right to free the cell:
    every permit is back (each deposit is incompatible with that state), so the thread,
    which read the newest message, has seen every access to the word. *)
Lemma cell_cas_spec χ c κ i V k (w wn : Z) orf tid (R Q : vProp) :
  Relaxed ⊑ orf →
  {{{ CellHandle χ c κ ∗ Permit κ i V k ∗ @{V} R ∗ CasCommit χ c κ k w wn R Q }}}
    CAS #c #w #wn orf AcqRel AcqRel @ tid; ⊤
  {{{ (b : bool), RET #b;
      if b then Q ∗ ⌜1 ≤ wn⌝ ∗ (if bool_decide (wn = 1) then FreeRight c else True)
      else ∃ V', ⌜V ⊑ V'⌝ ∗ Permit κ i V' k ∗ @{V} R }}}.
Proof.
  iIntros (ORF Φ) "(#[Ic Sc] & [Pi #sV] & R & Commit) Post". iDestruct "Sc" as (ζc) "Sc".
  iInv "Ic" as (d S E m) "(>AL & >PT & >AR & >AP & >DM & >ST)" "Close".
  iDestruct (ghost_map_lookup with "AP Pi") as %Hi.
  iDestruct "ST" as "[ST|[%Hf _]]"; last first.
  { destruct Hf as (_ & _ & _ & ->). by rewrite lookup_empty in Hi. }
  iDestruct "ST" as (ζ t0 tm Vb Vm) "(At & H† & %HI & CR)".
  destruct HI as (INT & INTO & Htm & LeVb).
  rewrite (joinm_delete m i _ Hi) in LeVb. simpl in LeVb.
  wp_apply (AtomicSeen_CON_CAS_int _ _ _ _ orf AcqRel AcqRel w #wn tid ∅ V Vb
              with "[$Sc $At $sV]"); [done|done|done|solve_ndisj|..].
  { intros t v _ Hv. destruct (INTO t v Hv) as [z ->]. exists (LitInt z).
    split; [done|constructor]. }
  iIntros (b t' v' Vr V'' ζ'' ζn) "(%F & #sV'' & _ & At & CASE)".
  destruct F as ([SUB1 SUB2] & Ht' & _ & LeV).
  iDestruct "CASE" as "[[%Hf _]|[%Hs HVw]]".
  - (* failure: nothing changes but the permit's view *)
    destruct Hf as (-> & _ & ->).
    iMod (ghost_map_update (V'', k) with "AP Pi") as "[AP Pi]".
    iMod ("Close" with "[-Pi R Post]") as "_".
    { iNext. iExists d, S, E, (<[i:=(V'', k)]> m). iFrame "AL PT AR AP".
      iSplitL "DM"; [by rewrite big_sepM_insert_override|].
      iLeft. iExists ζ, t0, tm, (Vb ⊔ V''), Vm. iFrame "At H† CR". iPureIntro.
      split_and!; [done..|]. rewrite joinm_insert_eq. simpl. solve_lat. }
    iModIntro. iApply "Post". iExists V''. iSplit; [done|]. iFrame "R Pi sV''".
  - destruct Hs as [-> ->].
    iDestruct "HVw" as (Vw) "[%Hw _]".
    destruct Hw as (Hfresh & -> & _ & LeVrw & _ & _ & _ & EqVw).
    have EqVw' : Vw = V''.
    { revert EqVw. repeat case_decide; naive_solver. }
    subst Vw.
    have Htr : ζ !! t' = Some (#(LitInt w), Vr) by eapply rmw_read_in.
    have Et : t' = tm := interval_rmw _ _ _ _ _ INT Htr Hfresh. subst t'.
    rewrite Htm in Htr. injection Htr as Hw' <-.
    iMod (ghost_map_delete with "AP Pi") as "AP".
    iDestruct (big_sepM_delete with "DM") as "[D DM]"; [exact Hi|].
    iMod ("Commit" $! d S E Vm V'' with "[//] [//] [R] D [$AL $PT $AR] CR")
      as (d' S' E') "(%Hwn & (AL & PT & AR) & CR & Q)".
    { by iApply (view_at_mono_2 with "R"). }
    have Hge : (1 ≤ wn)%Z by rewrite Hwn; apply wenc_ge1.
    iDestruct (view_at_elim with "sV'' Q") as "Q".
    have Htm' : is_Some (ζ !! tm) by eexists.
    destruct (decide (wn = 1)) as [Hone|Hone].
    + (* the word is "dead, no lease, no reference": the cell is freed *)
      have [-> [-> ->]] : d' = true ∧ S' = ∅ ∧ E' = 0%nat by apply wenc_one; rewrite -Hwn.
      rewrite size_empty.
      iDestruct (deps_freed with "DM AR CR") as (Hm0) "[AR CR]".
      iDestruct (view_at_elim with "[] At") as "At".
      { iApply (monPred_in_mono with "sV''"). simpl. rewrite Hm0 joinm_empty view_join_empty_r in LeVb.
        solve_lat. }
      iMod ("Close" with "[AL PT AR AP CR]") as "_".
      { iNext. iExists true, ∅, 0%nat, ∅. rewrite -Hm0. iFrame "AL PT AR AP".
        rewrite Hm0 big_sepM_empty. iSplit; [done|]. iRight. iSplit; [done|].
        rewrite /cell_res. iDestruct "CR" as "($ & $ & $)". }
      iModIntro. iApply "Post". iFrame "Q". iSplit; [done|].
      rewrite bool_decide_true //. iExists (cl_c κ), _. iFrame "At H†".
    + iMod ("Close" with "[-Q Post]") as "_".
      { iNext. iExists d', S', E', (delete i m). iFrame "AL PT AR AP DM".
        iLeft. iExists _, t0, (tm + 1)%positive, (Vb ⊔ V''), V''. iFrame "At H† CR".
        iPureIntro. split; [by apply interval_insert|]. split; [by apply int_only_insert|].
        split; [by rewrite lookup_insert_eq -Hwn|]. solve_lat. }
      iModIntro. iApply "Post". iFrame "Q". iSplit; [done|]. by rewrite bool_decide_false.
Qed.

(** The fetch-and-adds of the code (gpfsl's [FAA]: a relaxed read and a CAS, in a loop),
    under one permit taken before the first read and given back at the successful CAS.
    The commit is persistent: it is used once, at the successful CAS, whatever the loop
    read before. *)
Lemma cell_faa χ c κ (δ : Z) k tid (V : view) (R : vProp) (Q : Z → vProp) (Φ : val → vProp) :
  CellHandle χ c κ -∗ ⊒V -∗ @{V} R -∗ Dep χ κ k -∗
  □ (∀ (d : bool) (S : gset nat) (E : nat) (Vm Vw : view),
     ⌜Vm ⊑ Vw⌝ -∗ @{Vw} R -∗ Dep χ κ k -∗ CellGhost κ S E -∗ cell_res χ κ d (size S) Vm
     ={⊤ ∖ ↑cellN c}=∗ ∃ (d' : bool) (S' : gset nat) (E' : nat),
       ⌜(wenc d S E + δ)%Z = wenc d' S' E'⌝ ∗
       CellGhost κ S' E' ∗ cell_res χ κ d' (size S') Vw ∗ @{Vw} Q (wenc d S E)) -∗
  (∀ z : Z, Q z -∗ ⌜1 ≤ z + δ⌝ -∗ (if bool_decide (z + δ = 1) then FreeRight c else True) -∗
     Φ #z) -∗
  WP FAAʳᵃ(#c, #δ) @ tid; ⊤ {{ Φ }}.
Proof.
  iIntros "#CH #sV R D #Commit Post".
  iMod (permit_take _ _ _ k V with "sV CH D") as (i) "Pi"; [done|].
  iClear "sV". rewrite /FAA /XCHG_aux.
  iLöb as "IH" forall (V).
  wp_rec. wp_bind (!ʳˡˣ _)%E.
  wp_apply (cell_read_rlx_spec with "[$CH $Pi]"). iIntros (z V1) "[%LeV1 Pi]".
  wp_let. wp_pures. wp_bind (CAS _ _ _ _ _ _)%E.
  iDestruct (view_at_mono_2 _ V1 with "R") as "R"; [done|].
  wp_apply (cell_cas_spec _ _ _ i V1 k z (z + δ) Relaxed tid R (Q z) with "[$CH $Pi $R]");
    [done|..].
  { rewrite /CasCommit. iIntros (d S E Vm Vw Hw LeVmw) "R D CG CR".
    iMod ("Commit" $! d S E Vm Vw LeVmw with "R D CG CR") as (d' S' E') "(%Heq & CG & CR & Q)".
    iModIntro. iExists d', S', E'. rewrite Hw. iFrame. iPureIntro. by rewrite -Heq Hw. }
  iIntros ([]) "H"; wp_if.
  - iDestruct "H" as "(Q & %Hge & FR)". iApply ("Post" with "Q [//] FR").
  - iDestruct "H" as (V2) "(%LeV2 & Pi & R)".
    iApply ("IH" with "[R] Post Pi"). by iApply (view_at_mono_2 with "R").
Qed.

(** ES_freeCell on a published cell: the right to free it is enough. *)
Lemma free_cell_spec c tid :
  {{{ FreeRight c }}} free_cell [ #c ] @ tid; ⊤ {{{ RET #☠; True }}}.
Proof.
  iIntros (Φ) "(%γ & %ζ & At & H†) Post". wp_lam.
  iApply wp_hist_inv; [done|]. iIntros "#HINV".
  iMod (AtomicPtsTo_to_na with "HINV At") as (tx vx) "[Hc _]"; [solve_ndisj|].
  rewrite -own_loc_na_vec_singleton.
  wp_free; [done|]. by iApply "Post".
Qed.

(** ** ES_newEntry, under A1 (the adder holds a part of the chunk). The dead branch
    (entanglement-suspects.c:92-108) is not taken: a dead cell holds all of [cn_a].
    The adder's permit is taken against its part of [cn_a]. *)
Lemma new_entry_spec ch χ q tid :
  {{{ ChunkAlive ch χ q }}} new_entry [ #ch ] @ tid; ⊤
  {{{ (c : loc) κ, RET #c; ChunkAlive ch χ q ∗ Entry ch χ c κ }}}.
Proof.
  iIntros (Φ) "CA Post". wp_lam. wp_bind (cell_of _).
  wp_apply (cell_of_spec with "CA"). iIntros (c κ) "[CA #CH]".
  wp_let. wp_bind (FAAʳᵃ(_, _))%E.
  iDestruct "CA" as "(Ha & Tf & Th & #CI & #Sf & #Sh)".
  iApply (cell_faa χ c κ REF (Some q) tid ∅ True%I
            (λ z, ⌜z `mod` 2 = 0⌝ ∗ ⎡ own (cn_a χ) q ⎤ ∗ ⎡ own (cl_R κ) (◯ 1%nat) ⎤)%I
            with "CH [] [] Ha [] [-]").
  { iApply monPred_in_bot. }
  { by rewrite view_at_objective_iff. }
  { iIntros "!>" (d Sl E Vm Vw LeVmw) "_ Ha (AL & PT & AR) CR". iSimpl in "Ha".
    destruct d.
    { iDestruct "CR" as "(Ha1 & _)". iDestruct (frac_full_excl with "Ha1 Ha") as %[]. }
    iMod (entry_alloc with "AR") as "[AR Ar]".
    iModIntro. iExists false, Sl, (S E). iFrame "AL PT AR".
    iSplit; [iPureIntro; rewrite /wenc /enc /REF; lia|].
    iSplitL "CR"; [by iApply (cell_res_mono with "CR")|].
    rewrite !view_at_sep !view_at_objective_iff. iFrame. iPureIntro. by rewrite /wenc enc_mod2. }
  iIntros (z) "(%Hz & Ha & Ar) _ _". wp_let. wp_op. rewrite Hz. wp_op. wp_if.
  iApply ("Post" $! c κ). by iFrame "∗#".
Qed.


(** ** ES_lease.  Its permits are taken against the entry's reference. *)
Lemma lease_spec ch χ c κ p tid :
  {{{ Entry ch χ c κ ∗ ProcTok p }}} lease [ #c ] @ tid; ⊤
  {{{ (b : bool), RET #b; if b then Lease ch χ c κ p else ProcTok p }}}.
Proof.
  iIntros (Φ) "[(Er & #CH & #CI & #Sh) Pt] Post". wp_lam. wp_bind (FAAʳᵃ(_, _))%E.
  iDestruct (view_at_intro with "Pt") as (V0) "[#sV0 Pt]".
  iApply (cell_faa χ c κ LEASE None tid V0 _
     (λ z, (⌜z `mod` 2 = 0⌝ ∗ ⎡ own (cl_R κ) (◯ 1%nat) ⎤ ∗ ⎡ own (cl_L κ) (◯ GSet {[p]}) ⎤ ∗
             ∃ q : Qp, ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤ ∗ view_tok (cn_vh χ) q)
         ∨ (⌜z `mod` 2 = 1⌝ ∗ ⎡ own (cl_R κ) (◯ 1%nat) ⎤ ∗ ⎡ own (cl_L κ) (◯ GSet {[p]}) ⎤ ∗
             ⎡ own (cl_D κ) DfracDiscarded ⎤))%I
     with "CH sV0 Pt Er [] [-]").
  { iIntros "!>" (d Sl E Vm Vw LeVmw) "Pt Er (AL & PT & AR) CR". iSimpl in "Er".
    rewrite view_at_objective_iff.
    iDestruct (ProcTok_not_in with "PT Pt") as %Hp.
    iMod (lease_alloc _ _ p with "AL") as "[AL Al]"; [done|].
    iDestruct (big_sepS_insert _ _ p with "[$PT $Pt]") as "PT"; [done|].
    have Hsz := size_add_lease Sl p Hp.
    destruct d.
    - (* dead: a pending lease, to be given back at once *)
      iDestruct "CR" as "(Ha & AQ & #W)".
      iModIntro. iExists true, ({[p]} ∪ Sl), E. iFrame "AL PT AR".
      iSplit; [iPureIntro; rewrite /wenc Hsz /enc /LEASE; lia|].
      iSplitL "Ha AQ"; [rewrite /cell_res; by iFrame "Ha AQ W"|].
      rewrite view_at_or. iRight. rewrite !view_at_sep !view_at_objective_iff.
      iFrame "Er Al W". iPureIntro. by rewrite /wenc enc_mod2.
    - iDestruct "CR" as "[AD CL]".
      iAssert (|==> cell_lent χ κ (S (size Sl)) Vw ∗ ∃ q : Qp,
                 ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤ ∗ @{Vw} view_tok (cn_vh χ) q)%I
        with "[CL]" as ">[CL Lq]".
      { rewrite /cell_lent. destruct (size Sl) as [|n].
        - iDestruct "CL" as "[AQ T]".
          rewrite -{1}(Qp.div_2 (1/2)) fractional view_at_sep.
          iDestruct "T" as "[T1 T2]".
          iMod (lent_first _ (1/2/2) with "AQ") as "[AQ Fq]".
          { etrans; [apply qp_half_le|]. apply qp_half_le_1. }
          iModIntro. iSplitR "Fq T2"; last first.
          { iExists _. iFrame "Fq". by iApply (view_at_mono_2 with "T2"). }
          iExists (1/2/2)%Qp, (1/2/2)%Qp. rewrite Qp.div_2. iSplit; [done|]. iFrame "AQ".
          by iApply (view_at_mono_2 with "T1").
        - iDestruct "CL" as (q Q) "(%HqQ & AQ & T)".
          rewrite -{1}(Qp.div_2 q) fractional view_at_sep.
          iDestruct "T" as "[T1 T2]".
          iMod (lent_more _ (q/2) Q with "AQ") as "[AQ Fq]".
          { etrans; [apply (proj1 (Qp.add_le_mono_r (q/2) q Q)); apply qp_half_le|].
            rewrite HqQ. apply qp_half_le_1. }
          iModIntro. iSplitR "Fq T2"; last first.
          { iExists _. iFrame "Fq". by iApply (view_at_mono_2 with "T2"). }
          iExists (q/2)%Qp, (q/2 + Q)%Qp. iSplit.
          { iPureIntro. by rewrite Qp.add_assoc Qp.div_2. }
          rewrite (_ : Pos.of_nat (S (S n)) = (1 + Pos.of_nat (S n))%positive); [|lia].
          iFrame "AQ". by iApply (view_at_mono_2 with "T1"). }
      iModIntro. iExists false, ({[p]} ∪ Sl), E. rewrite Hsz. iFrame "AL PT AR AD CL".
      iSplit; [iPureIntro; rewrite /wenc Hsz /enc /LEASE; lia|].
      iDestruct "Lq" as (q) "[Fq T]".
      rewrite view_at_or. iLeft. rewrite !view_at_sep view_at_exist.
      rewrite !(view_at_objective_iff ⌜_⌝) !(view_at_objective_iff ⎡_⎤).
      iSplit; [iPureIntro; by rewrite /wenc enc_mod2|]. iFrame "Er Al".
      iExists q. rewrite view_at_sep view_at_objective_iff. iFrame "Fq T". }
  iIntros (z) "[(%Hz & Er & Al & Lq)|(%Hz & Er & Al & #W)] _ _".
  - wp_let. wp_op. rewrite Hz. wp_op. wp_if. iApply "Post". iFrame "∗#".
  - wp_let. wp_op. rewrite Hz. wp_op. wp_if.
    wp_bind (FAAʳᵃ(_, _))%E.
    iCombine "Al W" as "R".
    iDestruct (view_at_intro with "R") as (V1) "[#sV1 R]".
    iApply (cell_faa χ c κ (-(LEASE + REF)) None tid V1 _ (λ _, ProcTok p)
              with "CH sV1 R Er [] [-]").
    { iIntros "!>" (d Sl E Vm Vw LeVmw) "R Er (AL & PT & AR) CR". iSimpl in "Er".
      rewrite view_at_objective_iff. iDestruct "R" as "(Al & _)".
      destruct d; last first.
      { iDestruct "CR" as "[AD _]". iDestruct (dfrac_alive_dead with "AD W") as %[]. }
      iMod (lease_dealloc with "AL Al") as "[%Hp AL]".
      iMod (entry_dealloc with "AR Er") as (E') "[-> AR]".
      iDestruct (big_sepS_delete _ _ p with "PT") as "[Pt PT]"; [done|].
      have Hsz := size_del_lease Sl p Hp.
      iModIntro. iExists true, (Sl ∖ {[p]}), E'. iFrame "AL PT AR".
      iSplit; [iPureIntro; rewrite /wenc Hsz /enc /LEASE /REF; lia|].
      rewrite /cell_res. iDestruct "CR" as "($ & $ & $)". by rewrite view_at_objective_iff. }
    iIntros (z') "Pt %Hge FR".
    iAssert (⌜z' - (LEASE + REF) ≤ 1⌝ -∗ FreeRight c)%I with "[FR]" as "FR".
    { iIntros (Hle). iRevert "FR". rewrite bool_decide_true; [|lia]. by iIntros "FR". }
    wp_op. wp_let. wp_op. case_bool_decide as Hnow; wp_if.
    + (* the last reference of a dead cell: free it (entanglement-suspects.c:122-123) *)
      wp_apply (free_cell_spec with "(FR [//])"). iIntros "_". wp_seq. by iApply "Post".
    + wp_seq. by iApply "Post".
Qed.


(** ** ES_release.  Its permit is taken against the entry's reference. *)
Lemma release_commit χ κ p q (drop : bool) d Sl E Vm Vw :
  Vm ⊑ Vw →
  ⎡ own (cl_L κ) (◯ GSet {[p]}) ⎤ -∗ ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤ -∗
  @{Vw} view_tok (cn_vh χ) q -∗ ⎡ own (cl_R κ) (◯ 1%nat) ⎤ -∗
  CellGhost κ Sl E -∗ cell_res χ κ d (size Sl) Vm ==∗
  ∃ (d' : bool) (Sl' : gset nat) (E' : nat),
    ⌜(wenc d Sl E + (if drop then -(LEASE + REF) else - LEASE))%Z = wenc d' Sl' E'⌝ ∗
    CellGhost κ Sl' E' ∗ cell_res χ κ d' (size Sl') Vw ∗ ProcTok p ∗
    (if drop then True else ⎡ own (cl_R κ) (◯ 1%nat) ⎤).
Proof.
  iIntros (LeVmw) "Al Fq T Er (AL & PT & AR) CR".
  destruct d.
  { iDestruct "CR" as "(_ & AQ & _)". iDestruct (lent_dead_contra with "AQ Fq") as %[]. }
  iDestruct "CR" as "[AD CL]".
  iMod (lease_dealloc with "AL Al") as "[%Hp AL]".
  iDestruct (big_sepS_delete _ _ p with "PT") as "[Pt PT]"; [done|].
  have Hsz := size_del_lease Sl p Hp. rewrite Hsz.
  set n := size (Sl ∖ {[p]}).
  iDestruct "CL" as (q0 Q) "(%HqQ & AQ & T0)".
  iAssert (|==> ∃ E', ⌜(wenc false Sl E + (if drop then -(LEASE + REF) else - LEASE))%Z
                       = wenc false (Sl ∖ {[p]}) E'⌝ ∗ ⎡ own (cl_R κ) (● E') ⎤ ∗
                     (if drop then True else ⎡ own (cl_R κ) (◯ 1%nat) ⎤))%I
    with "[Er AR]" as ">(%E' & %Heq & AR & Ek)".
  { destruct drop.
    - iMod (entry_dealloc with "AR Er") as (E') "[-> AR]". iModIntro. iExists E'.
      iFrame "AR". iPureIntro. rewrite /wenc Hsz /enc /LEASE /REF. lia.
    - iModIntro. iExists E. iFrame "AR Er". iPureIntro. rewrite /wenc Hsz /enc /LEASE. lia. }
  iMod (lent_return with "AQ Fq") as "[[[-> %Hn] AQ]|(%Q' & [-> %Hn] & AQ)]".
  - (* the last lease: the whole half is back *)
    have Hn0 : n = 0%nat by (destruct n; [done|]; exfalso; simpl in Hn; lia).
    iModIntro. iExists false, (Sl ∖ {[p]}), E'. iFrame "AL PT AR Pt AD Ek".
    iSplit; [done|]. rewrite -/n Hn0 /cell_lent. iFrame "AQ".
    rewrite -HqQ fractional view_at_sep. iFrame "T".
    by iApply (view_at_mono_2 with "T0").
  - destruct n as [|n'] eqn:En; [simpl in Hn; lia|].
    iModIntro. iExists false, (Sl ∖ {[p]}), E'. iFrame "AL PT AR Pt AD Ek".
    iSplit; [done|]. rewrite -/n En /cell_lent.
    iExists (q0 + q)%Qp, Q'. iSplit.
    { iPureIntro. by rewrite -Qp.add_assoc. }
    rewrite (_ : (Pos.of_nat (S (S n')) - 1)%positive = Pos.of_nat (S n')); [|lia].
    iFrame "AQ". rewrite fractional view_at_sep. iFrame "T".
    by iApply (view_at_mono_2 with "T0").
Qed.

Lemma release_spec ch χ c κ p (drop : bool) tid :
  {{{ Lease ch χ c κ p }}} release [ #c; #drop ] @ tid; ⊤
  {{{ RET #☠; ProcTok p ∗ (if drop then True else Entry ch χ c κ) }}}.
Proof.
  iIntros (Φ) "((Er & #CH & #CI & #Sh) & Al & %q & Fq & T) Post". wp_lam.
  iCombine "Al Fq T" as "R".
  iDestruct (view_at_intro with "R") as (V0) "[#sV0 R]".
  iSimpl in "Er".
  iAssert (∀ drop : bool, □ (∀ (d : bool) (Sl : gset nat) (E : nat) (Vm Vw : view),
     ⌜Vm ⊑ Vw⌝ -∗ @{Vw} (⎡ own (cl_L κ) (◯ GSet {[p]}) ⎤ ∗ ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤ ∗
                         view_tok (cn_vh χ) q) -∗
     Dep χ κ None -∗ CellGhost κ Sl E -∗ cell_res χ κ d (size Sl) Vm
     ={⊤ ∖ ↑cellN c}=∗ ∃ (d' : bool) (Sl' : gset nat) (E' : nat),
       ⌜(wenc d Sl E + (if drop then -(LEASE + REF) else - LEASE))%Z = wenc d' Sl' E'⌝ ∗
       CellGhost κ Sl' E' ∗ cell_res χ κ d' (size Sl') Vw ∗
       @{Vw} (ProcTok p ∗ (if drop then True else ⎡ own (cl_R κ) (◯ 1%nat) ⎤))))%I as "#Commit".
  { iIntros (drop') "!>". iIntros (d Sl E Vm Vw LeVmw) "R Er CG CR". iSimpl in "Er".
    rewrite !view_at_sep. iDestruct "R" as "(Al & Fq & T)".
    rewrite !(view_at_objective_iff ⎡_⎤).
    iMod (release_commit _ _ _ _ drop' with "Al Fq T Er CG CR") as (d' Sl' E') "(% & CG & CR & Pt & Ek)";
      [done|].
    iModIntro. iExists d', Sl', E'. iFrame "CG CR". iSplit; [done|].
    rewrite view_at_sep !view_at_objective_iff. iFrame "Pt".
    destruct drop'; [done|]. by rewrite view_at_objective_iff. }
  destruct drop; wp_if; wp_bind (FAAʳᵃ(_, _))%E.
  - iApply (cell_faa χ c κ _ None tid V0 _ (λ _, ProcTok p ∗ True)%I
              with "CH sV0 R Er [] [Post]"); [iApply ("Commit" $! true)|].
    iIntros (z) "[Pt _] _ _". wp_seq. iApply "Post". by iFrame "Pt".
  - iApply (cell_faa χ c κ _ None tid V0 _ (λ _, ProcTok p ∗ ⎡ own (cl_R κ) (◯ 1%nat) ⎤)%I
              with "CH sV0 R Er [] [Post]"); [iApply ("Commit" $! false)|].
    iIntros (z) "[Pt Ek] _ _". wp_seq. iApply "Post". by iFrame "∗#".
Qed.

(** ** The object's header, through a part of the header's tokens *)
Lemma hdr_read_spec ch χ q tid :
  {{{ view_tok (cn_vh χ) q ∗ ChunkInv ch χ ∗ HdrSeen ch χ }}}
    !ʳˡˣ #(ch >> 1) @ tid; ⊤
  {{{ (z : Z), RET #z; view_tok (cn_vh χ) q }}}.
Proof.
  iIntros (Φ) "(T & #[If Ih] & #Sh) Post". iDestruct "Sh" as (ζ0) "Sh".
  iInv "Ih" with "T" as (Vb) "HI" "Close".
  rewrite view_join_later.
  iDestruct "HI" as (ζ) "(>At & >%HI)".
  iDestruct (view_join_to_view_at with "At") as (V1) "[#sV1 At]".
  wp_apply (AtomicSeen_relaxed_read with "[$Sh $At $sV1]"); [solve_ndisj|].
  iIntros (t' v' V' V'' ζ'') "(%F & #sV'' & _ & _ & At)".
  destruct F as ([SUB1 SUB2] & Ht' & _ & _ & LeV).
  have [z ->] : ∃ z : Z, v' = #z.
  { apply (HI t'). by rewrite (lookup_weaken _ _ _ _ Ht' SUB2). }
  iMod ("Close" with "[At]") as "T".
  { iNext. iExists ζ. iSplitL; [|done]. iApply (view_join_intro_at with "[At] sV''").
    iApply (view_at_mono_2 with "At"). solve_lat. }
  iModIntro. by iApply "Post".
Qed.

Lemma hdr_cas_spec ch χ q (z1 z2 : Z) orf or tid :
  Relaxed ⊑ orf → Relaxed ⊑ or →
  {{{ view_tok (cn_vh χ) q ∗ ChunkInv ch χ ∗ HdrSeen ch χ }}}
    CAS #(ch >> 1) #z1 #z2 orf or AcqRel @ tid; ⊤
  {{{ (b : bool), RET #b; view_tok (cn_vh χ) q }}}.
Proof.
  iIntros (ORF OR Φ) "(T & #[If Ih] & #Sh) Post". iDestruct "Sh" as (ζ0) "Sh".
  iInv "Ih" with "T" as (Vb) "HI" "Close".
  rewrite view_join_later.
  iDestruct "HI" as (ζ) "(>At & >%HI)".
  iDestruct (view_join_to_view_at with "At") as (V1) "[#sV1 At]".
  wp_apply (AtomicSeen_CON_CAS_int _ _ _ _ orf or AcqRel z1 #z2 tid ∅ V1 (Vb ⊔ V1)
              with "[$Sh $At $sV1]"); [done|done|done|solve_ndisj|..].
  { intros t w _ Hw. destruct (HI t w Hw) as [z ->]. exists (LitInt z).
    split; [done|constructor]. }
  iIntros (b t' v' Vr V'' ζ'' ζn) "(%F & #sV'' & _ & At & CASE)".
  destruct F as ([SUB1 SUB2] & Ht' & _ & LeV).
  iAssert ⌜int_only_hist ζn⌝%I with "[CASE]" as %HIn.
  { iDestruct "CASE" as "[[%Hf _]|[%Hs HVw]]".
    - by destruct Hf as (_ & _ & ->).
    - iDestruct "HVw" as (Vw) "[%Hw _]". destruct Hw as (_ & -> & _).
      iPureIntro. intros t w Hw. destruct (decide (t = (t' + 1)%positive)) as [->|NE].
      + rewrite lookup_insert_eq in Hw. injection Hw as <-. by eexists.
      + rewrite lookup_insert_ne in Hw; [|done]. by eapply HI. }
  iMod ("Close" with "[At]") as "T".
  { iNext. iExists ζn. iSplitL; [|done]. iApply (view_join_intro_at with "[At] sV''").
    iApply (view_at_mono_2 with "At"). solve_lat. }
  iModIntro. by iApply "Post".
Qed.

(** ** One use of an entry (clear_suspect, clear_suspect_par_safe, copySuspect). The
    header is read and CASed only between the lease and the release. *)
Lemma use_entry_spec ch χ c κ p tid :
  {{{ Entry ch χ c κ ∗ ProcTok p }}} use_entry [ #ch; #c ] @ tid; ⊤
  {{{ (z : Z), RET #z; ProcTok p ∗ (if bool_decide (z = 1) then Entry ch χ c κ else True) }}}.
Proof.
  iIntros (Φ) "[En Pt] Post". wp_lam. wp_bind (lease _).
  iDestruct "En" as "(Er & #CH & #CI & #Sh)".
  wp_apply (lease_spec with "[$Er $Pt]"); [by iFrame "#"|].
  iIntros ([]) "L"; wp_if; last first.
  { iApply "Post". by iFrame. }
  iDestruct "L" as "(En & Al & %q & Fq & T)".
  wp_bind (use_loop _).
  iAssert (WP use_loop [ #ch ] @ tid; ⊤ {{ _, view_tok (cn_vh χ) q }})%I with "[T]" as "Loop".
  { iLöb as "IH". wp_rec. wp_nd_int z. wp_op. case_bool_decide; wp_if; last first.
    { by iFrame. }
    wp_op. wp_bind (!ʳˡˣ _)%E.
    wp_apply (hdr_read_spec with "[$T]"); [by iFrame "#"|]. iIntros (h) "T".
    wp_let. wp_nd_int z'. wp_op. case_bool_decide; wp_if.
    - wp_op. wp_nd_int z''. wp_bind (CAS _ _ _ _ _ _)%E.
      wp_apply (hdr_cas_spec with "[$T]"); [done|done|by iFrame "#"|].
      iIntros (b) "T". wp_seq. by iApply ("IH" with "T").
    - wp_seq. by iApply ("IH" with "T"). }
  iApply (wp_wand with "Loop"). iIntros (?) "T". wp_seq.
  wp_nd_int zd. wp_op. wp_let. wp_bind (release _).
  wp_apply (release_spec _ _ _ _ _ (bool_decide (0 ≤ zd)) with "[$En $Al Fq T]").
  { iExists q. iFrame. }
  iIntros "[Pt Ek]". wp_seq.
  case_bool_decide; wp_if; iApply "Post"; by iFrame.
Qed.

(** ** mark_suspect, and ES_add (A1: the adder holds a part of the chunk) *)
Lemma mark_spec ch χ q tid :
  {{{ ChunkAlive ch χ q }}} mark [ #ch ] @ tid; ⊤
  {{{ (z : Z), RET #z; ChunkAlive ch χ q }}}.
Proof.
  iIntros (Φ) "(Ha & Tf & Th & #CI & #Sf & #Sh) Post".
  iLöb as "IH". wp_rec. wp_op. wp_bind (!ʳˡˣ _)%E.
  wp_apply (hdr_read_spec with "[$Th]"); [by iFrame "#"|]. iIntros (h) "Th".
  wp_let. wp_op. wp_op. case_bool_decide; wp_if; [|wp_op]; wp_let; wp_op;
    wp_bind (CAS _ _ _ _ _ _)%E;
    (wp_apply (hdr_cas_spec with "[$Th]"); [done|done|by iFrame "#"|]);
    iIntros ([]) "Th"; wp_if;
    (by iApply "Post"; iFrame "∗#") || by iApply ("IH" with "Ha Tf Th Post").
Qed.

Lemma es_add_spec ch χ q tid :
  {{{ ChunkAlive ch χ q }}} es_add [ #ch ] @ tid; ⊤
  {{{ v, RET v; ChunkAlive ch χ q ∗ (⌜v = #0⌝ ∨ ∃ (c : loc) κ, ⌜v = #c⌝ ∗ Entry ch χ c κ) }}}.
Proof.
  iIntros (Φ) "CA Post". wp_lam. wp_bind (mark _).
  wp_apply (mark_spec with "CA"). iIntros (z) "CA".
  wp_let. wp_op. wp_op. case_bool_decide; wp_if.
  - iApply "Post". iFrame. by iLeft.
  - wp_apply (new_entry_spec with "CA"). iIntros (c κ) "[CA En]".
    iApply "Post". iFrame. iRight. iExists c, κ. by iFrame.
Qed.

(** ** Any other atomic write of the header, by a thread that holds the chunk *)
Lemma chunk_write_spec ch χ q (z : Z) tid :
  {{{ ChunkAlive ch χ q }}} chunk_write [ #ch; #z ] @ tid; ⊤
  {{{ RET #☠; ChunkAlive ch χ q }}}.
Proof.
  iIntros (Φ) "(Ha & Tf & Th & #[If Ih] & #Sf & #Sh) Post". wp_lam. wp_op.
  iDestruct "Sh" as (ζ0) "Sh0".
  iInv "Ih" with "Th" as (Vb) "HI" "Close".
  rewrite view_join_later.
  iDestruct "HI" as (ζ) "(>At & >%HI)".
  iDestruct (view_join_to_view_at with "At") as (V1) "[#sV1 At]".
  iMod (rel_objectively_intro (⊒∅) tid with "[]") as "HRE".
  { iApply objective_objectively. iApply monPred_in_bot. }
  wp_apply (AtomicSeen_concurrent_write _ _ _ _ Relaxed tid ∅ V1 (Vb ⊔ V1) #z
              with "[$Sh0 $At $sV1 HRE]"); [done|solve_ndisj| |].
  { destruct (decide (AcqRel ⊑ Relaxed)); [done|iExact "HRE"]. }
  iIntros (t' V' V'') "(%F & #sV'' & _ & At)".
  destruct F as (_ & _ & LeV & _).
  iMod ("Close" with "[At]") as "Th".
  { iNext. iExists _. iSplitL.
    - iApply (view_join_intro_at with "[At] sV''"). iApply (view_at_mono_2 with "At"). solve_lat.
    - iPureIntro. intros t w Hw. destruct (decide (t = t')) as [->|NE].
      + rewrite lookup_insert_eq in Hw. injection Hw as <-. by eexists.
      + rewrite lookup_insert_ne in Hw; [|done]. by eapply HI. }
  iModIntro. iApply "Post". iFrame "∗#".
Qed.


(** ** The chunk free *)

(** An acquire load of an atomic location the thread owns outright returns the newest
    message (the thread has seen every message), and its view. *)
Lemma read_latest l γ ζ t0 tm v Vv tid :
  interval ζ t0 tm → ζ !! tm = Some (v, Vv) →
  {{{ l at↦{γ} ζ }}} !ᵃᶜ #l @ tid; ⊤ {{{ RET v; l at↦{γ} ζ ∗ ⊒Vv }}}.
Proof.
  iIntros (INT Htm Φ) "At Post".
  iDestruct (AtomicPtsTo_AtomicSeen with "At") as "#S".
  iDestruct (view_at_intro with "At") as (V0) "[#sV0 At]".
  wp_apply (AtomicSeen_acquire_read with "[$S $At $sV0]"); [solve_ndisj|].
  iIntros (t' v' V' V'' ζ'') "(%F & #sV'' & _ & At)".
  destruct F as ([SUB1 SUB2] & Ht' & NE1 & _ & LeV).
  have Ht'z : ζ !! t' = Some (v', V') by eapply lookup_weaken.
  have Et : t' = tm.
  { apply (anti_symm (≤)%positive).
    - apply (interval_latest _ _ _ INT). by eexists.
    - apply NE1. by eexists. }
  subst t'. rewrite Htm in Ht'z. injection Ht'z as <- <-.
  iApply "Post". iSplitL.
  - iApply (view_at_elim with "sV'' [At]"). iApply (view_at_mono_2 with "At"). solve_lat.
  - iApply (monPred_in_mono with "sV''"). simpl. solve_lat.
Qed.


(** The kill CAS (entanglement-suspects.c:200), under the killer's permit (deposit: all
    of [cn_a]): it succeeds only on an alive cell with no lease, and then takes the
    cell's half of the header's tokens, which every release gave back with release
    order; if no entry is left, the killer also gets the right to free the cell. *)
Lemma cell_kill_cas_spec χ c κ i V (w : Z) tid :
  ¬ (2 ≤ w `mod` REF) →
  {{{ CellHandle χ c κ ∗ Permit κ i V (Some 1%Qp) }}}
    CAS #c #w #(w + DEAD - REF) AcqRel AcqRel AcqRel @ tid; ⊤
  {{{ (b : bool), RET #b;
      if b then ⌜REF ≤ w + DEAD - REF ∨ w + DEAD - REF = 1⌝ ∗ view_tok (cn_vh χ) (1/2) ∗
                (if bool_decide (w + DEAD - REF = 1) then FreeRight c else True)
      else ∃ V', Permit κ i V' (Some 1%Qp) }}}.
Proof using All.
  iIntros (NL Φ) "[#CH Pi] Post".
  wp_apply (cell_cas_spec _ _ _ i V (Some 1%Qp) w (w + DEAD - REF) AcqRel tid True%I
              (view_tok (cn_vh χ) (1/2) ∗ ⌜∃ E : nat, w + DEAD - REF = enc true 0 E⌝)%I
              with "[$CH $Pi]"); [done|..].
  { iSplit; [by rewrite view_at_objective_iff|]. rewrite /CasCommit.
    iIntros (d Sl E Vm Vw Hw LeVmw) "_ Ha (AL & PT & AR) CR". iSimpl in "Ha".
    destruct d.
    { iDestruct "CR" as "(Ha' & _)". iDestruct (frac_full_excl with "Ha' Ha") as %[]. }
    iDestruct (lease_bound with "PT") as %Hbound.
    have HS0 : size Sl = 0%nat.
    { rewrite -Hw /wenc in NL. destruct (size Sl) eqn:Hsz; [done|].
      exfalso. apply NL. apply enc_leased; lia. }
    iDestruct "CR" as "[AD CL]". rewrite HS0 /cell_lent.
    iDestruct "CL" as "[AQ T]".
    iMod (own_update with "AD") as "AD"; [apply dfrac_discard_update|].
    iModIntro. iExists true, Sl, E. iFrame "AL PT AR". rewrite /cell_res. iFrame "Ha AQ AD".
    have Hdead : (w + DEAD - REF)%Z = enc true 0 E.
    { rewrite -Hw /wenc HS0. rewrite /enc /DEAD /REF. lia. }
    iSplit; [iPureIntro; by rewrite /wenc HS0 Nat.add_0_r -Hdead|].
    rewrite view_at_sep view_at_objective_iff. iSplit; [|by eauto].
    by iApply (view_at_mono_2 with "T"). }
  iIntros ([]) "H".
  - iDestruct "H" as "((T & %HE) & %Hge & FR)". iApply "Post". iFrame "T FR".
    iPureIntro. destruct HE as [E HE]. rewrite HE /enc /REF.
    destruct E; [right; lia|left; lia].
  - iDestruct "H" as (V') "(_ & Pi & _)". iApply "Post". by iExists V'.
Qed.

Lemma dying_loop_spec χ c κ i V (w0 : Z) tid :
  {{{ CellHandle χ c κ ∗ Permit κ i V (Some 1%Qp) }}} dying_loop [ #c; #w0 ] @ tid; ⊤
  {{{ RET #☠; view_tok (cn_vh χ) (1/2) }}}.
Proof using All.
  iIntros (Φ) "[#CH Pi] Post".
  iLöb as "IH" forall (V w0). wp_rec. wp_op. wp_op. case_bool_decide as HL; wp_if.
  - wp_bind (!ᵃᶜ _)%E. wp_apply (cell_load_spec with "[$CH $Pi]"). iIntros (w V') "[_ Pi]".
    by iApply ("IH" with "Pi Post").
  - wp_op. wp_op. wp_let. wp_bind (CAS _ _ _ _ _ _)%E.
    wp_apply (cell_kill_cas_spec with "[$CH $Pi]"); [done|].
    iIntros ([]) "R"; wp_if.
    + iDestruct "R" as "(%Hd & T & FR)".
      iAssert (⌜¬ (REF ≤ w0 + DEAD - REF)⌝ -∗ FreeRight c)%I with "[FR]" as "FR".
      { iIntros (Hlt). iRevert "FR". rewrite bool_decide_true; [|lia]. by iIntros "FR". }
      wp_op. case_bool_decide as Hd'; wp_if.
      * by iApply "Post".
      * (* no entry is left: the killer frees the cell (entanglement-suspects.c:208-209) *)
        wp_apply (free_cell_spec with "(FR [//])"). iIntros "_". by iApply "Post".
    + iDestruct "R" as (V') "Pi".
      wp_bind (!ᵃᶜ _)%E. wp_apply (cell_load_spec with "[$CH $Pi]"). iIntros (w V'') "[_ Pi]".
      by iApply ("IH" with "Pi Post").
Qed.

(** HM_freeChunkWithInfo with the whole chunk ([ChunkAlive ch χ 1]: every adder has
    given its part back, A1).  The chunk is freed after every access to it, in ORC11's
    sense: the deallocation is not stuck.  Here the cell may be freed too (by the killer
    when no entry is left, or later by the leaser that drops the last reference). *)
Lemma free_chunk_spec ch χ tid :
  {{{ ChunkAlive ch χ 1 ∗ ⎡ † ch … 2 ⎤ }}} free_chunk [ #ch ] @ tid; ⊤ {{{ RET #☠; True }}}.
Proof using All.
  iIntros (Φ) "[(Ha & Tf & Th & #[If Ih] & _ & _) H†] Post".
  iMod (view_inv_dealloc (cn_vf χ) (fieldN ch) (FieldInv ch χ) ⊤ with "[Tf]") as "FI";
    [solve_ndisj|by iSplit|].
  wp_lam. wp_bind (!ᵃᶜ _)%E.
  iDestruct "FI" as (ζ t0 tm) "(At & %HF & FS)". destruct HF as [INT VALS].
  iDestruct (AtomicPtsTo_AtomicSeen with "At") as "#Sζ".
  iDestruct (AtomicSeen_non_empty with "Sζ") as %Hne.
  have [[vt Vt] Htm] : is_Some (ζ !! tm).
  { apply map_choose in Hne as [t [x Hx]].
    have : (t0 ≤ t ∧ t ≤ tm)%positive by apply INT; eexists.
    intros. apply INT. lia. }
  wp_apply (read_latest with "At"); [done..|]. iIntros "[At #sVt]".
  (* the state of the field decides where the cell's half of the header's tokens is *)
  iDestruct "FS" as "[[%Hall Hh]|FS]".
  - (* no cell: the half is in the field *)
    have Hv0 : vt = #0 by eapply Hall.
    subst vt. wp_op. wp_if. wp_seq.
    iDestruct (monPred_objectively_elim with "Hh") as "Hh".
    iCombine "Th Hh" as "Th".
    iMod (view_inv_dealloc (cn_vh χ) (hdrN ch) (HdrInv ch χ) ⊤ with "[Th]") as "HI";
      [solve_ndisj|by iSplit|].
    iDestruct "HI" as (ζh) "[>Ah _]".
    iApply wp_hist_inv; [done|]. iIntros "#HINV".
    iMod (AtomicPtsTo_to_na with "HINV At") as (tx vx) "[Hf _]"; [solve_ndisj|].
    iMod (AtomicPtsTo_to_na with "HINV Ah") as (ty vy) "[Hh _]"; [solve_ndisj|].
    iAssert (ch ↦∗ [vx; vy])%I with "[Hf Hh]" as "Hch".
    { rewrite own_loc_na_vec_cons own_loc_na_vec_singleton. iFrame. }
    wp_free; [done|]. by iApply "Post".
  - (* a cell: kill it *)
    iDestruct "FS" as (c κ Vc) "[%Hc CH]". destruct Hc as [Hc Hold].
    rewrite Hc in Htm. injection Htm as <- <-.
    iDestruct (view_at_elim with "sVt CH") as "#CH'".
    wp_op. wp_if. wp_lam. wp_bind (!ᵃᶜ _)%E.
    wp_apply (read_latest with "At"); [done|exact Hc|]. iIntros "[At _]".
    wp_let. wp_op. wp_if. wp_bind (!ᵃᶜ _)%E.
    (* the killer's permit, against all of [cn_a], for its loads and its CAS *)
    iMod (permit_take _ _ _ (Some 1%Qp) ∅ with "[] CH' Ha") as (i) "Pi"; [done| |].
    { iApply monPred_in_bot. }
    wp_apply (cell_load_spec with "[$CH' $Pi]"). iIntros (w V1) "[_ Pi]".
    wp_bind (dying_loop _).
    wp_apply (dying_loop_spec with "[$CH' $Pi]"). iIntros "Hh".
    wp_seq.
    (* the release store of NULL into the field, which the thread owns *)
    iDestruct (AtomicPtsTo_AtomicSeen with "At") as "#Sf".
    iDestruct (view_at_intro with "At") as (V0) "[#sV0 At]".
    wp_apply (AtomicSeen_concurrent_write _ _ _ _ AcqRel tid ∅ V0 V0 #0
                with "[$Sf $At $sV0]"); [done|solve_ndisj|].
    iIntros (t' V' V'') "(%F & #sV'' & _ & At)".
    destruct F as (_ & _ & LeV & _).
    iDestruct (view_at_elim with "sV'' [At]") as "At".
    { iApply (view_at_mono_2 with "At"). solve_lat. }
    wp_seq.
    iCombine "Th Hh" as "Th".
    iMod (view_inv_dealloc (cn_vh χ) (hdrN ch) (HdrInv ch χ) ⊤ with "[Th]") as "HI";
      [solve_ndisj|by iSplit|].
    iDestruct "HI" as (ζh) "[>Ah _]".
    iApply wp_hist_inv; [done|]. iIntros "#HINV".
    iMod (AtomicPtsTo_to_na with "HINV At") as (tx vx) "[Hf _]"; [solve_ndisj|].
    iMod (AtomicPtsTo_to_na with "HINV Ah") as (ty vy) "[Hh _]"; [solve_ndisj|].
    iAssert (ch ↦∗ [vx; vy])%I with "[Hf Hh]" as "Hch".
    { rewrite own_loc_na_vec_cons own_loc_na_vec_singleton. iFrame. }
    wp_free; [done|]. by iApply "Post".
Qed.

(** What the killer's wait relies on (Wait.v): while it waits, the killer holds all of
    [cn_a] (from [ChunkAlive ch χ 1]), so no other thread holds a part of the chunk: none
    can add an entry ([new_entry_spec], [es_add_spec] need a part) or take an adder's
    permit.  So, while the cell is alive, the only RMWs of the word by other threads are
    leases' adds and releases. *)
Lemma killer_excludes_adders ch χ q :
  ⎡ own (cn_a χ) 1%Qp ⎤ -∗ ChunkAlive ch χ q -∗ False.
Proof. iIntros "Ha (Ha' & _)". iApply (frac_full_excl with "Ha Ha'"). Qed.

End spec.
