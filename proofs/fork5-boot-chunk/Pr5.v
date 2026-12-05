(** * Fork PR 5: what Fix 2 and Fix 1 give.

    - With Fix 2, a thread at depth 1 or deeper has a depth-0 current chunk only in its window
      ([reach_NoExp]).
    - With Fix 1, a thread's window ends when it is next resumed ([resume_settles]), and it
      never opens again ([settled_forever]).
    - So an object allocated at depth 1 or deeper outside a window is born at depth 1 or
      deeper, stays there, and is never one the barriers skip. *)

From Stdlib Require Import Arith Lia Bool PeanoNat List.
From F5 Require Import Model Safety Objects.

Definition NoExpBut (x : option Tid) (s : St) : Prop :=
  forall t T, x <> Some t -> th s t = Some T -> 0 < dep T -> cd s (chk T) = Some 0 ->
              win T = true.
Definition NoExp (s : St) : Prop := NoExpBut None s.

Lemma NoExp_weak x s : NoExp s -> NoExpBut x s.
Proof. intros N t T _. apply N. discriminate. Qed.

Lemma init_NoExp : NoExp init.
Proof.
  intros t T _ A P Z. unfold init in A; simpl in A. unfold upd in A.
  destruct (Nat.eqb_spec t 0); [|discriminate]. inv_some. simpl in P. lia.
Qed.

Lemma mv_NoExp w s t T d lf :
  TW s -> th s t = Some T -> NoExpBut (Some t) s -> (0 < dep T -> 0 < d) ->
  NoExp (mv w t T d lf s).
Proof.
  intros W HT N Hd t0 T0 _ A P Z. unfold mv in *; simpl in *. unfold upd in A.
  destruct (Nat.eqb_spec t0 t); subst.
  - inv_some. simpl in *. rewrite upd_self in Z. inv_some. specialize (Hd P). lia.
  - destruct (tw_chk _ W _ _ A) as [k Hk]. pose proof (tw_cd _ W _ _ Hk).
    unfold upd in Z. destruct (Nat.eqb_spec (chk T0) (nc s)); [lia|].
    apply (N t0 T0); auto. congruence.
Qed.

Lemma fixT_exposed_NoExp w t s :
  TW s -> NoExpBut (Some t) s -> NoExp (fixT w exposed t s).
Proof.
  intros W N. unfold fixT. destruct (th s t) as [T|] eqn:HT.
  - destruct (exposed s T) eqn:E.
    + unfold ext. apply mv_NoExp; auto.
    + intros t0 T0 _ A P Z. destruct (Nat.eq_dec t0 t); subst.
      * rewrite HT in A. inv_some. unfold exposed in E. apply is0_of in Z.
        rewrite Z in E. apply (proj2 (Nat.ltb_lt _ _)) in P. rewrite P in E. discriminate.
      * apply (N t0 T0); auto. congruence.
  - intros t0 T0 _ A P Z. apply (N t0 T0); auto. intros Q; inversion Q; subst. congruence.
Qed.

Lemma fixT_NoExp w cond t s : TW s -> NoExp s -> NoExp (fixT w cond t s).
Proof.
  intros W N. unfold fixT. destruct (th s t) as [T|] eqn:HT; auto.
  destruct (cond s T); auto. unfold ext. apply mv_NoExp; auto using NoExp_weak.
Qed.

Lemma set_ct_NoExp s c : NoExp s -> NoExp (set_ct s c).
Proof. intros N. exact N. Qed.

Lemma set_ct_NoExpBut x s c : NoExpBut x s -> NoExpBut x (set_ct s c).
Proof. intros N. exact N. Qed.

