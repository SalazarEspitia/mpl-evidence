(** * Fork PR 5: objects.  Where objects are born, that root-heap objects never move or die,
    and that no design's addition moves an object. *)

From Stdlib Require Import Arith Lia Bool PeanoNat List.
From F5 Require Import Model Safety.

(** ** Objects (every design). *)
Record OW (s : St) : Prop := {
  ow_loc : forall o c, loc s o = Some c -> exists k, cd s c = Some k;
  ow_no : forall o, no s <= o -> loc s o = None /\ birth s o = None;
  ow_born : forall o c, loc s o = Some c -> exists B, birth s o = Some B;
  ow_b0 : forall o B, birth s o = Some B -> b_cd B = 0 ->
            loc s o = Some (b_chk B) /\ cd s (b_chk B) = Some 0;
  ow_b1 : forall o B c, birth s o = Some B -> 0 < b_cd B -> loc s o = Some c ->
            exists k, cd s c = Some k /\ 0 < k;
  ow_bw : forall o B, birth s o = Some B -> b_win B = true -> b_cd B = 0;
  ow_bd0 : forall o B, birth s o = Some B -> b_td B = 0 -> b_cd B = 0 }.

Lemma init_OW : OW init.
Proof. constructor; unfold init; simpl; intros; try discriminate; auto. Qed.

Lemma OW_frame s s2 :
  OW s -> cd s2 = cd s -> loc s2 = loc s -> no s2 = no s -> birth s2 = birth s -> OW s2.
Proof.
  intros [A B C D E F G] E1 E2 E3 E4.
  constructor; rewrite ?E1, ?E2, ?E3, ?E4; assumption.
Qed.

Lemma OW_newchunk s s2 d :
  TW s -> OW s -> cd s2 = upd (cd s) (nc s) (Some d) ->
  loc s2 = loc s -> no s2 = no s -> birth s2 = birth s -> OW s2.
Proof.
  intros W O E1 E2 E3 E4.
  constructor; rewrite ?E1, ?E2, ?E3, ?E4.
  - intros o c A. destruct (ow_loc _ O _ _ A) as [k Hk]. unfold upd. eqbc; eauto.
  - exact (ow_no _ O).
  - exact (ow_born _ O).
  - intros o B A Z. destruct (ow_b0 _ O _ _ A Z) as [C1 C2]. split; [exact C1|].
    pose proof (tw_cd _ W _ _ C2). unfold upd. eqbc; [lia|exact C2].
  - intros o B c A Z L. destruct (ow_b1 _ O _ _ _ A Z L) as (k & C1 & C2).
    pose proof (tw_cd _ W _ _ C1). unfold upd. eqbc; [lia|eauto].
  - exact (ow_bw _ O).
  - exact (ow_bd0 _ O).
Qed.

Lemma mv_OW w s t T d lf : TW s -> OW s -> OW (mv w t T d lf s).
Proof.
  intros W O. eapply OW_newchunk; [exact W|exact O|reflexivity..].
Qed.

Lemma base_OW s l s' : TW s -> OW s -> base s l = Some s' -> OW s'.
Proof.
  intros W O H. destruct l; cbv beta iota delta [base] in H.
  - (* LAlloc *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T) eqn:HR; try discriminate.
    destruct (cd s (chk T)) as [k|] eqn:Hk; try discriminate. inv_some.
    constructor; simpl.
    + intros o c A. unfold upd in A. destruct (Nat.eqb_spec o (no s)); subst.
      * inv_some. eauto.
      * exact (ow_loc _ O _ _ A).
    + intros o A. assert (B : no s <= o) by lia. destruct (ow_no _ O _ B).
      unfold upd. destruct (Nat.eqb_spec o (no s)); [lia|auto].
    + intros o c A. unfold upd in *. destruct (Nat.eqb_spec o (no s)); subst.
      * eauto.
      * exact (ow_born _ O _ _ A).
    + intros o B A Z. unfold upd in *. destruct (Nat.eqb_spec o (no s)); subst.
      * inv_some. simpl in *. subst. auto.
      * exact (ow_b0 _ O _ _ A Z).
    + intros o B c A Z L. unfold upd in *. destruct (Nat.eqb_spec o (no s)); subst.
      * inv_some. simpl in *. eauto.
      * exact (ow_b1 _ O _ _ _ A Z L).
    + intros o B A Z. unfold upd in *. destruct (Nat.eqb_spec o (no s)); subst.
      * inv_some. simpl in *. destruct (tw_win _ W _ _ HT Z) as [_ C]. congruence.
      * exact (ow_bw _ O _ _ A Z).
    + intros o B A Z. unfold upd in *. destruct (Nat.eqb_spec o (no s)); subst.
      * inv_some. simpl in *. destruct (tw_d0 _ W _ _ HT Z) as [C _]. congruence.
      * exact (ow_bd0 _ O _ _ A Z).
  - (* LSetDepth *) dmatch H; inv_some; (eapply OW_frame; [exact O|reflexivity..]).
  - (* LExtend *) dmatch H. inv_some. apply mv_OW; assumption.
  - (* LSwitch *) dmatch H; inv_some; (eapply OW_frame; [exact O|reflexivity..]).
  - (* LCollect *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T && (1 <=? dep T)); try discriminate.
    destruct r as [d|].
    + destruct ((1 <=? d) && (d <=? dep T)); try discriminate. inv_some.
      eapply OW_frame; [apply (mv_OW ByNone s t T d (Nat.max (leaf T) d) W O)|reflexivity..].
    + dmatch H; inv_some; (eapply OW_frame; [exact O|reflexivity..]).
  - (* LMove *)
    destruct (loc s o) as [c0|] eqn:L0; try discriminate.
    destruct (cd s c0) as [k0|] eqn:K0; try discriminate.
    destruct (cd s c) as [k|] eqn:K; try discriminate.
    destruct ((1 <=? k0) && (1 <=? k)) eqn:G; try discriminate. bsimp. inv_some.
    constructor; simpl.
    + intros o1 c1 A. unfold upd in A. destruct (Nat.eqb_spec o1 o); subst.
      * inv_some. eauto.
      * exact (ow_loc _ O _ _ A).
    + intros o1 A. destruct (ow_no _ O _ A) as [C1 C2].
      unfold upd. destruct (Nat.eqb_spec o1 o); subst; [congruence|auto].
    + intros o1 c1 A. unfold upd in A. destruct (Nat.eqb_spec o1 o); subst.
      * exact (ow_born _ O _ _ L0).
      * exact (ow_born _ O _ _ A).
    + intros o1 B A Z. destruct (ow_b0 _ O _ _ A Z) as [C1 C2].
      unfold upd. destruct (Nat.eqb_spec o1 o); subst; [|auto].
      rewrite L0 in C1. inv_some. rewrite K0 in C2. inv_some. lia.
    + intros o1 B c1 A Z L. unfold upd in L. destruct (Nat.eqb_spec o1 o); subst.
      * inv_some. exists k. split; [assumption|lia].
      * exact (ow_b1 _ O _ _ _ A Z L).
    + exact (ow_bw _ O).
    + exact (ow_bd0 _ O).
  - (* LFree *)
    destruct (loc s o) as [c0|] eqn:L0; try discriminate.
    destruct (cd s c0) as [k0|] eqn:K0; try discriminate.
    destruct (1 <=? k0) eqn:G; try discriminate. bsimp. inv_some.
    constructor; simpl.
    + intros o1 c1 A. unfold upd in A. destruct (Nat.eqb_spec o1 o); subst.
      * discriminate.
      * exact (ow_loc _ O _ _ A).
    + intros o1 A. destruct (ow_no _ O _ A) as [C1 C2].
      unfold upd. destruct (Nat.eqb_spec o1 o); subst; auto.
    + intros o1 c1 A. unfold upd in A. destruct (Nat.eqb_spec o1 o); subst.
      * discriminate.
      * exact (ow_born _ O _ _ A).
    + intros o1 B A Z. destruct (ow_b0 _ O _ _ A Z) as [C1 C2].
      unfold upd. destruct (Nat.eqb_spec o1 o); subst; [|auto].
      rewrite L0 in C1. inv_some. rewrite K0 in C2. inv_some. lia.
    + intros o1 B c1 A Z L. unfold upd in L. destruct (Nat.eqb_spec o1 o); subst.
      * discriminate.
      * exact (ow_b1 _ O _ _ _ A Z L).
    + exact (ow_bw _ O).
    + exact (ow_bd0 _ O).
  - (* LRelabel *)
    destruct (cd s c) as [k|] eqn:K; try discriminate.
    destruct ((1 <=? k) && (1 <=? d)) eqn:G; try discriminate. bsimp. inv_some.
    constructor; simpl.
    + intros o c1 A. destruct (ow_loc _ O _ _ A) as [k1 Hk1]. unfold upd. eqbc; eauto.
    + exact (ow_no _ O).
    + exact (ow_born _ O).
    + intros o B A Z. destruct (ow_b0 _ O _ _ A Z) as [C1 C2]. split; [exact C1|].
      unfold upd. eqbc; [|exact C2]. rewrite K in C2. inv_some. lia.
    + intros o B c1 A Z L. destruct (ow_b1 _ O _ _ _ A Z L) as (k1 & C1 & C2).
      unfold upd. eqbc; [exists d; split; [reflexivity|lia]|eauto].
    + exact (ow_bw _ O).
    + exact (ow_bd0 _ O).
  - (* LCopy *) dmatch H. inv_some. eapply OW_newchunk; [exact W|exact O|reflexivity..].
  - (* LSpawn *) dmatch H. inv_some. eapply OW_newchunk; [exact W|exact O|reflexivity..].
  - (* LProc *) dmatch H. inv_some. eapply OW_newchunk; [exact W|exact O|reflexivity..].
  - (* LMerge *) dmatch H. inv_some. eapply OW_frame; [exact O|reflexivity..].
Qed.

Lemma fixT_OW w cond t s : TW s -> OW s -> OW (fixT w cond t s).
Proof.
  intros W O. unfold fixT. destruct (th s t) as [T|]; auto.
  destruct (cond s T); auto. apply mv_OW; assumption.
Qed.

Lemma set_ct_OW s c : OW s -> OW (set_ct s c).
Proof. intros O. eapply OW_frame; [exact O|reflexivity..]. Qed.

Lemma fixup_OW D l s : TW s -> OW s -> OW (fixup D l s).
Proof.
  intros W O. destruct l; simpl; auto.
  - destruct (sdx D); auto using fixT_OW.
  - destruct (fix1 D), (fix1leaf D); simpl;
      auto 6 using fixT_OW, fixT_TW, set_ct_OW, set_ct_TW.
  - destruct (fix2 D); auto using fixT_OW, set_ct_OW, set_ct_TW.
  - destruct (cpx D); auto using fixT_OW.
Qed.

Theorem reach_OW D s : reach D s -> OW s.
Proof.
  induction 1 as [|s l s' R IH H].
  - exact init_OW.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    pose proof (reach_TW _ _ R) as W.
    apply fixup_OW; [eapply base_TW; eauto|eapply base_OW; eauto].
Qed.

(** ** No design's addition touches an object: it moves none, frees none, makes none. *)
Definition fr (s : St) := (loc s, no s, birth s, snap s).

Lemma fixT_fr w cond t s : fr (fixT w cond t s) = fr s.
Proof. unfold fixT. destruct (th s t) as [T|]; auto. destruct (cond s T); auto. Qed.

Lemma set_ct_fr s c : fr (set_ct s c) = fr s.
Proof. reflexivity. Qed.

Theorem fix_moves_nothing D l s : fr (fixup D l s) = fr s.
Proof.
  destruct l; simpl; auto.
  - destruct (sdx D); auto using fixT_fr.
  - destruct (fix1 D), (fix1leaf D); simpl; rewrite ?fixT_fr, ?set_ct_fr; reflexivity.
  - destruct (fix2 D); rewrite ?fixT_fr, ?set_ct_fr; reflexivity.
  - destruct (cpx D); auto using fixT_fr.
Qed.

Lemma fixup_loc D l s : loc (fixup D l s) = loc s.
Proof. exact (f_equal (fun p => fst (fst (fst p))) (fix_moves_nothing D l s)). Qed.
Lemma fixup_no D l s : no (fixup D l s) = no s.
Proof. exact (f_equal (fun p => snd (fst (fst p))) (fix_moves_nothing D l s)). Qed.
Lemma fixup_birth D l s : birth (fixup D l s) = birth s.
Proof. exact (f_equal (fun p => snd (fst p)) (fix_moves_nothing D l s)). Qed.

(** Nor does it change the depth of a chunk that exists. *)
Lemma fixT_cd w cond t s c k :
  TW s -> cd s c = Some k -> cd (fixT w cond t s) c = Some k.
Proof.
  intros W A. unfold fixT. destruct (th s t) as [T|]; auto. destruct (cond s T); auto.
  simpl. pose proof (tw_cd _ W _ _ A). unfold upd. eqbc; [lia|exact A].
Qed.

Theorem fix_keeps_chunk_depths D l s c k :
  TW s -> cd s c = Some k -> cd (fixup D l s) c = Some k.
Proof.
  intros W A. destruct l; simpl; auto.
  - destruct (sdx D); auto using fixT_cd.
  - destruct (fix1 D), (fix1leaf D); simpl;
      auto 6 using fixT_cd, fixT_TW, set_ct_TW.
  - destruct (fix2 D); auto using fixT_cd, set_ct_TW.
  - destruct (cpx D); auto using fixT_cd.
Qed.

(** [main] is the design with no addition, and every design's step is [main]'s step followed
    by its addition. *)
Lemma fixup_main l s : fixup D_main l s = s.
Proof. destruct l; reflexivity. Qed.

Theorem step_is_main_then_fixup D s l s' :
  step D s l = Some s' <-> exists s1, step D_main s l = Some s1 /\ s' = fixup D l s1.
Proof.
  unfold step. destruct (base s l) as [s1|].
  - rewrite fixup_main. split.
    + intros H; inversion H; eauto.
    + intros (s2 & H & ->). inversion H; reflexivity.
  - split; [discriminate|]. intros (s2 & H & _). discriminate.
Qed.

(** The states agree but for the counters. *)
Definition eqv (a b : St) : Prop :=
  th a = th b /\ cd a = cd b /\ nc a = nc b /\ fr a = fr b.

(** PR 5's addition is nothing, or one [HM_HH_extend] of one thread that is at depth 1 or
    deeper in a depth-0 chunk. *)
Theorem pr5_fixup_shape l s :
  eqv (fixup D_pr5 l s) s \/
  exists w t T, th s t = Some T /\ exposed s T = true /\ eqv (fixup D_pr5 l s) (ext w t T s).
Proof.
  destruct l; simpl; try (left; repeat split; reflexivity).
  - unfold fixT; simpl. destruct (th s t') as [T|] eqn:HT.
    + destruct (exposed (set_ct s (ct_t1 (ct s))) T) eqn:E.
      * right. exists ByWin, t', T. repeat split; auto.
      * left. repeat split; reflexivity.
    + left. repeat split; reflexivity.
  - unfold fixT; simpl. destruct (th s t) as [T|] eqn:HT.
    + destruct (exposed (set_ct s (ct_t2 (ct s))) T) eqn:E.
      * right. exists ByCol, t, T. repeat split; auto.
      * left. repeat split; reflexivity.
    + left. repeat split; reflexivity.
Qed.

(** ** Births are permanent, and a root-heap object stays where it was born. *)
Lemma base_birth s l s' o B :
  OW s -> base s l = Some s' -> birth s o = Some B -> birth s' o = Some B.
Proof.
  intros O H A. destruct l; cbv beta iota delta [base] in H; dmatch H; inv_some; simpl; auto.
  unfold upd. destruct (Nat.eqb_spec o (no s)); auto.
  subst. destruct (ow_no _ O (no s) (le_n _)). congruence.
Qed.

Lemma step_birth D s l s' o B :
  reach D s -> step D s l = Some s' -> birth s o = Some B -> birth s' o = Some B.
Proof.
  intros R H A. destruct (step_inv _ _ _ _ H) as (s1 & Hb & ->).
  rewrite fixup_birth. eapply base_birth; eauto using reach_OW.
Qed.

Lemma exec_birth D ls : forall s s' o B,
  reach D s -> exec D s ls = Some s' -> birth s o = Some B -> birth s' o = Some B.
Proof.
  induction ls as [|l ls IH]; simpl; intros s s' o B R E A.
  - inversion E; subst; exact A.
  - destruct (step D s l) as [s1|] eqn:S1; try discriminate.
    eapply IH; [eapply r_step; eauto|exact E|eapply step_birth; eauto].
Qed.

(** An object born in a depth-0 chunk is there, in that chunk, in every later state: it is
    never moved and never freed (the root heap is not collected after the boot, issue 115). *)
Theorem root_object_fixed D s o B ls s' :
  reach D s -> birth s o = Some B -> b_cd B = 0 -> exec D s ls = Some s' ->
  loc s' o = Some (b_chk B) /\ cd s' (b_chk B) = Some 0.
Proof.
  intros R A Z E.
  pose proof (exec_birth D ls s s' o B R E A) as A'.
  exact (ow_b0 _ (reach_OW _ _ (exec_reach _ _ _ _ R E)) _ _ A' Z).
Qed.

(** What a thread allocates while it is at depth 0, or in its window, is a root-heap object. *)
Theorem depth0_and_window_objects_root D s o B :
  reach D s -> birth s o = Some B -> b_td B = 0 \/ b_win B = true ->
  loc s o = Some (b_chk B) /\ cd s (b_chk B) = Some 0.
Proof.
  intros R A [Z|Z]; pose proof (reach_OW _ _ R) as O.
  - exact (ow_b0 _ O _ _ A (ow_bd0 _ O _ _ A Z)).
  - exact (ow_b0 _ O _ _ A (ow_bw _ O _ _ A Z)).
Qed.

(** An object born at depth 1 or deeper is never in a depth-0 chunk. *)
Theorem deep_object_stays_deep D s o B c :
  reach D s -> birth s o = Some B -> 0 < b_cd B -> loc s o = Some c -> is0 s c = false.
Proof.
  intros R A Z L. destruct (ow_b1 _ (reach_OW _ _ R) _ _ _ A Z L) as (k & C1 & C2).
  unfold is0. rewrite C1. destruct k; [lia|reflexivity].
Qed.
