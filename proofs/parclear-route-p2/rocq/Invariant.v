(** * The invariant, and that every step keeps it (with the route and PR 278). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model.

(** [base] is T's floor outside any parallel clear (minLocalDepth, new-object.c:119). *)
Record Inv (route : bool) (base : nat) (s : state) : Prop := {
  (** every entry is valid (P1) *)
  i_valid : forall e, In e (ents s) -> valid s e;
  (** the count of a live chunk is the number of entries into it *)
  i_count : forall c, live s c = true -> cnt s c = cntin c (gen s c) (ents s);
  (** an entry out of the lists for a clear at depth d points into a chunk of depth <= d,
      and a parallel clear at depth d is in progress *)
  i_window : forall e d, In e (ents s) -> fdepth (ew e) = Some d ->
               cd s (ec e) <= d /\ exists f, In f (stk s) /\ fd f = d;
  (** with the route: the floor is what the stack of clears made it *)
  i_floor : route = true -> floor s = tv base (stk s) /\ stack_ok base (stk s);
  (** a collection in progress claims no depth below the floor *)
  i_gc : forall m, gc s = Some m -> floor s <= m;
  (** to-space chunks exist only during a collection, are live and in its scope *)
  i_tosp : forall c, tosp s c = true -> live s c = true /\ exists m, gc s = Some m /\ m <= cd s c
}.

(** ** Lemmas on counting *)

Lemma cntin_app c g l1 l2 : cntin c g (l1 ++ l2) = cntin c g l1 + cntin c g l2.
Proof. unfold cntin. rewrite filter_app, length_app. reflexivity. Qed.

Lemma cntin_cons c g e l :
  cntin c g (e :: l) = (if into c g e then 1 else 0) + cntin c g l.
Proof. unfold cntin. simpl. destruct (into c g e); reflexivity. Qed.

Lemma cntin_map_same c g (f : entry -> entry) l :
  (forall e, ec (f e) = ec e /\ eg (f e) = eg e) -> cntin c g (map f l) = cntin c g l.
Proof.
  intros H. induction l as [|e l IH]; [reflexivity|].
  simpl map. rewrite !cntin_cons, IH. unfold into. destruct (H e) as [H1 H2].
  rewrite H1, H2. reflexivity.
Qed.

Lemma cntin_zero_none c g l : cntin c g l = 0 -> forall e, In e l -> into c g e = false.
Proof.
  induction l as [|x l IH]; intros H e Hin; [destruct Hin|].
  rewrite cntin_cons in H. destruct Hin as [Hx|Hin].
  - rewrite Hx in H. destruct (into c g e); [lia|reflexivity].
  - apply IH; [|exact Hin]. destruct (into c g x); lia.
Qed.

Lemma cntin_swap c g l1 l2 e e' :
  cntin c g (l1 ++ e' :: l2) + (if into c g e then 1 else 0) =
  cntin c g (l1 ++ e :: l2) + (if into c g e' then 1 else 0).
Proof. rewrite !cntin_app, !cntin_cons. lia. Qed.

Lemma cntin_none c g l : (forall e, In e l -> into c g e = false) -> cntin c g l = 0.
Proof.
  induction l as [|x l IH]; intros H; [reflexivity|].
  rewrite cntin_cons, (H x (or_introl eq_refl)), IH; [reflexivity|].
  intros e Hin. apply H. right. exact Hin.
Qed.

Lemma into_true c g e : into c g e = true <-> ec e = c /\ eg e = g.
Proof.
  unfold into. rewrite andb_true_iff, !Nat.eqb_eq. tauto.
Qed.

Lemma into_false c g e : into c g e = false <-> ~ (ec e = c /\ eg e = g).
Proof.
  rewrite <- into_true. destruct (into c g e); split; intros H.
  - discriminate.
  - exfalso. apply H. reflexivity.
  - intros H'. discriminate.
  - reflexivity.
Qed.

Lemma in_mid {A} (l1 l2 : list A) x y : In y (l1 ++ x :: l2) <-> y = x \/ In y (l1 ++ l2).
Proof.
  rewrite !in_app_iff. simpl. split.
  - intros [H|[H|H]].
    + right; left; exact H.
    + left; symmetry; exact H.
    + right; right; exact H.
  - intros [H|[H|H]].
    + right; left; symmetry; exact H.
    + left; exact H.
    + right; right; exact H.
Qed.

Lemma updn_eq f x v : updn f x v x = v.
Proof. unfold updn. rewrite Nat.eqb_refl. reflexivity. Qed.
Lemma updn_neq f x v y : y <> x -> updn f x v y = f y.
Proof. intros H. unfold updn. apply Nat.eqb_neq in H. rewrite H. reflexivity. Qed.
Lemma updb_eq f x v : updb f x v x = v.
Proof. unfold updb. rewrite Nat.eqb_refl. reflexivity. Qed.
Lemma updb_neq f x v y : y <> x -> updb f x v y = f y.
Proof. intros H. unfold updb. apply Nat.eqb_neq in H. rewrite H. reflexivity. Qed.

(** ** The stack of floors *)

Lemma tv_ge_frames base st :
  stack_ok base st -> forall f, In f st -> S (fd f) <= tv base st.
Proof.
  induction st as [|f0 r IH]; intros Hok f Hin; [destruct Hin|].
  destruct Hok as [Hf Hr]. simpl. destruct Hin as [<-|Hin].
  - lia.
  - specialize (IH Hr f Hin). rewrite <- Hf in IH. lia.
Qed.

Lemma tv_ge_base base st : stack_ok base st -> base <= tv base st.
Proof.
  induction st as [|f r IH]; intros Hok; simpl; [lia|].
  destruct Hok as [Hf Hr]. specialize (IH Hr). lia.
Qed.

(** The window, with the route: an entry out of the lists points into a chunk that no
    collection of T can claim. *)
Lemma window_floor route base s e d :
  Inv route base s -> route = true -> In e (ents s) -> fdepth (ew e) = Some d ->
  cd s (ec e) < floor s.
Proof.
  intros I Hr Hin Hd. destruct (i_window _ _ _ I e d Hin Hd) as [Hcd [f [Hf Hfd]]].
  destruct (i_floor _ _ _ I Hr) as [Hfl Hok].
  pose proof (tv_ge_frames base (stk s) Hok f Hf). lia.
Qed.

(** The end of a collection changes only where a to-space entry is. *)
Lemma end_place_same y :
  ec (end_place y) = ec y /\ eg (end_place y) = eg y /\ ea (end_place y) = ea y /\
  eo (end_place y) = eo y /\ fdepth (ew (end_place y)) = fdepth (ew y).
Proof. destruct y as [o c g w a]. destruct w; simpl; repeat split. Qed.

(** ** Preservation *)

Ltac inv_split :=
  split; unfold alloc_st, add_st, promote_st, clear_st, drop_st, push_st, take_st, commit_st,
    pop_st, gcbegin_st, move_st, free_st, gcend_st, allocobj_st, hdr_st, copy_st, pass_st,
    set_wd, set_ents, set_cnt; simpl.

Lemma inv_step route keep base s s' :
  route = true -> keep = true -> Inv route base s -> step route keep s s' -> Inv route base s'.
Proof.
  intros Hr Hk I Hs. pose proof (i_valid _ _ _ I) as IV. pose proof (i_count _ _ _ I) as IC.
  pose proof (i_window _ _ _ I) as IW. pose proof (i_floor _ _ _ I) as IF.
  pose proof (i_gc _ _ _ I) as IG. pose proof (i_tosp _ _ _ I) as IT.
  destruct Hs.
  - (* SAlloc *)
    assert (Hno : forall e, In e (ents s) -> ec e <> n).
    { intros e Hin Heq. destruct (IV e Hin) as [Hl _]. congruence. }
    inv_split.
    + intros e Hin. destruct (IV e Hin) as [Hl Hg]. specialize (Hno e Hin). unfold valid; simpl.
      rewrite updb_neq, updn_neq by exact Hno. auto.
    + intros c Hc. destruct (Nat.eq_dec c n) as [->|Hne].
      * rewrite updn_eq. symmetry. apply cntin_none. intros e Hin. apply into_false.
        intros [He _]. exact (Hno e Hin He).
      * rewrite updb_neq in Hc by exact Hne. rewrite !updn_neq by exact Hne. auto.
    + intros e d Hin Hd. destruct (IW e d Hin Hd) as [Hcd Hf]. split; [|exact Hf].
      rewrite updn_neq by exact (Hno e Hin). exact Hcd.
    + exact IF.
    + exact IG.
    + intros c Hc. destruct (Nat.eq_dec c n) as [->|Hne].
      * rewrite updb_eq. rewrite updb_eq in Hc. subst b.
        destruct (H0 eq_refl) as [m [Hm Hmk]]. split; [reflexivity|]. exists m. split; [exact Hm|].
        rewrite updn_eq. exact Hmk.
      * rewrite updb_neq in Hc by exact Hne. rewrite updb_neq, updn_neq by exact Hne. auto.
  - (* SAdd *)
    inv_split.
    + intros e [<-|Hin]; [unfold valid; simpl; auto|]. exact (IV e Hin).
    + intros c' Hc'. rewrite cntin_cons. destruct (Nat.eq_dec c' c) as [->|Hne].
      * rewrite updn_eq, IC by exact Hc'. unfold into; simpl. rewrite !Nat.eqb_refl. reflexivity.
      * rewrite updn_neq by exact Hne. rewrite IC by exact Hc'.
        unfold into; simpl. apply Nat.eqb_neq in Hne. rewrite Nat.eqb_sym, Hne. reflexivity.
    + intros e d [<-|Hin] Hd; [discriminate|]. exact (IW e d Hin Hd).
    + exact IF.
    + exact IG.
    + exact IT.
  - (* SPromote *)
    inv_split; auto.
    + intros e d Hin Hd. destruct (IW e d Hin Hd) as [Hcd Hf]. split; [|exact Hf].
      destruct (Nat.eq_dec (ec e) c) as [Heq|Hne].
      { rewrite Heq, updn_eq. rewrite Heq in Hcd. lia. }
      rewrite updn_neq by exact Hne. exact Hcd.
    + intros c' Hc'. destruct (IT c' Hc') as [_ [m [Hm _]]]. congruence.
  - (* SMoveList *)
    inv_split; auto.
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H. apply in_mid. left. reflexivity.
      * apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H, !cntin_app, !cntin_cons. reflexivity.
    + intros x d Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin]; [discriminate|].
      apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
  - (* SClearList *)
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    destruct (IV e He) as [Hl Hg].
    inv_split; auto.
    + intros x Hin. apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. unfold uncount. destruct (Nat.eq_dec c (ec e)) as [->|Hne].
      * rewrite updn_eq, IC by exact Hc. rewrite H, !cntin_app, cntin_cons.
        unfold into at 1. rewrite Nat.eqb_refl, Hg, Nat.eqb_refl. simpl. lia.
      * rewrite updn_neq by exact Hne. rewrite IC by exact Hc. rewrite H, !cntin_app, cntin_cons.
        unfold into at 1. apply Nat.eqb_neq in Hne. rewrite Nat.eqb_sym, Hne. reflexivity.
    + intros x d Hin Hd. apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
  - (* SPush *)
    inv_split; auto.
    + intros e d' Hin Hd. destruct (IW e d' Hin Hd) as [Hcd [f [Hf Hfd]]].
      split; [exact Hcd|]. exists f. split; [right; exact Hf|exact Hfd].
    + intros _. rewrite Hr. destruct (IF Hr) as [Hfl Hok]. simpl. split; [lia|].
      split; [simpl; exact Hfl|exact Hok].
    + intros m Hm. congruence.
  - (* STake *)
    inv_split; auto.
    + intros x Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
      destruct (IV y Hy) as [Hl Hg]. unfold take_place.
      destruct (ew y) as [[|k] L|d'|d' w'|d' u|k' L']; try (split; assumption).
      destruct (L =? d); split; assumption.
    + intros c Hc. rewrite IC by exact Hc. symmetry. apply cntin_map_same.
      intros y. unfold take_place. destruct (ew y) as [[|k] L|d'|d' w'|d' u|k' L']; auto.
      destruct (L =? d); auto.
    + intros x d' Hin Hd. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
      destruct y as [o c g w]. destruct w as [[|k] L|z|z w'|z u|k L];
        unfold take_place in Hd |- *; simpl in Hd |- *.
      * destruct (L =? d) eqn:EL; simpl in Hd |- *.
        -- injection Hd as <-. apply Nat.eqb_eq in EL. subst L. split.
           ++ exact (H2 _ Hy eq_refl).
           ++ exists f. rewrite H. split; [left; reflexivity|exact H0].
        -- discriminate.
      * discriminate.
      * exact (IW _ _ Hy Hd).
      * exact (IW _ _ Hy Hd).
      * exact (IW _ _ Hy Hd).
      * discriminate.
  - (* SGrainRead *)
    inv_split; auto.
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H. apply in_mid. left. reflexivity.
      * apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H, !cntin_app, !cntin_cons. reflexivity.
    + intros x d' Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin].
      * simpl in Hd. injection Hd as <-. apply (IW e d); [rewrite H; apply in_mid; left; reflexivity|].
        rewrite H0. reflexivity.
      * apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
  - (* SGrainClear *)
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    destruct (IV e He) as [Hl Hg].
    inv_split; auto.
    + intros x Hin. apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. unfold uncount. destruct (Nat.eq_dec c (ec e)) as [->|Hne].
      * rewrite updn_eq, IC by exact Hc. rewrite H, !cntin_app, cntin_cons.
        unfold into at 1. rewrite Nat.eqb_refl, Hg, Nat.eqb_refl. simpl. lia.
      * rewrite updn_neq by exact Hne. rewrite IC by exact Hc. rewrite H, !cntin_app, cntin_cons.
        unfold into at 1. apply Nat.eqb_neq in Hne. rewrite Nat.eqb_sym, Hne. reflexivity.
    + intros x d' Hin Hd. apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
  - (* SGrainOut *)
    inv_split; auto.
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H. apply in_mid. left. reflexivity.
      * apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H, !cntin_app, !cntin_cons. reflexivity.
    + intros x d' Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin].
      * simpl in Hd. injection Hd as <-. apply (IW e d); [rewrite H; apply in_mid; left; reflexivity|].
        rewrite H0. reflexivity.
      * apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
  - (* SCommit *)
    inv_split; auto.
    + intros x Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
      destruct (IV y Hy) as [Hl Hg]. unfold commit_place.
      destruct (ew y) as [k L|d'|d' w'|d' u|k L]; try (split; assumption).
      destruct (d' =? fd f); split; assumption.
    + intros c Hc. rewrite IC by exact Hc. symmetry. apply cntin_map_same.
      intros y. unfold commit_place. destruct (ew y) as [k L|d'|d' w'|d' u|k L]; auto.
      destruct (d' =? fd f); auto.
    + intros x d' Hin Hd. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
      destruct y as [o c g w]. destruct w as [k L|z|z w'|z u|k L];
        unfold commit_place in Hd |- *; simpl in Hd |- *.
      * discriminate.
      * exact (IW _ _ Hy Hd).
      * exact (IW _ _ Hy Hd).
      * destruct (z =? fd f); simpl in Hd |- *; [discriminate|exact (IW _ _ Hy Hd)].
      * discriminate.
  - (* SPop *)
    inv_split; auto.
    + intros e d Hin Hd. destruct (IW e d Hin Hd) as [Hcd [f0 [Hf0 Hfd]]]. split; [exact Hcd|].
      rewrite H in Hf0. destruct Hf0 as [<-|Hf0]; [|exists f0; split; assumption].
      destruct H1 as [[f' [Hf' Hfd']]|Hnone].
      * exists f'. split; [exact Hf'|congruence].
      * exfalso. apply (Hnone e Hin). rewrite Hd, Hfd. reflexivity.
    + intros _. rewrite Hr. destruct (IF Hr) as [_ Hok]. rewrite H in Hok. destruct Hok as [Hf Hok].
      split; assumption.
    + intros m Hm. congruence.
  - (* SGcBegin *)
    inv_split; auto.
    + intros m' Hm'. injection Hm' as <-. exact H0.
    + intros c Hc. destruct (IT c Hc) as [_ [m' [Hm' _]]]. congruence.
  - (* SGcMove *)
    assert (He : In e (ents s)) by (rewrite H0; apply in_mid; left; reflexivity).
    destruct (IV e He) as [Hl Hg].
    assert (Hne : n <> ec e) by (intros ->; congruence).
    inv_split; auto.
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * unfold valid; simpl. split; [exact H5|reflexivity].
      * apply IV. rewrite H0. apply in_mid. right. exact Hin.
    + intros c Hc.
      pose proof (cntin_swap c (gen s c) l1 l2 e (mkE (eo e) n (gen s n) (PTo 0 L) a')) as Hsw.
      rewrite <- H0, <- (IC c Hc) in Hsw. unfold into in Hsw; simpl in Hsw.
      destruct (Nat.eqb_spec (ec e) c) as [E1|E1]; destruct (Nat.eqb_spec n c) as [E2|E2];
        simpl in Hsw.
      * exfalso. apply Hne. congruence.
      * subst c. rewrite updn_eq.
        replace (eg e =? gen s (ec e)) with true in Hsw by (rewrite Hg, Nat.eqb_refl; reflexivity).
        lia.
      * subst c. rewrite updn_neq by exact Hne. rewrite updn_eq.
        rewrite Nat.eqb_refl in Hsw. lia.
      * rewrite !updn_neq by congruence. lia.
    + intros x d Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin].
      * simpl in Hd. discriminate.
      * apply IW; [|exact Hd]. rewrite H0. apply in_mid. right. exact Hin.
  - (* SGcDrop *)
    assert (He : In e (ents s)) by (rewrite H0; apply in_mid; left; reflexivity).
    destruct (IV e He) as [Hl Hg].
    inv_split; auto.
    + intros x Hin. apply IV. rewrite H0. apply in_mid. right. exact Hin.
    + intros c Hc. unfold uncount. destruct (Nat.eq_dec c (ec e)) as [->|Hne].
      * rewrite updn_eq, IC by exact Hc. rewrite H0, !cntin_app, cntin_cons.
        unfold into at 1. rewrite Nat.eqb_refl, Hg, Nat.eqb_refl. simpl. lia.
      * rewrite updn_neq by exact Hne. rewrite IC by exact Hc. rewrite H0, !cntin_app, cntin_cons.
        unfold into at 1. apply Nat.eqb_neq in Hne. rewrite Nat.eqb_sym, Hne. reflexivity.
    + intros x d' Hin Hd. apply IW; [|exact Hd]. rewrite H0. apply in_mid. right. exact Hin.
  - (* SGcFree: the route's case *)
    assert (Hno : forall e, In e (ents s) -> ec e <> c).
    { intros e Hin Hec. specialize (H3 e Hin Hec).
      destruct (fdepth (ew e)) as [d|] eqn:Hd.
      - pose proof (window_floor route base s e d I Hr Hin Hd) as Hw.
        specialize (IG m H). rewrite Hec in Hw. lia.
      - destruct (ew e); simpl in Hd, H3; discriminate. }
    inv_split; auto.
    + intros e Hin. destruct (IV e Hin) as [Hl Hg]. unfold valid; simpl.
      rewrite updb_neq by exact (Hno e Hin). auto.
    + intros c' Hc'. destruct (Nat.eq_dec c' c) as [->|Hne]; [rewrite updb_eq in Hc'; discriminate|].
      rewrite updb_neq in Hc' by exact Hne. auto.
    + intros c' Hc'. destruct (IT c' Hc') as [Hl Hm]. split; [|exact Hm].
      destruct (Nat.eq_dec c' c) as [->|Hne]; [congruence|]. rewrite updb_neq by exact Hne. exact Hl.
  - (* SGcEnd: the to-space lists become T's lists *)
    inv_split; auto.
    + intros x Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
      destruct (end_place_same y) as (E1 & E2 & _ & _ & _). unfold valid. rewrite E1, E2.
      exact (IV y Hy).
    + intros c Hc. rewrite IC by exact Hc. symmetry. apply cntin_map_same.
      intros y. destruct (end_place_same y) as (E1 & E2 & _). auto.
    + intros x d Hin Hd. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
      destruct (end_place_same y) as (E1 & _ & _ & _ & E5). rewrite E5 in Hd. rewrite E1.
      exact (IW y d Hy Hd).
    + intros m' Hm'. discriminate.
    + intros c Hc. discriminate.
  - (* SCcFree: PR 278's case *)
    assert (Hno : forall e, In e (ents s) -> ec e <> c).
    { intros e Hin Hec. destruct (IV e Hin) as [Hl Hg]. specialize (IC c H).
      rewrite (H1 Hk) in IC. symmetry in IC.
      pose proof (cntin_zero_none _ _ _ IC e Hin) as Hz. apply into_false in Hz.
      apply Hz. split; [exact Hec|]. rewrite <- Hec. symmetry. exact Hg. }
    inv_split; auto.
    + intros e Hin. destruct (IV e Hin) as [Hl Hg]. unfold valid; simpl.
      rewrite updb_neq by exact (Hno e Hin). auto.
    + intros c' Hc'. destruct (Nat.eq_dec c' c) as [->|Hne]; [rewrite updb_eq in Hc'; discriminate|].
      rewrite updb_neq in Hc' by exact Hne. auto.
    + intros c' Hc'. destruct (IT c' Hc') as [Hl Hm]. split; [|exact Hm].
      destruct (Nat.eq_dec c' c) as [->|Hne]; [congruence|]. rewrite updb_neq by exact Hne. exact Hl.
  - (* SAllocObj: only a word changes *)
    inv_split; auto.
  - (* SHdr *)
    inv_split; auto.
  - (* SGcCopy *)
    inv_split; auto.
  - (* SGcPass *)
    inv_split; auto.
  - (* SGcKeep: an entry moves from a walked list to a to-space list *)
    inv_split; auto.
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H1. apply in_mid. left. reflexivity.
      * apply IV. rewrite H1. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H1, !cntin_app, !cntin_cons. reflexivity.
    + intros x d Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin]; [discriminate|].
      apply IW; [|exact Hd]. rewrite H1. apply in_mid. right. exact Hin.
  - (* SGrainRetry: the grain reads the header again *)
    inv_split; auto.
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H. apply in_mid. left. reflexivity.
      * apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H, !cntin_app, !cntin_cons. reflexivity.
    + intros x d' Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin].
      * simpl in Hd. injection Hd as <-. apply (IW e d); [rewrite H; apply in_mid; left; reflexivity|].
        rewrite H0. reflexivity.
      * apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
Qed.

Lemma inv_reach route keep base s0 s :
  route = true -> keep = true -> Inv route base s0 -> reach route keep s0 s -> Inv route base s.
Proof.
  intros Hr Hk I0 R. induction R as [|s s' R IH Hs]; [exact I0|].
  exact (inv_step route keep base s s' Hr Hk IH Hs).
Qed.
