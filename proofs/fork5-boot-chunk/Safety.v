(** * Fork PR 5: safety.  Invariants of every design, then what Fix 1 and Fix 2 add. *)

From Stdlib Require Import Arith Lia Bool PeanoNat List.
From F5 Require Import Model.

Lemma is0_true s c : is0 s c = true -> cd s c = Some 0.
Proof. unfold is0. destruct (cd s c) as [[|k]|]; congruence. Qed.

Lemma is0_false s c : is0 s c = false -> cd s c <> Some 0.
Proof. unfold is0. destruct (cd s c) as [[|k]|]; congruence. Qed.

Lemma is0_of s c : cd s c = Some 0 -> is0 s c = true.
Proof. unfold is0. intros ->. reflexivity. Qed.

Ltac inv_some :=
  cbv zeta in *;
  repeat match goal with
  | H : Some _ = Some _ |- _ => inversion H; subst; clear H
  | H : Some _ = None |- _ => discriminate H
  | H : None = Some _ |- _ => discriminate H
  end.

Ltac dmatch H :=
  repeat match type of H with
  | match ?x with _ => _ end = _ => destruct x eqn:?; try discriminate
  | (if ?b then _ else _) = _ => destruct b eqn:?; try discriminate
  end.

Ltac bsimp :=
  repeat match goal with
  | H : _ && _ = true |- _ => apply andb_prop in H; destruct H
  | H : negb _ = true |- _ => apply negb_true_iff in H
  | H : (_ <=? _) = true |- _ => apply Nat.leb_le in H
  | H : (_ <=? _) = false |- _ => apply Nat.leb_gt in H
  | H : (_ <? _) = true |- _ => apply Nat.ltb_lt in H
  | H : (_ <? _) = false |- _ => apply Nat.ltb_ge in H
  | H : (_ =? _) = true |- _ => apply Nat.eqb_eq in H
  | H : (_ =? _) = false |- _ => apply Nat.eqb_neq in H
  | H : is0 _ _ = true |- _ => apply is0_true in H
  | H : is0 _ _ = false |- _ => apply is0_false in H
  end.

Ltac eqbc :=
  repeat match goal with
  | H : context [Nat.eqb ?a ?b] |- _ => destruct (Nat.eqb_spec a b); subst
  | |- context [Nat.eqb ?a ?b] => destruct (Nat.eqb_spec a b); subst
  end.

(** ** Threads and chunks (every design). *)
Record TW (s : St) : Prop := {
  tw_chk : forall t T, th s t = Some T -> exists k, cd s (chk T) = Some k;
  tw_cd : forall c k, cd s c = Some k -> c < nc s;
  tw_home : forall t T c, th s t = Some T -> home T = Some c -> cd s c = Some 0;
  tw_d0 : forall t T, th s t = Some T -> dep T = 0 ->
            cd s (chk T) = Some 0 /\ leaf T = 0 /\ win T = false /\ home T = None;
  tw_win : forall t T, th s t = Some T -> win T = true -> 0 < dep T /\ cd s (chk T) = Some 0;
  tw_leaf : forall t T, th s t = Some T -> 0 < dep T -> leaf T = 0 -> win T = true }.

Ltac facts W :=
  repeat match goal with
  | H : th ?s ?t = Some ?T |- _ =>
      lazymatch goal with
      | _ : forall c, home T = Some c -> _ |- _ => fail
      | _ =>
          let k := fresh "k" in let Hk := fresh "Hk" in
          destruct (tw_chk _ W _ _ H) as [k Hk];
          pose proof (tw_cd _ W _ _ Hk);
          pose proof (fun c => tw_home _ W _ _ c H);
          pose proof (tw_d0 _ W _ _ H);
          pose proof (tw_win _ W _ _ H);
          pose proof (tw_leaf _ W _ _ H)
      end
  end.

Ltac cdfacts W :=
  repeat match goal with
  | H : cd ?s ?c = Some ?k |- _ =>
      lazymatch goal with
      | _ : c < nc s |- _ => fail
      | _ => pose proof (tw_cd _ W _ _ H)
      end
  end.

Ltac fin :=
  simpl in *; inv_some; simpl in *;
  try solve [ eauto | congruence | lia | intuition (eauto; congruence || lia)
            | exfalso; intuition (congruence || lia) ].

Lemma init_TW : TW init.
Proof.
  constructor; unfold init; simpl; intros; unfold upd in *; eqbc; fin.
Qed.

