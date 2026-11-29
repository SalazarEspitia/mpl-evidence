(** * The ghost state, the invariants and the arithmetic of the cell word, for the model
    in which published cells are freed (CodeR.v).  A copy of Defs.v with the changes
    below; everything else is as in Defs.v.

    What changes: the cell's invariant can be in a third state, *freed*, in which it no
    longer holds the cell word's points-to (the thread that brought the word to "dead, no
    lease, no reference" took it out, with the right to free, [FreeRight]).  To make that
    possible every access to the cell word is made under a *permit* ([Permit]): a thread
    takes one from the cell's invariant before its first access (a read, a failed CAS, or
    the read of a CAS loop) and gives it back at its successful read-modify-write.  The
    permit's ghost fragment records the thread's view at its last access, and the
    invariant keeps the points-to at a view below the newest message's view joined with
    the views of the permits that are out ([joinm]).  So when no permit is out, a thread
    that has read the newest message has seen every access ever made to the word, which
    is what ORC11's race detector requires of a free.  A permit is taken against a
    *deposit* ([Dep]) that stays in the invariant while the permit is out: an entry's
    reference (a leaser or releaser) or a part of the chunk's token [cn_a] (an adder, or
    the killer with all of it).  Both are incompatible with the freed state, so a thread
    that holds a permit knows the cell is not freed, and the thread that frees knows that
    no permit is out.

    One chunk [ch] has (names in [chunk_names]):
    - the field [suspectCell] at [ch], an atomic location whose content lives in the view
      invariant [cn_vf] ([FieldInv]);
    - the object's header at [ch >> 1], an atomic location whose content lives in the view
      invariant [cn_vh] ([HdrInv]);
    - a fractional token [cn_a]: whoever holds a part of it holds the chunk (the owner, or
      a thread to which the owner lent the chunk: an adder, as A1 says).

    The chunk's memory is freed only with every token of both view invariants (that is
    what makes the free happen after every access, in ORC11's sense).  Half of [cn_vh]'s
    tokens go with [cn_a] ([ChunkAlive]); the other half is the cell's: it sits in the
    field while no cell is installed, then in the cell's invariant, which lends parts of
    it to the leases and gives all of it back to the killer.

    A cell [c] has (names in [cell_names]) its atomic location's name, the count of its
    entries [cl_R], the set of processors holding a lease [cl_L], and the ledger of the
    parts of the half lent to leases [cl_Q]; and here also the map of permits [cl_P]. *)

From iris.algebra Require Import auth frac dfrac numbers gset.
From iris.bi Require Import fractional.
From iris.proofmode Require Import proofmode.
From iris.base_logic.lib Require Export ghost_map.
From gpfsl.logic Require Import proofmode lifting atomics invariants view_invariants.
From gpfsl.logic Require Export atomic_exchange.
From WC Require Export CodeR.

Require Import iris.prelude.options.

Class wcG Σ := WcG {
  wc_fracG :: inG Σ fracR;
  wc_natG :: inG Σ (authR natUR);
  wc_setG :: inG Σ (authR (gset_disjUR nat));
  wc_lendG :: inG Σ (authR (optionUR (prodR fracR positiveR)));
  wc_procG :: inG Σ (gset_disjR nat);
  wc_dfracG :: inG Σ dfracR;
  wc_permitG :: ghost_mapG Σ nat (view * option Qp);
}.
Definition wcΣ : gFunctors :=
  #[GFunctor fracR; GFunctor (authR natUR); GFunctor (authR (gset_disjUR nat));
    GFunctor (authR (optionUR (prodR fracR positiveR))); GFunctor (gset_disjR nat);
    GFunctor dfracR; ghost_mapΣ nat (view * option Qp)].
Global Instance subG_wcΣ {Σ} : subG wcΣ Σ → wcG Σ.
Proof. solve_inG. Qed.

(** ** The cell word *)
Definition enc (d : bool) (L R : nat) : Z :=
  (if d then 1 else 0) + 2 * Z.of_nat L + REF * Z.of_nat R.

Section arith.
Implicit Types (d : bool) (L R : nat).
Local Ltac unf := rewrite /enc /REF /LEASE /DEAD.

