(** * The scheduler's join as message passing, and a fork-join client (A1, the hand-off).

    The join in the C and SML (fork branch cc-suspects-weakcells a10b92dc1, and main):
    a fork makes [incounter = ref 2] (basis-library/schedulers/spork/Scheduler.sml:690);
    each side, when it is done, writes what it hands over with plain stores (the right
    side: [rightSideThreadSlot := SOME t; rightSideResult := SOME gr], :711-712; its
    heap, with its suspect lists, is in [t]) and then decrements the counter,
    [decrementHitsZero] = [faa (x, ~1) = 1] (:156-157), which is MLton's
    [Parallel_fetchAndAdd64], a [__sync_fetch_and_add] (runtime/gc/parallel.c:172-174,
    a full barrier: seq_cst, so release and acquire).  The side that reads 1 is the
    second: it goes on with the join (the left side at :814 and :829-835, reading
    [rightSideThread] and [rightSideResult] with plain loads and calling
    [HH.joinIntoParent], which merges the right side's heap and its suspect lists into
    the parent's; or the right side at :714, which switches to the left thread on its own
    processor).  The first returns to the scheduler.  So whatever either side did before
    its decrement happens before whatever the second does after its own: a release
    sequence on [incounter], read by an acquire RMW.  The fast path ([popDiscard], :792:
    the right side was not stolen and runs in the same thread) needs no synchronization.

    The model: [join_arrive] is the decrement and the test.  [join_arrive_spec]: each
    side gives its resources [P1] or [P2] (any vProp: here a part of the chunk and the
    entries it made, which are view-dependent) to the counter at its RMW; the second gets
    both, at its own view.  That is what the specifications of SpecR.v require of the
    thread that uses an entry made by another thread ([Entry] carries seen-histories) and
    of the thread that frees a chunk ([ChunkAlive ch χ 1], every adder's part back): the
    hand-off of entries and the return of the adders' parts at the join are the
    precondition "the entry or the part came through a synchronization".

    The client [join_client]: the parent makes a chunk and forks a child, lending it half
    of the chunk (a stolen task can reach the parent's objects; a write barrier or an
    entangled read adds a suspect for one of them, A1).  Both add a suspect on the
    chunk's object at the same time (the install race of [cell_of] included), each keeps
    its entry in its own list (a slot), and both arrive at the join.  The second to
    arrive uses both entries (the clear at the join, [doClearSuspects]) and frees the
    chunk (a later collection).  [join_client_safe]: ORC11 safety for every interleaving;
    the cells may be freed (CodeR). *)

From iris.algebra Require Import frac gset.
From iris.bi Require Import fractional.
From iris.proofmode Require Import proofmode.
From iris.program_logic Require Import adequacy.
From iris.bi.lib Require Import atomic.
From gpfsl.base_logic Require Import adequacy.
From gpfsl.logic Require Import proofmode lifting atomics invariants view_invariants logatom
  atomic_cmra.
From WC Require Import SpecR.

Require Import iris.prelude.options.

(** [decrementHitsZero x] (Scheduler.sml:156-157). *)
Definition join_arrive : val := λ: ["j"], FAAʳᵃ("j", #(-1)) = #1.

Definition joinN : namespace := nroot .@ "join".

Section join.
Context `{!noprolG Σ, !atomicG Σ, !view_invG Σ, !wcG Σ}.
Local Notation vProp := (vProp Σ).

(** The state of the counter: nobody arrived (2); one side arrived and left its
    resources at the view of its message (1); both arrived (0).  [γ1], [γ2]: each side's
    token, held by the side until it arrives. *)
Definition JoinState (γ1 γ2 : gname) (P1 P2 : vProp) (n : Z) (Vm : view) : vProp :=
  (⌜n = 2⌝
   ∨ (⌜n = 1⌝ ∗ ((⎡ own γ1 1%Qp ⎤ ∗ @{Vm} P1) ∨ (⎡ own γ2 1%Qp ⎤ ∗ @{Vm} P2)))
   ∨ (⌜n = 0⌝ ∗ ⎡ own γ1 1%Qp ⎤ ∗ ⎡ own γ2 1%Qp ⎤))%I.

Definition JoinInv (j : loc) (γ γ1 γ2 : gname) (P1 P2 : vProp) : vProp :=
  (∃ ζ t0 tm (Vb Vm : view) (n : Z),
    @{Vb} j at↦{γ} ζ ∗ ⌜interval ζ t0 tm ∧ int_only_hist ζ ∧ ζ !! tm = Some (#n, Vm)⌝ ∗
    JoinState γ1 γ2 P1 P2 n Vm)%I.

Definition JoinHandle (j : loc) (γ γ1 γ2 : gname) (P1 P2 : vProp) : vProp :=
  (inv joinN (JoinInv j γ γ1 γ2 P1 P2) ∗ ∃ ζ, j sn⊒{γ} ζ)%I.

Global Instance JoinHandle_persistent j γ γ1 γ2 P1 P2 :
  Persistent (JoinHandle j γ γ1 γ2 P1 P2) := _.

Lemma own_frac_excl γ : (⎡ own γ 1%Qp ⎤ : vProp) -∗ ⎡ own γ 1%Qp ⎤ -∗ False.
Proof. iIntros "A B". iCombine "A B" gives %Hv. by apply exclusive_l in Hv; [|apply _]. Qed.

(** The ghost step at a side's decrement: the RMW reads the newest message, of value
    [n] and view [Vm], and writes [n - 1] at view [Vw]. *)
Lemma join_commit γ1 γ2 P1 P2 (side : bool) (n : Z) Vm Vw :
  Vm ⊑ Vw →
  JoinState γ1 γ2 P1 P2 n Vm -∗
  @{Vw} (⎡ own (if side then γ1 else γ2) 1%Qp ⎤ ∗ (if side then P1 else P2)) -∗
  JoinState γ1 γ2 P1 P2 (n - 1) Vw ∗ @{Vw} (if bool_decide (n = 1) then P1 ∗ P2 else True).
Proof.
  iIntros (LeV) "ST [T P]". rewrite view_at_objective_iff.
  iDestruct "ST" as "[->|[[-> ST]|(-> & T1 & T2)]]".
  - (* the first to arrive leaves its resources *)
    rewrite bool_decide_false; [|lia]. iSplitL; [|by rewrite view_at_objective_iff].
    iRight. iLeft. iSplit; [done|]. destruct side; [iLeft|iRight]; iFrame.
  - (* the second takes the first's *)
    rewrite bool_decide_true //.
    iDestruct "ST" as "[[T1 P1]|[T2 P2]]"; destruct side.
    + iDestruct (own_frac_excl with "T T1") as %[].
    + iSplitL "T T1".
      { iRight. iRight. iSplit; [done|]. iFrame. }
      rewrite view_at_sep. iFrame "P". by iApply (view_at_mono_2 with "P1").
    + iSplitL "T T2".
      { iRight. iRight. iSplit; [done|]. iFrame. }
      rewrite view_at_sep. iFrame "P". by iApply (view_at_mono_2 with "P2").
    + iDestruct (own_frac_excl with "T T2") as %[].
  - destruct side.
    + iDestruct (own_frac_excl with "T T1") as %[].
    + iDestruct (own_frac_excl with "T T2") as %[].
Qed.

(** The decrement: a side gives its token and its resources; the second side to arrive
    gets both sides' resources. *)
Lemma join_arrive_spec j γ γ1 γ2 P1 P2 (side : bool) tid :
  {{{ JoinHandle j γ γ1 γ2 P1 P2 ∗ ⎡ own (if side then γ1 else γ2) 1%Qp ⎤ ∗
      (if side then P1 else P2) }}}
    join_arrive [ #j ] @ tid; ⊤
  {{{ (b : bool), RET #b; if b then P1 ∗ P2 else True }}}.
Proof.
  iIntros (Φ) "(#[I Sj] & T & P) Post". iDestruct "Sj" as (ζs) "Sj".
  wp_lam. wp_bind (FAAʳᵃ(_, _))%E.
  iCombine "T P" as "R".
  iDestruct (view_at_intro with "R") as (V) "[#sV R]".
  awp_apply (AtomicSeen_CON_FAA j γ ζs AcqRel AcqRel (-1) tid ∅ V with "sV Sj []");
    [done|done|first [done|by case_decide|iPureIntro; done]|].
  iInv "I" as (ζ t0 tm Vb Vm n) "(>At & >%HI & ST)".
  destruct HI as (INT & INTO & Htm).
  iAssert (⊔{Vb} j at↦{γ} ζ ∗ ⌜int_only_hist ζ⌝)%I with "[At]" as "P".
  { iSplit; [by iApply view_at_to_view_join|done]. }
  iAaccIntro with "P".
  { iIntros "[At _]". iModIntro.
    iDestruct (view_join_to_view_at with "At") as (Vb') "[_ At]".
    iSplitR "R Post"; [|by iFrame].
    iNext. iExists ζ, t0, tm, (Vb ⊔ Vb'), Vm, n. iFrame. by iPureIntro. }
  iIntros (tr vr Vr Vw V'' ζ'' ζn) "(_ & At & #sV'' & _ & %LeVw & %F)".
  cbv zeta in F.
  destruct F as (INTn & [SUB1 SUB2] & Htr & _ & LeV & Hfresh & -> & _ & LeVrw & _ & _ & _ & EqVw).
  have EqV : Vw = V''. { revert EqVw. repeat case_decide; naive_solver. }
  subst Vw.
  have Htr' : ζ !! tr = Some (#vr, Vr) by eapply rmw_read_in.
  have Et : tr = tm := interval_rmw _ _ _ _ _ INT Htr' Hfresh. subst tr.
  rewrite Htm in Htr'. injection Htr' as Hvr <-. subst vr.
  have Htm' : is_Some (ζ !! tm) by eexists.
  iDestruct (view_at_mono_2 _ V'' with "R") as "R"; [done|].
  iAssert (▷ (JoinState γ1 γ2 P1 P2 (n - 1) V'' ∗
              @{V''} (if bool_decide (n = 1) then P1 ∗ P2 else True)))%I
    with "[ST R]" as "[ST Q]".
  { iNext. by iApply (join_commit with "ST R"). }
  iModIntro.
  iDestruct (view_join_to_view_at with "At") as (Vb') "[_ At]".
  iSplitR "Q Post".
  - iNext. iExists _, t0, (tm + 1)%positive, (Vb ⊔ Vb'), V'', (n - 1). iFrame.
    iPureIntro. split; [by apply interval_insert|]. split; [done|].
    rewrite lookup_insert_eq. do 3 f_equal; lia.
  - iIntros "_". wp_op. iDestruct (view_at_elim with "sV'' Q") as "Q".
    iApply "Post". by case_bool_decide; simplify_eq.
Qed.

(** A new join counter, [incounter = ref 2] (Scheduler.sml:690). *)
Lemma join_alloc (j : loc) P1 P2 :
  j ↦ #2 ={⊤}=∗ ∃ γ γ1 γ2, JoinHandle j γ γ1 γ2 P1 P2 ∗ ⎡ own γ1 1%Qp ⎤ ∗ ⎡ own γ2 1%Qp ⎤.
Proof.
  iIntros "Hj".
  iMod (AtomicPtsTo_CON_from_na with "Hj") as (γ t V) "(_ & #Sj & Aj)".
  iDestruct (view_at_intro with "Aj") as (Vb) "[_ Aj]".
  iMod (own_alloc 1%Qp) as (γ1) "T1"; [done|].
  iMod (own_alloc 1%Qp) as (γ2) "T2"; [done|].
  iMod (inv_alloc joinN _ (JoinInv j γ γ1 γ2 P1 P2) with "[Aj]") as "#I".
  { iNext. iExists _, t, t, Vb, V, 2. iFrame "Aj". iSplit; [|by iLeft].
    iPureIntro. split; [apply interval_singleton|]. split; [|by rewrite lookup_singleton_eq].
    intros t' w Hw. apply fmap_Some in Hw as [[??] [Hw ->]].
    apply lookup_singleton_Some in Hw as [_ Hw]. inversion Hw. by eexists. }
  iModIntro. iExists γ, γ1, γ2. iFrame "T1 T2". iSplit; [done|]. by iExists _.
Qed.
End join.

(** ** The fork-join client *)

(** The joined thread's use of an entry kept in a list (a slot): the clear at the join. *)
Definition use_slot : val :=
  λ: ["ch"; "slot"],
    let: "c" := !"slot" in
    if: "c" = #0 then #☠ else (use_entry ["ch"; "c"] ;; #☠).

(** What the second side to arrive does: clear both lists, and (later, as a collection
    would) free the chunk. *)
Definition join_continue : val :=
  λ: ["ch"; "s0"; "s1"],
    use_slot ["ch"; "s0"] ;; use_slot ["ch"; "s1"] ;; free_chunk ["ch"].

(** One side: add a suspect on the chunk's object, keep the entry in its list, arrive. *)
Definition join_side : val :=
  λ: ["ch"; "j"; "mine"; "s0"; "s1"],
    let: "c" := es_add ["ch"] in
    "mine" <- "c" ;;
    if: join_arrive ["j"] then join_continue ["ch"; "s0"; "s1"] else #☠.

Definition join_client : expr :=
  let: "ch" := new_chunk [] in
  let: "j" := Alloc #1 in
  "j" <- #2 ;;
  let: "s0" := Alloc #1 in
  "s0" <- #0 ;;
  let: "s1" := Alloc #1 in
  "s1" <- #0 ;;
  Fork (join_side ["ch"; "j"; "s1"; "s0"; "s1"]) ;;
  join_side ["ch"; "j"; "s0"; "s0"; "s1"].

Section client.
Context `{!noprolG Σ, !atomicG Σ, !view_invG Σ, !wcG Σ}.
Context (γP : gname).
Local Notation vProp := (vProp Σ).
Local Notation ProcTok := (ProcTok 2 γP).
Local Notation ChunkAlive := (ChunkAlive 2 γP).
Local Notation Entry := (Entry 2 γP).

(** A list with at most one entry, of the chunk [ch]. *)
Definition Slot (ch : loc) χ (s : loc) : vProp :=
  (∃ v, s ↦ v ∗ (⌜v = #0⌝ ∨ ∃ (c : loc) κ, ⌜v = #c⌝ ∗ Entry ch χ c κ))%I.

Lemma use_slot_spec ch χ s p tid :
  {{{ Slot ch χ s ∗ ProcTok p }}} use_slot [ #ch; #s ] @ tid; ⊤ {{{ RET #☠; ProcTok p }}}.
Proof.
  iIntros (Φ) "[(%v & Hs & En) Pt] Post". wp_lam. wp_read. wp_let.
  iDestruct "En" as "[->|(%c & %κ & -> & En)]".
  - wp_op. wp_if. by iApply "Post".
  - wp_op. wp_if. wp_apply (use_entry_spec 2 γP with "[$En $Pt]").
    iIntros (z) "[Pt _]". wp_seq. by iApply "Post".
Qed.

Lemma join_continue_spec ch χ s0 s1 p tid :
  {{{ ChunkAlive ch χ 1 ∗ ⎡ † ch … 2 ⎤ ∗ Slot ch χ s0 ∗ Slot ch χ s1 ∗ ProcTok p }}}
    join_continue [ #ch; #s0; #s1 ] @ tid; ⊤ {{{ RET #☠; True }}}.
Proof.
  iIntros (Φ) "(CA & H† & S0 & S1 & Pt) Post". wp_lam.
  wp_apply (use_slot_spec with "[$S0 $Pt]"). iIntros "Pt". wp_seq.
  wp_apply (use_slot_spec with "[$S1 $Pt]"). iIntros "Pt". wp_seq.
  wp_apply (free_chunk_spec 2 ltac:(lia) γP with "[$CA $H†]"). done.
Qed.

(** What each side hands over at the join: its half of the chunk and its list; the
    parent also the right to free the chunk's memory. *)
Definition P_parent ch χ s0 : vProp := (ChunkAlive ch χ (1/2) ∗ ⎡ † ch … 2 ⎤ ∗ Slot ch χ s0)%I.
Definition P_child ch χ s1 : vProp := (ChunkAlive ch χ (1/2) ∗ Slot ch χ s1)%I.

Lemma join_side_spec ch χ j γ γ1 γ2 s0 s1 (side : bool) (mine : loc) p tid :
  mine = (if side then s0 else s1) →
  {{{ JoinHandle j γ γ1 γ2 (P_parent ch χ s0) (P_child ch χ s1) ∗
      ⎡ own (if side then γ1 else γ2) 1%Qp ⎤ ∗ ChunkAlive ch χ (1/2) ∗
      (if side then ⎡ † ch … 2 ⎤ ∗ s0 ↦ #0 else s1 ↦ #0) ∗ ProcTok p }}}
    join_side [ #ch; #j; #mine; #s0; #s1 ] @ tid; ⊤
  {{{ RET #☠; True }}}.
Proof.
  intros ->. iIntros (Φ) "(#JH & T & CA & Mine & Pt) Post". wp_lam.
  wp_apply (es_add_spec 2 γP with "CA"). iIntros (v) "[CA En]". wp_let.
  destruct side; iSimpl in "Mine"; iSimpl.
  - iDestruct "Mine" as "[H† Hs]". wp_write.
    wp_apply (join_arrive_spec _ _ _ _ _ _ true with "[$JH $T CA H† Hs En]").
    { iSimpl. rewrite /P_parent /Slot. iFrame. }
    iIntros ([]) "H"; wp_if; [|by iApply "Post"].
    iDestruct "H" as "((CA0 & H† & S0) & (CA1 & S1))".
    iAssert (ChunkAlive ch χ (1/2 + 1/2)) with "[CA0 CA1]" as "CA".
    { rewrite (ChunkAlive_fractional 2 γP ch χ (1/2)%Qp (1/2)%Qp). iFrame "CA0 CA1". }
    iEval (rewrite Qp.half_half) in "CA".
    wp_apply (join_continue_spec with "[$CA $H† $S0 $S1 $Pt]"). done.
  - wp_write.
    wp_apply (join_arrive_spec _ _ _ _ _ _ false with "[$JH $T CA Mine En]").
    { iSimpl. rewrite /P_child /Slot. iFrame. }
    iIntros ([]) "H"; wp_if; [|by iApply "Post"].
    iDestruct "H" as "((CA0 & H† & S0) & (CA1 & S1))".
    iAssert (ChunkAlive ch χ (1/2 + 1/2)) with "[CA0 CA1]" as "CA".
    { rewrite (ChunkAlive_fractional 2 γP ch χ (1/2)%Qp (1/2)%Qp). iFrame "CA0 CA1". }
    iEval (rewrite Qp.half_half) in "CA".
    wp_apply (join_continue_spec with "[$CA $H† $S0 $S1 $Pt]"). done.
Qed.

End client.

Lemma join_client_wp `{!noprolG Σ, !atomicG Σ, !view_invG Σ, !wcG Σ} tid :
  ⊢ WP join_client @ tid; ⊤ {{ _, True }}.
Proof.
  iMod (own_alloc (GSet {[0%nat]} ⋅ GSet {[1%nat]})) as (γP) "[P0 P1]".
  { rewrite gset_disj_valid_op. set_solver. }
  iAssert (ProcTok 2 γP 0) with "[P0]" as "Pt0"; [iSplit; [iPureIntro; lia|done]|].
  iAssert (ProcTok 2 γP 1) with "[P1]" as "Pt1"; [iSplit; [iPureIntro; lia|done]|].
  rewrite /join_client.
  wp_apply (new_chunk_spec 2 γP with "[//]"). iIntros (ch χ) "[CA H†]". wp_let.
  wp_alloc j as "Mj" "Hj" "Fj". wp_let. rewrite own_loc_na_vec_singleton. wp_write.
  wp_alloc s0 as "M0" "Hs0" "F0". wp_let. rewrite own_loc_na_vec_singleton. wp_write.
  wp_alloc s1 as "M1" "Hs1" "F1". wp_let. rewrite own_loc_na_vec_singleton. wp_write.
  iMod (join_alloc j (P_parent γP ch χ s0) (P_child γP ch χ s1) with "Hj") as (γ γ1 γ2) "(#JH & T1 & T2)".
  iAssert (ChunkAlive 2 γP ch χ (1/2) ∗ ChunkAlive 2 γP ch χ (1/2))%I with "[CA]" as "[CA0 CA1]".
  { rewrite -(ChunkAlive_fractional 2 γP ch χ (1/2)%Qp (1/2)%Qp) Qp.half_half. iExact "CA". }
  wp_apply (wp_fork with "[T2 CA1 Hs1 Pt1]"); [done|..].
  { iIntros "!>" (tid').
    wp_apply (join_side_spec γP _ _ _ _ _ _ _ _ false s1 1 _ eq_refl with "[T2 CA1 Hs1 Pt1]").
    { iEval (cbv iota). iFrame "JH T2 CA1 Hs1 Pt1". }
    by iIntros. }
  iIntros "_". wp_seq.
  wp_apply (join_side_spec γP _ _ _ _ _ _ _ _ true s0 0 _ eq_refl with "[T1 CA0 H† Hs0 Pt0]").
  { iEval (cbv iota). iFrame "JH T1 CA0 H† Hs0 Pt0". }
  by iIntros.
Qed.

Definition joinΣ : gFunctors := #[noprolΣ; atomicΣ; view_invΣ; wcΣ].

Theorem join_client_safe :
  adequate NotStuck (join_client at init_tview) (mkGB ∅ ∅ ∅) (λ _ _, True).
Proof.
  apply (noprol_adequacy' joinΣ join_client (λ _, True)). intros ? tid. iIntros "_".
  iApply wp_mono; [|iApply join_client_wp]. done.
Qed.
