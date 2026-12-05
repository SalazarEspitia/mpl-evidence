(** * Fork PR 5: cost.  How many tests a design adds, how often its extend fires, and how
    many depth-0 chunks a thread leaves behind. *)

From Stdlib Require Import Arith Lia Bool PeanoNat List.
From F5 Require Import Model Safety Objects Pr5.

(** ** Tests: one per thread switch (Fix 1 or A'), one per local collection (Fix 2). *)
Definition swt (D : Design) : bool := fix1 D || fix1leaf D.

Record CI (D : Design) (s : St) : Prop := {
  ci_t1 : tst1 (ct s) = if swt D then nsw (ct s) else 0;
  ci_t2 : tst2 (ct s) = if fix2 D then ncol (ct s) else 0;
  ci_f2 : f2 (ct s) <= tst2 (ct s) }.

Lemma base_ct s l s' :
  base s l = Some s' ->
  tst1 (ct s') = tst1 (ct s) /\ tst2 (ct s') = tst2 (ct s) /\ f2 (ct s') = f2 (ct s) /\
  nsw (ct s') = (match l with LSwitch _ _ => S (nsw (ct s)) | _ => nsw (ct s) end) /\
  ncol (ct s') = (match l with LCollect _ _ => S (ncol (ct s)) | _ => ncol (ct s) end).
Proof.
  intros H. destruct l; cbv beta iota delta [base] in H; dmatch H; inv_some; simpl;
    repeat split; reflexivity.
Qed.

Lemma fixT_ct w cond t s :
  nsw (ct (fixT w cond t s)) = nsw (ct s) /\ ncol (ct (fixT w cond t s)) = ncol (ct s) /\
  tst1 (ct (fixT w cond t s)) = tst1 (ct s) /\ tst2 (ct (fixT w cond t s)) = tst2 (ct s) /\
  f2 (ct s) <= f2 (ct (fixT w cond t s)) /\
  f2 (ct (fixT w cond t s)) <= f2 (ct s) + (match w with ByCol => 1 | _ => 0 end).
Proof.
  unfold fixT. destruct (th s t) as [T|]; [destruct (cond s T)|]; destruct w; simpl;
    repeat split; lia.
Qed.

Ltac fx :=
  repeat match goal with
  | |- context [fixT ?w ?c ?t ?x] => generalize (fixT_ct w c t x); generalize (fixT w c t x)
  end;
  intros; simpl in *;
  repeat match goal with H : _ /\ _ |- _ => destruct H end;
  repeat split; try lia.

Lemma fixup_ct D l s :
  nsw (ct (fixup D l s)) = nsw (ct s) /\ ncol (ct (fixup D l s)) = ncol (ct s) /\
  tst1 (ct (fixup D l s)) =
    (match l with LSwitch _ _ => if swt D then S (tst1 (ct s)) else tst1 (ct s)
                | _ => tst1 (ct s) end) /\
  tst2 (ct (fixup D l s)) =
    (match l with LCollect _ _ => if fix2 D then S (tst2 (ct s)) else tst2 (ct s)
                | _ => tst2 (ct s) end) /\
  f2 (ct s) <= f2 (ct (fixup D l s)) /\
  f2 (ct (fixup D l s)) <=
    f2 (ct s) + (match l with LCollect _ _ => if fix2 D then 1 else 0 | _ => 0 end).
Proof.
  destruct l; simpl; unfold swt; try (repeat split; lia).
  - destruct (sdx D); fx.
  - destruct (fix1 D), (fix1leaf D); simpl; fx.
  - destruct (fix2 D); fx.
  - destruct (cpx D); fx.
Qed.

Theorem reach_CI D s : reach D s -> CI D s.
Proof.
  induction 1 as [|s l s' R [I1 I2 I3] H].
  - constructor; simpl; destruct (swt D), (fix2 D); auto.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    destruct (base_ct _ _ _ B) as (b1 & b2 & b3 & b4 & b5).
    destruct (fixup_ct D l s1) as (g1 & g2 & g3 & g4 & g5 & g6).
    constructor; revert I1 I2 I3 b1 b2 b3 b4 b5 g1 g2 g3 g4 g5 g6;
      destruct l; destruct (swt D), (fix2 D); simpl; intros; lia.
Qed.

(** PR 5: exactly one added test per thread switch and one per local collection, and at most
    one added extend per collection. *)
Theorem pr5_tests s :
  reach D_pr5 s ->
  tst1 (ct s) = nsw (ct s) /\ tst2 (ct s) = ncol (ct s) /\ f2 (ct s) <= ncol (ct s).
Proof. intros R. destruct (reach_CI _ _ R) as [A B C]. simpl in *. repeat split; lia. Qed.

(** A design without a switch-time test adds nothing to a thread switch. *)
Theorem no_switch_test D s : swt D = false -> reach D s -> tst1 (ct s) = 0.
Proof. intros F R. destruct (reach_CI _ _ R) as [A _ _]. rewrite F in A. exact A. Qed.

(** ** A thread leaves depth 0 at most once. *)
Record WI (s : St) : Prop := {
  wi_none : forall t, th s t = None -> wins (ct s) t = 0;
  wi_d0 : forall t T, th s t = Some T -> dep T = 0 -> wins (ct s) t = 0;
  wi_le : forall t, wins (ct s) t <= 1 }.

Lemma WI_same s s2 : WI s -> th s2 = th s -> wins (ct s2) = wins (ct s) -> WI s2.
Proof. intros [A B C] E1 E2. constructor; rewrite ?E1, ?E2; assumption. Qed.

Lemma WI_upd s t T T' cdf ncf lo n b sn c :
  WI s -> th s t = Some T -> (dep T' = 0 -> dep T = 0) -> wins c = wins (ct s) ->
  WI (mkSt (upd (th s) t (Some T')) cdf ncf lo n b sn c).
Proof.
  intros [A B C] HT K E. constructor; simpl; rewrite ?E.
  - intros t0 X. unfold upd in X. destruct (Nat.eqb_spec t0 t); [discriminate|auto].
  - intros t0 T0 X Z. unfold upd in X. destruct (Nat.eqb_spec t0 t); subst.
    + inv_some. eauto.
    + eauto.
  - exact C.
Qed.

Lemma WI_new s t' T' cdf ncf lo n b sn c :
  WI s -> th s t' = None -> wins c = wins (ct s) ->
  WI (mkSt (upd (th s) t' (Some T')) cdf ncf lo n b sn c).
Proof.
  intros [A B C] HT E. constructor; simpl; rewrite ?E.
  - intros t0 X. unfold upd in X. destruct (Nat.eqb_spec t0 t'); [discriminate|auto].
  - intros t0 T0 X Z. unfold upd in X. destruct (Nat.eqb_spec t0 t'); subst; eauto.
  - exact C.
Qed.

Lemma mv_WI w s t T d lf : WI s -> th s t = Some T -> WI (mv w t T d lf s).
Proof.
  intros I HT. unfold mv; cbv zeta.
  eapply WI_upd; [exact I|exact HT|simpl; auto|reflexivity].
Qed.

Lemma base_WI s l s' : WI s -> base s l = Some s' -> WI s'.
Proof.
  intros I H. destruct l; cbv beta iota delta [base] in H.
  - dmatch H. inv_some. eapply WI_same; [exact I|reflexivity|reflexivity].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (1 <=? d) eqn:Hd; try discriminate. bsimp.
    destruct (dep T =? 0) eqn:E; bsimp; inv_some.
    + destruct I as [A B C]. constructor; simpl.
      * intros t0 X. unfold upd in *. destruct (Nat.eqb_spec t0 t); [discriminate|auto].
      * intros t0 T0 X Z. unfold upd in *. destruct (Nat.eqb_spec t0 t); subst.
        -- inv_some. simpl in Z. lia.
        -- eauto.
      * intros t0. unfold upd. destruct (Nat.eqb_spec t0 t); subst; auto.
        rewrite (B _ _ HT E). lia.
    + unfold set_th. eapply WI_upd; [exact I|exact HT|simpl; intros; lia|reflexivity].
  - dmatch H. inv_some. apply mv_WI; auto.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    destruct (run T && negb (run T') && negb (t =? t')) eqn:G; try discriminate. bsimp.
    inv_some.
    set (s1 := mkSt (upd (th s) t (Some (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))))
                    (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s)).
    assert (I1 : WI s1).
    { unfold s1. eapply WI_upd; [exact I|exact HT|simpl; auto|reflexivity]. }
    assert (HT1 : th s1 t' = Some T').
    { simpl. unfold upd. destruct (Nat.eqb_spec t' t); [congruence|exact HT']. }
    eapply (WI_upd s1); [exact I1|exact HT1|simpl; auto|reflexivity].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T && (1 <=? dep T)); try discriminate.
    destruct r as [d|].
    + destruct ((1 <=? d) && (d <=? dep T)); try discriminate. inv_some.
      eapply WI_same;
        [apply (mv_WI ByNone s t T d (Nat.max (leaf T) d) I HT)|reflexivity|reflexivity].
    + destruct (is0 s (chk T)).
      * inv_some. eapply WI_same; [exact I|reflexivity|reflexivity].
      * destruct (home T) as [c|]; try discriminate. inv_some.
        eapply WI_upd; [exact I|exact HT|simpl; auto|reflexivity].
  - dmatch H. inv_some. eapply WI_same; [exact I|reflexivity|reflexivity].
  - dmatch H. inv_some. eapply WI_same; [exact I|reflexivity|reflexivity].
  - dmatch H. inv_some. eapply WI_same; [exact I|reflexivity|reflexivity].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some. eapply WI_new; [exact I|exact HT'|reflexivity].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some. eapply WI_new; [exact I|exact HT'|reflexivity].
  - destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    inv_some. eapply WI_new; [exact I|exact HT'|reflexivity].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    dmatch H. inv_some. unfold set_th.
    eapply WI_upd; [exact I|exact HT|simpl; auto|reflexivity].
Qed.

Lemma fixT_WI w cond t s : WI s -> WI (fixT w cond t s).
Proof.
  intros I. unfold fixT. destruct (th s t) as [T|] eqn:HT; auto.
  destruct (cond s T); auto. apply mv_WI; auto.
Qed.

Lemma set_ct_WI_t1 s : WI s -> WI (set_ct s (ct_t1 (ct s))).
Proof. intros I. eapply WI_same; [exact I|reflexivity|reflexivity]. Qed.
Lemma set_ct_WI_t2 s : WI s -> WI (set_ct s (ct_t2 (ct s))).
Proof. intros I. eapply WI_same; [exact I|reflexivity|reflexivity]. Qed.

Lemma fixup_WI D l s : WI s -> WI (fixup D l s).
Proof.
  intros I. destruct l; simpl; auto.
  - destruct (sdx D); auto using fixT_WI.
  - destruct (fix1 D), (fix1leaf D); simpl; auto 6 using fixT_WI, set_ct_WI_t1.
  - destruct (fix2 D); auto using fixT_WI, set_ct_WI_t2.
  - destruct (cpx D); auto using fixT_WI.
Qed.

Theorem reach_WI D s : reach D s -> WI s.
Proof.
  induction 1 as [|s l s' R IH H].
  - constructor; simpl; auto.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    apply fixup_WI. eapply base_WI; eauto.
Qed.

(** ** The added extend fires at most once per window, and a thread abandons at most one
    depth-0 chunk per window. *)
Definition winb (s : St) (t : Tid) : nat :=
  match th s t with Some T => if win T then 1 else 0 | None => 0 end.
Definition pendT (s : St) (T : Th) : nat :=
  if exposed s T && negb (home_is (home T) (chk T)) then 1 else 0.
Definition pend (s : St) (t : Tid) : nat :=
  match th s t with Some T => pendT s T | None => 0 end.

Definition KI (s : St) : Prop :=
  forall t, fire1 (ct s) t + winb s t <= wins (ct s) t /\
            lft (ct s) t + pend s t <= wins (ct s) t.

Lemma pendT_le1 s T : pendT s T <= 1.
Proof. unfold pendT. destruct (exposed s T && negb (home_is (home T) (chk T))); lia. Qed.

Lemma pendT_cd s s2 T : cd s2 (chk T) = cd s (chk T) -> pendT s2 T = pendT s T.
Proof. intros E. unfold pendT, exposed, is0. rewrite E. reflexivity. Qed.

Lemma pendT_dep_le s T T' :
  chk T' = chk T -> home T' = home T -> (0 <? dep T') = (0 <? dep T) ->
  pendT s T' <= pendT s T.
Proof. intros E1 E2 E3. unfold pendT, exposed. rewrite E1, E2, E3. apply le_n. Qed.

Lemma pendT_home s T : home_is (home T) (chk T) = true -> pendT s T = 0.
Proof.
  intros E. unfold pendT. rewrite E. simpl. rewrite andb_false_r. reflexivity.
Qed.

Lemma K_same s s2 :
  KI s -> th s2 = th s -> cd s2 = cd s -> fire1 (ct s2) = fire1 (ct s) ->
  wins (ct s2) = wins (ct s) -> lft (ct s2) = lft (ct s) -> KI s2.
Proof.
  intros K E1 E2 E3 E4 E5 t. specialize (K t).
  unfold winb, pend in *. rewrite E1, E3, E4, E5.
  destruct (th s t) as [T|] eqn:HT0; rewrite ?HT0 in K; lazy beta iota in K;
    lazy beta iota; [|exact K].
  rewrite (pendT_cd s s2 T) by (rewrite E2; reflexivity). exact K.
Qed.

Ltac ct_c s2 c :=
  change (fire1 (ct s2)) with (fire1 c); change (wins (ct s2)) with (wins c);
  change (lft (ct s2)) with (lft c).

Lemma K_upd s t T T' lo n b sn c :
  KI s -> th s t = Some T -> win T' = win T -> pendT s T' <= pendT s T ->
  fire1 c = fire1 (ct s) -> wins c = wins (ct s) -> lft c = lft (ct s) ->
  KI (mkSt (upd (th s) t (Some T')) (cd s) (nc s) lo n b sn c).
Proof.
  intros K HT Ew Ep E3 E4 E5 t0. specialize (K t0).
  set (s2 := mkSt (upd (th s) t (Some T')) (cd s) (nc s) lo n b sn c).
  assert (P : forall X, pendT s2 X = pendT s X) by (intros X; apply pendT_cd; reflexivity).
  assert (HT2 : th s2 t0 = if t0 =? t then Some T' else th s t0) by reflexivity.
  unfold winb, pend in *. rewrite HT2. ct_c s2 c. rewrite E3, E4, E5.
  destruct (Nat.eqb_spec t0 t); subst; lazy beta iota.
  - rewrite HT in K. lazy beta iota in K. rewrite Ew, P. lia.
  - destruct (th s t0) as [T0|] eqn:HT0; rewrite ?HT0 in K; lazy beta iota in K;
      lazy beta iota; [|exact K].
    rewrite P. exact K.
Qed.

Lemma K_sd0 s t T T' lo n b sn c :
  KI s -> th s t = Some T -> win T = false -> pendT s T = 0 ->
  fire1 c = fire1 (ct s) -> wins c = upd (wins (ct s)) t (S (wins (ct s) t)) ->
  lft c = lft (ct s) ->
  KI (mkSt (upd (th s) t (Some T')) (cd s) (nc s) lo n b sn c).
Proof.
  intros K HT Ew Ep E3 E4 E5 t0. specialize (K t0).
  set (s2 := mkSt (upd (th s) t (Some T')) (cd s) (nc s) lo n b sn c).
  assert (P : forall X, pendT s2 X = pendT s X) by (intros X; apply pendT_cd; reflexivity).
  assert (HT2 : th s2 t0 = if t0 =? t then Some T' else th s t0) by reflexivity.
  unfold winb, pend in *. rewrite HT2. ct_c s2 c. rewrite E3, E4, E5. unfold upd.
  destruct (Nat.eqb_spec t0 t); subst; lazy beta iota.
  - rewrite HT in K. lazy beta iota in K. rewrite Ew, Ep in K. lazy beta iota in K.
    pose proof (pendT_le1 s2 T'). destruct (win T'); lia.
  - destruct (th s t0) as [T0|] eqn:HT0; rewrite ?HT0 in K; lazy beta iota in K;
      lazy beta iota; [|exact K].
    rewrite P. exact K.
Qed.

Lemma K_relabel s c0 k d lo n b sn c :
  KI s -> cd s c0 = Some k -> 1 <= k -> 1 <= d ->
  fire1 c = fire1 (ct s) -> wins c = wins (ct s) -> lft c = lft (ct s) ->
  KI (mkSt (th s) (upd (cd s) c0 (Some d)) (nc s) lo n b sn c).
Proof.
  intros K Hc Hk Hd E3 E4 E5 t0. specialize (K t0).
  set (s2 := mkSt (th s) (upd (cd s) c0 (Some d)) (nc s) lo n b sn c).
  assert (P : forall X, pendT s2 X = pendT s X).
  { intros X. unfold pendT, exposed, is0, s2. simpl. unfold upd.
    destruct (Nat.eqb_spec (chk X) c0) as [->|]; [|reflexivity].
    rewrite Hc. destruct k; [lia|]. destruct d; [lia|]. reflexivity. }
  unfold winb, pend in *. change (th s2 t0) with (th s t0). ct_c s2 c. rewrite E3, E4, E5.
  destruct (th s t0) as [T0|] eqn:HT0; rewrite ?HT0 in K; lazy beta iota in K;
    lazy beta iota; [|exact K].
  rewrite P. exact K.
Qed.

Lemma K_new s t' T' d lo n b sn c :
  TW s -> KI s -> th s t' = None -> win T' = false -> chk T' = nc s ->
  (0 < dep T' -> 0 < d) ->
  fire1 c = fire1 (ct s) -> wins c = wins (ct s) -> lft c = lft (ct s) ->
  KI (mkSt (upd (th s) t' (Some T')) (upd (cd s) (nc s) (Some d)) (S (nc s)) lo n b sn c).
Proof.
  intros W K HT Ew Ec Hd E3 E4 E5 t0. specialize (K t0).
  set (s2 := mkSt (upd (th s) t' (Some T')) (upd (cd s) (nc s) (Some d)) (S (nc s)) lo n b sn c).
  assert (HT2 : th s2 t0 = if t0 =? t' then Some T' else th s t0) by reflexivity.
  unfold winb, pend in *. rewrite HT2. ct_c s2 c. rewrite E3, E4, E5.
  destruct (Nat.eqb_spec t0 t'); subst; lazy beta iota.
  - rewrite HT in K. lazy beta iota in K. rewrite Ew.
    assert (X : pendT s2 T' = 0).
    { unfold pendT, exposed, is0, s2. simpl. rewrite Ec, upd_self.
      destruct (dep T') eqn:Dp; [reflexivity|].
      destruct d; [specialize (Hd ltac:(lia)); lia|reflexivity]. }
    rewrite X. lazy beta iota. lia.
  - destruct (th s t0) as [T0|] eqn:HT0; rewrite ?HT0 in K; lazy beta iota in K;
      lazy beta iota; [|exact K].
    destruct (tw_chk _ W _ _ HT0) as [k Hk]. pose proof (tw_cd _ W _ _ Hk).
    assert (X : pendT s2 T0 = pendT s T0).
    { apply pendT_cd. unfold s2; simpl. unfold upd.
      destruct (Nat.eqb_spec (chk T0) (nc s)); [lia|reflexivity]. }
    rewrite X. exact K.
Qed.

Lemma K_mv w s t T d lf :
  TW s -> KI s -> th s t = Some T -> (0 < dep T -> 0 < d) ->
  (w = ByWin -> win T = true) -> KI (mv w t T d lf s).
Proof.
  intros W K HT Hd Hw t0. destruct (K t0) as [K1 K2].
  set (s2 := mv w t T d lf s).
  set (T' := mkTh (dep T) (nc s) lf (run T) false
                  (if exposed s T then Some (chk T) else home T)).
  assert (F3 : wins (ct s2) = wins (ct s)) by reflexivity.
  destruct (Nat.eq_dec t0 t) as [->|Ne].
  - assert (HT2 : th s2 t = Some T') by (unfold s2, mv; simpl; apply upd_self).
    assert (X : pendT s2 T' = 0).
    { unfold pendT, exposed, is0, T', s2, mv. simpl. rewrite upd_self.
      destruct (dep T) eqn:Dp; [reflexivity|].
      destruct d; [specialize (Hd ltac:(lia)); lia|reflexivity]. }
    assert (Wb : winb s2 t = 0) by (unfold winb; rewrite HT2; reflexivity).
    assert (Pb : pend s2 t = 0) by (unfold pend; rewrite HT2; exact X).
    assert (F1 : fire1 (ct s2) t =
                 fire1 (ct s) t + match w with ByWin => 1 | _ => 0 end).
    { unfold s2, mv; simpl. destruct w; simpl; rewrite ?upd_self; lia. }
    assert (F2 : lft (ct s2) t = lft (ct s) t + pendT s T).
    { unfold s2, mv, pendT; simpl.
      destruct (exposed s T && negb (home_is (home T) (chk T))); simpl;
        rewrite ?upd_self; lia. }
    unfold winb, pend in K1, K2. rewrite HT in K1, K2.
    assert (Q : fire1 (ct s) t + match w with ByWin => 1 | _ => 0 end <= wins (ct s) t).
    { destruct w; try (revert K1; destruct (win T); lia).
      revert K1. rewrite (Hw eq_refl). lia. }
    rewrite Wb, Pb, F1, F2, F3. lia.
  - assert (HT2 : th s2 t0 = th s t0).
    { unfold s2, mv; simpl. unfold upd. destruct (Nat.eqb_spec t0 t); congruence. }
    assert (Wb : winb s2 t0 = winb s t0) by (unfold winb; rewrite HT2; reflexivity).
    assert (Pb : pend s2 t0 = pend s t0).
    { unfold pend. rewrite HT2. destruct (th s t0) as [T0|] eqn:HT0; [|reflexivity].
      apply pendT_cd. destruct (tw_chk _ W _ _ HT0) as [k Hk]. pose proof (tw_cd _ W _ _ Hk).
      unfold s2, mv; simpl. unfold upd.
      destruct (Nat.eqb_spec (chk T0) (nc s)); [lia|reflexivity]. }
    assert (F1 : fire1 (ct s2) t0 = fire1 (ct s) t0).
    { unfold s2, mv; simpl. destruct w; simpl; unfold upd;
        try destruct (Nat.eqb_spec t0 t); congruence. }
    assert (F2 : lft (ct s2) t0 = lft (ct s) t0).
    { unfold s2, mv; simpl.
      destruct (exposed s T && negb (home_is (home T) (chk T))); simpl; unfold upd;
        try destruct (Nat.eqb_spec t0 t); congruence. }
    rewrite Wb, Pb, F1, F2, F3. exact (conj K1 K2).
Qed.

Lemma base_KI s l s' : TW s -> KI s -> base s l = Some s' -> KI s'.
Proof.
  intros W K H. destruct l; cbv beta iota delta [base] in H.
  - dmatch H. inv_some. eapply K_same; [exact K|reflexivity..].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (1 <=? d) eqn:Hd; try discriminate. bsimp.
    destruct (dep T =? 0) eqn:E; bsimp; inv_some.
    + destruct (tw_d0 _ W _ _ HT E) as (C1 & C2 & C3 & C4).
      eapply K_sd0; [exact K|exact HT|exact C3| |reflexivity|reflexivity|reflexivity].
      unfold pendT, exposed. rewrite E. reflexivity.
    + unfold set_th.
      eapply K_upd; [exact K|exact HT|reflexivity| |reflexivity|reflexivity|reflexivity].
      apply pendT_dep_le; simpl; auto.
      destruct (dep T); [lia|]. destruct d; [lia|]. reflexivity.
  - dmatch H. inv_some. unfold ext. apply K_mv; auto. discriminate.
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    destruct (run T && negb (run T') && negb (t =? t')) eqn:G; try discriminate. bsimp.
    inv_some.
    set (s1 := mkSt (upd (th s) t (Some (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))))
                    (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s)).
    assert (K1 : KI s1).
    { unfold s1.
      eapply K_upd; [exact K|exact HT|reflexivity|apply pendT_dep_le; reflexivity
                    |reflexivity|reflexivity|reflexivity]. }
    assert (HT1 : th s1 t' = Some T').
    { simpl. unfold upd. destruct (Nat.eqb_spec t' t); [congruence|exact HT']. }
    eapply (K_upd s1); [exact K1|exact HT1|reflexivity|apply pendT_dep_le; reflexivity
                       |reflexivity|reflexivity|reflexivity].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (run T && (1 <=? dep T)) eqn:G; try discriminate. bsimp.
    destruct r as [d|].
    + destruct ((1 <=? d) && (d <=? dep T)) eqn:G2; try discriminate. bsimp. inv_some.
      assert (K1 : KI (mv ByNone t T d (Nat.max (leaf T) d) s)).
      { apply K_mv; auto; first [discriminate|intros; lia]. }
      eapply K_same; [exact K1|reflexivity..].
    + destruct (is0 s (chk T)) eqn:Z.
      * inv_some. eapply K_same; [exact K|reflexivity..].
      * destruct (home T) as [c|] eqn:Hh; try discriminate. inv_some.
        eapply K_upd; [exact K|exact HT|reflexivity| |reflexivity|reflexivity|reflexivity].
        apply Nat.le_trans with 0; [|lia]. apply Nat.eq_le_incl. apply pendT_home.
        simpl; rewrite ?Hh; simpl; apply Nat.eqb_refl.
  - dmatch H. inv_some. eapply K_same; [exact K|reflexivity..].
  - dmatch H. inv_some. eapply K_same; [exact K|reflexivity..].
  - destruct (cd s c) as [k|] eqn:Hc; try discriminate.
    destruct ((1 <=? k) && (1 <=? d)) eqn:G; try discriminate. bsimp. inv_some.
    eapply K_relabel; [exact K|exact Hc|assumption|assumption|reflexivity..].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. inv_some.
    eapply K_new; [exact W|exact K|exact HT'|reflexivity|reflexivity|simpl; intros; lia
                  |reflexivity..].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    dmatch H. bsimp. inv_some.
    eapply K_new; [exact W|exact K|exact HT'|reflexivity|reflexivity|simpl; intros; lia
                  |reflexivity..].
  - destruct (th s t') as [T'|] eqn:HT'; try discriminate.
    inv_some.
    eapply K_new; [exact W|exact K|exact HT'|reflexivity|reflexivity|simpl; intros; lia
                  |reflexivity..].
  - destruct (th s t) as [T|] eqn:HT; try discriminate.
    dmatch H. inv_some. unfold set_th.
    eapply K_upd; [exact K|exact HT|reflexivity| |reflexivity|reflexivity|reflexivity].
    apply pendT_dep_le; reflexivity.
Qed.

Lemma fixT_KI w cond t s :
  TW s -> KI s ->
  (forall T, th s t = Some T -> cond s T = true -> w = ByWin -> win T = true) ->
  KI (fixT w cond t s).
Proof.
  intros W K C. unfold fixT. destruct (th s t) as [T|] eqn:HT; auto.
  destruct (cond s T) eqn:E; auto. unfold ext. apply K_mv; auto.
Qed.

Lemma set_ct_KI_t1 s : KI s -> KI (set_ct s (ct_t1 (ct s))).
Proof. intros K. eapply K_same; [exact K|reflexivity..]. Qed.
Lemma set_ct_KI_t2 s : KI s -> KI (set_ct s (ct_t2 (ct s))).
Proof. intros K. eapply K_same; [exact K|reflexivity..]. Qed.

Lemma NoExp_exposed s t T :
  NoExp s -> th s t = Some T -> exposed s T = true -> win T = true.
Proof.
  intros N HT E. unfold exposed in E. bsimp. apply (N t T); auto. discriminate.
Qed.

Lemma TW_exposedL s t T :
  TW s -> th s t = Some T -> exposedL s T = true -> win T = true.
Proof.
  intros W HT E. unfold exposedL in E. bsimp. exact (tw_leaf _ W _ _ HT H H0).
Qed.

(** The design fires its window-ending extend only on a thread in its window: every design
    with Fix 2, and every design that has neither Fix 1 nor the copy-time extend. *)
Definition gd (D : Design) : bool := fix2 D || negb (fix1 D || cpx D).

Lemma fixup_KI D l s :
  gd D = true -> TW s -> (fix2 D = true -> NoExpBut (cx l) s) -> KI s -> KI (fixup D l s).
Proof.
  intros G W N K. unfold gd in G. destruct l; simpl in *; auto.
  - destruct (sdx D); auto. apply fixT_KI; auto.
  - destruct (fix1 D) eqn:F1, (fix1leaf D) eqn:F1L; simpl; auto.
    + assert (F2 : fix2 D = true) by (destruct (fix2 D); auto; simpl in G; discriminate).
      specialize (N F2).
      assert (W1 : TW (set_ct s (ct_t1 (ct s)))) by (apply set_ct_TW; exact W).
      assert (W2 : TW (fixT ByWin exposed t' (set_ct s (ct_t1 (ct s)))))
        by (apply fixT_TW; exact W1).
      apply fixT_KI; auto.
      * apply fixT_KI; auto using set_ct_KI_t1.
        intros T A E _. eapply NoExp_exposed; eauto.
      * intros T A E _. eapply TW_exposedL; eauto.
    + assert (F2 : fix2 D = true) by (destruct (fix2 D); auto; simpl in G; discriminate).
      specialize (N F2).
      apply fixT_KI; auto using set_ct_KI_t1, set_ct_TW.
      intros T A E _. eapply NoExp_exposed; eauto.
    + assert (W1 : TW (set_ct s (ct_t1 (ct s)))) by (apply set_ct_TW; exact W).
      apply fixT_KI; auto using set_ct_KI_t1.
      intros T A E _. eapply TW_exposedL; eauto.
  - destruct (fix2 D); auto.
    apply fixT_KI; auto using set_ct_KI_t2, set_ct_TW. intros; discriminate.
  - destruct (cpx D) eqn:Cp; auto.
    assert (F2 : fix2 D = true).
    { destruct (fix2 D); auto. destruct (fix1 D); simpl in G; discriminate. }
    specialize (N F2). apply fixT_KI; auto.
    intros T A E _. eapply NoExp_exposed; eauto.
Qed.

Theorem reach_KI D s : gd D = true -> reach D s -> KI s.
Proof.
  intros G. induction 1 as [|s l s' R IH H].
  - intros t. unfold winb, pend, pendT, exposed, init; simpl. unfold upd.
    destruct (Nat.eqb_spec t 0); simpl; lia.
  - destruct (step_inv _ _ _ _ H) as (s1 & B & ->).
    pose proof (reach_TW _ _ R) as W.
    apply fixup_KI; auto.
    + eapply base_TW; eauto.
    + intros F2. eapply base_NoExp; eauto using reach_NoExp.
    + eapply base_KI; eauto.
Qed.

(** Per thread: the window-ending extend fires at most once, and at most one depth-0 chunk is
    left behind.  This holds for [main] too (there the chunk is left when it fills). *)
Theorem once_per_thread D s t :
  gd D = true -> reach D s -> fire1 (ct s) t <= 1 /\ lft (ct s) t <= 1.
Proof.
  intros G R. destruct (reach_KI _ _ G R t) as [A B].
  pose proof (wi_le _ (reach_WI _ _ R) t). lia.
Qed.

(** A thread that never left depth 0 fires nothing and leaves nothing. *)
Theorem depth0_thread_untouched D s t T :
  gd D = true -> reach D s -> th s t = Some T -> dep T = 0 ->
  fire1 (ct s) t = 0 /\ lft (ct s) t = 0.
Proof.
  intros G R HT Z. destruct (reach_KI _ _ G R t) as [A B].
  pose proof (wi_d0 _ (reach_WI _ _ R) _ _ HT Z). lia.
Qed.