Lemma enc_mod2 d L R : enc d L R `mod` 2 = if d then 1 else 0.
Proof. unf. destruct d; Z.div_mod_to_equations; lia. Qed.
Lemma enc_dead d L R : (enc d L R `mod` 2 = 1) ↔ d = true.
Proof. rewrite enc_mod2. destruct d; naive_solver. Qed.
Lemma enc_leased d L R : (Z.of_nat L < 2^23) → (2 ≤ enc d L R `mod` REF ↔ (1 ≤ L)%nat).
Proof. unf. intros. destruct d; Z.div_mod_to_equations; lia. Qed.
Lemma enc_empty d L R : enc d L R ≤ 1 ↔ (L = 0 ∧ R = 0)%nat.
Proof. unf. destruct d; lia. Qed.
Lemma enc_refs d L R : (Z.of_nat L < 2^23) → (REF ≤ enc d L R ↔ (1 ≤ R)%nat).
Proof. unf. intros. destruct d; lia. Qed.
Lemma enc_add_ref d L R : enc d L R + REF = enc d L (S R).
Proof. unf. lia. Qed.
Lemma enc_add_lease d L R : enc d L R + LEASE = enc d (S L) R.
Proof. unf. lia. Qed.
Lemma enc_sub_lease d L R : enc d (S L) R + - LEASE = enc d L R.
Proof. unf. lia. Qed.
Lemma enc_sub_lease_ref d L R : enc d (S L) (S R) + - (LEASE + REF) = enc d L R.
Proof. unf. lia. Qed.
Lemma enc_sub_ref d L R : enc d L (S R) + - REF = enc d L R.
Proof. unf. lia. Qed.
Lemma enc_kill R : enc false 0 (S R) + DEAD - REF = enc true 0 R.
Proof. unf. lia. Qed.
Lemma enc_nonneg d L R : 0 ≤ enc d L R.
Proof. unf. destruct d; lia. Qed.
Lemma enc_one d L R : enc d L R = 1 ↔ (d = true ∧ L = 0 ∧ R = 0)%nat.
Proof. unf. destruct d; split; try lia; naive_solver. Qed.
End arith.

(** The word of a cell in state (dead, lease set, entries). *)
Definition wenc (d : bool) (S : gset nat) (E : nat) : Z :=
  enc d (size S) (E + if d then 0 else 1)%nat.

Lemma wenc_ge1 d S E : 1 ≤ wenc d S E.
Proof. rewrite /wenc /enc /REF. destruct d; lia. Qed.
Lemma wenc_one d S E : wenc d S E = 1 ↔ (d = true ∧ S = ∅ ∧ E = 0)%nat.
Proof.
  rewrite /wenc enc_one size_empty_iff. destruct d; [|naive_solver lia].
  rewrite Nat.add_0_r. naive_solver.
Qed.

(** ** The views of the permits that are out *)
Definition permit_map := gmap nat (view * option Qp).
Definition joinm (m : permit_map) : view := map_fold (λ _ x V, x.1 ⊔ V) ∅ m.

Lemma view_empty_le (V : view) : (∅ : view) ⊑ V.
Proof. apply gmap_bottom. Qed.
Lemma view_join_empty_r (V : view) : V ⊔ ∅ = V.
Proof. apply lat_join_bottom_rightid_L. Qed.

Lemma joinm_empty : joinm ∅ = ∅.
Proof. by rewrite /joinm map_fold_empty. Qed.
Lemma joinm_insert m i x : m !! i = None → joinm (<[i:=x]> m) = x.1 ⊔ joinm m.
Proof.
  intros Hi. rewrite /joinm.
  rewrite (map_fold_insert_L (λ (_ : nat) (x : view * option Qp) (V : view), x.1 ⊔ V));
    [done| |done].
  intros ?? z1 z2 y _ _ _. by rewrite !(assoc_L (⊔)) (comm_L (⊔) z1.1).
Qed.
Lemma joinm_delete m i x : m !! i = Some x → joinm m = x.1 ⊔ joinm (delete i m).
Proof.
  intros Hi. rewrite -{1}(insert_delete_id m i x Hi) joinm_insert //.
  by rewrite lookup_delete_eq.
