(** * Every step keeps the invariant (given the write barrier's bound, for [SWBE]). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant.

(** ** Small lemmas *)

Lemma inb_In x l : inb x l = true <-> In x l.
Proof.
  unfold inb. rewrite existsb_exists. split.
  - intros [y [Hy E]]. apply Nat.eqb_eq in E. subst; auto.
  - intros H. exists x. split; auto. apply Nat.eqb_refl.
Qed.

Lemma st_eqb_true a b : st_eqb a b = true -> a = b.
Proof. destruct a, b; simpl; congruence. Qed.

Lemma st_eqb_false_dead a : st_eqb a Dead = false -> a <> Dead.
Proof. destruct a; simpl; congruence. Qed.

Lemma kind_eqb_true a b : kind_eqb a b = true -> a = b.
Proof. destruct a, b; simpl; congruence. Qed.

Lemma copyword_obj w o p : copyword w = WObj o p -> exists p', w = WObj o p'.
Proof. destruct w; simpl; intros H; try discriminate; inversion H; subst; eauto. Qed.

Lemma copyword_fwd w a g : copyword w = WFwd a g -> w = WFwd a g.
Proof. destruct w; simpl; intros H; try discriminate; auto. Qed.

Lemma copyword_none w : copyword w = WNone -> w = WNone.
Proof. destruct w; simpl; intros H; try discriminate; auto. Qed.

Lemma stolen_thr s s' t d :
  (forall x, thr s' x = thr s x) -> stolen s t d -> stolen s' t d.
Proof.
  intros H [x [Hx [Ha E]]]. exists x. unfold active, fd, path in *. rewrite !H. auto.
Qed.

Lemma good_thr s s' l ch pin :
  (forall x, thr s' x = thr s x) -> good s l ch pin -> good s' l ch pin.
Proof.
  intros H.
  assert (Ef : forall a b, fd s' a b = fd s a b) by (intros; unfold fd, path; rewrite !H; reflexivity).
  assert (Ec : forall a, cur s' a = cur s a) by (intros; unfold cur, path; rewrite !H; reflexivity).
  assert (Ea : forall a, active s a -> active s' a) by (intros a; unfold active; rewrite H; auto).
  intros [H0|[[G1 [G2 [G3 [G4 G5]]]]|[G1 GB]]].
  - left; exact H0.
  - right; left. unfold goodA. rewrite Ef.
    refine (conj (Ea _ G1) (conj G2 (conj G3 (conj _ _)))).
    + intros d H1 H2. apply (stolen_thr s); auto.
    + intros H1 H2. apply (stolen_thr s); auto.
  - right; right. unfold goodB. rewrite Ef, Ec. exact (conj (Ea _ G1) GB).
Qed.

Lemma chunk_ok_thr s s' ch :
  (forall x, thr s' x = thr s x) -> chunk_ok s ch -> chunk_ok s' ch.
Proof. intros H. unfold chunk_ok, active, cur, path. rewrite !H. auto. Qed.

Lemma entry_ok_frame s s' l e :
  (forall x, thr s' x = thr s x) -> chunk_of s' (ea e) = chunk_of s (ea e) ->
  wd s' (ea e) = wd s (ea e) -> entry_ok s l e -> entry_ok s' l e.
Proof.
  intros Ht Hc Hw. unfold entry_ok. rewrite Hc, Hw.
  intros [H|[H|[pin [H1 H2]]]]; auto. right; right. exists pin. split; auto. eapply good_thr; eauto.
Qed.

Lemma good_unpin s l ch pin : good s l ch pin -> unpinnable pin (cdep ch) -> good s l ch None.
Proof.
  intros Hg Hu. pose proof (good_unpinnable_ge _ _ _ _ Hg Hu) as HL.
  destruct Hg as [H0|[[G1 [G2 [G3 [G4 G5]]]]|[G1 [ud [E [B1 [B2 _]]]]]]].
  - left; exact H0.
  - right; left. refine (conj G1 (conj G2 (conj _ (conj G4 G5)))). intros Hlt. lia.
  - subst pin. simpl in Hu. lia.
Qed.

(** An entry moved to the object's unpin depth ([clear_suspect]'s "not ready", and the
    grains' output). *)
Lemma good_move s k k' t D ud ch :
  good s (mkloc k t D) ch (Some ud) -> ud < D -> good s (mkloc k' t ud) ch (Some ud).
Proof.
  intros [H0|[[G1 [G2 [G3 [G4 G5]]]]|[G1 [ud' [E [B1 [B2 [B3 B4]]]]]]]] Hlt; simpl in *.
  - left; exact H0.
  - right; left. unfold goodA; simpl. split; [exact G1|]. split; [|split; [|split]].
    + destruct G2 as [H|H]; [left; exact H | right; lia].
    + intros _. exists ud. split; [reflexivity | lia].
    + intros d H1 H2. apply G4; lia.
    + intros _ H1. apply G4; lia.
  - right; right. inversion E; subst ud'. split; [exact G1|]. exists ud. simpl.
    refine (conj eq_refl (conj B1 (conj B2 (conj _ _)))); lia.
Qed.

(** ** Steps that change only the entries *)

Lemma inv_wb s t a o pin :
  Inv s -> active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  (cown (chunk_of s a) = t \/ cdep (chunk_of s a) <= fd s t (cown (chunk_of s a))) ->
  Inv (set_ents s ((mkloc KList t (cdep (chunk_of s a)), mkent a o) :: ents s)).
Proof.
  intros HI Ht Hw Hl Hc. apply inv_set_ents; auto.
  intros l e [H|H]; [|apply (i_ents s HI); auto].
  inversion H; subst; simpl. split; [eapply wobj_lt_fresh; eauto|]. split.
  - apply (live_lt_fresh s _ HI). unfold chunk_of in Hl. rewrite Hl. discriminate.
  - right; right. exists pin. split; auto. right; left. unfold goodA; simpl.
    split; [exact Ht|]. split; [|split; [|split]].
    + destruct Hc as [E|E]; [left; congruence | right; lia].
    + intros H'. lia.
    + intros d H1 H2. lia.
    + intros H'; discriminate.
Qed.

Lemma inv_rekind s l1 l2 k k' t L e :
  Inv s -> ents s = l1 ++ (mkloc k t L, e) :: l2 -> k <> KCS -> k' <> KOut ->
  Inv (set_ents s (l1 ++ (mkloc k' t L, e) :: l2)).
Proof.
  intros HI E Hk Hk'. apply (inv_replace s l1 l2 (mkloc k t L, e)); auto; simpl.
  intros Hok. apply (entry_ok_rekind s (mkloc k t L)); auto.
Qed.

Lemma inv_drop s l1 l2 x : Inv s -> ents s = l1 ++ x :: l2 -> Inv (set_ents s (l1 ++ l2)).
Proof.
  intros HI E. apply inv_set_ents; auto. intros l e Hin. apply (i_ents s HI). rewrite E.
  apply in_split_keep; auto.
Qed.

Lemma inv_clear_move s l1 l2 t D e o ud :
  Inv s -> ents s = l1 ++ (mkloc KList t D, e) :: l2 -> wd s (ea e) = WObj o (Some ud) -> ud < D ->
  Inv (set_ents s (l1 ++ (mkloc KList t ud, e) :: l2)).
Proof.
  intros HI E Hw Hlt. apply (inv_replace s l1 l2 (mkloc KList t D, e)); auto; simpl.
  intros [Hd|[[Hk _]|[pin [Hw' Hg]]]]; [left; auto | discriminate |].
  rewrite Hw in Hw'. inversion Hw'; subst. right; right. exists (Some ud). split; auto.
  eapply good_move; eauto.
Qed.

Lemma inv_grain_out s l1 l2 t D e o ud :
  Inv s -> ents s = l1 ++ (mkloc KCS t D, e) :: l2 -> wd s (ea e) = WObj o (Some ud) -> ud < D ->
  Inv (set_ents s (l1 ++ (mkloc KOut t ud, e) :: l2)).
Proof.
  intros HI E Hw Hlt. apply (inv_replace s l1 l2 (mkloc KCS t D, e)); auto; simpl.
  intros [Hd|[[_ [a' [g Hf]]]|[pin [Hw' Hg]]]]; [left; auto | rewrite Hw in Hf; discriminate |].
  rewrite Hw in Hw'. inversion Hw'; subst. right; right. exists (Some ud). split; auto.
  eapply good_move; eauto.
Qed.

Lemma inv_take s t D : Inv s -> Inv (set_ents s (map (take_ent t D) (ents s))).
Proof.
  intros HI. apply inv_set_ents; auto. intros l e Hin.
  apply in_map_iff in Hin as [[l0 e0] [Hx Hin]].
  destruct (i_ents s HI l0 e0 Hin) as [B1 [B2 B3]].
  unfold take_ent in Hx; simpl in Hx.
  destruct (kind_eqb (lk l0) KList && (lt l0 =? t) && (lL l0 =? D)) eqn:Ec.
  - inversion Hx; subst. split; auto. split; auto.
    apply andb_true_iff in Ec as [Ec E3]. apply andb_true_iff in Ec as [E1 E2].
    apply kind_eqb_true in E1. apply Nat.eqb_eq in E2. apply Nat.eqb_eq in E3.
    apply (entry_ok_rekind s l0); simpl; auto; rewrite ?E1; discriminate.
  - inversion Hx; subst. auto.
Qed.

(** ** Pins and entangled adds *)

Lemma inv_pin s a o pin u :
  Inv s -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  Inv (set_wd s (upd (wd s) a (WObj o (Some (newpin pin u))))).
Proof.
  intros HI Hw Hl.
  assert (Hobj : forall x o' p', upd (wd s) a (WObj o (Some (newpin pin u))) x = WObj o' p' ->
                   exists p'', wd s x = WObj o' p'').
  { unfold upd. intros x o' p' H. destruct (Nat.eqb_spec x a); [subst | eauto].
    inversion H; subst; eauto. }
  destruct HI as [P1 P2 P3 P4 P5 P6 P7 P8]; constructor; simpl; auto.
  - intros x Hx. unfold upd in Hx. destruct (Nat.eqb_spec x a); [subst|auto].
    apply P4. rewrite Hw. discriminate.
  - intros x o' p' Hx. destruct (Hobj x o' p' Hx) as [p'' H]. eauto.
  - intros x1 x2 o' p1 p2 H1 H2. destruct (Hobj _ _ _ H1) as [q1 E1]. destruct (Hobj _ _ _ H2) as [q2 E2]. eauto.
  - intros x a' g Hx. unfold upd in Hx. destruct (Nat.eqb_spec x a); [discriminate | eauto].
  - intros l e Hin. destruct (P8 l e Hin) as [B1 [B2 B3]]. split; auto. split; auto.
    destruct (Nat.eqb_spec (ea e) a) as [Ea|Ea].
    + destruct B3 as [Hd|[[_ [a' [g Hf]]]|[pin' [Hw' Hg]]]].
      * rewrite Ea, Hl in Hd. discriminate.
      * rewrite Ea, Hw in Hf. discriminate.
      * rewrite Ea, Hw in Hw'. inversion Hw'; subst. right; right.
        exists (Some (newpin pin' u)). split.
        -- simpl. unfold upd. rewrite Nat.eqb_refl. reflexivity.
        -- apply good_newpin. exact Hg.
    + apply (entry_ok_frame (mkst (thr s) (chk s) (ach s) (wd s) (ents s) (gc s) (fresh s)));
        auto; simpl. unfold upd. apply Nat.eqb_neq in Ea. rewrite Ea. reflexivity.
Qed.

(** The state after a pin and one new entry at the pinned object. *)
Lemma inv_pin_add s a o pin u l :
  Inv s -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  good s l (chunk_of s a) (Some (newpin pin u)) ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((l, mkent a o) :: ents s) (gc s) (fresh s)).
Proof.
  intros HI Hw Hl Hg.
  pose proof (inv_pin s a o pin u HI Hw Hl) as HI1.
  apply (inv_set_ents _ ((l, mkent a o) :: ents s) HI1).
  intros l' e [H|H]; [|apply (i_ents _ HI1); auto].
  inversion H; subst; simpl. split; [eapply wobj_lt_fresh; eauto|]. split.
  - apply (live_lt_fresh s _ HI). unfold chunk_of in Hl. rewrite Hl. discriminate.
  - right; right. exists (Some (newpin pin u)). simpl. unfold upd. rewrite Nat.eqb_refl. split; auto.
Qed.

Lemma inv_ent1 s t a o pin u L :
  Inv s -> active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  cown (chunk_of s a) <> t -> fd s t (cown (chunk_of s a)) < cdep (chunk_of s a) ->
  u = lca (path s t) (clab (chunk_of s a)) -> newpin pin u <= L -> L <= u ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((mkloc KHeldE t L, mkent a o) :: ents s) (gc s) (fresh s)).
Proof.
  intros HI Ht Hw Hl Hne Hcon Hu H1 H2. apply inv_pin_add; auto.
  assert (Hok : chunk_ok s (chunk_of s a)).
  { apply (i_chunk s HI). unfold chunk_of in Hl. rewrite Hl. discriminate. }
  rewrite (D1_lca s t _ Hok Hcon) in Hu. subst u.
  right; left. unfold goodA; simpl. split; [exact Ht|]. split; [|split; [|split]].
  - right. lia.
  - intros _. exists (newpin pin (fd s t (cown (chunk_of s a)))). split; [reflexivity | lia].
  - intros d H3 H4. lia.
  - intros H; discriminate.
Qed.

Lemma inv_wbe s t a o pin u L :
  Inv s -> active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  (cown (chunk_of s a) = t \/ cdep (chunk_of s a) <= fd s t (cown (chunk_of s a))) ->
  u <= cdep (chunk_of s a) -> newpin pin u <= L -> L <= u ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((mkloc KList t L, mkent a o) :: ents s) (gc s) (fresh s)).
Proof.
  intros HI Ht Hw Hl Hord Hb H1 H2. apply inv_pin_add; auto.
  right; left. unfold goodA; simpl. split; [exact Ht|]. split; [|split; [|split]].
  - destruct Hord as [E'|E']; [left; congruence | right; lia].
  - intros _. exists (newpin pin u). split; [reflexivity | lia].
  - intros d H3 H4. lia.
  - intros H; discriminate.
Qed.

(** ** Allocation and frees *)

Lemma inv_alloc s t : Inv s -> active s t -> Inv (alloc_post s t).
Proof.
  intros HI Ht. destruct HI as [P1 P2 P3 P4 P5 P6 P7 P8]. unfold alloc_post.
  constructor; simpl; unfold upd.
  - exact P1.
  - intros c Hc. destruct (Nat.eqb_spec c (fresh s)).
    + unfold chunk_ok; simpl. unfold cur. repeat split; auto; lia.
    + apply (chunk_ok_thr s); auto.
  - intros c Hc. destruct (Nat.eqb_spec c (fresh s)); [lia|]. apply P3; lia.
  - intros a Ha. destruct (Nat.eqb_spec a (fresh s)); [lia|]. specialize (P4 a Ha); lia.
  - intros a o p Ha. destruct (Nat.eqb_spec a (fresh s)); [inversion Ha; lia|]. specialize (P5 a o p Ha); lia.
  - intros a1 a2 o p1 p2 H1 H2.
    destruct (Nat.eqb_spec a1 (fresh s)), (Nat.eqb_spec a2 (fresh s)); subst; auto.
    + inversion H1; subst. specialize (P5 _ _ _ H2); lia.
    + inversion H2; subst. specialize (P5 _ _ _ H1); lia.
    + eauto.
  - intros a a' g Ha. destruct (Nat.eqb_spec a (fresh s)); [discriminate | eauto].
  - intros l e Hin. destruct (P8 l e Hin) as [B1 [B2 B3]].
    assert (E1 : (ea e =? fresh s) = false) by (apply Nat.eqb_neq; lia).
    assert (E2 : (ach s (ea e) =? fresh s) = false) by (apply Nat.eqb_neq; lia).
    rewrite E1. split; [lia|]. split; [lia|].
    apply (entry_ok_frame (mkst (thr s) (chk s) (ach s) (wd s) (ents s) (gc s) (fresh s))); auto;
      unfold chunk_of; simpl; unfold upd; rewrite ?E1, ?E2; reflexivity.
Qed.

Lemma inv_alloc_in s t c :
  Inv s -> active s t -> cst (chk s c) = Live -> cown (chk s c) = t -> Inv (alloc_in_post s c).
Proof.
  intros HI Ht Hl Ho. destruct HI as [P1 P2 P3 P4 P5 P6 P7 P8]. unfold alloc_in_post.
  constructor; simpl; unfold upd.
  - exact P1.
  - intros c' Hc'. apply (chunk_ok_thr s); auto.
  - intros c' Hc'. apply P3. lia.
  - intros a Ha. destruct (Nat.eqb_spec a (fresh s)); [lia|]. specialize (P4 a Ha); lia.
  - intros a o p Ha. destruct (Nat.eqb_spec a (fresh s)); [inversion Ha; lia|]. specialize (P5 a o p Ha); lia.
  - intros a1 a2 o p1 p2 H1 H2.
    destruct (Nat.eqb_spec a1 (fresh s)), (Nat.eqb_spec a2 (fresh s)); subst; auto.
    + inversion H1; subst. specialize (P5 _ _ _ H2); lia.
    + inversion H2; subst. specialize (P5 _ _ _ H1); lia.
    + eauto.
  - intros a a' g Ha. destruct (Nat.eqb_spec a (fresh s)); [discriminate | eauto].
  - intros l e Hin. destruct (P8 l e Hin) as [B1 [B2 B3]].
    assert (E1 : (ea e =? fresh s) = false) by (apply Nat.eqb_neq; lia).
    rewrite E1. split; [lia|]. split; [lia|].
    apply (entry_ok_frame (mkst (thr s) (chk s) (ach s) (wd s) (ents s) (gc s) (fresh s))); auto;
      unfold chunk_of; simpl; unfold upd; rewrite ?E1; reflexivity.
Qed.

Lemma inv_free s c :
  Inv s -> cst (chk s c) <> Dead ->
  Inv (set_chk s (upd (chk s) c (mkchunk (cown (chk s c)) (cdep (chk s c)) Dead (clab (chk s c))))).
Proof.
  intros HI Hc. destruct HI as [P1 P2 P3 P4 P5 P6 P7 P8].
  constructor; simpl; unfold upd; auto.
  - intros c' Hc'. destruct (Nat.eqb_spec c' c); [simpl in Hc'; contradiction|].
    apply (chunk_ok_thr s); auto.
  - intros c' Hc'. destruct (Nat.eqb_spec c' c); [reflexivity | auto].
  - intros l e Hin. destruct (P8 l e Hin) as [B1 [B2 B3]]. split; auto. split; auto.
    destruct (Nat.eqb_spec (ach s (ea e)) c) as [E|E].
    + left. unfold chunk_of; simpl; unfold upd. rewrite E, Nat.eqb_refl. reflexivity.
    + apply (entry_ok_frame (mkst (thr s) (chk s) (ach s) (wd s) (ents s) (gc s) (fresh s))); auto.
      unfold chunk_of; simpl; unfold upd. apply Nat.eqb_neq in E. rewrite E. reflexivity.
Qed.

(** ** Forks: paths only grow, and the forks that separate old threads stay where they are *)

Lemma good_extend s s' l ch pin :
  (forall x, active s x -> active s' x) ->
  (forall x y, x <> y -> active s x -> active s y -> fd s' x y = fd s x y) ->
  (forall x, active s x -> cur s x <= cur s' x) ->
  active s (cown ch) -> cdep ch <= cur s (cown ch) -> good s l ch pin -> good s' l ch pin.
Proof.
  intros Ha Hf Hc Ho Hd [H0|[[G1 [G2 [G3 [G4 G5]]]]|[G1 [ud [E [B1 [B2 [B3 B4]]]]]]]].
  - left; exact H0.
  - right; left.
    assert (Hst : forall d, stolen s (lt l) d -> stolen s' (lt l) d).
    { intros d [x [Hx [Hax E]]]. exists x. split; [exact Hx|]. split; [exact (Ha _ Hax)|].
      rewrite Hf; auto. }
    refine (conj (Ha _ G1) (conj _ (conj G3 (conj _ _)))).
    + destruct G2 as [H|H]; [left; auto|].
      destruct (Nat.eq_dec (lt l) (cown ch)) as [E'|E']; [left; auto | right; rewrite Hf; auto].
    + intros d H1 H2. apply Hst. apply G4; auto.
    + intros H1 H2. apply Hst. apply G5; auto.
  - right; right.
    assert (Hne : lt l <> cown ch).
    { intros E'. rewrite <- E' in B2, Hd. unfold fd, cur in *. rewrite lcp_self in B2. lia. }
    split; [exact (Ha _ G1)|]. exists ud. rewrite Hf by auto.
    refine (conj E (conj B1 (conj B2 (conj B3 _)))). specialize (Hc _ G1). lia.
Qed.

Lemma inv_extend s f :
  Inv s ->
  (forall x px, thr s x = Some px -> exists r, f x = Some (px ++ r)) ->
  (forall x y, x <> y -> active s x -> active s y -> fd (set_thr s f) x y = fd s x y) ->
  (forall t x p px, t <> x -> f t = Some p -> f x = Some px -> ~ prefix p px) ->
  Inv (set_thr s f).
Proof.
  intros HI Hext Hfd Hpf.
  assert (Ha : forall x, active s x -> active (set_thr s f) x).
  { intros x Hx. destruct (active_some s x Hx) as [px E]. destruct (Hext x px E) as [r Er].
    unfold active; simpl. rewrite Er. discriminate. }
  assert (Hcur : forall x, active s x -> cur s x <= cur (set_thr s f) x).
  { intros x Hx. destruct (active_some s x Hx) as [px E]. destruct (Hext x px E) as [r Er].
    unfold cur, path; simpl. rewrite E, Er, length_app. lia. }
  destruct HI as [P1 P2 P3 P4 P5 P6 P7 P8]. constructor; simpl; auto.
  - intros c Hc. destruct (P2 c Hc) as [A [D1 [D2 [D3 D4]]]].
    destruct (active_some s _ A) as [px E]. destruct (Hext _ px E) as [r Er].
    unfold cur in D2. rewrite (path_some _ _ _ E) in D2, D4.
    refine (conj (Ha _ A) (conj D1 (conj _ (conj D3 _)))).
    + unfold cur, path; simpl. rewrite Er, length_app. lia.
    + unfold path; simpl. rewrite Er. rewrite firstn_app_le by lia. exact D4.
  - intros l e Hin. destruct (P8 l e Hin) as [B1 [B2 B3]]. split; auto. split; auto.
    destruct B3 as [H|[H|[pin [H1 H2]]]]; [left; auto | right; left; auto|].
    destruct (cst (chunk_of s (ea e))) eqn:Ed; try (left; exact Ed).
    + right; right. exists pin. split; auto.
      destruct (P2 (ach s (ea e))) as [A [_ [D2 _]]]; [unfold chunk_of in Ed; rewrite Ed; discriminate |].
      apply (good_extend s); auto.
    + right; right. exists pin. split; auto.
      destruct (P2 (ach s (ea e))) as [A [_ [D2 _]]]; [unfold chunk_of in Ed; rewrite Ed; discriminate |].
      apply (good_extend s); auto.
Qed.

Lemma inv_fork_local s t p b :
  Inv s -> thr s t = Some p -> Inv (set_thr s (upd (thr s) t (Some (p ++ [b])))).
Proof.
  intros HI Ht. apply inv_extend; auto.
  - intros x px Hx. unfold upd. destruct (Nat.eqb_spec x t); [subst; rewrite Ht in Hx; inversion Hx; eauto|].
    exists []. rewrite app_nil_r; auto.
  - intros x y Hne Hx Hy. destruct (active_some s x Hx) as [px Ex]. destruct (active_some s y Hy) as [py Ey].
    unfold fd, path; simpl; unfold upd.
    destruct (Nat.eqb_spec x t), (Nat.eqb_spec y t); subst; try congruence.
    + rewrite Ey, Ht. rewrite lcp_app_notprefix; auto. apply (i_pf s HI t y); auto.
    + rewrite Ex, Ht. rewrite (lcp_sym px), (lcp_sym px). rewrite lcp_app_notprefix; auto.
      apply (i_pf s HI t x); auto.
  - intros t' x p1 p2 Hne H1 H2. unfold upd in H1, H2.
    destruct (Nat.eqb_spec t' t), (Nat.eqb_spec x t); subst; try congruence.
    + inversion H1; subst. intros Hp. apply (i_pf s HI t x p p2); auto.
      exact (prefix_trans _ _ _ (prefix_app p [b]) Hp).
    + inversion H2; subst. intros Hp. apply prefix_app_one in Hp as [Hp|Hp].
      * exact (i_pf s HI t' t p1 p Hne H1 Ht Hp).
      * subst. apply (i_pf s HI t t' p (p ++ [b])); auto. apply prefix_app.
    + exact (i_pf s HI t' x p1 p2 Hne H1 H2).
Qed.

Lemma inv_fork_steal s t t' p :
  Inv s -> thr s t = Some p -> thr s t' = None ->
  Inv (set_thr s (upd (upd (thr s) t (Some (p ++ [false]))) t' (Some (p ++ [true])))).
Proof.
  intros HI Ht Ht'.
  assert (Htt : t <> t') by (intro; subst; congruence).
  apply inv_extend; auto.
  - intros x px Hx. unfold upd. destruct (Nat.eqb_spec x t'); [subst; congruence|].
    destruct (Nat.eqb_spec x t); [subst; rewrite Ht in Hx; inversion Hx; eauto|].
    exists []. rewrite app_nil_r; auto.
  - intros x y Hne Hx Hy. destruct (active_some s x Hx) as [px Ex]. destruct (active_some s y Hy) as [py Ey].
    assert (x <> t') by (intro; subst; congruence). assert (y <> t') by (intro; subst; congruence).
    unfold fd, path; simpl; unfold upd.
    destruct (Nat.eqb_spec x t'), (Nat.eqb_spec y t'); try contradiction.
    destruct (Nat.eqb_spec x t), (Nat.eqb_spec y t); subst; try congruence.
    + rewrite Ey, Ht. rewrite lcp_app_notprefix; auto. apply (i_pf s HI t y); auto.
    + rewrite Ex, Ht. rewrite (lcp_sym px), (lcp_sym px). rewrite lcp_app_notprefix; auto.
      apply (i_pf s HI t x); auto.
  - assert (Hold : forall z pz b, z <> t -> thr s z = Some pz -> ~ prefix (p ++ [b]) pz /\ ~ prefix pz (p ++ [b])).
    { intros z pz b Hz Ez. split.
      - intros Hp. apply (i_pf s HI t z p pz); auto. exact (prefix_trans _ _ _ (prefix_app p [b]) Hp).
      - intros Hp. apply prefix_app_one in Hp as [Hp|Hp].
        + exact (i_pf s HI z t pz p Hz Ez Ht Hp).
        + subst. apply (i_pf s HI t z p (p ++ [b])); auto. apply prefix_app. }
    assert (Hcase : forall z pz, upd (upd (thr s) t (Some (p ++ [false]))) t' (Some (p ++ [true])) z = Some pz ->
              (z = t' /\ pz = p ++ [true]) \/ (z = t /\ pz = p ++ [false]) \/ (z <> t /\ thr s z = Some pz)).
    { intros z pz Hz. unfold upd in Hz. destruct (Nat.eqb_spec z t'); [left; inversion Hz; auto|].
      destruct (Nat.eqb_spec z t); [right; left; inversion Hz; auto | right; right; auto]. }
    intros u x p1 p2 Hne H1 H2.
    destruct (Hcase _ _ H1) as [[-> ->]|[[-> ->]|[Hu Eu]]];
    destruct (Hcase _ _ H2) as [[-> ->]|[[-> ->]|[Hx Ex]]]; try congruence.
    + apply (not_prefix_sides p true).
    + apply (proj1 (Hold x p2 true Hx Ex)).
    + apply (not_prefix_sides p false).
    + apply (proj1 (Hold x p2 false Hx Ex)).
    + apply (proj2 (Hold u p1 true Hu Eu)).
    + apply (proj2 (Hold u p1 false Hu Eu)).
    + exact (i_pf s HI u x p1 p2 Hne Eu Ex).
Qed.

(** ** Joins *)

Lemma promote_le F d : d <= S F -> promote F d <= F.
Proof. unfold promote. destruct (Nat.eqb_spec d (S F)); lia. Qed.

Lemma promote_le_self F d : promote F d <= d.
Proof. unfold promote. destruct (Nat.eqb_spec d (S F)); lia. Qed.

Lemma promote_below F d : d < S F -> promote F d = d.
Proof. unfold promote. destruct (Nat.eqb_spec d (S F)); lia. Qed.

Lemma label_promote (q : list bool) (b : bool) (lab : list bool) (d : nat) :
  d <= S (S (length q)) -> firstn (pred d) lab = firstn (pred d) (q ++ [b]) ->
  firstn (pred (promote (S (length q)) d)) lab = firstn (pred (promote (S (length q)) d)) q.
Proof.
  intros Hd H. unfold promote. destruct (Nat.eqb_spec d (S (S (length q)))) as [E|E].
  - subst d. change (pred (S (S (length q)))) with (S (length q)) in H.
    change (pred (S (length q))) with (length q).
    assert (E1 : firstn (length q) lab = firstn (length q) (firstn (S (length q)) lab)).
    { rewrite firstn_firstn. f_equal. lia. }
    rewrite E1, H, firstn_firstn.
    replace (Nat.min (length q) (S (length q))) with (length q) by lia.
    rewrite firstn_app_le by lia. reflexivity.
  - rewrite H. apply firstn_app_le. lia.
Qed.

Section Join.
Variables (s : state) (J : nat -> bool) (p : nat) (q : list bool) (bp : bool).
Hypothesis HI : Inv s.
Hypothesis HJp : J p = true.
Hypothesis Hp : thr s p = Some (q ++ [bp]).
Hypothesis HJ : forall y py, J y = true -> thr s y = Some py -> exists b, py = q ++ [b].
Hypothesis HnJ : forall x px, J x = false -> thr s x = Some px -> ~ prefix q px.

Let F := S (length q).
Let s' := join_post s J p q F.

Lemma j_path_p : path s' p = q.
Proof. unfold s', path; simpl. rewrite HJp, Nat.eqb_refl. reflexivity. Qed.

Lemma j_thr_nJ x : J x = false -> thr s' x = thr s x.
Proof. intros H. unfold s'; simpl. rewrite H. reflexivity. Qed.

Lemma j_path_nJ x : J x = false -> path s' x = path s x.
Proof. intros H. unfold path. rewrite j_thr_nJ; auto. Qed.

Lemma j_active_p : active s' p.
Proof. unfold s', active; simpl. rewrite HJp, Nat.eqb_refl. discriminate. Qed.

Lemma j_active_nJ x : J x = false -> active s x -> active s' x.
Proof. intros H Ha. unfold active. rewrite j_thr_nJ; auto. Qed.

Lemma j_cur_J y : J y = true -> active s y -> cur s y = S F.
Proof.
  intros H Ha. destruct (active_some s y Ha) as [py E]. destruct (HJ y py H E) as [b Eb]. subst.
  unfold cur, F. rewrite (path_some _ _ _ E), length_app. simpl. lia.
Qed.

Lemma j_fd_mixed y x :
  J y = true -> active s y -> J x = false -> active s x -> fd s y x = fd s' p x /\ fd s y x < F.
Proof.
  intros Hy Ay Hx Ax. destruct (active_some s y Ay) as [py Ey]. destruct (active_some s x Ax) as [px Ex].
  destruct (HJ y py Hy Ey) as [b Eb]. subst py.
  pose proof (HnJ x px Hx Ex) as Hn.
  unfold fd. rewrite j_path_p, j_path_nJ, (path_some _ _ _ Ey), (path_some _ _ _ Ex); auto.
  rewrite lcp_app_notprefix; auto. split; auto. apply lcp_notprefix_lt in Hn. unfold F. lia.
Qed.

Lemma j_fd_nJ x z : J x = false -> J z = false -> fd s' x z = fd s x z.
Proof. intros Hx Hz. unfold fd. rewrite !j_path_nJ; auto. Qed.

(** Two joining threads separate at the join's depth or deeper. *)
Lemma lcp_app_common (r a b : list bool) : length r <= lcp (r ++ a) (r ++ b).
Proof. induction r as [|c r IH]; simpl; [lia|]. destruct c; simpl; lia. Qed.

Lemma j_stolen_J t d :
  J t = true -> active s t -> stolen s t d -> d < F -> stolen s' p d.
Proof.
  intros Ht At [x [Hx [Ax E]]] Hd. destruct (J x) eqn:Ex.
  - exfalso. destruct (active_some s t At) as [pt Et]. destruct (active_some s x Ax) as [px Epx].
    destruct (HJ t pt Ht Et) as [b1 E1]. destruct (HJ x px Ex Epx) as [b2 E2]. subst pt px.
    unfold fd in E. rewrite (path_some _ _ _ Et), (path_some _ _ _ Epx) in E.
    pose proof (lcp_app_common q [b1] [b2]). unfold F in Hd. lia.
  - destruct (j_fd_mixed t x Ht At Ex Ax) as [Ef _].
    exists x. split; [intro; subst; congruence|]. split; [exact (j_active_nJ _ Ex Ax)|]. lia.
Qed.

Lemma j_stolen_nJ t d :
  J t = false -> active s t -> stolen s t d -> stolen s' t d.
Proof.
  intros Ht At [x [Hx [Ax E]]]. destruct (J x) eqn:Ex.
  - destruct (j_fd_mixed x t Ex Ax Ht At) as [Ef _].
    exists p. split; [intro; subst; congruence|]. split; [exact j_active_p|].
    rewrite (fd_sym s' t p), <- Ef, (fd_sym s x t). exact E.
  - exists x. split; [exact Hx|]. split; [exact (j_active_nJ _ Ex Ax)|].
    rewrite (j_fd_nJ _ _ Ht Ex). exact E.
Qed.

(** The case [goodB] at a join.  When the entry's thread and the object's owner join each
    other, the object is at the joined depth and the entry is at most there: [goodA]. *)
Lemma good_join_B l ch pin :
  active s (cown ch) -> cdep ch <= cur s (cown ch) -> goodB s l ch pin ->
  (lk l = KOut -> J (lt l) = true -> lL l < F) ->
  good s' (mvloc J p F l) (mvchunk J p F ch) pin.
Proof.
  intros A D2 [G1 [ud [E [B1 [B2 [B3 B4]]]]]] Hout. right.
  assert (Hne : lt l <> cown ch).
  { intros E'. rewrite <- E' in B2, D2. unfold fd, cur in *. rewrite lcp_self in B2. lia. }
  unfold mvloc, mvchunk.
  destruct (J (lt l)) eqn:EK, (J (cown ch)) eqn:ET; simpl.
  - (* both join: the entry's thread becomes the owner *)
    left.
    pose proof (j_cur_J _ ET A) as Hc. rewrite Hc in D2.
    pose proof (j_cur_J _ EK G1) as Hcl. rewrite Hcl in B4.
    assert (HfF : F <= fd s (lt l) (cown ch)).
    { destruct (active_some s _ G1) as [pt Et]. destruct (active_some s _ A) as [pz Ez].
      destruct (HJ _ pt EK Et) as [b1 E1]. destruct (HJ _ pz ET Ez) as [b2 E2]. subst pt pz.
      unfold fd. rewrite (path_some _ _ _ Et), (path_some _ _ _ Ez).
      pose proof (lcp_app_common q [b1] [b2]). unfold F. lia. }
    assert (EdX : cdep ch = S F) by lia.
    assert (EpF : promote F (S F) = F) by (unfold promote; rewrite Nat.eqb_refl; reflexivity).
    unfold goodA; simpl. rewrite EdX, EpF.
    refine (conj j_active_p (conj (or_introl eq_refl) (conj _ (conj _ _)))).
    + intros H. assert (Ep : promote F (lL l) = lL l).
      { unfold promote in H |- *. destruct (Nat.eqb_spec (lL l) (S F)); [lia | reflexivity]. }
      rewrite Ep. exists ud. split; [exact E | exact B3].
    + intros d H1 H2. exfalso. pose proof (promote_le F (lL l) B4). lia.
    + intros Hk H1. exfalso. specialize (Hout Hk eq_refl).
      rewrite (promote_below F (lL l)) in H1 by lia. lia.
  - (* the entry's chain joins, the object's does not *)
    right.
    destruct (j_fd_mixed _ _ EK G1 ET A) as [Ef Hf].
    pose proof (j_cur_J _ EK G1) as Hcl. rewrite Hcl in B4.
    unfold goodB; simpl. rewrite <- Ef.
    split; [exact j_active_p|]. exists ud.
    refine (conj E (conj B1 (conj B2 (conj _ _)))).
    + unfold promote. destruct (Nat.eqb_spec (lL l) (S F)); lia.
    + unfold cur. rewrite j_path_p. pose proof (promote_le F (lL l) B4). unfold F in *. lia.
  - (* the object's chain joins, the entry's does not *)
    right.
    destruct (j_fd_mixed _ _ ET A EK G1) as [Ef Hf].
    rewrite fd_sym in Ef. rewrite (fd_sym s' p) in Ef. rewrite (fd_sym s (cown ch)) in Hf.
    unfold goodB; simpl. rewrite <- Ef.
    split; [exact (j_active_nJ _ EK G1)|]. exists ud.
    refine (conj E (conj B1 (conj _ (conj B3 _)))).
    + unfold promote. destruct (Nat.eqb_spec (cdep ch) (S F)); lia.
    + unfold cur. rewrite (j_path_nJ _ EK). exact B4.
  - right. unfold goodB; simpl. rewrite (j_fd_nJ _ _ EK ET).
    split; [exact (j_active_nJ _ EK G1)|]. exists ud.
    refine (conj E (conj B1 (conj B2 (conj B3 _)))).
    unfold cur. rewrite (j_path_nJ _ EK). exact B4.
Qed.

Lemma good_join l ch pin :
  chunk_ok s ch -> good s l ch pin -> (lk l = KOut -> J (lt l) = true -> lL l < F) ->
  good s' (mvloc J p F l) (mvchunk J p F ch) pin.
Proof.
  intros [A [D1 [D2 _]]] [H0|[[G1 [G2 [G3 [G4 G5]]]]|HB]] Hout.
  { left. unfold mvchunk. destruct (J (cown ch)); simpl; [|exact H0].
    rewrite H0. unfold promote. destruct (Nat.eqb_spec 0 (S F)); [lia | reflexivity]. }
  2: { exact (good_join_B l ch pin A D2 HB Hout). }
  right; left. unfold mvloc, mvchunk.
  destruct (J (lt l)) eqn:EK, (J (cown ch)) eqn:ET; unfold goodA; simpl.
  - (* both chains join *)
    pose proof (j_cur_J _ ET A) as Hc. rewrite Hc in D2.
    pose proof (j_cur_J _ EK G1) as Hcl.
    assert (HLF : lL l <= S F).
    { destruct (Nat.le_gt_cases (lL l) (S F)) as [|Hgt]; auto. exfalso.
      pose proof (stolen_lt_cur s (lt l) (S F) HI G1 (G4 (S F) D2 Hgt)). lia. }
    refine (conj j_active_p (conj (or_introl eq_refl) (conj _ (conj _ _)))).
    + intros H.
      assert (H1 : lL l < cdep ch)
        by (unfold promote in H; destruct (Nat.eqb_spec (lL l) (S F)), (Nat.eqb_spec (cdep ch) (S F)); lia).
      destruct (G3 H1) as [ud [Hu Hud]]. exists ud. split; [exact Hu|].
      unfold promote. destruct (Nat.eqb_spec (lL l) (S F)); lia.
    + intros d H1 H2.
      assert (Hd : cdep ch <= d /\ d < lL l /\ d < F)
        by (unfold promote in H1, H2; destruct (Nat.eqb_spec (lL l) (S F)), (Nat.eqb_spec (cdep ch) (S F)); lia).
      destruct Hd as [Hd1 [Hd2 Hd3]]. exact (j_stolen_J _ _ EK G1 (G4 d Hd1 Hd2) Hd3).
    + intros Hk H1. specialize (Hout Hk eq_refl).
      assert (Hd : cdep ch <= lL l /\ promote F (cdep ch) = cdep ch)
        by (unfold promote in H1 |- *; destruct (Nat.eqb_spec (lL l) (S F)), (Nat.eqb_spec (cdep ch) (S F)); lia).
      destruct Hd as [Hd1 Hd2]. rewrite Hd2.
      apply (j_stolen_J _ _ EK G1 (G5 Hk Hd1)). lia.
  - (* the entry's chain joins, the object's does not *)
    assert (Hne : lt l <> cown ch) by (intro E; rewrite E in EK; congruence).
    destruct (j_fd_mixed _ _ EK G1 ET A) as [Ef Hf].
    destruct G2 as [G2|G2]; [contradiction|].
    pose proof (j_cur_J _ EK G1) as Hcl.
    assert (HLF : lL l <= S F).
    { destruct (Nat.le_gt_cases (lL l) (S F)) as [|Hgt]; auto. exfalso.
      assert (Hcd : cdep ch <= S F) by lia.
      pose proof (stolen_lt_cur s (lt l) (S F) HI G1 (G4 (S F) Hcd Hgt)). lia. }
    rewrite <- Ef.
    refine (conj j_active_p (conj _ (conj _ (conj _ _)))).
    + right. pose proof (promote_le_self F (lL l)). lia.
    + intros H.
      assert (H1 : lL l < cdep ch /\ promote F (lL l) = lL l)
        by (unfold promote in H |- *; destruct (Nat.eqb_spec (lL l) (S F)); lia).
      destruct H1 as [H1 H2]. rewrite H2. exact (G3 H1).
    + intros d H1 H2.
      assert (Hd : d < lL l /\ d < F)
        by (unfold promote in H2; destruct (Nat.eqb_spec (lL l) (S F)); lia).
      destruct Hd as [Hd1 Hd2]. exact (j_stolen_J _ _ EK G1 (G4 d H1 Hd1) Hd2).
    + intros Hk H1. specialize (Hout Hk eq_refl).
      rewrite (promote_below F (lL l)) in H1 by lia.
      apply (j_stolen_J _ _ EK G1 (G5 Hk H1)). lia.
  - (* the object's chain joins, the entry's does not *)
    assert (Hne : lt l <> cown ch) by (intro E; rewrite E in EK; congruence).
    destruct (j_fd_mixed _ _ ET A EK G1) as [Ef Hf].
    rewrite fd_sym in Ef. rewrite (fd_sym s' p) in Ef. rewrite (fd_sym s (cown ch)) in Hf.
    destruct G2 as [G2|G2]; [contradiction|].
    pose proof (j_cur_J _ ET A) as Hc. rewrite Hc in D2.
    rewrite <- Ef.
    refine (conj (j_active_nJ _ EK G1) (conj _ (conj _ (conj _ _)))).
    + right. pose proof (promote_le_self F (cdep ch)). lia.
    + intros H. apply G3. pose proof (promote_le_self F (cdep ch)). lia.
    + intros d H1 H2. apply (j_stolen_nJ _ _ EK G1). apply G4; [|exact H2].
      unfold promote in H1. destruct (Nat.eqb_spec (cdep ch) (S F)); lia.
    + intros Hk H1.
      assert (Hd : promote F (cdep ch) = cdep ch)
        by (unfold promote in H1 |- *; destruct (Nat.eqb_spec (cdep ch) (S F)); lia).
      rewrite Hd in H1 |- *. apply (j_stolen_nJ _ _ EK G1). exact (G5 Hk H1).
  - (* neither *)
    rewrite (j_fd_nJ _ _ EK ET).
    refine (conj (j_active_nJ _ EK G1) (conj G2 (conj G3 (conj _ _)))).
    + intros d H1 H2. exact (j_stolen_nJ _ _ EK G1 (G4 d H1 H2)).
    + intros Hk H1. exact (j_stolen_nJ _ _ EK G1 (G5 Hk H1)).
Qed.

Lemma inv_join : out_ok s J F -> Inv s'.
Proof.
  intros Hout. destruct HI as [P1 P2 P3 P4 P5 P6 P7 P8].
  constructor; unfold s'; simpl; auto.
  - intros t x pt px Hne Ht Hx. simpl in Ht, Hx.
    destruct (J t) eqn:Et, (J x) eqn:Ex.
    + destruct (Nat.eqb_spec t p), (Nat.eqb_spec x p); subst; try discriminate; congruence.
    + destruct (Nat.eqb_spec t p); [|discriminate]. injection Ht as Ht. subst pt t. exact (HnJ x px Ex Hx).
    + destruct (Nat.eqb_spec x p); [|discriminate]. injection Hx as Hx. subst px x.
      intros Hpre. assert (Htp : t <> p) by congruence.
      exact (P1 t p pt (q ++ [bp]) Htp Ht Hp (prefix_trans _ _ _ Hpre (prefix_app q [bp]))).
    + exact (P1 t x pt px Hne Ht Hx).
  - intros c Hc. unfold mvchunk in *. destruct (J (cown (chk s c))) eqn:EJ.
    + simpl in Hc. destruct (P2 c Hc) as [A [D1 [D2 [D3 D4]]]].
      pose proof (j_cur_J _ EJ A) as Hcur. rewrite Hcur in D2.
      destruct (active_some _ _ A) as [py Ey]. destruct (HJ _ _ EJ Ey) as [b Eb]. subst py.
      rewrite (path_some _ _ _ Ey) in D4.
      unfold chunk_ok; simpl. fold s'.
      refine (conj j_active_p (conj _ (conj _ (conj _ _)))).
      * unfold promote. destruct (Nat.eqb_spec (cdep (chk s c)) (S F)); unfold F in *; lia.
      * unfold cur. rewrite j_path_p. apply promote_le. unfold F in *. lia.
      * pose proof (promote_le_self F (cdep (chk s c))). lia.
      * rewrite j_path_p. apply (label_promote q b); [unfold F in *; lia | exact D4].
    + destruct (P2 c Hc) as [A [D1 [D2 [D3 D4]]]].
      unfold chunk_ok. fold s'. unfold cur. rewrite (j_path_nJ _ EJ).
      exact (conj (j_active_nJ _ EJ A) (conj D1 (conj D2 (conj D3 D4)))).
  - intros c Hc. unfold mvchunk. destruct (J (cown (chk s c))); simpl; auto.
  - intros l' e Hin. apply in_map_iff in Hin as [[l e0] [Hx Hin]].
    unfold mvent in Hx; simpl in Hx. inversion Hx; subst e0 l'.
    destruct (P8 l e Hin) as [B1 [B2 B3]]. split; auto. split; auto.
    assert (Ecst : cst (mvchunk J p F (chunk_of s (ea e))) = cst (chunk_of s (ea e)))
      by (unfold mvchunk; destruct (J (cown (chunk_of s (ea e)))); reflexivity).
    assert (Elk : lk (mvloc J p F l) = lk l) by (unfold mvloc; destruct (J (lt l)); reflexivity).
    unfold entry_ok. fold s'. change (chunk_of s' (ea e)) with (mvchunk J p F (chunk_of s (ea e))).
    change (wd s' (ea e)) with (wd s (ea e)).
    destruct B3 as [H|[[H1 H2]|[pin [H1 H2]]]].
    + left. rewrite Ecst; auto.
    + right; left. rewrite Elk; auto.
    + destruct (cst (chunk_of s (ea e))) eqn:Ed.
      * right; right. exists pin. split; auto. apply good_join; auto.
        -- apply P2. unfold chunk_of in Ed. rewrite Ed. discriminate.
        -- intros Hk HJl. exact (Hout l e Hin Hk HJl).
      * right; right. exists pin. split; auto. apply good_join; auto.
        -- apply P2. unfold chunk_of in Ed. rewrite Ed. discriminate.
        -- intros Hk HJl. exact (Hout l e Hin Hk HJl).
      * left. rewrite Ecst; auto.
Qed.

End Join.

Lemma inv_join_local s t p b :
  Inv s -> thr s t = Some (p ++ [b]) ->
  (forall x px, x <> t -> thr s x = Some px -> ~ prefix p px) ->
  out_ok s (Nat.eqb t) (S (length p)) ->
  Inv (join_post s (Nat.eqb t) t p (S (length p))).
Proof.
  intros HI Ht Hn Hout. apply (inv_join s (Nat.eqb t) t p b); auto.
  - apply Nat.eqb_refl.
  - intros y py Hy Ey. apply Nat.eqb_eq in Hy. subst. rewrite Ht in Ey. inversion Ey; eauto.
  - intros x px Hx Ex. apply Nat.eqb_neq in Hx. apply (Hn x); auto.
Qed.

Lemma inv_join_steal s p c q :
  Inv s -> thr s p = Some (q ++ [false]) -> thr s c = Some (q ++ [true]) ->
  out_ok s (fun x => Nat.eqb p x || Nat.eqb c x) (S (length q)) ->
  Inv (join_post s (fun x => Nat.eqb p x || Nat.eqb c x) p q (S (length q))).
Proof.
  intros HI Hp Hc Hout. apply (inv_join s _ p q false); auto.
  - rewrite Nat.eqb_refl. reflexivity.
  - intros y py Hy Ey. apply orb_true_iff in Hy as [Hy|Hy]; apply Nat.eqb_eq in Hy; subst.
    + rewrite Hp in Ey. inversion Ey; eauto.
    + rewrite Hc in Ey. inversion Ey; eauto.
  - intros x px Hx Ex. apply orb_false_iff in Hx as [Hx1 Hx2].
    apply Nat.eqb_neq in Hx1. apply Nat.eqb_neq in Hx2.
    intros [r Er]. subst px. destruct r as [|b r].
    + rewrite app_nil_r in Ex. apply (i_pf s HI x p q (q ++ [false])); auto. apply prefix_app.
    + destruct b.
      * apply (i_pf s HI c x (q ++ [true]) (q ++ true :: r)); auto. exists r. rewrite <- app_assoc. reflexivity.
      * apply (i_pf s HI p x (q ++ [false]) (q ++ false :: r)); auto. exists r. rewrite <- app_assoc. reflexivity.
Qed.

(** ** Local collections *)

(** The collection's premise in the form the proofs use: its scope, or no entry at all
    (design E's collection of depth 0 before the boot, Lazy.v). *)
Definition collect_pre' (s : state) (T m : nat) (cp up : list nat) : Prop :=
  active s T /\ ~ busy s T /\ (scope_ok s T m \/ ents s = []) /\
  (forall a, In a cp -> copyable s T m a) /\ (forall a, In a up -> copyable s T m a).

Lemma pre_weak s T m cp up : collect_pre s T m cp up -> collect_pre' s T m cp up.
Proof. intros [H1 [H2 [H3 [H4 H5]]]]. exact (conj H1 (conj H2 (conj (or_introl H3) (conj H4 H5)))). Qed.

Section Collect.
Variables (s : state) (T m : nat) (cp up : list nat) (fate : nat -> status).
Hypothesis HI : Inv s.
Hypothesis Hpre : collect_pre' s T m cp up.

Let s' := collect_post s T m cp up fate.

Lemma cp_copyable a : In a cp -> copyable s T m a.
Proof. destruct Hpre as [_ [_ [_ [H _]]]]. auto. Qed.

Lemma up_copyable a : In a up -> copyable s T m a.
Proof. destruct Hpre as [_ [_ [_ [_ H]]]]. auto. Qed.

Lemma copyable_lt a : copyable s T m a -> a < fresh s.
Proof. intros [_ [_ [_ [_ [o [pin [Hw _]]]]]]]. eapply wobj_lt_fresh; eauto. Qed.

Lemma inb_ge l x : (forall a, In a l -> a < fresh s) -> fresh s <= x -> inb x l = false.
Proof.
  intros H Hx. destruct (inb x l) eqn:E; auto. apply inb_In, H in E. lia.
Qed.

Lemma cp_lt a : In a cp -> a < fresh s.
Proof. intros H. apply copyable_lt, cp_copyable, H. Qed.

Lemma up_lt a : In a up -> a < fresh s.
Proof. intros H. apply copyable_lt, up_copyable, H. Qed.

Lemma isnew_lt x : x < fresh s -> isnew s cp x = false.
Proof. intros H. unfold isnew. destruct (Nat.leb_spec (fresh s) x); [lia | reflexivity]. Qed.

Lemma isnew_spec x : isnew s cp x = true -> fresh s <= x /\ In (x - fresh s) cp.
Proof. unfold isnew. rewrite andb_true_iff, Nat.leb_le, inb_In. auto. Qed.

Lemma isnew_copy a : In a cp -> isnew s cp (fresh s + a) = true.
Proof.
  intros H. unfold isnew. replace (fresh s + a - fresh s) with a by lia.
  apply inb_In in H. rewrite H. apply andb_true_iff. split; auto. apply Nat.leb_le. lia.
Qed.

Lemma cwd_old G x : x < fresh s ->
  cwd s G cp up x = if inb x cp then WFwd (fresh s + x) G
                    else if inb x up then copyword (wd s x) else wd s x.
Proof. intros H. unfold cwd. destruct (inb x cp); auto. rewrite isnew_lt; auto. Qed.

Lemma cwd_new G a : In a cp -> cwd s G cp up (fresh s + a) = copyword (wd s a).
Proof.
  intros H. unfold cwd. rewrite (inb_ge cp) by (auto using cp_lt; lia).
  rewrite isnew_copy by auto. f_equal. f_equal. lia.
Qed.

Lemma cach_new a : In a cp -> cach s cp (fresh s + a) = fresh s + a.
Proof. intros H. unfold cach. rewrite isnew_copy; auto. Qed.

Lemma cach_old x : x < fresh s -> cach s cp x = ach s x.
Proof. intros H. unfold cach. rewrite isnew_lt; auto. Qed.

Lemma cchk_old c : isnew s cp c = false ->
  cown (cchk s T m cp fate c) = cown (chk s c) /\ cdep (cchk s T m cp fate c) = cdep (chk s c) /\
  clab (cchk s T m cp fate c) = clab (chk s c) /\
  (cst (chk s c) = Dead -> cst (cchk s T m cp fate c) = Dead).
Proof.
  intros H. unfold cchk. rewrite H. destruct (in_from s T m (chk s c)) eqn:E; simpl; auto.
  repeat split; auto. intros Hd. unfold in_from in E. rewrite Hd in E.
  rewrite !andb_true_iff in E. destruct E as [_ E]. discriminate.
Qed.

Lemma cchk_new a : In a cp ->
  cchk s T m cp fate (fresh s + a) = mkchunk T (cdep (chunk_of s a)) Live (clab (chunk_of s a)).
Proof.
  intros H. unfold cchk. rewrite isnew_copy by auto. replace (fresh s + a - fresh s) with a by lia.
  reflexivity.
Qed.

(** Lemma S, in the model: every entry for an object the collection copies is in a list the
    collection walks, at the object's depth, or in a taken clear set's input. *)
Lemma collect_entry_at_copy a l e :
  In a cp -> In (l, e) (ents s) -> ea e = a ->
  lk l = KCS \/ (walkedb T m l = true /\ lt l = T /\ lL l = cdep (chunk_of s a)).
Proof.
  intros Ha Hin Hea. destruct Hpre as [HT [Hnb [Hsc _]]].
  destruct Hsc as [Hsc|Hemp]; [|rewrite Hemp in Hin; destruct Hin].
  destruct (cp_copyable a Ha) as [Hl [Ho [Hm [Hc [o [pin [Hw Hu]]]]]]].
  destruct (i_ents s HI l e Hin) as [_ [_ Hok]]. subst a.
  destruct Hok as [Hd|[[Hk _]|[pin' [Hw' Hg]]]].
  - rewrite Hl in Hd; discriminate.
  - left; auto.
  - rewrite Hw in Hw'. inversion Hw'; subst pin'.
    pose proof (good_unpinnable_ge _ _ _ _ Hg Hu) as HL.
    destruct Hg as [Hz0|[[G1 [G2 [G3 [G4 G5]]]]|[G1 [ud [Epin [B1 [B2 _]]]]]]].
    { exfalso. destruct Hsc as [Hm1 _]. lia. }
    2: { exfalso. subst pin. simpl in Hu. lia. }
    assert (HlT : lt l = T).
    { destruct G2 as [E|Hf]; [rewrite Ho in E; auto|].
      destruct (Nat.eq_dec (lt l) T) as [E|Hne]; auto. exfalso.
      pose proof (scope_fd s T m (lt l) HI HT Hsc Hne G1) as Hs. rewrite fd_sym in Hs.
      rewrite Ho in Hf. lia. }
    rewrite HlT in G4, G5.
    assert (HLe : lL l = cdep (chunk_of s (ea e))).
    { destruct (Nat.eq_dec (lL l) (cdep (chunk_of s (ea e)))) as [E|E]; auto. exfalso.
      apply (scope_not_stolen s T m (cdep (chunk_of s (ea e))) HI HT Hsc Hm). apply G4; lia. }
    destruct (lk l) eqn:Ek.
    + right. repeat split; auto. unfold walkedb. rewrite Ek, HlT, Nat.eqb_refl. simpl.
      apply Nat.leb_le. lia.
    + exfalso; apply Hnb. exists l, e. rewrite Ek. auto.
    + exfalso; apply Hnb. exists l, e. rewrite Ek. auto.
    + left; reflexivity.
    + exfalso. apply (scope_not_stolen s T m (cdep (chunk_of s (ea e))) HI HT Hsc Hm).
      apply G5; [reflexivity | lia].
Qed.

(** What [copySuspect] follows: only a forwarding pointer this collection wrote, to the
    copy it made. *)
Lemma collect_follow l e a' g :
  In (l, e) (ents s) -> walkedb T m l = true -> cst (chunk_of s (ea e)) <> Dead ->
  cwd s (gc s) cp up (ea e) = WFwd a' g ->
  In (ea e) cp /\ a' = fresh s + ea e /\ g = gc s /\ lt l = T /\ lL l = cdep (chunk_of s (ea e)).
Proof.
  intros Hin Hw Hnd Hf. destruct (i_ents s HI l e Hin) as [Ha [Hach Hok]].
  rewrite cwd_old in Hf; auto.
  destruct (inb (ea e) cp) eqn:Ecp.
  - inversion Hf; subst. apply inb_In in Ecp.
    destruct (collect_entry_at_copy (ea e) l e Ecp Hin eq_refl) as [Hk|[_ [H1 H2]]].
    + unfold walkedb in Hw. rewrite Hk in Hw. discriminate.
    + auto.
  - exfalso. destruct Hok as [Hd|[[Hk _]|[pin [Hw' _]]]].
    + contradiction.
    + unfold walkedb in Hw; rewrite Hk in Hw; discriminate.
    + destruct (inb (ea e) up); rewrite Hw' in Hf; discriminate.
Qed.

Lemma s'_chunk_old x : x < fresh s -> ach s x < fresh s ->
  chunk_of s' x = cchk s T m cp fate (ach s x).
Proof. intros H1 H2. unfold s', chunk_of; simpl. rewrite cach_old; auto. Qed.

Lemma collect_keep l e :
  In (l, e) (ents s) -> (In (ea e) cp -> lk l = KCS) -> entry_ok s' l e.
Proof.
  intros Hin Hcs. destruct (i_ents s HI l e Hin) as [Ha [Hach Hok]].
  destruct (cchk_old (ach s (ea e)) (isnew_lt _ Hach)) as [Eo [Ed [El Edead]]].
  unfold entry_ok. rewrite (s'_chunk_old _ Ha Hach).
  change (wd s' (ea e)) with (cwd s (gc s) cp up (ea e)). rewrite cwd_old by auto.
  destruct Hok as [Hd|[[Hk [a' [g Hf]]]|[pin [Hw Hg]]]].
  - left. apply Edead. exact Hd.
  - right; left. split; auto.
    destruct (inb (ea e) cp); [eauto|]. rewrite Hf. destruct (inb (ea e) up); simpl; eauto.
  - destruct (inb (ea e) cp) eqn:Ecp.
    + apply inb_In in Ecp. right; left. split; eauto.
    + right; right. destruct (inb (ea e) up) eqn:Eup.
      * apply inb_In in Eup. destruct (up_copyable _ Eup) as [_ [_ [_ [_ [o' [p' [Hw' Hu]]]]]]].
        rewrite Hw in Hw'. injection Hw' as E1 E2. subst p'.
        exists None. rewrite Hw. split; [reflexivity|].
        apply (good_chunk_eq _ _ (chunk_of s (ea e))); [exact Eo | exact Ed|].
        apply (good_thr s); [reflexivity|].
        exact (good_unpin s l _ pin Hg Hu).
      * exists pin. split; [exact Hw|]. apply (good_chunk_eq _ _ (chunk_of s (ea e))); [exact Eo | exact Ed|].
        apply (good_thr s); [reflexivity | exact Hg].
Qed.

Lemma inv_collect : Inv s'.
Proof.
  pose proof HI as [P1 P2 P3 P4 P5 P6 P7 P8].
  constructor; unfold s'; simpl; auto.
  - (* i_chunk *)
    intros c Hc. unfold cchk in *. destruct (isnew s cp c) eqn:En.
    + apply isnew_spec in En as [_ Hc']. destruct (cp_copyable _ Hc') as [Hl [Ho _]].
      apply (chunk_ok_thr s); [reflexivity|].
      apply (chunk_ok_fields s (chunk_of s (c - fresh s))); simpl; auto.
      apply P2. unfold chunk_of in Hl. rewrite Hl. discriminate.
    + apply (chunk_ok_thr s); [reflexivity|].
      destruct (in_from s T m (chk s c)) eqn:Ef.
      * unfold in_from in Ef. rewrite !andb_true_iff in Ef. destruct Ef as [_ Ef].
        apply st_eqb_true in Ef.
        apply (chunk_ok_fields s (chk s c)); simpl; auto. apply P2. rewrite Ef. discriminate.
      * apply P2. exact Hc.
  - (* i_freshc *)
    intros c Hc. unfold cchk.
    assert (En : isnew s cp c = false).
    { unfold isnew. rewrite (inb_ge cp) by (auto using cp_lt; lia). apply andb_false_r. }
    rewrite En.
    assert (Ed : cst (chk s c) = Dead) by (apply P3; lia).
    assert (Ef : in_from s T m (chk s c) = false) by (unfold in_from; rewrite Ed; apply andb_false_r).
    rewrite Ef. exact Ed.
  - (* i_word *)
    intros x Hx. unfold cwd in Hx.
    destruct (inb x cp) eqn:E1; [apply inb_In, cp_lt in E1; lia|].
    destruct (isnew s cp x) eqn:E2; [apply isnew_spec in E2 as [H1 H2]; apply cp_lt in H2; lia|].
    destruct (inb x up) eqn:E3; [apply inb_In, up_lt in E3; lia|].
    specialize (P4 x Hx). lia.
  - (* i_oid *)
    intros x o p Hx. unfold cwd in Hx.
    destruct (inb x cp); [discriminate|].
    destruct (isnew s cp x); [apply copyword_obj in Hx as [p' Hx]; specialize (P5 _ _ _ Hx); lia|].
    destruct (inb x up); [apply copyword_obj in Hx as [p' Hx]; specialize (P5 _ _ _ Hx); lia|].
    specialize (P5 _ _ _ Hx). lia.
  - (* i_uniq *)
    assert (Horig : forall x o p, cwd s (gc s) cp up x = WObj o p ->
              inb x cp = false /\ exists p', wd s (if isnew s cp x then x - fresh s else x) = WObj o p').
    { intros x o p Hx. unfold cwd in Hx. destruct (inb x cp); [discriminate|]. split; auto.
      destruct (isnew s cp x); [apply copyword_obj in Hx; auto|].
      destruct (inb x up); [apply copyword_obj in Hx; auto | eauto]. }
    intros x1 x2 o p1 p2 H1 H2.
    destruct (Horig _ _ _ H1) as [C1 [q1 W1]]. destruct (Horig _ _ _ H2) as [C2 [q2 W2]].
    pose proof (P6 _ _ _ _ _ W1 W2) as E.
    destruct (isnew s cp x1) eqn:N1, (isnew s cp x2) eqn:N2.
    + apply isnew_spec in N1 as [N1 _]. apply isnew_spec in N2 as [N2 _]. lia.
    + apply isnew_spec in N1 as [_ N1]. rewrite E in N1. apply inb_In in N1. congruence.
    + apply isnew_spec in N2 as [_ N2]. rewrite <- E in N2. apply inb_In in N2. congruence.
    + exact E.
  - (* i_fwd *)
    intros x a' g Hx. unfold cwd in Hx.
    destruct (inb x cp); [inversion Hx; lia|].
    destruct (isnew s cp x); [apply copyword_fwd in Hx; specialize (P7 _ _ _ Hx); lia|].
    destruct (inb x up); [apply copyword_fwd in Hx; specialize (P7 _ _ _ Hx); lia|].
    specialize (P7 _ _ _ Hx). lia.
  - (* i_ents *)
    intros l' e' Hin. apply in_flat_map in Hin as [[l e] [Hin Hx]].
    destruct (P8 l e Hin) as [Ha [Hach Hok]].
    assert (Hkeep : In (l', e') [(l, e)] -> (In (ea e) cp -> lk l = KCS) ->
              ea e' < fresh s + fresh s /\ cach s cp (ea e') < fresh s + fresh s /\ entry_ok s' l' e').
    { intros [Hx'|[]] Hc. injection Hx' as E1 E2. subst l' e'. rewrite cach_old by auto.
      split; [lia|]. split; [lia|]. apply collect_keep; auto. }
    unfold pass in Hx. destruct (walkedb T m l) eqn:Ew.
    + destruct (st_eqb (cst (chunk_of s (ea e))) Dead) eqn:Ed; [destruct Hx|].
      apply st_eqb_false_dead in Ed.
      destruct (cwd s (gc s) cp up (ea e)) eqn:Ec.
      * apply Hkeep; auto. intros Hcp. rewrite cwd_old, (proj2 (inb_In _ _) Hcp) in Ec by auto. discriminate.
      * apply Hkeep; auto. intros Hcp. rewrite cwd_old, (proj2 (inb_In _ _) Hcp) in Ec by auto. discriminate.
      * destruct (scope_test s T m (chunk_of s (ea e))); [|destruct Hx].
        destruct Hx as [Hx|[]]. injection Hx as E1 E2. subst l' e'. cbn [ea eo].
        destruct (collect_follow l e a g Hin Ew Ed Ec) as [Hcp [Ea [Eg [Elt EL]]]]. subst a g.
        assert (Hlk : lk l = KList).
        { unfold walkedb in Ew. rewrite !andb_true_iff in Ew. destruct Ew as [[Ew _] _].
          apply kind_eqb_true; auto. }
        destruct Hok as [Hd|[[Hk _]|[pin [Hw Hg]]]]; [contradiction | rewrite Hlk in Hk; discriminate|].
        unfold cach. rewrite isnew_copy by auto.
        split; [lia|]. split; [lia|].
        right; right. exists None. split.
        -- cbn [ea eo wd collect_post]. rewrite cwd_new, Hw by auto. reflexivity.
        -- unfold chunk_of. cbn [ea eo chk ach collect_post].
           rewrite cach_new, cchk_new by auto.
           assert (G1 : active s (lt l)).
           { rewrite Elt. destruct Hpre as [HT _]. exact HT. }
           right; left. unfold goodA; simpl. split; [exact G1|]. split; [|split; [|split]].
           ++ left. exact Elt.
           ++ intros H'. lia.
           ++ intros d H1 H2. lia.
           ++ intros Hk. rewrite Hlk in Hk. discriminate.
    + apply Hkeep; auto. intros Hcp.
      destruct (collect_entry_at_copy (ea e) l e Hcp Hin eq_refl) as [Hk|[Hw _]]; auto.
      rewrite Hw in Ew. discriminate.
Qed.

End Collect.

(** ** Every step *)

(** The one fact about the write barrier's entangled branch the proof cannot derive: its
    unpin depth is at most the source's depth. *)
Definition wb_sound (wbok : state -> nat -> nat -> Prop) : Prop :=
  forall s a u, wbok s a u -> u <= cdep (chunk_of s a).

Lemma wb_bounded_sound : wb_sound wb_bounded.
Proof. intros s a u H. exact H. Qed.

Theorem inv_step wbok s s' : wb_sound wbok -> Inv s -> step wbok s s' -> Inv s'.
Proof.
  intros Hwb HI Hs. destruct Hs.
  - apply inv_alloc; auto.
  - eapply inv_alloc_in; eauto.
  - eapply inv_fork_local; eauto.
  - eapply inv_fork_steal; eauto.
  - eapply inv_join_local; eauto.
  - eapply inv_join_steal; eauto.
  - eapply inv_wb; eauto.
  - eapply inv_pin; eauto.
  - eapply inv_ent1; eauto.
  - eapply inv_rekind; eauto; discriminate.
  - subst u. eapply inv_wbe; eauto.
  - eapply inv_drop; eauto.
  - eapply inv_clear_move; eauto.
  - eapply inv_rekind; eauto; discriminate.
  - eapply inv_rekind; eauto; discriminate.
  - apply inv_take; auto.
  - eapply inv_grain_out; eauto.
  - eapply inv_rekind; eauto; discriminate.
  - apply inv_collect; [assumption | apply pre_weak; assumption].
  - apply inv_free; auto.
Qed.

Theorem inv_reachable wbok s : wb_sound wbok -> reachable wbok s -> Inv s.
Proof.
  intros Hwb Hr. induction Hr; [apply inv_init|]. eapply inv_step; eauto.
Qed.
