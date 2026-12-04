(** DESIGN S (proofs/depth0-sam).  This file is design E's Complete.v (SalazarEspitia/mpl-evidence,
    proofs/depth0-optE-cost, 81e819316) with level 1's step relation replaced by design S's
    ([SamModel.sstep], [sreachable]) and the lemmas that look inside a step re-proved for it;
    made by derive-cost.py.  The text below is E's: where it says "design E", "level 1" or
    "before the boot", read "design S", "S's model" and "in the collecting phase".  The theorem
    names are E's (the S8 and lift theorems), now statements about S's runs. *)

(** * Design E (MPLLang/mpl issue 115): the layers are complete against level 1.

    [Cost.v] and [Space.v] prove their bounds for every run of their layers.  Here, the other
    direction: every run of level 1 before the boot lifts to a run of the cost layer and of the
    space layer, with the counters as those layers define them.

    Level 1 has no sizes, so the lift is given them: a sizing [sz s c], the bytes of chunk [c] in
    state [s].  What the layers ask of sizes and of the collections that level 1 can't say is
    stated as named hypotheses on the run ([HZ_*] below), each kept to what the layer's step needs:
    - [HZ_fin]: H has finitely many chunks, at the start and after each collection.  Level 1 allows
      an infinite to-space ([ts] is any set of fresh chunks) and an initial state with infinitely
      many chunks; every other step adds at most one chunk to H ([chunks_monotone], proved).
    - [HZ_blocks], [HZ_new]: every chunk of H is at least a block (chunks are whole blocks).
    - [HZ_keep]: a chunk keeps its size while it stays in H.
    - [HZ_surv]: a collection's survivors (level 1's [n], bytesMoved + bytesCopied) fit in H
      before it; level 1 lets [n] be any number.
    - [HZ_policy]: a collection labelled as the policy's passes the trigger (level 1 allows any
      collection; a collection labelled forced needs nothing).
    and, for the space layer only:
    - [HZ_count]: a step that adds a counted chunk raises the counter by that chunk's size, and an
      allocation in the current chunk or a copyCurrent prototype counts nothing (level 1 lets
      [SAlloc], [SCopyCurrent], [SExtend], [SAllocLarge], [SCopyEnd] count any [n]);
    - [HZ_surv_after]: the survivors fit in H after the collection.

    Also here: the chunk-monotonicity lemma ([chunks_monotone]): a step before the boot other than
    a collection keeps every chunk of H and adds at most one, exactly for [SExtend],
    [SAllocLarge], [SCopyEnd] and [SGrowStack]; and it changes the counter only for the five
    steps that count. *)

From Stdlib Require Import Arith Lia List PeanoNat Permutation.
From D0E Require Import Model Invariant Preserve Theorems Sanity.
From D0S Require Import SamModel SamSafety SamCost SamSpace SamCostSanity.
Import ListNotations.

(** ** Sums and lists of chunks *)

Lemma sumsz_app' f a b : sumsz f (a ++ b) = sumsz f a + sumsz f b.
Proof. induction a as [|c a IH]; simpl; lia. Qed.