Lemma mv_TW w s t T d lf :
  TW s -> th s t = Some T ->
  (dep T = 0 -> d = 0 /\ lf = 0) -> (0 < dep T -> 0 < d /\ 0 < lf) ->
  TW (mv w t T d lf s).
Proof.
  intros W HT H0 H1.
  destruct (tw_chk _ W _ _ HT) as [kT HkT]. pose proof (tw_cd _ W _ _ HkT) as LT.
  constructor; unfold mv; simpl.
  - intros t0 T0 A. unfold upd in *. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. simpl. eqbc; fin.
    + destruct (tw_chk _ W _ _ A) as [k Hk]. eqbc; fin.
  - intros c k A. unfold upd in *. eqbc; fin. pose proof (tw_cd _ W _ _ A). lia.
  - intros t0 T0 c A B. unfold upd in *. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. simpl in *. destruct (exposed s T) eqn:E.
      * inv_some. unfold exposed in E. bsimp. eqbc; fin.
      * pose proof (tw_home _ W _ _ _ HT B) as C. pose proof (tw_cd _ W _ _ C).
        eqbc; fin.
    + pose proof (tw_home _ W _ _ _ A B) as C. pose proof (tw_cd _ W _ _ C). eqbc; fin.
  - intros t0 T0 A B. unfold upd in *. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. simpl in *. destruct (H0 B) as [-> ->].
      assert (E : exposed s T = false) by (unfold exposed; rewrite B; reflexivity).
      rewrite E. destruct (tw_d0 _ W _ _ HT B) as (_ & _ & _ & Hh).
      eqbc; fin.
    + destruct (tw_d0 _ W _ _ A B) as (C1 & C2 & C3 & C4).
      pose proof (tw_cd _ W _ _ C1). eqbc; fin.
  - intros t0 T0 A B. unfold upd in *. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. simpl in *. discriminate.
    + destruct (tw_win _ W _ _ A B) as (C1 & C2).
      pose proof (tw_cd _ W _ _ C2). eqbc; fin.
  - intros t0 T0 A B C. unfold upd in *. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. simpl in *. destruct (H1 B). lia.
    + exact (tw_leaf _ W _ _ A B C).
Qed.

Lemma ext_TW w s t T : TW s -> th s t = Some T -> TW (ext w t T s).
Proof. intros. unfold ext. apply mv_TW; auto; intros; lia. Qed.

Lemma set_ct_TW s c : TW s -> TW (set_ct s c).
Proof. intros [A B C D E F]. constructor; simpl; eauto. Qed.

(** What [TW] says about one thread record. *)
Definition thok (s : St) (T : Th) : Prop :=
  (exists k, cd s (chk T) = Some k) /\
  (forall c, home T = Some c -> cd s c = Some 0) /\
  (dep T = 0 -> cd s (chk T) = Some 0 /\ leaf T = 0 /\ win T = false /\ home T = None) /\
  (win T = true -> 0 < dep T /\ cd s (chk T) = Some 0) /\
  (0 < dep T -> leaf T = 0 -> win T = true).

Lemma TW_thok s t T : TW s -> th s t = Some T -> thok s T.
Proof.
  intros W H. repeat split.
  - exact (tw_chk _ W _ _ H).
  - intros c. exact (tw_home _ W _ _ c H).
  - apply (tw_d0 _ W _ _ H); assumption.
  - apply (tw_d0 _ W _ _ H); assumption.
  - apply (tw_d0 _ W _ _ H); assumption.
  - apply (tw_d0 _ W _ _ H); assumption.
  - apply (tw_win _ W _ _ H); assumption.
  - apply (tw_win _ W _ _ H); assumption.
  - exact (tw_leaf _ W _ _ H).
Qed.

Lemma thok_run s T r :
  thok s T -> thok s (mkTh (dep T) (chk T) (leaf T) r (win T) (home T)).
Proof. intros K. exact K. Qed.

