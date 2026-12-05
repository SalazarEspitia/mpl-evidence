(** * The other designs, at the same model level.

    - [sdx] ([GC_HH_setDepth] extends when a thread leaves depth 0): no thread ever has a
      window, so nothing a thread allocates at depth 1 or deeper is in the root heap,
      including what the boot allocates between [setDepth] and [Thread.copy].
    - [fix1leaf] (A': the switch-time test reads the leaf heap's depth): the same steps as
      PR 5 on every run in which no thread joins while in its window.
    - [cpx] ([GC_copyThread] extends the calling thread): the window ends at the copy. *)

From Stdlib Require Import Arith Lia Bool PeanoNat List.
From F5 Require Import Model Safety Objects Pr5 Cost.

(** ** [sdx]: no window. *)
Definition NoWinBut (x : option Tid) (s : St) : Prop :=
  forall t T, x <> Some t -> th s t = Some T -> win T = false.
Definition NoWin (s : St) : Prop := NoWinBut None s.

Definition sx (l : Label) : option Tid :=
  match l with LSetDepth t _ => Some t | _ => None end.

Lemma NoWin_weak x s : NoWin s -> NoWinBut x s.
Proof. intros N t T _. apply N. discriminate. Qed.

Lemma upd_th_NoWin s t T' cdf ncf lo n b sn c :
  NoWin s -> win T' = false ->
  NoWin (mkSt (upd (th s) t (Some T')) cdf ncf lo n b sn c).
Proof.
  intros N K t0 T0 _ A. simpl in A. unfold upd in A.
  destruct (Nat.eqb_spec t0 t); subst.
  - inv_some. exact K.
  - apply (N t0 T0); auto. discriminate.
Qed.

Lemma upd_th_NoWinBut s t T' cdf ncf lo n b sn c :
  NoWin s -> NoWinBut (Some t) (mkSt (upd (th s) t (Some T')) cdf ncf lo n b sn c).
Proof.
  intros N t0 T0 Q A. simpl in A. unfold upd in A.
  destruct (Nat.eqb_spec t0 t); subst.
  - congruence.
  - apply (N t0 T0); auto. discriminate.
Qed.

Lemma mv_NoWin w s t T d lf : NoWinBut (Some t) s -> NoWin (mv w t T d lf s).
Proof.
  intros N t0 T0 _ A. unfold mv in A; simpl in A. unfold upd in A.
  destruct (Nat.eqb_spec t0 t); subst.
  - inv_some. reflexivity.
  - apply (N t0 T0); auto. congruence.
Qed.

Lemma set_ct_NoWin s c : NoWin s -> NoWin (set_ct s c).
Proof. intros N. exact N. Qed.

Lemma base_NoWin s l s' : NoWin s -> base s l = Some s' -> NoWinBut (sx l) s'.
Proof.
  intros N H. destruct l; cbv beta iota delta [base] in H; simpl sx.
  - dmatch H. inv_some. exact N.
  - dmatch H; inv_some; apply upd_th_NoWinBut; exact N.
  - dmatch H. inv_some. unfold ext. apply mv_NoWin. apply NoWin_weak; exact N.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some.
    set (s1 := mkSt (upd (th s) t (Some (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))))
                    (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s)).
    assert (N1 : NoWin s1).
    { exact (upd_th_NoWin s t (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))
               (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s) N
               (N t T ltac:(discriminate) HT)). }
    exact (upd_th_NoWin s1 t' (mkTh (dep T') (chk T') (leaf T') true (win T') (home T'))
             (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct_sw (ct s))
             N1 (N t' T' ltac:(discriminate) HT')).
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T && (1 <=? dep T)); try discriminate.
    destruct r as [d|].
    + destruct ((1 <=? d) && (d <=? dep T)); try discriminate. inv_some.
      apply set_ct_NoWin. apply mv_NoWin. apply NoWin_weak; exact N.
    + destruct (is0 s (chk T)).
      * inv_some. exact N.
      * destruct (home T) as [c|]; try discriminate. inv_some.
        apply upd_th_NoWin; [exact N|]. simpl. apply (N t T); auto; discriminate.
  - dmatch H. inv_some. exact N.
  - dmatch H. inv_some. exact N.
  - dmatch H. inv_some. exact N.
  - dmatch H. inv_some. apply upd_th_NoWin; [exact N|reflexivity].
  - dmatch H. inv_some. apply upd_th_NoWin; [exact N|reflexivity].
  - dmatch H. inv_some. apply upd_th_NoWin; [exact N|reflexivity].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    dmatch H. inv_some. apply upd_th_NoWin; [exact N|]. simpl.
    apply (N t T); auto; discriminate.
Qed.

Lemma fixT_NoWin w cond t s : NoWin s -> NoWin (fixT w cond t s).
Proof.
  intros N. unfold fixT. destruct (th s t) as [T|]; auto. destruct (cond s T); auto.
  apply mv_NoWin. apply NoWin_weak; exact N.
Qed.

Lemma fixT_win_NoWin w t s :
  NoWinBut (Some t) s -> NoWin (fixT w (fun _ T => win T) t s).
Proof.
  intros N. unfold fixT. destruct (th s t) as [T|] eqn:HT.
  - destruct (win T) eqn:Wn.
    + apply mv_NoWin. exact N.
    + intros t0 T0 _ A. destruct (Nat.eq_dec t0 t); subst.
      * congruence.
      * apply (N t0 T0); auto. congruence.
  - intros t0 T0 _ A. apply (N t0 T0); auto. intros Q; inversion Q; subst. congruence.
Qed.

Lemma fixup_NoWin D l s : sdx D = true -> NoWinBut (sx l) s -> NoWin (fixup D l s).
Proof.
  intros F N. destruct l; simpl in *; auto.
  - rewrite F. apply fixT_win_NoWin. exact N.
  - destruct (fix1 D), (fix1leaf D); simpl; auto 6 using fixT_NoWin, set_ct_NoWin.
  - destruct (fix2 D); auto using fixT_NoWin, set_ct_NoWin.
  - destruct (cpx D); auto using fixT_NoWin.
Qed.

Theorem sdx_no_window D s : sdx D = true -> reach D s -> NoWin s.
Proof.
  intros F. induction 1 as [|s l s' R IH H].
  - intros t T _ A. unfold init in A; simpl in A. unfold upd in A.
    destruct (Nat.eqb_spec t 0); [|discriminate]. inv_some. reflexivity.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    apply fixup_NoWin; [exact F|]. eapply base_NoWin; eauto.
Qed.

(** With [sdx] and Fix 2 no thread at depth 1 or deeper ever has a depth-0 current chunk. *)
Theorem sdx_never_exposed D s t T :
  sdx D = true -> fix2 D = true -> reach D s -> th s t = Some T -> 0 < dep T ->
  cd s (chk T) <> Some 0.
Proof.
  intros F1 F2 R A P Z.
  assert (X : win T = true) by (apply (reach_NoExp _ _ F2 R t T); auto; discriminate).
  assert (Y : win T = false) by (apply (sdx_no_window _ _ F1 R t T); auto; discriminate).
  congruence.
Qed.

Definition BornNoWin (s : St) : Prop := forall o B, birth s o = Some B -> b_win B = false.

Lemma base_BornNoWin s l s' : NoWin s -> BornNoWin s -> base s l = Some s' -> BornNoWin s'.
Proof.
  intros N I H. destruct l; cbv beta iota delta [base] in H.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T) eqn:HR; try discriminate.
    destruct (cd s (chk T)) as [k|] eqn:Hk; try discriminate. inv_some.
    intros o B A. simpl in A. unfold upd in A.
    destruct (Nat.eqb_spec o (no s)); subst.
    + inv_some. simpl. apply (N t T); auto; discriminate.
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

(** So with [sdx] every object a thread allocates at depth 1 or deeper is born at depth 1 or
    deeper: there is no window exception.  At the boot that includes [amOriginal], which the
    scheduler thread's stack copy refers to ([Sanity.run_sdx_std]). *)
Theorem sdx_all_deep D s o B :
  sdx D = true -> fix2 D = true -> reach D s -> birth s o = Some B -> 0 < b_td B ->
  0 < b_cd B.
Proof.
  intros F1 F2 R A P.
  assert (X : BornNoWin s).
  { clear o B A P. induction R as [|s l s' R IH H].
    - intros o B A. discriminate.
    - destruct (step_inv _ _ _ _ H) as (s1 & Hb & ->).
      intros o B A. rewrite fixup_birth in A. revert o B A.
      eapply base_BornNoWin; eauto using sdx_no_window. }
  eapply reach_BornDeep; eauto.
Qed.

(** ** A': the leaf-heap test. *)
Definition WL (s : St) : Prop := forall t T, th s t = Some T -> win T = true -> leaf T = 0.

(** No thread joins (its leaf heap is replaced by a deeper one, hierarchical-heap.c:331)
    while in its window. *)
Definition mok (s : St) (l : Label) : bool :=
  match l with
  | LMerge t _ => match th s t with Some T => negb (win T) | None => true end
  | _ => true
  end.

Lemma upd_th_WL s t T' cdf ncf lo n b sn c :
  WL s -> (win T' = true -> leaf T' = 0) ->
  WL (mkSt (upd (th s) t (Some T')) cdf ncf lo n b sn c).
Proof.
  intros N K t0 T0 A. simpl in A. unfold upd in A.
  destruct (Nat.eqb_spec t0 t); subst.
  - inv_some. exact K.
  - exact (N t0 T0 A).
Qed.

Lemma mv_WL w s t T d lf : WL s -> WL (mv w t T d lf s).
Proof.
  intros N. unfold mv. apply upd_th_WL; [exact N|]. simpl. discriminate.
Qed.

Lemma set_ct_WL s c : WL s -> WL (set_ct s c).
Proof. intros N. exact N. Qed.

Lemma base_WL s l s' : TW s -> WL s -> mok s l = true -> base s l = Some s' -> WL s'.
Proof.
  intros W N M H. destruct l; cbv beta iota delta [base] in H.
  - dmatch H. inv_some. exact N.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (1 <=? d) eqn:Hd; try discriminate. bsimp.
    destruct (dep T =? 0) eqn:E; bsimp; inv_some.
    + apply upd_th_WL; [exact N|]. simpl. intros _. apply (tw_d0 _ W _ _ HT E).
    + apply upd_th_WL; [exact N|]. simpl. intros X. rewrite (N t T HT X). reflexivity.
  - dmatch H. inv_some. apply mv_WL; exact N.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some.
    set (s1 := mkSt (upd (th s) t (Some (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))))
                    (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s)).
    assert (N1 : WL s1).
    { exact (upd_th_WL s t (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))
               (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s) N (N t T HT)). }
    exact (upd_th_WL s1 t' (mkTh (dep T') (chk T') (leaf T') true (win T') (home T'))
             (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct_sw (ct s))
             N1 (N t' T' HT')).
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T && (1 <=? dep T)); try discriminate.
    destruct r as [d|].
    + destruct ((1 <=? d) && (d <=? dep T)); try discriminate. inv_some.
      apply set_ct_WL. apply mv_WL. exact N.
    + destruct (is0 s (chk T)).
      * inv_some. exact N.
      * destruct (home T) as [c|]; try discriminate. inv_some.
        apply upd_th_WL; [exact N|]. simpl. exact (N t T HT).
  - dmatch H. inv_some. exact N.
  - dmatch H. inv_some. exact N.
  - dmatch H. inv_some. exact N.
  - dmatch H. inv_some. apply upd_th_WL; [exact N|]. simpl. discriminate.
  - dmatch H. inv_some. apply upd_th_WL; [exact N|]. simpl. discriminate.
  - dmatch H. inv_some. apply upd_th_WL; [exact N|]. simpl. discriminate.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    simpl in M. rewrite HT in M. bsimp.
    dmatch H. inv_some. apply upd_th_WL; [exact N|]. simpl. intros X. congruence.
Qed.

Lemma fixT_WL w cond t s : WL s -> WL (fixT w cond t s).
Proof.
  intros N. unfold fixT. destruct (th s t) as [T|]; auto. destruct (cond s T); auto.
  apply mv_WL. exact N.
Qed.

Lemma fixup_WL D l s : WL s -> WL (fixup D l s).
Proof.
  intros N. destruct l; simpl; auto.
  - destruct (sdx D); auto using fixT_WL.
  - destruct (fix1 D), (fix1leaf D); simpl; auto 6 using fixT_WL, set_ct_WL.
  - destruct (fix2 D); auto using fixT_WL, set_ct_WL.
  - destruct (cpx D); auto using fixT_WL.
Qed.

Inductive reach_nm (D : Design) : St -> Prop :=
| rn_init : reach_nm D init
| rn_step s l s' : reach_nm D s -> mok s l = true -> step D s l = Some s' -> reach_nm D s'.

Lemma reach_nm_reach D s : reach_nm D s -> reach D s.
Proof. induction 1; [constructor|eapply r_step; eauto]. Qed.

Lemma reach_nm_WL D s : reach_nm D s -> WL s.
Proof.
  induction 1 as [|s l s' R IH M H].
  - intros t T A. unfold init in A; simpl in A. unfold upd in A.
    destruct (Nat.eqb_spec t 0); [|discriminate]. inv_some. simpl. discriminate.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    apply fixup_WL. eapply base_WL; eauto using reach_TW, reach_nm_reach.
Qed.

Lemma exposed_eq s t T :
  TW s -> NoExp s -> WL s -> th s t = Some T -> exposed s T = exposedL s T.
Proof.
  intros W N L HT. destruct (exposed s T) eqn:E.
  - pose proof (NoExp_exposed _ _ _ N HT E) as Wn.
    unfold exposed in E. unfold exposedL. rewrite (L t T HT Wn).
    apply andb_prop in E. destruct E as [E _]. rewrite E. reflexivity.
  - destruct (exposedL s T) eqn:EL; [|reflexivity].
    pose proof (TW_exposedL _ _ _ W HT EL) as Wn.
    destruct (tw_win _ W _ _ HT Wn) as [P Z].
    unfold exposed in E. apply is0_of in Z. rewrite Z in E.
    apply (proj2 (Nat.ltb_lt _ _)) in P. rewrite P in E. discriminate.
Qed.

Lemma fixT_cond_eq w c1 c2 t s :
  (forall T, th s t = Some T -> c1 s T = c2 s T) -> fixT w c1 t s = fixT w c2 t s.
Proof.
  intros K. unfold fixT. destruct (th s t) as [T|]; [|reflexivity].
  rewrite (K T eq_refl). reflexivity.
Qed.

Lemma fixup_pr5_leaf l s :
  TW s -> NoExpBut (cx l) s -> WL s -> fixup D_pr5 l s = fixup D_leaf l s.
Proof.
  intros W N L. destruct l; try reflexivity.
  simpl. apply fixT_cond_eq. intros T A.
  apply (exposed_eq (set_ct s (ct_t1 (ct s))) t' T); auto using set_ct_TW.
Qed.

Lemma step_pr5_leaf s l :
  TW s -> NoExp s -> WL s -> mok s l = true -> step D_pr5 s l = step D_leaf s l.
Proof.
  intros W N L M. unfold step. destruct (base s l) as [s1|] eqn:B; [|reflexivity].
  f_equal. apply fixup_pr5_leaf.
  - eapply base_TW; eauto.
  - eapply base_NoExp; eauto.
  - eapply base_WL; eauto.
Qed.

(** On runs in which no thread joins while in its window, A' and PR 5 reach the same states
    (counters included): the two tests are the same test. *)
Theorem leaf_equiv s : reach_nm D_pr5 s <-> reach_nm D_leaf s.
Proof.
  split.
  - induction 1 as [|s l s' R IH M H]; [constructor|].
    eapply rn_step; eauto.
    rewrite <- step_pr5_leaf; eauto using reach_TW, reach_nm_reach, reach_nm_WL.
    apply (reach_NoExp D_pr5); auto using reach_nm_reach.
  - induction 1 as [|s l s' R IH M H]; [constructor|].
    eapply rn_step; eauto.
    rewrite step_pr5_leaf; eauto using reach_TW, reach_nm_reach, reach_nm_WL.
    apply (reach_NoExp D_pr5); auto using reach_nm_reach.
Qed.

(** ** [cpx]: the window ends at [Thread.copy]. *)
Theorem copy_settles D s a b s' T :
  cpx D = true -> reach D s -> step D s (LCopy a b) = Some s' ->
  th s' a = Some T -> win T = false.
Proof.
  intros F R H A. destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
  pose proof (base_TW _ _ _ (reach_TW _ _ R) B) as W1.
  simpl in A. rewrite F in A. eapply fixT_exposed_nowin; eauto.
Qed.