Qed.
Lemma joinm_lookup m i x : m !! i = Some x → x.1 ⊑ joinm m.
Proof. intros Hi. rewrite (joinm_delete m i x Hi). solve_lat. Qed.
Lemma joinm_insert_fresh_le m i x : m !! i = None → joinm m ⊑ joinm (<[i:=x]> m).
Proof. intros Hi. rewrite joinm_insert //. solve_lat. Qed.
Lemma joinm_update m i x y : m !! i = Some x → x.1 ⊑ y.1 →
  joinm m ⊑ joinm (<[i:=y]> m).
Proof.
  intros Hi Le. rewrite (joinm_delete m i x Hi) -insert_delete_eq joinm_insert;
    [|by rewrite lookup_delete_eq]. solve_lat.
Qed.
Lemma joinm_insert_eq m i y : joinm (<[i:=y]> m) = y.1 ⊔ joinm (delete i m).
Proof. rewrite -insert_delete_eq joinm_insert //. by rewrite lookup_delete_eq. Qed.

(** ** Histories *)
(** The messages of a location written only by read-modify-writes (after its first
    one) have consecutive timestamps: a successful RMW reads the newest message. *)
Definition interval (ζ : absHist) (t0 tm : time) : Prop :=
  ∀ t, is_Some (ζ !! t) ↔ (t0 ≤ t ∧ t ≤ tm)%positive.

Lemma interval_singleton t x : interval {[t := x]} t t.
Proof.
  intros t'. rewrite lookup_singleton_is_Some. split; [intros ->; lia|]. lia.
Qed.

Lemma interval_rmw ζ t0 tm tr x :
  interval ζ t0 tm → ζ !! tr = Some x → ζ !! (tr + 1)%positive = None → tr = tm.
Proof.
  intros INT Htr Hn.
  assert (t0 ≤ tr ∧ tr ≤ tm)%positive as [??] by (apply INT; by eexists).
  destruct (decide (tr = tm)); [done|].
  exfalso. assert (is_Some (ζ !! (tr + 1)%positive)) as [? Hs].
  { apply INT. lia. }
  by rewrite Hs in Hn.
Qed.

Lemma interval_insert ζ t0 tm x :
  interval ζ t0 tm → is_Some (ζ !! tm) →
  interval (<[(tm + 1)%positive := x]> ζ) t0 (tm + 1)%positive.
Proof.
  intros INT Htm. assert (t0 ≤ tm)%positive by (apply INT in Htm; lia). intros t. destruct (decide (t = (tm + 1)%positive)) as [->|NE].
  - rewrite lookup_insert_eq. split; [lia|by eexists].
  - rewrite lookup_insert_ne; [|done]. rewrite INT. lia.
Qed.

Lemma interval_latest ζ t0 tm :
  interval ζ t0 tm → ∀ t, is_Some (ζ !! t) → (t ≤ tm)%positive.
Proof. intros INT t Ht. apply INT in Ht. lia. Qed.