Lemma sumsz_ext' f f' l : (forall c, In c l -> f' c = f c) -> sumsz f' l = sumsz f l.
Proof.
  induction l as [|c l IH]; intro E; simpl; [reflexivity|].
  rewrite (E c (or_introl eq_refl)), IH; [reflexivity|]. intros d D. apply E. right. exact D.
Qed.

Lemma len1_nodup (l : list Cid) : length l <= 1 -> NoDup l.
Proof. destruct l as [|a [|b t]]; simpl; intro L; [constructor|repeat constructor; simpl; tauto|lia]. Qed.

(** Every list of H's chunks has the same sum, so a hypothesis stated for one list holds for all. *)
Lemma sumsz_perm f l1 l2 : Permutation l1 l2 -> sumsz f l1 = sumsz f l2.
Proof. induction 1; simpl; lia. Qed.

Lemma hlink_sum_unique s f l1 l2 : hlink s l1 -> hlink s l2 -> sumsz f l1 = sumsz f l2.
Proof.
  intros [N1 E1] [N2 E2]. apply sumsz_perm. apply NoDup_Permutation; auto.
  intro c. specialize (E1 c). specialize (E2 c). tauto.
Qed.

Lemma hlink_extend s s' nl l :
  hlink s l -> (forall c, chk s' c = Some H <-> In c nl \/ chk s c = Some H) ->
  (forall c, In c nl -> chk s c = None) -> NoDup nl -> hlink s' (nl ++ l).
Proof.
  intros [Nl El] E F Nn. split.
  - clear E. revert F. induction Nn as [|c nl Nc Nn IH]; intro F; simpl; [exact Nl|]. constructor.
    + intro X. apply in_app_or in X as [X|X]; [contradiction|].
      apply El in X. rewrite (F c (or_introl eq_refl)) in X. discriminate.
    + apply IH. intros d D. apply F. right. exact D.
  - intro c. specialize (E c). specialize (El c). pose proof (in_app_iff nl l c). tauto.
Qed.

Ltac split_all :=
  repeat match goal with
         | |- context [if ?b then _ else _] => destruct b
         | |- context [match ?x with _ => _ end] => destruct x
         end.

(** ** Which steps add chunks to H, and which count *)

Definition newc (l : Label) : bool :=
  match l with LExtend | LAllocLarge | LGrowStack => true | _ => false end.
Definition counted (l : Label) : bool :=
  match l with LExtend | LAllocLarge => true | _ => false end.
Definition counts (l : Label) : bool :=
  match l with LAlloc | LExtend | LAllocLarge | LCopyCurrent => true | _ => false end.

Lemma counted_newc l : counted l = true -> newc l = true.
Proof. destruct l; simpl; congruence. Qed.

(** [nl]: the chunks the step adds to H. *)
Definition mono_ok (l : Label) (s s' : St) (nl : list Cid) : Prop :=
  (forall c, chk s' c = Some H <-> In c nl \/ chk s c = Some H) /\
  (forall c, In c nl -> chk s c = None) /\
  length nl = (if newc l then 1 else 0) /\
  (counts l = false -> gAlloc s' = gAlloc s).

Lemma mono_same l s s' : newc l = false -> (forall c, chk s' c = Some H <-> chk s c = Some H) ->
  (counts l = false -> gAlloc s' = gAlloc s) -> mono_ok l s s' [].
Proof.
  intros N E G. unfold mono_ok. rewrite N. split; [|split; [|split]]; auto.
  - intro c. specialize (E c). simpl. tauto.
  - intros c [].
Qed.

Lemma mono_one l s s' c' : newc l = true -> chk s c' = None ->
  (forall c, chk s' c = upd (chk s) c' (Some H) c) ->
  (counts l = false -> gAlloc s' = gAlloc s) -> mono_ok l s s' [c'].
Proof.
  intros N F E G. unfold mono_ok. rewrite N. split; [|split; [|split]]; auto.
  - intro c. rewrite E. unfold upd. simpl. destruct (Nat.eqb_spec c c') as [->|Nc].
    + split; auto.
    + split; [intro X; right; exact X|]. intros [[<-|[]]|X]; [congruence|exact X].
  - intros c [<-|[]]. exact F.
Qed.

Lemma chk_handover s a b : chk (handover s a b) = chk s.
Proof. unfold handover. split_all; reflexivity. Qed.
Lemma hlive_handover s a b : hlive (handover s a b) = hlive s.
Proof. unfold handover. split_all; reflexivity. Qed.
Lemma gAlloc_handover s a b : gAlloc (handover s a b) = gAlloc s.
Proof. unfold handover. split_all; reflexivity. Qed.

(** The lazy heap's chunks are in a fresh heap, never in H. *)
Lemma chk_switch_to s p t fr c :
  hlive s (f_heap fr) = false -> chk s (f_cs fr) = None -> chk s (f_ca fr) = None -> hlive s H = true ->
  (chk (switch_to s p t fr) c = Some H <-> chk s c = Some H) /\ gAlloc (switch_to s p t fr) = gAlloc s.
Proof.
  intros Hf Cs Ca HH. assert (Nh : f_heap fr <> H) by (intro E; rewrite E in Hf; congruence).
  unfold switch_to. cbn zeta.
  destruct (thr s t) as [tr|] eqn:Tt; [destruct (th_heap tr)|]; cbn [chk gAlloc set_cur];
    try (split; [tauto|reflexivity]).
  unfold lazy_heap. rewrite Tt. cbn. split; [|reflexivity]. try unfold upd.
  destruct (Nat.eqb_spec c (f_ca fr)) as [->|Na]; [rewrite Ca; split; intro X; congruence|].
  destruct (Nat.eqb_spec c (f_cs fr)) as [->|Ns]; [rewrite Cs; split; intro X; congruence|]. tauto.
Qed.

Lemma chk_gc_switch s p vb t fr c :
  hlive s (f_heap fr) = false -> chk s (f_cs fr) = None -> chk s (f_ca fr) = None -> hlive s H = true ->
  (chk (gc_switch s p vb t fr) c = Some H <-> chk s c = Some H) /\ gAlloc (gc_switch s p vb t fr) = gAlloc s.
Proof.
  intros Hf Cs Ca HH. unfold gc_switch. destruct (bb_view s vb).
  - pose proof (chk_switch_to (handover s (cur s p) t) p t fr c) as X.
    rewrite hlive_handover, !chk_handover, gAlloc_handover in X. apply X; auto.
  - apply chk_switch_to; auto.
Qed.

Lemma chk_gc_switch_iff s p vb t fr c :
  hlive s (f_heap fr) = false -> chk s (f_cs fr) = None -> chk s (f_ca fr) = None -> hlive s H = true ->
  (chk (gc_switch s p vb t fr) c = Some H <-> chk s c = Some H).
Proof. intros A1 A2 A3 A4. exact (proj1 (chk_gc_switch s p vb t fr c A1 A2 A3 A4)). Qed.

Lemma gAlloc_gc_switch s p vb t fr :
  hlive s (f_heap fr) = false -> chk s (f_cs fr) = None -> chk s (f_ca fr) = None -> hlive s H = true ->
  gAlloc (gc_switch s p vb t fr) = gAlloc s.
Proof. intros A1 A2 A3 A4. exact (proj2 (chk_gc_switch s p vb t fr 0 A1 A2 A3 A4)). Qed.

Lemma chk_sig_switch_iff s p vb t fr c :
  hlive s (f_heap fr) = false -> chk s (f_cs fr) = None -> chk s (f_ca fr) = None -> hlive s H = true ->
  (chk (sig_switch s p vb t fr) c = Some H <-> chk s c = Some H).
Proof. exact (chk_gc_switch_iff s p vb t fr c). Qed.

Lemma gAlloc_sig_switch s p vb t fr :
  hlive s (f_heap fr) = false -> chk s (f_cs fr) = None -> chk s (f_ca fr) = None -> hlive s H = true ->
  gAlloc (sig_switch s p vb t fr) = gAlloc s.
Proof. exact (gAlloc_gc_switch s p vb t fr). Qed.

Section Monotone.
Variable P : nat.
Hypothesis HP : 0 < P.

(** The chunk-monotonicity lemma for the steps S shares with E (E's proof, without the cases S
    doesn't share: the copy, the switches, the handler's enter and leave). *)
Lemma chunks_monotone_shared l s s' :
  Inv P s -> beforeBoot s -> step P l s s' -> shared l = true -> l <> LCollect ->
  exists nl, mono_ok l s s' nl.
Proof.
  intros I Bb St Sh Nl.
  assert (HH : hlive s H = true) by exact (proj1 (i_hH _ _ I)).
  assert (Hold : forall tr, thr s (cur s 0) = Some tr -> th_heap tr = Some H /\ th_depth tr = Some 0).
  { intros tr T. destruct (i_holder _ _ I) as (tr' & c & T' & Hh & Hd & _). rewrite T in T'.
    injection T' as <-. auto. }
  Local Ltac same := exists []; apply mono_same; [reflexivity| |];
    [ intro; cbn zeta; split_all; cbn; tauto
    | let Hc := fresh in intro Hc; try (simpl in Hc; discriminate Hc); cbn zeta; split_all; cbn; reflexivity ].
  Local Ltac one := match goal with C : chk _ ?c = None |- _ =>
      exists [c]; apply (mono_one _ _ _ c); [reflexivity|exact C|intro; reflexivity|
        let Hc := fresh in intro Hc; first [simpl in Hc; discriminate Hc | reflexivity]] end.
  Local Ltac at0 I Bb := match goal with R0 : running _ ?p = true |- _ =>
      first [constr_eq p 0 | pose proof (inv_p0 P _ I p Bb R0); subst p] end.
  destruct St; try discriminate Sh.
  - (* SAlloc *) same.
  - (* SExtend *) at0 I Bb.
    match goal with T : thr s (cur s 0) = Some ?tr, Hh : th_heap ?tr = Some ?h, Hd : th_depth ?tr = Some ?d |- _ =>
      destruct (Hold _ T) as [Hh' Hd']; rewrite Hh in Hh'; rewrite Hd in Hd';
      injection Hh' as ->; injection Hd' as -> end.
    replace (Nat.ltb (hdepth s Model.H) 0) with false by (destruct (hdepth s Model.H); reflexivity).
    one.
  - (* SAllocLarge *) at0 I Bb.
    match goal with T : thr s (cur s 0) = Some ?tr, Hh : th_heap ?tr = Some ?h |- _ =>
      destruct (Hold _ T) as [Hh' _]; rewrite Hh in Hh'; injection Hh' as -> end.
    one.
  - (* SWrite *) same.
  - (* SSetGlobal *) same.
  - (* SSetSlot *) same.
  - (* SReadSlot *) same.
  - (* SCopyBegin *) same.
  - (* SCopyCurrent *) same.
  - (* SGrowStack *) at0 I Bb.
    match goal with T : thr s (cur s 0) = Some ?tr, Hs : hof s (th_stack ?tr) = Some ?hs |- _ =>
      destruct (stack_facts P s I tr T) as (Ls & _ & Qs);
      rewrite (i_inH _ _ I _ Ls Qs) in Hs; injection Hs as <- end.
    one.
  - (* SSetDepth *) same.
  - (* SParallelInit *) same.
  - (* SProcStart *) same.
  - (* SRegisterDeque *) same.
  - (* SCollect *) congruence.
  - (* SAfterBoot *) exfalso. destruct Bb as [B1 B2].
    match goal with X : bootStarted s = true \/ procInit s = true |- _ => destruct X; congruence end.
Qed.

(** For every step of S: the copy's two chunks are in the new thread's own heap, not in H, and
    it counts nothing; a switch and the handler's enter and leave touch no chunk. *)
Theorem chunks_monotone l s s' :
  sreachable P s -> beforeBoot s -> sstep P l s s' -> l <> LCollect ->
  exists nl, mono_ok l s s' nl.
Proof.
  intros R Bb St Nl. destruct (sam_invariant P HP s R Bb) as [I K].
  destruct St as [l s s' Sh St
                 | s p vb o so cs ct h' src trs tr Pp Rp V Sl Ts Tc Fo Fso Nso Fcs Fct Ncs Fh
                 | | | | | | | |].
  - exact (chunks_monotone_shared l s s' I Bb St Sh Nl).
  - assert (Nh : h' <> H).
    { intro E. rewrite E in Fh. rewrite (proj1 (i_hH _ _ I)) in Fh. discriminate. }
    exists []. apply mono_same; [reflexivity| |intros _; cbv zeta; split_all; reflexivity].
    intro c. cbv zeta. destruct (bb_view s vb); cbn; unfold upd;
      (destruct (Nat.eqb_spec c ct) as [->|]; [rewrite Fct; split; intro X; congruence|]);
      (destruct (Nat.eqb_spec c cs) as [->|]; [rewrite Fcs; split; intro X; congruence|]); tauto.
  - same.
  - same.
  - same.
  - same.
  - same.
  - same.
  - same.
  - same.
Qed.

Corollary chunks_monotone_keep l s s' c :
  sreachable P s -> beforeBoot s -> sstep P l s s' -> l <> LCollect ->
  chk s c = Some H -> chk s' c = Some H.
Proof.
  intros R Bb St Nl Cc. destruct (chunks_monotone l s s' R Bb St Nl) as (nl & E & _). apply E. right. exact Cc.
Qed.

End Monotone.

(** ** The lift *)

Section Lift.
Variable P : nat.
Hypothesis HP : 0 < P.
Variables (B m rn rd G c0 cL cG cK : nat).
(** The sizing the run is given: [sz s c], the bytes of chunk [c] in state [s]. *)
Variable sz : St -> Cid -> nat.

#[local] Abbreviation xreach := (xreach P B m rn rd G c0 cL cG cK).
#[local] Abbreviation yreach := (yreach P B m rn rd G c0 cL cG cK).
#[local] Abbreviation policy := (policy m rn rd).

(** The named hypotheses (see the header). *)
Definition HZ_fin (s : St) : Prop := exists l, hlink s l.
Definition HZ_blocks (s : St) : Prop := forall c, chk s c = Some H -> B <= sz s c.
Definition HZ_new (s s' : St) : Prop :=
  forall c, chk s c <> Some H -> chk s' c = Some H -> B <= sz s' c.
Definition HZ_keep (s s' : St) : Prop :=
  forall c, chk s c = Some H -> chk s' c = Some H -> sz s' c = sz s c.
Definition HZ_surv (s s' : St) : Prop := forall l, hlink s l -> gSurv s' <= sumsz (sz s) l.
Definition HZ_policy (s : St) : Prop :=
  forall tr l, thr s (cur s 0) = Some tr -> hlink s l -> policy tr (sumsz (sz s) l).
Definition HZ_count (l : Label) (s s' : St) : Prop :=
  (counted l = true -> forall c, chk s c <> Some H -> chk s' c = Some H -> gAlloc s' = gAlloc s + sz s' c) /\
  (l = LAlloc \/ l = LCopyCurrent -> gAlloc s' = gAlloc s).
Definition HZ_surv_after (s' : St) : Prop := forall l, hlink s' l -> gSurv s' <= sumsz (sz s') l.

(** A sized run of level 1 before the boot (its last step may be the one that ends the phase),
    with [A] the rises of the counter at the steps that aren't collections and [N] the
    collections labelled as the policy's. *)
Inductive crun : St -> nat -> nat -> Prop :=
| crun_init s : init P s -> HZ_fin s -> HZ_blocks s -> crun s 0 0
| crun_other s A N l s' : crun s A N -> beforeBoot s -> l <> LCollect -> sstep P l s s' ->
    HZ_new s s' -> HZ_keep s s' -> crun s' (A + (gAlloc s' - gAlloc s)) N
| crun_collect s A N s' (forced : bool) : crun s A N -> sstep P LCollect s s' ->
    HZ_fin s' -> HZ_new s s' -> HZ_keep s s' -> HZ_surv s s' -> (forced = false -> HZ_policy s) ->
    crun s' A (if forced then N else S N).

(** The same, with the space layer's two more hypotheses. *)
Inductive srun : St -> Prop :=
| srun_init s : init P s -> HZ_fin s -> HZ_blocks s -> srun s
| srun_other s l s' : srun s -> beforeBoot s -> l <> LCollect -> sstep P l s s' ->
    HZ_new s s' -> HZ_keep s s' -> HZ_count l s s' -> srun s'
| srun_collect s s' (forced : bool) : srun s -> sstep P LCollect s s' ->
    HZ_fin s' -> HZ_new s s' -> HZ_keep s s' -> HZ_surv s s' -> HZ_surv_after s' ->
    (forced = false -> HZ_policy s) -> srun s'.

(** A sized run is a run of level 1: the hypotheses only restrict it. *)
Lemma crun_reachable s A N : crun s A N -> sreachable P s.
Proof. induction 1; [apply sreach_init; auto|eapply sreach_step; eauto|eapply sreach_step; eauto]. Qed.

Lemma srun_reachable s : srun s -> sreachable P s.
Proof. induction 1; [apply sreach_init; auto|eapply sreach_step; eauto|eapply sreach_step; eauto]. Qed.

Lemma sizes_next s s' l l' :
  hlink s l -> sizes_ok B (sz s) l -> HZ_new s s' -> HZ_keep s s' -> hlink s' l' -> sizes_ok B (sz s') l'.
Proof.
  intros [_ El] Sz Nw Kp [_ El'] c Hc. apply El' in Hc.
  destruct (chk s c) as [h|] eqn:Ec; [destruct (Nat.eq_dec h H) as [->|Nh]|].
  - rewrite (Kp c Ec Hc). apply Sz. apply El. exact Ec.
  - apply Nw; [congruence|exact Hc].
  - apply Nw; [congruence|exact Hc].
Qed.

Lemma keep_next s s' l l' : hlink s l -> hlink s' l' -> HZ_keep s s' -> keep_sizes (sz s) (sz s') l l'.
Proof. intros [_ El] [_ El'] Kp c Hc Hc'. apply Kp; [apply El|apply El']; assumption. Qed.

Lemma holder_exists x s' : xreach x -> sstep P LCollect (xs x) s' -> exists tr, thr (xs x) (cur (xs x) 0) = Some tr.
Proof.
  intros R St. pose proof (xreach_reachable _ _ _ _ _ _ _ _ _ _ x R) as R1.
  pose proof (sam_collect_only_in_phase P HP _ _ R1 St) as Bb.
  destruct (i_holder _ _ (proj1 (sam_invariant P HP _ R1 Bb))) as (tr & _ & T & _). eauto.
Qed.

(** Completeness of the cost layer: every sized run of level 1 before the boot is a run of the
    cost layer, with the same chunk sizes, [xA] its counter's rises, [xN] its policy collections. *)
Theorem lift_cost s A N : crun s A N ->
  exists x, xreach x /\ xs x = s /\ csz x = sz s /\ xA x = A /\ xN x = N.
Proof.
  induction 1 as [s I Fn Bl | s A N l s' Cr IH Bb Nl St Nw Kp | s A N s' forced Cr IH St Fn Nw Kp Sv Pl].
  - destruct Fn as (l & Lk). exists (mkX s (sz s) l 0 0 0 0 0). split; [|repeat split].
    apply xr_init. split; [exact I|]. split; [exact Lk|]. split; [|repeat split].
    intros c Hc. apply Bl. apply (proj2 Lk). exact Hc.
  - destruct IH as (x & R & <- & Ez & <- & <-).
    pose proof (xreach_reachable _ _ _ _ _ _ _ _ _ _ x R) as R1.
    destruct (chunks_monotone P HP l (xs x) s' R1 Bb St Nl) as (nl & E & F & Len & _).
    destruct (xreach_account _ _ _ _ _ _ _ _ _ _ x R) as [Lk Sz]. rewrite Ez in Sz.
    assert (Lk' : hlink s' (nl ++ hc x)).
    { apply (hlink_extend (xs x)); auto. apply len1_nodup. rewrite Len. destruct (newc l); lia. }
    exists (mkX s' (sz s') (nl ++ hc x) (xA x + (gAlloc s' - gAlloc (xs x))) (xW x) (xWf x) (xN x) (S (xM x))).
    split; [|repeat split].
    eapply xr_step; [exact R|].
    apply (XOther P B m rn rd G c0 cL cG cK x l s' (sz s') (nl ++ hc x) Nl Bb St Lk').
    + exact (sizes_next _ _ _ _ Lk Sz Nw Kp Lk').
    + rewrite Ez. exact (keep_next _ _ _ _ Lk Lk' Kp).
  - destruct IH as (x & R & <- & Ez & <- & <-). destruct Fn as (l' & Lk').
    destruct (xreach_account _ _ _ _ _ _ _ _ _ _ x R) as [Lk Sz]. rewrite Ez in Sz.
    destruct (holder_exists x s' R St) as (tr & T).
    exists (mkX s' (sz s') l' (xA x)
                 (if forced then xW x else xW x + ccost G c0 cL cG cK (gSurv s') (kc x))
                 (if forced then xWf x + ccost G c0 cL cG cK (gSurv s') (kc x) else xWf x)
                 (if forced then xN x else S (xN x)) (xM x)).
    split; [|repeat split].
    eapply xr_step; [exact R|].
    apply (XCollect P B m rn rd G c0 cL cG cK x s' tr (sz s') l' forced St T).
    + intro Fz. unfold hsz. rewrite Ez. exact (Pl Fz tr (hc x) T Lk).
    + unfold hsz. rewrite Ez. exact (Sv _ Lk).
    + exact Lk'.
    + exact (sizes_next _ _ _ _ Lk Sz Nw Kp Lk').
    + rewrite Ez. exact (keep_next _ _ _ _ Lk Lk' Kp).
Qed.

(** So S8's work bound and the count hold for every sized run of level 1 before the boot. *)
Corollary lift_cost_bounds s A N : crun s A N ->
  m * N <= 4 * A /\ gAlloc s <= A /\
  exists x, xreach x /\ xs x = s /\ xA x = A /\ B * m * xW x <= kappa B m G c0 cL cG cK * A.
Proof.
  intro Cr. destruct (lift_cost s A N Cr) as (x & R & <- & _ & <- & <-).
  split; [exact (S8_collection_count P HP _ _ _ _ _ _ _ _ _ x R)|].
  split; [exact (S8_counter_le_allocated P HP _ _ _ _ _ _ _ _ _ x R)|].
  exists x. split; [exact R|]. split; [reflexivity|]. split; [reflexivity|].
  exact (S8_total_work P HP _ _ _ _ _ _ _ _ _ x R).
Qed.

(** Completeness of the space layer: every sized run of level 1 before the boot that satisfies
    the two space hypotheses is a run of the space layer, with the same sizes. *)
Theorem lift_space s : srun s -> exists y, yreach y /\ xs (yx y) = s /\ csz (yx y) = sz s.
Proof.
  induction 1 as [s I Fn Bl | s l s' Sr IH Bb Nl St Nw Kp Ct | s s' forced Sr IH St Fn Nw Kp Sv Sa Pl].
  - destruct Fn as (l & Lk). exists (mkY (mkX s (sz s) l 0 0 0 0 0) (sumsz (sz s) l) 0 0).
    split; [|split; reflexivity]. apply yr_init.
    split; [|repeat split]. split; [exact I|]. split; [exact Lk|]. split; [|repeat split].
    intros c Hc. apply Bl. apply (proj2 Lk). exact Hc.
  - destruct IH as ([x Sy Uy Cy] & R & Exs & Ez). simpl in Exs, Ez. subst s.
    pose proof (yreach_xreach _ _ _ _ _ _ _ _ _ _ _ R) as XR. simpl in XR.
    pose proof (xreach_reachable _ _ _ _ _ _ _ _ _ _ x XR) as R1.
    destruct (chunks_monotone P HP l (xs x) s' R1 Bb St Nl) as (nl & E & F & Len & Cn).
    destruct (xreach_account _ _ _ _ _ _ _ _ _ _ x XR) as [Lk Sz]. rewrite Ez in Sz.
    assert (Lk' : hlink s' (nl ++ hc x)).
    { apply (hlink_extend (xs x)); auto. apply len1_nodup. rewrite Len. destruct (newc l); lia. }
    pose proof (sizes_next _ _ _ _ Lk Sz Nw Kp Lk') as Sz'.
    pose proof (keep_next _ _ _ _ Lk Lk' Kp) as Kp'. rewrite <- Ez in Kp'.
    destruct (counted l) eqn:Cl.
    + (* a counted chunk: nw = [c] *)
      rewrite (counted_newc l Cl) in Len. destruct nl as [|c [|d t]]; simpl in Len; try lia.
      assert (Ga : gAlloc s' = gAlloc (xs x) + sumsz (sz s') [c]).
      { simpl. rewrite (proj1 Ct Cl c); [lia| |].
        - rewrite (F c (or_introl eq_refl)). discriminate.
        - apply E. left. simpl. left. reflexivity. }
      pose proof (YOther P B m rn rd G c0 cL cG cK x l s' (sz s') [c] [] Sy Uy Cy Nl Bb St Lk' Sz' Kp' Ga) as Ys.
      eexists. split; [exact (yr_step _ _ _ _ _ _ _ _ _ _ _ _ R Ys)|split; reflexivity].
    + (* no counted chunk: nw = [], nu = nl *)
      assert (Ga : gAlloc s' = gAlloc (xs x) + sumsz (sz s') []).
      { simpl. destruct (counts l) eqn:Cs; [|rewrite (Cn eq_refl); lia].
        rewrite (proj2 Ct); [lia|]. destruct l; simpl in Cl, Cs; try discriminate; first [left; reflexivity | right; reflexivity]. }
      pose proof (YOther P B m rn rd G c0 cL cG cK x l s' (sz s') [] nl Sy Uy Cy Nl Bb St Lk' Sz' Kp' Ga) as Ys.
      eexists. split; [exact (yr_step _ _ _ _ _ _ _ _ _ _ _ _ R Ys)|split; reflexivity].
  - destruct IH as ([x Sy Uy Cy] & R & Exs & Ez). simpl in Exs, Ez. subst s. destruct Fn as (l' & Lk').
    pose proof (yreach_xreach _ _ _ _ _ _ _ _ _ _ _ R) as XR. simpl in XR.
    destruct (xreach_account _ _ _ _ _ _ _ _ _ _ x XR) as [Lk Sz]. rewrite Ez in Sz.
    destruct (holder_exists x s' XR St) as (tr & T).
    assert (Ys : ystep P B m rn rd G c0 cL cG cK (mkY x Sy Uy Cy)
                   (mkY (mkX s' (sz s') l' (xA x)
                        (if forced then xW x else xW x + ccost G c0 cL cG cK (gSurv s') (kc x))
                        (if forced then xWf x + ccost G c0 cL cG cK (gSurv s') (kc x) else xWf x)
                        (if forced then xN x else Nat.succ (xN x)) (xM x)) (sumsz (sz s') l') 0 0)).
    { apply (YCollect P B m rn rd G c0 cL cG cK x s' tr (sz s') l' forced Sy Uy Cy St T).
      + intro Fz. unfold hsz. rewrite Ez. exact (Pl Fz tr (hc x) T Lk).
      + unfold hsz. rewrite Ez. exact (Sv _ Lk).
      + exact Lk'.
      + exact (sizes_next _ _ _ _ Lk Sz Nw Kp Lk').
      + rewrite Ez. exact (keep_next _ _ _ _ Lk Lk' Kp).
      + exact (Sa _ Lk'). }
    eexists. split; [exact (yr_step _ _ _ _ _ _ _ _ _ _ _ _ R Ys)|split; reflexivity].
Qed.

(** So S8's space bound holds for every such run: with r = rn / rd >= 1,
    size(H) <= (1 + r) S + (4/3) U + m + C, S, U, C as the space layer defines them. *)
Corollary lift_space_bound (Hr : rd <= rn) s : srun s ->
  exists y, yreach y /\ xs (yx y) = s /\ csz (yx y) = sz s /\
    3 * rd * hsz (yx y) <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * yC y.
Proof.
  intro Sr. destruct (lift_space s Sr) as (y & R & E1 & E2). exists y. repeat split; auto.
  exact (S8_space P HP B m rn rd G c0 cL cG cK Hr y R).
Qed.

End Lift.

(** The hypotheses aren't contradictory: the start of every run satisfies them (one processor,
    every chunk a block). *)
Theorem crun_init_exists B m rn rd : crun 1 B m rn rd (fun _ _ => B) (init_state 1) 0 0.
Proof.
  apply crun_init.
  - exact (init_state_init 1 ltac:(lia)).
  - exists [0; 1]. exact (SamCostSanity.hlink_s0).
  - intros c _. lia.
Qed.