Lemma upd_th_TW s t T' lo n b sn c :
  TW s -> thok s T' ->
  TW (mkSt (upd (th s) t (Some T')) (cd s) (nc s) lo n b sn c).
Proof.
  intros W (A1 & A2 & A3 & A4 & A5).
  constructor; simpl.
  - intros t0 T0 A. unfold upd in A. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. exact A1.
    + exact (tw_chk _ W _ _ A).
  - exact (tw_cd _ W).
  - intros t0 T0 c0 A. unfold upd in A. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. apply A2.
    + exact (tw_home _ W _ _ c0 A).
  - intros t0 T0 A. unfold upd in A. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. exact A3.
    + exact (tw_d0 _ W _ _ A).
  - intros t0 T0 A. unfold upd in A. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. exact A4.
    + exact (tw_win _ W _ _ A).
  - intros t0 T0 A. unfold upd in A. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. exact A5.
    + exact (tw_leaf _ W _ _ A).
Qed.

Lemma new_chunk_TW s d lo n b sn c :
  TW s -> TW (mkSt (th s) (upd (cd s) (nc s) (Some d)) (S (nc s)) lo n b sn c).
Proof.
  intros W. constructor; simpl.
  - intros t0 T0 A. destruct (tw_chk _ W _ _ A) as [k Hk]. unfold upd. eqbc; eauto.
  - intros c0 k A. unfold upd in A. eqbc; [lia|]. pose proof (tw_cd _ W _ _ A). lia.
  - intros t0 T0 c0 A B. pose proof (tw_home _ W _ _ _ A B) as C.
    pose proof (tw_cd _ W _ _ C). unfold upd. eqbc; [lia|exact C].
  - intros t0 T0 A B. destruct (tw_d0 _ W _ _ A B) as (C1 & C2 & C3 & C4).
    pose proof (tw_cd _ W _ _ C1). unfold upd. eqbc; [lia|auto].
  - intros t0 T0 A B. destruct (tw_win _ W _ _ A B) as (C1 & C2).
    pose proof (tw_cd _ W _ _ C2). unfold upd. eqbc; [lia|auto].
  - exact (tw_leaf _ W).
Qed.

Lemma relabel_TW s c k d lo n b sn ctr :
  TW s -> cd s c = Some k -> 1 <= k -> 1 <= d ->
  TW (mkSt (th s) (upd (cd s) c (Some d)) (nc s) lo n b sn ctr).
Proof.
  intros W Hc Hk Hd. constructor; simpl.
  - intros t0 T0 A. destruct (tw_chk _ W _ _ A) as [k0 Hk0]. unfold upd. eqbc; eauto.
  - intros c0 k0 A. unfold upd in A. eqbc.
    + exact (tw_cd _ W _ _ Hc).
    + exact (tw_cd _ W _ _ A).
  - intros t0 T0 c0 A B. pose proof (tw_home _ W _ _ _ A B) as C.
    unfold upd. eqbc; [|exact C]. rewrite Hc in C. inv_some. lia.
  - intros t0 T0 A B. destruct (tw_d0 _ W _ _ A B) as (C1 & C2 & C3 & C4).
    unfold upd. eqbc; [|auto]. rewrite Hc in C1. inv_some. lia.
  - intros t0 T0 A B. destruct (tw_win _ W _ _ A B) as (C1 & C2).
    unfold upd. eqbc; [|auto]. rewrite Hc in C2. inv_some. lia.
  - exact (tw_leaf _ W).
Qed.

Lemma same_tc_TW s lo n b sn c :
  TW s -> TW (mkSt (th s) (cd s) (nc s) lo n b sn c).
Proof. intros [A B C D E F]. constructor; simpl; eauto. Qed.

Lemma upd_self (A : Type) (f : nat -> A) k v : upd f k v k = v.
Proof. unfold upd. rewrite Nat.eqb_refl. reflexivity. Qed.

Lemma newth_TW s t' T' d lo n b sn c :
  TW s -> chk T' = nc s -> home T' = None -> win T' = false ->
  (dep T' = 0 -> d = 0 /\ leaf T' = 0) -> (0 < dep T' -> 0 < leaf T') ->
  TW (mkSt (upd (th s) t' (Some T')) (upd (cd s) (nc s) (Some d)) (S (nc s)) lo n b sn c).
Proof.
  intros W E Hh Hw Hd0 Hl.
  apply (upd_th_TW (mkSt (th s) (upd (cd s) (nc s) (Some d)) (S (nc s)) lo n b sn c)
                   t' T' lo n b sn c).
  - apply new_chunk_TW; exact W.
  - unfold thok; simpl. rewrite E, upd_self.
    repeat split; intros; try congruence; eauto;
      try solve [match goal with X : dep T' = 0 |- _ => destruct (Hd0 X); subst; auto end];
      try solve [match goal with X : 0 < dep T' |- _ => specialize (Hl X); lia end].
Qed.

Lemma base_TW s l s' : TW s -> base s l = Some s' -> TW s'.
Proof.
  intros W H. destruct l; cbv beta iota delta [base] in H.
  - (* LAlloc *) dmatch H. inv_some. apply same_tc_TW; exact W.
  - (* LSetDepth *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (1 <=? d) eqn:Hd; try discriminate. bsimp.
    destruct (TW_thok _ _ _ W HT) as (A1 & A2 & A3 & A4 & A5).
    destruct (dep T =? 0) eqn:E; bsimp; inv_some.
    + apply upd_th_TW; [exact W|]. destruct (A3 E) as (B1 & B2 & B3 & B4).
      repeat split; simpl; intros; simpl in *; auto; try lia; try solve [apply is0_of; assumption].
    + apply upd_th_TW; [exact W|].
      repeat split; simpl; intros; simpl in *; auto; try lia;
        try solve [apply A4; assumption]; try solve [apply A5; lia].
  - (* LExtend *) dmatch H. inv_some. eapply ext_TW; eauto.
  - (* LSwitch *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some.
    pose proof (TW_thok _ _ _ W HT) as K. pose proof (TW_thok _ _ _ W HT') as K'.
    set (s1 := mkSt (upd (th s) t (Some (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))))
                    (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s)).
    assert (W1 : TW s1).
    { exact (upd_th_TW s t _ (loc s) (no s) (birth s) (snap s) (ct s) W (thok_run s T false K)). }
    exact (upd_th_TW s1 t' _ (loc s) (no s) (birth s) (snap s) (ct_sw (ct s)) W1
             (thok_run s T' true K')).
  - (* LCollect *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T && (1 <=? dep T)) eqn:G; try discriminate. bsimp.
    destruct r as [d|].
    + destruct ((1 <=? d) && (d <=? dep T)) eqn:G2; try discriminate. bsimp. inv_some.
      apply set_ct_TW. apply mv_TW; auto; intros; lia.
    + destruct (is0 s (chk T)) eqn:Z.
      * inv_some. apply set_ct_TW; exact W.
      * destruct (home T) as [c|] eqn:Hh; try discriminate. inv_some. bsimp.
        destruct (TW_thok _ _ _ W HT) as (A1 & A2 & A3 & A4 & A5).
        apply upd_th_TW; [exact W|].
        repeat split; simpl; intros; simpl in *; inv_some; eauto; try lia;
          try solve [match goal with M : win T = true |- _ => destruct (A4 M); contradiction end].
  - (* LMove *) dmatch H. inv_some. apply same_tc_TW; exact W.
  - (* LFree *) dmatch H. inv_some. apply same_tc_TW; exact W.
  - (* LRelabel *)
    destruct (cd s c) as [k|] eqn:Hc; try discriminate.
    dmatch H. bsimp. inv_some. eapply relabel_TW; eauto.
  - (* LCopy *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some. apply newth_TW; simpl; auto; intros; lia.
  - (* LSpawn *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. bsimp. inv_some. apply newth_TW; simpl; auto; intros; lia.
  - (* LProc *)
    destruct (th s t') as [T'|] eqn:HT'; try discriminate. inv_some.
    apply newth_TW; simpl; auto; intros; lia.
  - (* LMerge *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    dmatch H. bsimp. inv_some.
    destruct (TW_thok _ _ _ W HT) as (A1 & A2 & A3 & A4 & A5).
    apply upd_th_TW; [exact W|].
    repeat split; simpl; intros; simpl in *; auto; try lia;
      try solve [apply A3; assumption]; try solve [apply A4; assumption];
      try solve [apply A5; lia].
Qed.

Lemma fixT_TW w cond t s : TW s -> TW (fixT w cond t s).
Proof.
  intros W. unfold fixT. destruct (th s t) as [T|] eqn:HT; auto.
  destruct (cond s T); auto. eapply ext_TW; eauto.
Qed.

Lemma fixup_TW D l s : TW s -> TW (fixup D l s).
Proof.
  intros W. destruct l; simpl; auto.
  - destruct (sdx D); auto using fixT_TW.
  - destruct (fix1 D), (fix1leaf D); simpl; auto using fixT_TW, set_ct_TW.
  - destruct (fix2 D); auto using fixT_TW, set_ct_TW.
  - destruct (cpx D); auto using fixT_TW.
Qed.

Lemma step_inv D s l s' :
  step D s l = Some s' -> exists s1, base s l = Some s1 /\ s' = fixup D l s1.
Proof.
  unfold step. destruct (base s l) as [s1|]; intros H; inversion H. eauto.
Qed.

Theorem reach_TW D s : reach D s -> TW s.
Proof.
  induction 1 as [|s l s' R IH H].
  - exact init_TW.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    apply fixup_TW. eapply base_TW; eauto.
Qed.