Lemma upd_th_NoExp s t T' lo n b sn c :
  NoExp s -> (0 < dep T' -> cd s (chk T') = Some 0 -> win T' = true) ->
  NoExp (mkSt (upd (th s) t (Some T')) (cd s) (nc s) lo n b sn c).
Proof.
  intros N K t0 T0 _ A P Z. simpl in *. unfold upd in A.
  destruct (Nat.eqb_spec t0 t); subst.
  - inv_some. auto.
  - apply (N t0 T0); auto. discriminate.
Qed.

Lemma upd_th_NoExpBut s t T' lo n b sn c :
  NoExp s -> NoExpBut (Some t) (mkSt (upd (th s) t (Some T')) (cd s) (nc s) lo n b sn c).
Proof.
  intros N t0 T0 Q A P Z. simpl in *. unfold upd in A.
  destruct (Nat.eqb_spec t0 t); subst.
  - congruence.
  - apply (N t0 T0); auto. discriminate.
Qed.

Lemma newth_NoExp s t' T' d lo n b sn c :
  TW s -> NoExp s -> chk T' = nc s -> (0 < dep T' -> 0 < d) ->
  NoExp (mkSt (upd (th s) t' (Some T')) (upd (cd s) (nc s) (Some d)) (S (nc s)) lo n b sn c).
Proof.
  intros W N E K t0 T0 _ A P Z. simpl in *. unfold upd in A.
  destruct (Nat.eqb_spec t0 t'); subst.
  - inv_some. rewrite E, upd_self in Z. inv_some. specialize (K P). lia.
  - destruct (tw_chk _ W _ _ A) as [k Hk]. pose proof (tw_cd _ W _ _ Hk).
    unfold upd in Z. destruct (Nat.eqb_spec (chk T0) (nc s)); [lia|].
    apply (N t0 T0); auto. discriminate.
Qed.

(** After [main]'s step every thread is fine except, after a collection that falls back to
    the root heap, the collecting thread. *)
Definition cx (l : Label) : option Tid :=
  match l with LCollect t CRoot => Some t | _ => None end.

Lemma base_NoExp s l s' : TW s -> NoExp s -> base s l = Some s' -> NoExpBut (cx l) s'.
Proof.
  intros W N H. destruct l; cbv beta iota delta [base] in H; simpl cx.
  - (* LAlloc *) dmatch H. inv_some. exact N.
  - (* LSetDepth *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (1 <=? d) eqn:Hd; try discriminate. bsimp.
    destruct (dep T =? 0) eqn:E; bsimp; inv_some.
    + apply upd_th_NoExp; [exact N|]. simpl. intros _ Z. apply is0_of; exact Z.
    + apply upd_th_NoExp; [exact N|]. simpl. intros _ Z.
      apply (N t T); auto; [discriminate|lia].
  - (* LExtend *) dmatch H. inv_some. unfold ext. apply mv_NoExp; auto using NoExp_weak.
  - (* LSwitch *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some.
    set (s1 := mkSt (upd (th s) t (Some (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))))
                    (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s)).
    assert (N1 : NoExp s1).
    { apply upd_th_NoExp; [exact N|]. simpl. intros P Z. apply (N t T); auto. discriminate. }
    refine (upd_th_NoExp s1 t' _ (loc s) (no s) (birth s) (snap s) (ct_sw (ct s)) N1 _).
    simpl. intros P Z. apply (N t' T'); auto. discriminate.
  - (* LCollect *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T && (1 <=? dep T)) eqn:G; try discriminate. bsimp.
    destruct r as [d|].
    + destruct ((1 <=? d) && (d <=? dep T)) eqn:G2; try discriminate. bsimp. inv_some.
      cbv beta iota delta [cx].
      apply set_ct_NoExp. apply mv_NoExp; auto using NoExp_weak; intros; lia.
    + cbv beta iota delta [cx]. destruct (is0 s (chk T)) eqn:Z.
      * inv_some. apply NoExp_weak. exact N.
      * destruct (home T) as [c|] eqn:Hh; try discriminate. inv_some.
        apply upd_th_NoExpBut. exact N.
  - (* LMove *) dmatch H. inv_some. exact N.
  - (* LFree *) dmatch H. inv_some. exact N.
  - (* LRelabel *)
    destruct (cd s c) as [k|] eqn:Hc; try discriminate.
    destruct ((1 <=? k) && (1 <=? d)) eqn:G; try discriminate. bsimp. inv_some.
    intros t0 T0 _ A P Z. simpl in *. unfold upd in Z.
    destruct (Nat.eqb_spec (chk T0) c).
    + inv_some. lia.
    + apply (N t0 T0); auto. discriminate.
  - (* LCopy *)
    dmatch H. inv_some. apply newth_NoExp; auto; simpl; intros; lia.
  - (* LSpawn *)
    dmatch H. bsimp. inv_some. apply newth_NoExp; auto; simpl; intros; lia.
  - (* LProc *)
    dmatch H. inv_some. apply newth_NoExp; auto; simpl; intros; lia.
  - (* LMerge *)
    destruct (th s t) as [T|] eqn:HT; try discriminate.
    dmatch H. inv_some. apply upd_th_NoExp; [exact N|]. simpl. intros P Z.
    apply (N t T); auto. discriminate.
Qed.

Lemma fixup_NoExp D l s :
  fix2 D = true -> TW s -> NoExpBut (cx l) s -> NoExp (fixup D l s).
Proof.
  intros F W N. destruct l; simpl in *; auto.
  - destruct (sdx D); auto using fixT_NoExp.
  - destruct (fix1 D), (fix1leaf D); simpl;
      auto 7 using fixT_NoExp, fixT_TW, set_ct_TW, set_ct_NoExp.
  - rewrite F. apply fixT_exposed_NoExp; [apply set_ct_TW; exact W|].
    apply set_ct_NoExpBut. destruct r; [apply NoExp_weak; exact N|exact N].
  - destruct (cpx D); auto using fixT_NoExp.
Qed.

(** With Fix 2: a thread at depth 1 or deeper whose current chunk is in a depth-0 heap is in
    its window (it left depth 0 and has not had a chunk at depth 1 or deeper since). *)
Theorem reach_NoExp D s : fix2 D = true -> reach D s -> NoExp s.
Proof.
  intros F. induction 1 as [|s l s' R IH H].
  - exact init_NoExp.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    pose proof (reach_TW _ _ R) as W.
    apply fixup_NoExp; [exact F|eapply base_TW; eauto|eapply base_NoExp; eauto].
Qed.

(** ** Fix 1: the window ends at the next resume. *)
Lemma fixT_exposed_nowin w t s T :
  TW s -> th (fixT w exposed t s) t = Some T -> win T = false.
Proof.
  intros W. unfold fixT. destruct (th s t) as [T0|] eqn:HT.
  - destruct (exposed s T0) eqn:E.
    + simpl. rewrite upd_self. intros A. inv_some. reflexivity.
    + intros A. rewrite HT in A. inv_some.
      destruct (win T) eqn:Wn; [|reflexivity].
      destruct (tw_win _ W _ _ HT Wn) as [P Z]. unfold exposed in E.
      apply is0_of in Z. rewrite Z in E. apply (proj2 (Nat.ltb_lt _ _)) in P.
      rewrite P in E. discriminate.
  - intros A. congruence.
Qed.

Lemma fixT_keep_nowin w cond t s T :
  (forall T0, th s t = Some T0 -> win T0 = false) ->
  th (fixT w cond t s) t = Some T -> win T = false.
Proof.
  intros K. unfold fixT. destruct (th s t) as [T0|] eqn:HT.
  - destruct (cond s T0).
    + simpl. rewrite upd_self. intros A. inv_some. reflexivity.
    + intros A. apply K. congruence.
  - intros A. congruence.
Qed.

Theorem resume_settles D s a b s' T :
  fix1 D = true -> reach D s -> step D s (LSwitch a b) = Some s' ->
  th s' b = Some T -> win T = false.
Proof.
  intros F R H A. destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
  pose proof (base_TW _ _ _ (reach_TW _ _ R) B) as W1.
  simpl in A. rewrite F in A. simpl in A.
  destruct (fix1leaf D).
  - eapply fixT_keep_nowin; [|exact A]. intros T0 A0.
    eapply fixT_exposed_nowin; [|exact A0]. apply set_ct_TW; exact W1.
  - eapply fixT_exposed_nowin; [|exact A]. apply set_ct_TW; exact W1.
Qed.

(** With both fixes: after a thread is resumed, if it is at depth 1 or deeper its current
    chunk is in a heap at depth 1 or deeper. *)
Theorem resume_off_depth0 D s a b s' T :
  fix1 D = true -> fix2 D = true -> reach D s -> step D s (LSwitch a b) = Some s' ->
  th s' b = Some T -> 0 < dep T -> cd s' (chk T) <> Some 0.
Proof.
  intros F1 F2 R H A P Z.
  pose proof (resume_settles _ _ _ _ _ _ F1 R H A) as Wn.
  pose proof (reach_NoExp _ _ F2 (r_step _ _ _ _ R H)) as N.
  assert (Q : win T = true) by (apply (N b T); auto; discriminate). congruence.
Qed.

(** A thread at depth 1 or deeper that is out of its window stays so, in every design:
    no step takes a thread back to depth 0, and the window opens only on leaving depth 0. *)
Definition Settled (t : Tid) (s : St) : Prop :=
  exists T, th s t = Some T /\ 0 < dep T /\ win T = false.

Lemma mv_settled w s t T d lf t0 :
  th s t = Some T -> Settled t0 s -> Settled t0 (mv w t T d lf s).
Proof.
  intros HT (T0 & A & P & Q). unfold Settled, mv; simpl. unfold upd.
  destruct (Nat.eqb_spec t0 t); subst.
  - rewrite HT in A. inv_some. eexists; split; [reflexivity|]. simpl. auto.
  - eauto.
Qed.

Lemma fixT_settled w cond t s t0 : Settled t0 s -> Settled t0 (fixT w cond t s).
Proof.
  intros S. unfold fixT. destruct (th s t) as [T|] eqn:HT; auto.
  destruct (cond s T); auto. apply mv_settled; auto.
Qed.

Lemma set_ct_settled s c t0 : Settled t0 s -> Settled t0 (set_ct s c).
Proof. intros S. exact S. Qed.

Lemma upd_th_settled s t T T' lo n b sn c t0 cdf ncf :
  th s t = Some T -> (0 < dep T -> win T = false -> 0 < dep T' /\ win T' = false) ->
  Settled t0 s ->
  Settled t0 (mkSt (upd (th s) t (Some T')) cdf ncf lo n b sn c).
Proof.
  intros HT K (T0 & A & P & Q). unfold Settled; simpl. unfold upd.
  destruct (Nat.eqb_spec t0 t); subst.
  - rewrite HT in A. inv_some. destruct (K P Q). eauto.
  - eauto.
Qed.

Lemma newth_settled s t' T' lo n b sn c t0 cdf ncf :
  th s t' = None -> Settled t0 s ->
  Settled t0 (mkSt (upd (th s) t' (Some T')) cdf ncf lo n b sn c).
Proof.
  intros HT (T0 & A & P & Q). unfold Settled; simpl. unfold upd.
  destruct (Nat.eqb_spec t0 t'); subst; [congruence|eauto].
Qed.

Lemma base_settled s l s' t0 : base s l = Some s' -> Settled t0 s -> Settled t0 s'.
Proof.
  intros H S. destruct l; cbv beta iota delta [base] in H.
  - dmatch H. inv_some. exact S.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (1 <=? d) eqn:Hd; try discriminate. bsimp.
    destruct (dep T =? 0) eqn:E; bsimp; inv_some.
    + eapply upd_th_settled; [exact HT| |exact S]. simpl. intros; lia.
    + eapply upd_th_settled; [exact HT| |exact S]. simpl. intros; split; [lia|assumption].
  - dmatch H. inv_some. apply mv_settled; auto.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    destruct (run T && negb (run T') && negb (t =? t')) eqn:G; try discriminate. bsimp.
    inv_some.
    set (s1 := mkSt (upd (th s) t (Some (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))))
                    (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s)).
    assert (S1 : Settled t0 s1).
    { unfold s1. eapply upd_th_settled; [exact HT| |exact S].
      simpl. intros P Q; exact (conj P Q). }
    assert (HT1 : th s1 t' = Some T').
    { simpl. unfold upd. destruct (Nat.eqb_spec t' t); [congruence|exact HT']. }
    eapply (upd_th_settled s1 t' T'); [exact HT1| |exact S1].
    simpl. intros P Q; exact (conj P Q).
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T && (1 <=? dep T)); try discriminate.
    destruct r as [d|].
    + destruct ((1 <=? d) && (d <=? dep T)); try discriminate. inv_some.
      apply set_ct_settled. apply mv_settled; auto.
    + destruct (is0 s (chk T)).
      * inv_some. exact S.
      * destruct (home T) as [c|]; try discriminate. inv_some.
        eapply upd_th_settled; [exact HT| |exact S]. simpl. intros P Q; exact (conj P Q).
  - dmatch H. inv_some. exact S.
  - dmatch H. inv_some. exact S.
  - dmatch H. inv_some. exact S.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some. apply newth_settled; auto.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some. apply newth_settled; auto.
  - destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    inv_some. apply newth_settled; auto.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    dmatch H. inv_some.
    eapply upd_th_settled; [exact HT| |exact S]. simpl. intros P Q; exact (conj P Q).
Qed.

Lemma fixup_settled D l s t0 : Settled t0 s -> Settled t0 (fixup D l s).
Proof.
  intros S. destruct l; simpl; auto.
  - destruct (sdx D); auto using fixT_settled.
  - destruct (fix1 D), (fix1leaf D); simpl; auto 6 using fixT_settled, set_ct_settled.
  - destruct (fix2 D); auto using fixT_settled, set_ct_settled.
  - destruct (cpx D); auto using fixT_settled.
Qed.

Theorem settled_forever D s l s' t :
  step D s l = Some s' -> Settled t s -> Settled t s'.
Proof.
  intros H S. destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
  apply fixup_settled. eapply base_settled; eauto.
Qed.

(** ** Where objects are born. *)
Definition BornDeep (s : St) : Prop :=
  forall o B, birth s o = Some B -> 0 < b_td B -> b_win B = false -> 0 < b_cd B.

Lemma base_BornDeep s l s' :
  NoExp s -> BornDeep s -> base s l = Some s' -> BornDeep s'.
Proof.
  intros N I H. destruct l; cbv beta iota delta [base] in H.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T) eqn:HR; try discriminate.
    destruct (cd s (chk T)) as [k|] eqn:Hk; try discriminate. inv_some.
    intros o B A P Q. simpl in A. unfold upd in A.
    destruct (Nat.eqb_spec o (no s)); subst.
    + inv_some. simpl in *. destruct k; [|lia].
      assert (X : win T = true) by (apply (N t T); auto; discriminate). congruence.
    + eapply I; eauto.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
  - dmatch H; inv_some; exact I.
Qed.

(** With Fix 2: an object allocated by a thread at depth 1 or deeper, outside its window, is
    born in a chunk at depth 1 or deeper. *)
Theorem reach_BornDeep D s : fix2 D = true -> reach D s -> BornDeep s.
Proof.
  intros F. induction 1 as [|s l s' R IH H].
  - intros o B A. discriminate.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    intros o Bo A. rewrite fixup_birth in A. revert o Bo A.
    eapply base_BornDeep; eauto using reach_NoExp.
Qed.

(** ... and it is never in a depth-0 chunk afterwards. *)
Theorem post_window_object_never_root D s o B c :
  fix2 D = true -> reach D s -> birth s o = Some B -> 0 < b_td B -> b_win B = false ->
  loc s o = Some c -> is0 s c = false.
Proof.
  intros F R A P Q L.
  eapply deep_object_stays_deep; eauto. eapply reach_BornDeep; eauto.
Qed.

(** ** The barriers' depth-0 skip (assign.c:18, :47, :208, :213): the object's heap is at
    depth 0. *)
Definition skips (s : St) (o : Oid) : bool :=
  match loc s o with Some c => is0 s c | None => false end.

(** With Fix 2, the skip applies only to objects born in a depth-0 chunk by a thread at
    depth 0 or in its window; such an object is still in the chunk it was born in. *)
Theorem skip_only_root_born D s o :
  fix2 D = true -> reach D s -> skips s o = true ->
  exists B, birth s o = Some B /\ b_cd B = 0 /\ (b_td B = 0 \/ b_win B = true) /\
            loc s o = Some (b_chk B).
Proof.
  intros F R K. unfold skips in K. destruct (loc s o) as [c|] eqn:L; [|discriminate].
  pose proof (reach_OW _ _ R) as O.
  destruct (ow_born _ O _ _ L) as [B A]. exists B. split; [exact A|].
  destruct (b_cd B) eqn:Z.
  - split; [reflexivity|]. split.
    + destruct (b_td B) eqn:Td; [left; reflexivity|].
      destruct (b_win B) eqn:Wn; [right; reflexivity|].
      pose proof (reach_BornDeep _ _ F R o B A) as X. rewrite Td, Wn, Z in X.
      specialize (X ltac:(lia) eq_refl). lia.
    + destruct (ow_b0 _ O _ _ A Z) as [L' _]. congruence.
  - assert (X : is0 s c = false).
    { eapply deep_object_stays_deep; eauto. lia. }
    congruence.
Qed.

(** An object allocated at depth 1 or deeper outside a window is never skipped. *)
Theorem post_window_object_barriered D s o B :
  fix2 D = true -> reach D s -> birth s o = Some B -> 0 < b_td B -> b_win B = false ->
  skips s o = false.
Proof.
  intros F R A P Q. unfold skips. destruct (loc s o) as [c|] eqn:L; [|reflexivity].
  eapply post_window_object_never_root; eauto.
Qed.

(** A skipped object never moves and is never freed, in any later state. *)
Theorem skipped_object_fixed D s o ls s' :
  fix2 D = true -> reach D s -> skips s o = true -> exec D s ls = Some s' ->
  loc s' o = loc s o /\ skips s' o = true.
Proof.
  intros F R K E.
  destruct (skip_only_root_born _ _ _ F R K) as (B & A & Z & _ & L).
  destruct (root_object_fixed _ _ _ _ _ _ R A Z E) as [L' C'].
  split; [congruence|]. unfold skips. rewrite L'. apply is0_of. exact C'.
Qed.