(** In an RMW's postcondition the message read is in the history before the write. *)
Lemma rmw_read_in (ζ ζ'' ζn : absHist) tr x y :
  ζ'' ⊆ ζn → ζn = <[(tr + 1)%positive := y]> ζ → ζ'' !! tr = Some x → ζ !! tr = Some x.
Proof.
  intros SUB -> Hr. eapply lookup_weaken in Hr; [|exact SUB].
  assert ((tr + 1)%positive ≠ tr) as NE by lia.
  by rewrite lookup_insert_ne in Hr.
Qed.

(** The field's values: NULL or a location. *)
Definition field_vals (ζ : absHist) : Prop :=
  ∀ t v V, ζ !! t = Some (v, V) → v = #0 ∨ ∃ c : loc, v = #c.

Section defs.
Context `{!noprolG Σ, !atomicG Σ, !view_invG Σ, !wcG Σ}.
Context (NP : nat) (γP : gname).
Local Notation vProp := (vProp Σ).

Definition wcN : namespace := nroot .@ "weakcells".
Definition fieldN (ch : loc) := wcN .@ "field" .@ ch.
Definition hdrN (ch : loc) := wcN .@ "hdr" .@ ch.
Definition cellN (c : loc) := wcN .@ "cell" .@ c.

Record chunk_names := ChunkNames {
  cn_f : gname; cn_h : gname; cn_vf : view_inv_pool_name; cn_vh : view_inv_pool_name;
  cn_a : gname }.
Record cell_names := CellNames {
  cl_c : gname; cl_R : gname; cl_L : gname; cl_Q : gname; cl_D : gname; cl_P : gname }.
Global Instance chunk_names_inhabited : Inhabited chunk_names :=
  populate (ChunkNames inhabitant inhabitant inhabitant inhabitant inhabitant).
Global Instance cell_names_inhabited : Inhabited cell_names :=
  populate (CellNames inhabitant inhabitant inhabitant inhabitant inhabitant inhabitant).

(** "This thread runs on processor p" (p < NP): at most one lease per processor at a
    time, which keeps the lease count below 2^23 (the debug assertion at
    entanglement-suspects.c:118). *)
Definition ProcTok (p : nat) : vProp := (⌜(p < NP)%nat⌝ ∗ ⎡ own γP (GSet {[p]}) ⎤)%I.

Definition HdrInv (ch : loc) (χ : chunk_names) : vProp :=
  (∃ ζ, (ch >> 1) at↦{cn_h χ} ζ ∗ ⌜int_only_hist ζ⌝)%I.
Definition HdrSeen (ch : loc) (χ : chunk_names) : vProp :=
  (∃ ζ, (ch >> 1) sn⊒{cn_h χ} ζ)%I.

(** What the cell's invariant holds besides the word, by state.  Alive: the cell's half
    of the header's tokens, less what is lent to the [L] leases ([cl_Q] counts them).
    Dead: the chunk's whole [cn_a] (the killer gave it), and a duplicable witness that
    the cell is dead ([cl_D]: [DfracOwn 1] while alive, discarded once dead). *)
Definition cell_lent (χ : chunk_names) (κ : cell_names) (L : nat) (Vm : view) : vProp :=
  match L with
  | O => (⎡ own (cl_Q κ) (● None) ⎤ ∗ @{Vm} view_tok (cn_vh χ) (1/2))%I
  | S _ => (∃ q Q : Qp, ⌜(q + Q = 1/2)%Qp⌝ ∗
           ⎡ own (cl_Q κ) (● Some (Q, Pos.of_nat L)) ⎤ ∗ @{Vm} view_tok (cn_vh χ) q)%I
  end.
Definition cell_res (χ : chunk_names) (κ : cell_names) (d : bool) (L : nat) (Vm : view) : vProp :=
  if d then (⎡ own (cn_a χ) 1%Qp ⎤ ∗ ⎡ own (cl_Q κ) (● None) ⎤ ∗ ⎡ own (cl_D κ) DfracDiscarded ⎤)%I
  else (⎡ own (cl_D κ) (DfracOwn 1) ⎤ ∗ cell_lent χ κ L Vm)%I.

(** What a permit is taken against, kept in the invariant while the permit is out: an
    entry's reference ([None]), or a part [q] of the chunk's token [cn_a] ([Some q]). *)
Definition Dep (χ : chunk_names) (κ : cell_names) (k : option Qp) : vProp :=
  match k with
  | None => ⎡ own (cl_R κ) (◯ 1%nat) ⎤
  | Some q => ⎡ own (cn_a χ) q ⎤
  end%I.

(** The cell's invariant: the state (dead, lease set, entries), the permits that are
    out [m] with their deposits, and either the cell word (live: alive or dead) or
    nothing (freed: dead, no lease, no entry, no permit). *)
Definition CellInv (χ : chunk_names) (c : loc) (κ : cell_names) : vProp :=
  (∃ (d : bool) (S : gset nat) (E : nat) (m : permit_map),
    ⎡ own (cl_L κ) (● GSet S) ⎤ ∗ ([∗ set] p ∈ S, ProcTok p) ∗
    ⎡ own (cl_R κ) (● E) ⎤ ∗
    ⎡ ghost_map_auth (cl_P κ) (DfracOwn 1) m ⎤ ∗ ([∗ map] x ∈ m, Dep χ κ x.2) ∗
    ( (∃ ζ t0 tm (Vb Vm : view),
         @{Vb} c at↦{cl_c κ} ζ ∗ ⎡ † c … 1 ⎤ ∗
         ⌜interval ζ t0 tm ∧ int_only_hist ζ ∧ ζ !! tm = Some (#(wenc d S E), Vm)
           ∧ Vb ⊑ Vm ⊔ joinm m⌝ ∗
         cell_res χ κ d (size S) Vm)
    ∨ (⌜d = true ∧ S = ∅ ∧ E = 0%nat ∧ m = ∅⌝ ∗ cell_res χ κ true 0 ∅) ))%I.

Definition CellHandle (χ : chunk_names) (c : loc) (κ : cell_names) : vProp :=
  (inv (cellN c) (CellInv χ c κ) ∗ ∃ ζ, c sn⊒{cl_c κ} ζ)%I.

(** A permit [i] of the cell [κ], last used at view [V] (the holder has seen [V]), with
    deposit [k]. *)
Definition Permit (κ : cell_names) (i : nat) (V : view) (k : option Qp) : vProp :=
  (⎡ i ↪[cl_P κ] (V, k) ⎤ ∗ ⊒V)%I.

(** The right to free the cell [c]: its points-to at the holder's view, and its block. *)
Definition FreeRight (c : loc) : vProp := (∃ γ ζ, c at↦{γ} ζ ∗ ⎡ † c … 1 ⎤)%I.

(** The field: NULL with the cell's half of the header's tokens, or the installed
    cell, written by the newest message, with the cell's handle at that message's
    view (every older message is NULL). *)
Definition FieldInv (ch : loc) (χ : chunk_names) : vProp :=
  (∃ ζ t0 tm, ch at↦{cn_f χ} ζ ∗ ⌜interval ζ t0 tm ∧ field_vals ζ⌝ ∗
    ( (⌜∀ t v V, ζ !! t = Some (v, V) → v = #0⌝ ∗ <obj> view_tok (cn_vh χ) (1/2))
    ∨ (∃ (c : loc) κ (Vc : view), ⌜ζ !! tm = Some (#c, Vc)
                         ∧ ∀ t v V, (t < tm)%positive → ζ !! t = Some (v, V) → v = #0⌝ ∗
                       @{Vc} CellHandle χ c κ) ))%I.

Definition ChunkInv (ch : loc) (χ : chunk_names) : vProp :=
  (view_inv (cn_vf χ) (fieldN ch) (FieldInv ch χ) ∗
   view_inv (cn_vh χ) (hdrN ch) (HdrInv ch χ))%I.

(** A part [q] of the chunk: the owner holds all of it, an adder a part (A1). *)
Definition ChunkAlive (ch : loc) (χ : chunk_names) (q : Qp) : vProp :=
  (⎡ own (cn_a χ) q ⎤ ∗ view_tok (cn_vf χ) q ∗ view_tok (cn_vh χ) (q/2) ∗
   ChunkInv ch χ ∗ (∃ ζ, ch sn⊒{cn_f χ} ζ) ∗ HdrSeen ch χ)%I.

(** An entry [(ch, c)]: one reference on the cell [c] of the chunk [ch]. *)
Definition Entry (ch : loc) (χ : chunk_names) (c : loc) (κ : cell_names) : vProp :=
  (⎡ own (cl_R κ) (◯ 1%nat) ⎤ ∗ CellHandle χ c κ ∗ ChunkInv ch χ ∗ HdrSeen ch χ)%I.

(** A lease on the entry [(ch, c)], held by processor [p]: the entry, the processor's
    place in the lease set, and the part [q] of the header's tokens the cell lent. *)
Definition Lease (ch : loc) (χ : chunk_names) (c : loc) (κ : cell_names) (p : nat) : vProp :=
  (Entry ch χ c κ ∗ ⎡ own (cl_L κ) (◯ GSet {[p]}) ⎤ ∗
   ∃ q : Qp, ⎡ own (cl_Q κ) (◯ Some (q, 1%positive)) ⎤ ∗ view_tok (cn_vh χ) q)%I.

(** ** Instances *)
Global Instance ProcTok_objective p : Objective (ProcTok p) := _.
Global Instance ProcTok_timeless p : Timeless (ProcTok p) := _.
Global Instance cell_lent_objective χ κ L Vm : Objective (cell_lent χ κ L Vm).
Proof. rewrite /cell_lent. destruct L; apply _. Qed.
Global Instance cell_lent_timeless χ κ L Vm : Timeless (cell_lent χ κ L Vm).
Proof. rewrite /cell_lent. destruct L; apply _. Qed.
Global Instance cell_res_objective χ κ d L Vm : Objective (cell_res χ κ d L Vm).
Proof. rewrite /cell_res. destruct d; apply _. Qed.
Global Instance cell_res_timeless χ κ d L Vm : Timeless (cell_res χ κ d L Vm).
Proof. rewrite /cell_res. destruct d; apply _. Qed.

Lemma cell_lent_mono χ κ L V1 V2 : V1 ⊑ V2 → cell_lent χ κ L V1 ⊢ cell_lent χ κ L V2.
Proof.
  intros LE. rewrite /cell_lent. destruct L.
  - iIntros "[$ T]". by iApply (view_at_mono_2 with "T").
  - iIntros "(%q & %Q & % & A & T)". iExists q, Q. iFrame "A". iSplit; [done|].
    by iApply (view_at_mono_2 with "T").
Qed.
Lemma cell_res_mono χ κ d L V1 V2 : V1 ⊑ V2 → cell_res χ κ d L V1 ⊢ cell_res χ κ d L V2.
Proof.
  intros LE. rewrite /cell_res. destruct d; [done|].
  iIntros "[$ T]". by iApply (cell_lent_mono with "T").
Qed.
Global Instance Dep_objective χ κ k : Objective (Dep χ κ k).
Proof. destruct k; apply _. Qed.
Global Instance Dep_timeless χ κ k : Timeless (Dep χ κ k).
Proof. destruct k; apply _. Qed.
Global Instance CellInv_objective χ c κ : Objective (CellInv χ c κ) := _.
Global Instance CellInv_timeless χ c κ : Timeless (CellInv χ c κ) := _.
Global Instance CellHandle_persistent χ c κ : Persistent (CellHandle χ c κ) := _.
Global Instance ChunkInv_persistent ch χ : Persistent (ChunkInv ch χ) := _.
Global Instance HdrSeen_persistent ch χ : Persistent (HdrSeen ch χ) := _.

Lemma ChunkAlive_fractional ch χ : Fractional (ChunkAlive ch χ).
Proof.
  intros q1 q2. rewrite /ChunkAlive.
  rewrite own_op -frac_op embed_sep fractional Qp.div_add_distr fractional.
  iSplit.
  - iIntros "([$ $] & [$ $] & [$ $] & #$ & #$ & #$)".
  - iIntros "[($ & $ & $ & $ & $ & $) ($ & $ & $ & _ & _ & _)]".
Qed.
Global Instance ChunkAlive_asfractional ch χ q :
  AsFractional (ChunkAlive ch χ q) (ChunkAlive ch χ) q.
Proof. split; [done|apply ChunkAlive_fractional]. Qed.

(** ** Lemmas on the ghost state *)
Lemma ProcTok_excl p : ProcTok p -∗ ProcTok p -∗ False.
Proof.
  iIntros "[_ H1] [_ H2]". iCombine "H1 H2" gives %Hv.
  revert Hv. rewrite gset_disj_valid_op. set_solver.
Qed.

Lemma ProcTok_not_in S p : ([∗ set] p' ∈ S, ProcTok p') -∗ ProcTok p -∗ ⌜p ∉ S⌝.
Proof.
  iIntros "HS Hp". iIntros (Hin).
  iDestruct (big_sepS_elem_of with "HS") as "Hp'"; [exact Hin|].
  iApply (ProcTok_excl with "Hp Hp'").
Qed.

Lemma lease_bound S : ([∗ set] p ∈ S, ProcTok p) -∗ ⌜(size S ≤ NP)%nat⌝.
Proof.
  iIntros "HS". iAssert (⌜∀ p, p ∈ S → (p < NP)%nat⌝)%I as %HS.
  { iIntros (p Hp). by iDestruct (big_sepS_elem_of with "HS") as "[% _]"; [exact Hp|]. }
  iPureIntro. assert (S ⊆ set_seq 0 NP) as SUB.
  { intros p Hp. apply elem_of_set_seq. specialize (HS p Hp). lia. }
  etrans; [by apply subseteq_size|]. by rewrite size_set_seq.
Qed.

End defs.
