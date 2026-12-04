(** * The invariant, and that every step keeps it (with the route, PR 278 and ownership),
    for all threads at once.  It does not look at the words (Words.v does). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model.

(** Each thread's floor outside any parallel clear is its own [tb] (minLocalDepth at its
    creation, new-object.c:119, :216). *)
Record Inv (route : bool) (s : state) : Prop := {
  (** every entry of every thread is valid (P1) *)
  i_valid : forall e, In e (ents s) -> valid s e;
  (** the count of a live chunk is the number of entries into it *)
  i_count : forall c, live s c = true -> cnt s c = cntin c (gen s c) (ents s);
  (** an entry out of the lists for thread t's clear at depth d points into a chunk of t's
      own chain, of depth <= d, and a parallel clear of t at depth d is in progress *)
  i_window : forall e t d, In e (ents s) -> fwin (ew e) = Some (t, d) ->
               co s (ec e) = t /\ cd s (ec e) <= d /\ exists f, In f (stk (thr s t)) /\ fd f = d;
  (** with the route: each thread's floor is what its stack of clears made it *)
  i_floor : route = true -> forall t,
              floor (thr s t) = tv (tb (thr s t)) (stk (thr s t)) /\
              stack_ok (tb (thr s t)) (stk (thr s t));
  (** a collection in progress claims no depth below its thread's floor, none deeper than
      its thread, and none at or above a fork that separates its thread from a parent or
      an active stolen task *)
  i_gc : forall t m, gc (thr s t) = Some m ->
           floor (thr s t) <= m /\ m <= td (thr s t) /\ scope_ok s t m;
  (** to-space chunks exist only during their owner's collection, are live and in its scope *)
  i_tosp : forall c, tosp s c = true ->
             live s c = true /\ exists m, gc (thr s (co s c)) = Some m /\ m <= cd s c;
  (** a thread that has ended (or has not started) has no clear and no collection *)
  i_idle : forall t, act (thr s t) = false -> stk (thr s t) = [] /\ gc (thr s t) = None;
  (** a stolen task stays deeper than the fork it was stolen at *)
  i_depth : forall x p F, act (thr s x) = true -> par (thr s x) = Some (p, F) -> F < td (thr s x)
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

Lemma updt_eq f x v : updt f x v x = v.
Proof. unfold updt. rewrite Nat.eqb_refl. reflexivity. Qed.
Lemma updt_neq f x v y : y <> x -> updt f x v y = f y.
Proof. intros H. unfold updt. apply Nat.eqb_neq in H. rewrite H. reflexivity. Qed.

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

(** The window, with the route: an entry out of the lists for thread t's clear points into
    a chunk of t's chain shallower than t's floor. *)
Lemma window_floor s e t d :
  Inv true s -> In e (ents s) -> fwin (ew e) = Some (t, d) ->
  co s (ec e) = t /\ cd s (ec e) < floor (thr s t).
Proof.
  intros I Hin Hd. destruct (i_window _ _ I e t d Hin Hd) as [Hco [Hcd [f [Hf Hfd]]]].
  destruct (i_floor _ _ I eq_refl t) as [Hfl Hok].
  pose proof (tv_ge_frames _ _ Hok f Hf). split; [exact Hco|lia].
Qed.

(** ** Places under the take, the commit and the join *)

Lemma take_place_ec t d y : ec (take_place t d y) = ec y /\ eg (take_place t d y) = eg y.
Proof.
  unfold take_place. destruct (ew y) as [k L|k d0|k d0 w0|k d0 u|k L]; auto.
  destruct ((k =? t) && (L =? d)); auto.
Qed.

Lemma take_place_win t d y t' d' :
  fwin (ew (take_place t d y)) = Some (t', d') ->
  fwin (ew y) = Some (t', d') \/ (ew y = PList t d /\ t' = t /\ d' = d).
Proof.
  unfold take_place. destruct (ew y) as [k L|k d0|k d0 w0|k d0 u|k L] eqn:E.
  - destruct ((k =? t) && (L =? d)) eqn:B.
    + simpl. intros Hd. injection Hd as <- <-. right.
      apply andb_true_iff in B. destruct B as [B1 B2].
      apply Nat.eqb_eq in B1. apply Nat.eqb_eq in B2. subst k L. auto.
    + rewrite E. simpl. intros Hd. discriminate Hd.
  - simpl. rewrite E. intros Hd. left. exact Hd.
  - simpl. rewrite E. intros Hd. left. exact Hd.
  - simpl. rewrite E. intros Hd. left. exact Hd.
  - simpl. rewrite E. intros Hd. left. exact Hd.
Qed.

Lemma commit_place_ec t d y : ec (commit_place t d y) = ec y /\ eg (commit_place t d y) = eg y.
Proof.
  unfold commit_place. destruct (ew y) as [k L|k d0|k d0 w0|k d0 u|k L]; auto.
  destruct ((k =? t) && (d0 =? d)); auto.
Qed.

Lemma commit_place_win t d y t' d' :
  fwin (ew (commit_place t d y)) = Some (t', d') -> fwin (ew y) = Some (t', d').
Proof.
  unfold commit_place. destruct (ew y) as [k L|k d0|k d0 w0|k d0 u|k L] eqn:E.
  - simpl. rewrite E. intros Hd. exact Hd.
  - simpl. rewrite E. intros Hd. exact Hd.
  - simpl. rewrite E. intros Hd. exact Hd.
  - destruct ((k =? t) && (d0 =? d)).
    + simpl. intros Hd. discriminate Hd.
    + rewrite E. intros Hd. exact Hd.
  - simpl. rewrite E. intros Hd. exact Hd.
Qed.

Lemma join_place_ec x p y : ec (join_place x p y) = ec y /\ eg (join_place x p y) = eg y.
Proof.
  unfold join_place. destruct (ew y) as [k L|k d0|k d0 w0|k d0 u|k L]; auto.
  destruct (k =? x); auto.
Qed.

Lemma join_place_win x p y : fwin (ew (join_place x p y)) = fwin (ew y).
Proof.
  unfold join_place. destruct (ew y) as [k L|k d0|k d0 w0|k d0 u|k L] eqn:E.
  - destruct (k =? x); [reflexivity|rewrite E; reflexivity].
  - simpl. rewrite E. reflexivity.
  - simpl. rewrite E. reflexivity.
  - simpl. rewrite E. reflexivity.
  - simpl. rewrite E. reflexivity.
Qed.

Lemma end_place_same t y :
  ec (end_place t y) = ec y /\ eg (end_place t y) = eg y /\ ea (end_place t y) = ea y /\
  eo (end_place t y) = eo y /\ fwin (ew (end_place t y)) = fwin (ew y).
Proof.
  destruct y as [o c g w a]. unfold end_place. simpl.
  destruct w as [k L|k d0|k d0 w0|k d0 u|k L]; simpl; try (repeat split; fail).
  destruct (k =? t); simpl; repeat split.
Qed.

(** A step that only renames places, keeping each entry's chunk, generation and window,
    keeps the invariant. *)
Lemma inv_map_ents s (f : entry -> entry) :
  Inv true s -> (forall y, ec (f y) = ec y /\ eg (f y) = eg y /\ fwin (ew (f y)) = fwin (ew y)) ->
  Inv true (set_ents s (map f (ents s))).
Proof.
  intros I K. split; simpl.
  - intros x Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (K y) as (E1 & E2 & _). unfold valid. simpl. rewrite E1, E2.
    exact (i_valid _ _ I y Hy).
  - intros c Hc. rewrite (i_count _ _ I c Hc). symmetry. apply cntin_map_same.
    intros y. destruct (K y) as (E1 & E2 & _). auto.
  - intros x t d Hin Hd. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (K y) as (E1 & _ & E3). rewrite E3 in Hd. rewrite E1.
    exact (i_window _ _ I y t d Hy Hd).
  - exact (i_floor _ _ I).
  - exact (i_gc _ _ I).
  - exact (i_tosp _ _ I).
  - exact (i_idle _ _ I).
  - exact (i_depth _ _ I).
Qed.

(** ** Threads *)

Definition set_thr_tosp (s : state) (t : nat) (v : thread) (tp : nat -> bool) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (co s) tp (ents s) (updt (thr s) t v) (wd s) (fw s).

Lemma thr_set s t v tp y : thr (set_thr_tosp s t v tp) y = updt (thr s) t v y.
Proof. reflexivity. Qed.

Lemma join_thr s p x F y :
  thr (join_st s p x F) y =
  if y =? p then th_td (thr s p) F else if y =? x then th_off (thr s x) else thr s y.
Proof. reflexivity. Qed.

(** A change of one thread's record that keeps [act] and [par] keeps every scope. *)
Lemma scope_ok_upd s s' t v u m :
  thr s' = updt (thr s) t v -> act v = act (thr s t) -> par v = par (thr s t) ->
  scope_ok s u m -> scope_ok s' u m.
Proof.
  intros E Ha Hp [H1 H2]. unfold scope_ok. rewrite E. split.
  - intros p F. destruct (Nat.eq_dec u t) as [->|Hne].
    + rewrite updt_eq, Hp. apply H1.
    + rewrite updt_neq by exact Hne. apply H1.
  - intros x F. destruct (Nat.eq_dec x t) as [->|Hne].
    + rewrite !updt_eq, Ha, Hp. apply H2.
    + rewrite !updt_neq by exact Hne. apply H2.
Qed.

(** The invariant after a step that changes one thread's record (and may clear to-space
    flags): what the new record must satisfy. *)
Lemma inv_set_thr s t v tp :
  Inv true s ->
  (forall c, tp c = true -> tosp s c = true) ->
  (forall e d, In e (ents s) -> fwin (ew e) = Some (t, d) -> exists f, In f (stk v) /\ fd f = d) ->
  (floor v = tv (tb v) (stk v) /\ stack_ok (tb v) (stk v)) ->
  (forall m, gc v = Some m ->
     floor v <= m /\ m <= td v /\ scope_ok (set_thr_tosp s t v tp) t m) ->
  (forall u m, u <> t -> gc (thr s u) = Some m -> scope_ok (set_thr_tosp s t v tp) u m) ->
  (forall c, tp c = true -> co s c = t -> exists m, gc v = Some m /\ m <= cd s c) ->
  (act v = false -> stk v = [] /\ gc v = None) ->
  (forall p F, act v = true -> par v = Some (p, F) -> F < td v) ->
  Inv true (set_thr_tosp s t v tp).
Proof.
  intros I Htp Hw Hf Hg Hg' Ht Hi Hd.
  pose proof (i_valid _ _ I) as IV. pose proof (i_count _ _ I) as IC.
  pose proof (i_window _ _ I) as IW. pose proof (i_floor _ _ I eq_refl) as IF.
  pose proof (i_gc _ _ I) as IG. pose proof (i_tosp _ _ I) as IT.
  pose proof (i_idle _ _ I) as II. pose proof (i_depth _ _ I) as ID.
  split.
  - exact IV.
  - exact IC.
  - intros e t' d Hin Hd'. destruct (IW e t' d Hin Hd') as [Hco [Hcd Hfr]].
    split; [exact Hco|split; [exact Hcd|]]. rewrite thr_set.
    destruct (Nat.eq_dec t' t) as [->|Hne].
    + rewrite updt_eq. exact (Hw e d Hin Hd').
    + rewrite updt_neq by exact Hne. exact Hfr.
  - intros _ t'. rewrite !thr_set. destruct (Nat.eq_dec t' t) as [->|Hne].
    + rewrite !updt_eq. exact Hf.
    + rewrite !updt_neq by exact Hne. exact (IF t').
  - intros t' m. rewrite !thr_set. destruct (Nat.eq_dec t' t) as [->|Hne].
    + rewrite !updt_eq. intros Hm. exact (Hg m Hm).
    + rewrite !updt_neq by exact Hne. intros Hm. destruct (IG t' m Hm) as [H1 [H2 _]].
      split; [exact H1|split; [exact H2|exact (Hg' t' m Hne Hm)]].
  - intros c Hc. change (tp c = true) in Hc. destruct (IT c (Htp c Hc)) as [Hl [m [Hm Hmc]]].
    split; [exact Hl|].
    change (exists m0, gc (updt (thr s) t v (co s c)) = Some m0 /\ m0 <= cd s c).
    destruct (Nat.eq_dec (co s c) t) as [E|Hne].
    + rewrite E, updt_eq. exact (Ht c Hc E).
    + rewrite updt_neq by exact Hne. exists m. split; assumption.
  - intros t'. rewrite !thr_set. destruct (Nat.eq_dec t' t) as [->|Hne].
    + rewrite !updt_eq. exact Hi.
    + rewrite !updt_neq by exact Hne. exact (II t').
  - intros x p F. rewrite !thr_set. destruct (Nat.eq_dec x t) as [->|Hne].
    + rewrite !updt_eq. exact (Hd p F).
    + rewrite !updt_neq by exact Hne. exact (ID x p F).
Qed.

(** The invariant after a step that changes no thread's record. *)
Lemma inv_same_thr s s' :
  thr s' = thr s -> Inv true s ->
  (forall e, In e (ents s') -> valid s' e) ->
  (forall c, live s' c = true -> cnt s' c = cntin c (gen s' c) (ents s')) ->
  (forall e t d, In e (ents s') -> fwin (ew e) = Some (t, d) ->
     co s' (ec e) = t /\ cd s' (ec e) <= d /\ exists f, In f (stk (thr s t)) /\ fd f = d) ->
  (forall c, tosp s' c = true ->
     live s' c = true /\ exists m, gc (thr s (co s' c)) = Some m /\ m <= cd s' c) ->
  Inv true s'.
Proof.
  intros E I Hv Hc Hw Ht. split.
  - exact Hv.
  - exact Hc.
  - rewrite E. exact Hw.
  - intros _. rewrite E. exact (i_floor _ _ I eq_refl).
  - intros t m. rewrite E. intros Hm. destruct (i_gc _ _ I t m Hm) as [H1 [H2 [S1 S2]]].
    split; [exact H1|split; [exact H2|]]. unfold scope_ok. rewrite E. split; assumption.
  - rewrite E. exact Ht.
  - rewrite E. exact (i_idle _ _ I).
  - rewrite E. exact (i_depth _ _ I).
Qed.

(** ** Preservation *)

Ltac ust :=
  unfold alloc_st, add_st, promote_st, clear_st, drop_st, move_st, free_st, allocobj_st, hdr_st,
    copy_st, set_wd, set_ents, set_cnt; simpl.

Lemma inv_step route keep own s s' :
  route = true -> keep = true -> own = true ->
  Inv route s -> step route keep own s s' -> Inv route s'.
Proof.
  intros Hr Hk Ho I Hs. subst route keep own.
  pose proof (i_valid _ _ I) as IV. pose proof (i_count _ _ I) as IC.
  pose proof (i_window _ _ I) as IW. pose proof (i_floor _ _ I eq_refl) as IF.
  pose proof (i_gc _ _ I) as IG. pose proof (i_tosp _ _ I) as IT.
  pose proof (i_idle _ _ I) as II. pose proof (i_depth _ _ I) as ID.
  destruct Hs.
  - (* SAlloc *)
    assert (Hno : forall e, In e (ents s) -> ec e <> n).
    { intros e Hin Heq. destruct (IV e Hin) as [Hl _]. congruence. }
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros e Hin. destruct (IV e Hin) as [Hl Hg]. specialize (Hno e Hin). unfold valid; simpl.
      rewrite updb_neq, updn_neq by exact Hno. auto.
    + intros c Hc. destruct (Nat.eq_dec c n) as [->|Hne].
      * rewrite updn_eq. symmetry. apply cntin_none. intros e Hin. apply into_false.
        intros [He _]. exact (Hno e Hin He).
      * rewrite updb_neq in Hc by exact Hne. rewrite !updn_neq by exact Hne. auto.
    + intros e t' d Hin Hd. destruct (IW e t' d Hin Hd) as [Hco [Hcd Hf]].
      rewrite !updn_neq by exact (Hno e Hin). split; [exact Hco|split; [exact Hcd|exact Hf]].
    + intros c Hc. destruct (Nat.eq_dec c n) as [->|Hne].
      * rewrite updb_eq in Hc. subst b. destruct (H1 eq_refl) as [m [Hm Hmk]].
        rewrite updb_eq, !updn_eq. split; [reflexivity|]. exists m. split; [exact Hm|exact Hmk].
      * rewrite updb_neq in Hc by exact Hne. rewrite updb_neq, !updn_neq by exact Hne.
        exact (IT c Hc).
  - (* SAdd *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros e [<-|Hin]; [unfold valid; simpl; auto|]. exact (IV e Hin).
    + intros c' Hc'. rewrite cntin_cons. destruct (Nat.eq_dec c' c) as [->|Hne].
      * rewrite updn_eq, IC by exact Hc'. unfold into; simpl. rewrite !Nat.eqb_refl. reflexivity.
      * rewrite updn_neq by exact Hne. rewrite IC by exact Hc'.
        unfold into; simpl. apply Nat.eqb_neq in Hne. rewrite Nat.eqb_sym, Hne. reflexivity.
    + intros e t d [<-|Hin] Hd; [discriminate|]. exact (IW e t d Hin Hd).
    + exact IT.
  - (* SPromote *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + exact IV.
    + exact IC.
    + intros e t d Hin Hd. destruct (IW e t d Hin Hd) as [Hco [Hcd Hf]].
      split; [exact Hco|split; [|exact Hf]].
      destruct (Nat.eq_dec (ec e) c) as [Heq|Hne].
      { rewrite Heq, updn_eq. rewrite Heq in Hcd. lia. }
      rewrite updn_neq by exact Hne. exact Hcd.
    + intros c' Hc'. destruct (IT c' Hc') as [Hl [m [Hm Hmc]]]. split; [exact Hl|].
      exists m. split; [exact Hm|]. destruct (Nat.eq_dec c' c) as [->|Hne]; [congruence|].
      rewrite updn_neq by exact Hne. exact Hmc.
  - (* SMoveList *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H. apply in_mid. left. reflexivity.
      * apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H, !cntin_app, !cntin_cons. reflexivity.
    + intros x t d Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin]; [discriminate|].
      apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
    + exact IT.
  - (* SClearList *)
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    destruct (IV e He) as [Hl Hg].
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. unfold uncount. destruct (Nat.eq_dec c (ec e)) as [->|Hne].
      * rewrite updn_eq, IC by exact Hc. rewrite H, !cntin_app, cntin_cons.
        unfold into at 1. rewrite Nat.eqb_refl, Hg, Nat.eqb_refl. simpl. lia.
      * rewrite updn_neq by exact Hne. rewrite IC by exact Hc. rewrite H, !cntin_app, cntin_cons.
        unfold into at 1. apply Nat.eqb_neq in Hne. rewrite Nat.eqb_sym, Hne. reflexivity.
    + intros x t d Hin Hd. apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
    + exact IT.
  - (* SPush *)
    apply (inv_set_thr s t (th_push true (thr s t) d) (tosp s) I).
    + auto.
    + intros e d' Hin Hd'. destruct (IW e t d' Hin Hd') as [_ [_ [f [Hf Hfd]]]].
      exists f. split; [right; exact Hf|exact Hfd].
    + destruct (IF t) as [Hfl Hok]. simpl. split; [reflexivity|split; [exact Hfl|exact Hok]].
    + intros m Hm. simpl in Hm. congruence.
    + intros u m Hne Hm.
      apply (scope_ok_upd s _ t (th_push true (thr s t) d) u m);
        [reflexivity|reflexivity|reflexivity|exact (proj2 (proj2 (IG u m Hm)))].
    + intros c Hc Hco. destruct (IT c Hc) as [_ [m [Hm _]]]. rewrite Hco in Hm. congruence.
    + simpl. intros Ha. congruence.
    + exact (ID t).
  - (* STake *)
    apply (inv_same_thr s); [reflexivity|exact I| | | | ].
    + intros x Hin. change (In x (map (take_place t d) (ents s))) in Hin.
      apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. destruct (IV y Hy) as [Hl Hg].
      unfold valid. rewrite (proj1 (take_place_ec t d y)), (proj2 (take_place_ec t d y)).
      split; assumption.
    + intros c Hc. change (cnt s c = cntin c (gen s c) (map (take_place t d) (ents s))).
      rewrite (IC c Hc). symmetry. apply cntin_map_same. intros y. apply take_place_ec.
    + intros x t' d' Hin Hd. change (In x (map (take_place t d) (ents s))) in Hin.
      apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
      rewrite (proj1 (take_place_ec t d y)).
      change (co s (ec y) = t' /\ cd s (ec y) <= d' /\
              exists f0, In f0 (stk (thr s t')) /\ fd f0 = d').
      destruct (take_place_win t d y t' d' Hd) as [Hw|[Ey [E1 E2]]].
      * exact (IW y t' d' Hy Hw).
      * subst t' d'. destruct (H2 y Hy Ey) as [Hco Hcd].
        split; [exact Hco|split; [exact Hcd|]]. exists f. rewrite H.
        split; [left; reflexivity|exact H0].
    + exact IT.
  - (* SGrainRead *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H. apply in_mid. left. reflexivity.
      * apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H, !cntin_app, !cntin_cons. reflexivity.
    + intros x t d' Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin].
      * simpl in Hd. injection Hd as <- <-.
        apply (IW e k d); [rewrite H; apply in_mid; left; reflexivity|].
        rewrite H0. reflexivity.
      * apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
    + exact IT.
  - (* SGrainClear *)
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    destruct (IV e He) as [Hl Hg].
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. unfold uncount. destruct (Nat.eq_dec c (ec e)) as [->|Hne].
      * rewrite updn_eq, IC by exact Hc. rewrite H, !cntin_app, cntin_cons.
        unfold into at 1. rewrite Nat.eqb_refl, Hg, Nat.eqb_refl. simpl. lia.
      * rewrite updn_neq by exact Hne. rewrite IC by exact Hc. rewrite H, !cntin_app, cntin_cons.
        unfold into at 1. apply Nat.eqb_neq in Hne. rewrite Nat.eqb_sym, Hne. reflexivity.
    + intros x t d' Hin Hd. apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
    + exact IT.
  - (* SGrainOut *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H. apply in_mid. left. reflexivity.
      * apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H, !cntin_app, !cntin_cons. reflexivity.
    + intros x t d' Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin].
      * simpl in Hd. injection Hd as <- <-.
        apply (IW e k d); [rewrite H; apply in_mid; left; reflexivity|].
        rewrite H0. reflexivity.
      * apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
    + exact IT.
  - (* SCommit *)
    apply (inv_same_thr s); [reflexivity|exact I| | | | ].
    + intros x Hin. change (In x (map (commit_place t (fd f)) (ents s))) in Hin.
      apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. destruct (IV y Hy) as [Hl Hg].
      unfold valid.
      rewrite (proj1 (commit_place_ec t (fd f) y)), (proj2 (commit_place_ec t (fd f) y)).
      split; assumption.
    + intros c Hc. change (cnt s c = cntin c (gen s c) (map (commit_place t (fd f)) (ents s))).
      rewrite (IC c Hc). symmetry. apply cntin_map_same. intros y. apply commit_place_ec.
    + intros x t' d' Hin Hd. change (In x (map (commit_place t (fd f)) (ents s))) in Hin.
      apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
      rewrite (proj1 (commit_place_ec t (fd f) y)). apply commit_place_win in Hd.
      exact (IW y t' d' Hy Hd).
    + exact IT.
  - (* SPop *)
    apply (inv_set_thr s t (th_pop true (thr s t) f r) (tosp s) I).
    + auto.
    + intros e d Hin Hd. destruct (IW e t d Hin Hd) as [_ [_ [f0 [Hf0 Hfd]]]]. simpl.
      rewrite H in Hf0. destruct Hf0 as [<-|Hf0]; [|exists f0; split; assumption].
      destruct H1 as [[f' [Hf' Hfd']]|Hnone].
      * exists f'. split; [exact Hf'|congruence].
      * exfalso. apply (Hnone e Hin). rewrite Hd, Hfd. reflexivity.
    + destruct (IF t) as [_ Hok]. rewrite H in Hok. destruct Hok as [Hf Hok]. simpl.
      split; assumption.
    + intros m Hm. simpl in Hm. congruence.
    + intros u m Hne Hm.
      apply (scope_ok_upd s _ t (th_pop true (thr s t) f r) u m);
        [reflexivity|reflexivity|reflexivity|exact (proj2 (proj2 (IG u m Hm)))].
    + intros c Hc Hco. destruct (IT c Hc) as [_ [m [Hm _]]]. rewrite Hco in Hm. congruence.
    + simpl. intros Ha. destruct (II t Ha) as [Hs _]. congruence.
    + exact (ID t).
  - (* SGcBegin *)
    apply (inv_set_thr s t (th_begin (thr s t) m) (tosp s) I).
    + auto.
    + intros e d Hin Hd. exact (proj2 (proj2 (IW e t d Hin Hd))).
    + exact (IF t).
    + intros m' Hm'. simpl in Hm'. injection Hm' as <-.
      split; [exact H1|split; [exact H2|]].
      apply (scope_ok_upd s _ t (th_begin (thr s t) m) t m);
        [reflexivity|reflexivity|reflexivity|exact H3].
    + intros u m' Hne Hm'.
      apply (scope_ok_upd s _ t (th_begin (thr s t) m) u m');
        [reflexivity|reflexivity|reflexivity|exact (proj2 (proj2 (IG u m' Hm')))].
    + intros c Hc Hco. destruct (IT c Hc) as [_ [m' [Hm' _]]]. rewrite Hco in Hm'. congruence.
    + simpl. intros Ha. congruence.
    + exact (ID t).
  - (* SGcMove *)
    assert (He : In e (ents s)) by (rewrite H0; apply in_mid; left; reflexivity).
    destruct (IV e He) as [Hl Hg].
    assert (Hne : n <> ec e) by (intros ->; congruence).
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * unfold valid; simpl. split; [exact H5|reflexivity].
      * apply IV. rewrite H0. apply in_mid. right. exact Hin.
    + intros c Hc.
      pose proof (cntin_swap c (gen s c) l1 l2 e (mkE (eo e) n (gen s n) (PTo t L) a')) as Hsw.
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
    + intros x t' d Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin].
      * simpl in Hd. discriminate.
      * apply IW; [|exact Hd]. rewrite H0. apply in_mid. right. exact Hin.
    + exact IT.
  - (* SGcDrop *)
    assert (He : In e (ents s)) by (rewrite H0; apply in_mid; left; reflexivity).
    destruct (IV e He) as [Hl Hg].
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply IV. rewrite H0. apply in_mid. right. exact Hin.
    + intros c Hc. unfold uncount. destruct (Nat.eq_dec c (ec e)) as [->|Hne].
      * rewrite updn_eq, IC by exact Hc. rewrite H0, !cntin_app, cntin_cons.
        unfold into at 1. rewrite Nat.eqb_refl, Hg, Nat.eqb_refl. simpl. lia.
      * rewrite updn_neq by exact Hne. rewrite IC by exact Hc. rewrite H0, !cntin_app, cntin_cons.
        unfold into at 1. apply Nat.eqb_neq in Hne. rewrite Nat.eqb_sym, Hne. reflexivity.
    + intros x t' d' Hin Hd. apply IW; [|exact Hd]. rewrite H0. apply in_mid. right. exact Hin.
    + exact IT.
  - (* SGcFree: the route's case, for the collecting thread's own windows, and ownership's,
       for every other thread's *)
    assert (Hno : forall e, In e (ents s) -> ec e <> c).
    { intros e Hin Hec. specialize (H4 e Hin Hec).
      destruct (fwin (ew e)) as [[t' d]|] eqn:Hd.
      - destruct (window_floor s e t' d I Hin Hd) as [Hco Hfl].
        rewrite Hec in Hco, Hfl. rewrite (H3 eq_refl) in Hco. subst t'.
        destruct (IG t m H) as [Hfm _]. lia.
      - destruct (ew e); simpl in Hd, H4; discriminate. }
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros e Hin. destruct (IV e Hin) as [Hl Hg]. unfold valid; simpl.
      rewrite updb_neq by exact (Hno e Hin). auto.
    + intros c' Hc'. destruct (Nat.eq_dec c' c) as [->|Hne]; [rewrite updb_eq in Hc'; discriminate|].
      rewrite updb_neq in Hc' by exact Hne. auto.
    + exact IW.
    + intros c' Hc'. destruct (IT c' Hc') as [Hl Hm]. split; [|exact Hm].
      destruct (Nat.eq_dec c' c) as [->|Hne]; [congruence|]. rewrite updb_neq by exact Hne. exact Hl.
  - (* SGcEnd: t's to-space lists become its lists *)
    pose (s1 := set_thr_tosp s t (th_end (thr s t)) (fun c => if co s c =? t then false else tosp s c)).
    assert (I1 : Inv true s1).
    { unfold s1. apply (inv_set_thr s t (th_end (thr s t))
                          (fun c => if co s c =? t then false else tosp s c) I).
      + intros c Hc. cbv beta in Hc. destruct (co s c =? t); [discriminate Hc|exact Hc].
      + intros e d Hin Hd. exact (proj2 (proj2 (IW e t d Hin Hd))).
      + exact (IF t).
      + intros m' Hm'. simpl in Hm'. discriminate Hm'.
      + intros u m' Hne Hm'.
        apply (scope_ok_upd s _ t (th_end (thr s t)) u m');
          [reflexivity|reflexivity|reflexivity|exact (proj2 (proj2 (IG u m' Hm')))].
      + intros c Hc Hco. cbv beta in Hc. apply Nat.eqb_eq in Hco. rewrite Hco in Hc.
        discriminate Hc.
      + simpl. intros Ha. destruct (II t Ha) as [_ Hg]. congruence.
      + exact (ID t). }
    change (Inv true (set_ents s1 (map (end_place t) (ents s1)))).
    apply inv_map_ents; [exact I1|]. intros y.
    destruct (end_place_same t y) as (E1 & E2 & _ & _ & E5). auto.
  - (* SCcFree: PR 278's case *)
    assert (Hno : forall e, In e (ents s) -> ec e <> c).
    { intros e Hin Hec. destruct (IV e Hin) as [Hl Hg]. specialize (IC c H).
      rewrite (H1 eq_refl) in IC. symmetry in IC.
      pose proof (cntin_zero_none _ _ _ IC e Hin) as Hz. apply into_false in Hz.
      apply Hz. split; [exact Hec|]. rewrite <- Hec. symmetry. exact Hg. }
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros e Hin. destruct (IV e Hin) as [Hl Hg]. unfold valid; simpl.
      rewrite updb_neq by exact (Hno e Hin). auto.
    + intros c' Hc'. destruct (Nat.eq_dec c' c) as [->|Hne]; [rewrite updb_eq in Hc'; discriminate|].
      rewrite updb_neq in Hc' by exact Hne. auto.
    + exact IW.
    + intros c' Hc'. destruct (IT c' Hc') as [Hl Hm]. split; [|exact Hm].
      destruct (Nat.eq_dec c' c) as [->|Hne]; [congruence|]. rewrite updb_neq by exact Hne. exact Hl.
  - (* SFork *)
    apply (inv_set_thr s t (th_td (thr s t) (S (td (thr s t)))) (tosp s) I).
    + auto.
    + intros e d Hin Hd. exact (proj2 (proj2 (IW e t d Hin Hd))).
    + exact (IF t).
    + intros m Hm. simpl in Hm. congruence.
    + intros u m Hne Hm.
      apply (scope_ok_upd s _ t (th_td (thr s t) (S (td (thr s t)))) u m);
        [reflexivity|reflexivity|reflexivity|exact (proj2 (proj2 (IG u m Hm)))].
    + intros c Hc Hco. destruct (IT c Hc) as [_ [m [Hm _]]]. rewrite Hco in Hm. congruence.
    + simpl. intros Ha. congruence.
    + intros p F Ha Hp. pose proof (ID t p F Ha Hp) as Hlt. simpl. lia.
  - (* SUnfork *)
    apply (inv_set_thr s t (th_td (thr s t) k) (tosp s) I).
    + auto.
    + intros e d Hin Hd. exact (proj2 (proj2 (IW e t d Hin Hd))).
    + exact (IF t).
    + intros m Hm. simpl in Hm. congruence.
    + intros u m Hne Hm.
      apply (scope_ok_upd s _ t (th_td (thr s t) k) u m);
        [reflexivity|reflexivity|reflexivity|exact (proj2 (proj2 (IG u m Hm)))].
    + intros c Hc Hco. destruct (IT c Hc) as [_ [m [Hm _]]]. rewrite Hco in Hm. congruence.
    + simpl. intros Ha. congruence.
    + intros p F Ha Hp. simpl. exact (H2 p F Hp).
  - (* SSteal *)
    destruct (II x H0) as [Hsx Hgx].
    apply (inv_set_thr s x (th_new p F b) (tosp s) I).
    + auto.
    + intros e d Hin Hd. destruct (IW e x d Hin Hd) as [_ [_ [f [Hf _]]]].
      rewrite Hsx in Hf. destruct Hf.
    + simpl. split; [reflexivity|exact Logic.I].
    + intros m Hm. simpl in Hm. discriminate Hm.
    + intros u m Hne Hm. destruct (IG u m Hm) as [_ [_ [S1 S2]]]. split.
      * intros q G. rewrite thr_set, updt_neq by exact Hne. apply S1.
      * intros y G. rewrite !thr_set. destruct (Nat.eq_dec y x) as [->|Hny].
        -- rewrite !updt_eq. simpl. intros _ Hp. injection Hp as E1 E2. subst u G.
           exact (H2 m Hm).
        -- rewrite !updt_neq by exact Hny. apply S2.
    + intros c Hc Hco. destruct (IT c Hc) as [_ [m [Hm _]]]. rewrite Hco in Hm. congruence.
    + simpl. intros Ha. discriminate Ha.
    + simpl. intros q G _ Hp. injection Hp as E1 E2. subst q G. lia.
  - (* SJoin *)
    split.
    + intros e Hin. change (In e (map (join_place x p) (ents s))) in Hin.
      apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. destruct (IV y Hy) as [Hl Hg].
      unfold valid. rewrite (proj1 (join_place_ec x p y)), (proj2 (join_place_ec x p y)).
      split; assumption.
    + intros c Hc. change (cnt s c = cntin c (gen s c) (map (join_place x p) (ents s))).
      rewrite (IC c Hc). symmetry. apply cntin_map_same. intros y. apply join_place_ec.
    + intros e t d Hin Hd. change (In e (map (join_place x p) (ents s))) in Hin.
      apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. rewrite join_place_win in Hd.
      destruct (IW y t d Hy Hd) as [Hco [Hcd [f [Hf Hfd]]]].
      rewrite (proj1 (join_place_ec x p y)).
      assert (Htx : t <> x). { intros E. rewrite E, H5 in Hf. destruct Hf. }
      split; [|split; [exact Hcd|]].
      * change (co (join_st s p x F) (ec y)) with (if co s (ec y) =? x then p else co s (ec y)).
        rewrite Hco. destruct (Nat.eqb_spec t x) as [E|E]; [contradiction|reflexivity].
      * exists f. split; [|exact Hfd]. rewrite join_thr.
        destruct (Nat.eqb_spec t p) as [E1|E1]; [rewrite E1 in Hf; exact Hf|].
        destruct (Nat.eqb_spec t x) as [E2|E2]; [contradiction|exact Hf].
    + intros _ t. rewrite !join_thr.
      destruct (Nat.eqb_spec t p) as [E1|E1]; [subst t; exact (IF p)|].
      destruct (Nat.eqb_spec t x) as [E2|E2]; [subst t; exact (IF x)|exact (IF t)].
    + intros t m. rewrite !join_thr. destruct (Nat.eqb_spec t p) as [E1|E1].
      * simpl. intros Hm. congruence.
      * destruct (Nat.eqb_spec t x) as [E2|E2].
        -- simpl. intros Hm. congruence.
        -- intros Hm. destruct (IG t m Hm) as [G1 [G2 [S1 S2]]].
           split; [exact G1|split; [exact G2|]]. split.
           ++ intros q G. rewrite join_thr.
              destruct (Nat.eqb_spec t p) as [E3|E3]; [contradiction|].
              destruct (Nat.eqb_spec t x) as [E4|E4]; [contradiction|]. apply S1.
           ++ intros y G. rewrite !join_thr.
              destruct (Nat.eqb_spec y p) as [E3|E3]; [subst y; exact (S2 p G)|].
              destruct (Nat.eqb_spec y x) as [E4|E4]; [simpl; intros Hc; discriminate Hc|].
              exact (S2 y G).
    + intros c Hc. destruct (IT c Hc) as [Hl [m [Hm Hmc]]]. split; [exact Hl|].
      assert (Hcx : co s c <> x) by (intros E; rewrite E in Hm; congruence).
      assert (Hcp : co s c <> p) by (intros E; rewrite E in Hm; congruence).
      exists m. split; [|exact Hmc].
      change (gc (thr (join_st s p x F) (if co s c =? x then p else co s c)) = Some m).
      destruct (Nat.eqb_spec (co s c) x) as [E|_]; [contradiction|]. rewrite join_thr.
      destruct (Nat.eqb_spec (co s c) p) as [E|_]; [contradiction|].
      destruct (Nat.eqb_spec (co s c) x) as [E|_]; [contradiction|exact Hm].
    + intros t. rewrite !join_thr.
      destruct (Nat.eqb_spec t p) as [E1|E1]; [subst t; exact (II p)|].
      destruct (Nat.eqb_spec t x) as [E2|E2]; [|exact (II t)].
      intros _. split; [exact H5|exact H6].
    + intros y q G. rewrite !join_thr. destruct (Nat.eqb_spec y p) as [E1|E1].
      * simpl. intros _ Hp. exact (H9 q G Hp).
      * destruct (Nat.eqb_spec y x) as [E2|E2]; [simpl; intros Hc; discriminate Hc|].
        exact (ID y q G).
  - (* SAllocObj: only a word changes *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust]; auto.
  - (* SHdr *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust]; auto.
  - (* SGcCopy: only words change *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust]; auto.
  - (* SGcPass: t's thread record, its phase only *)
    apply (inv_set_thr s t (th_pass (thr s t)) (tosp s) I).
    + auto.
    + intros e d Hin Hd. exact (proj2 (proj2 (IW e t d Hin Hd))).
    + exact (IF t).
    + intros m' Hm'. simpl in Hm'. destruct (IG t m' Hm') as [G1 [G2 G3]].
      split; [exact G1|split; [exact G2|]].
      apply (scope_ok_upd s _ t (th_pass (thr s t)) t m');
        [reflexivity|reflexivity|reflexivity|exact G3].
    + intros u m' Hne Hm'.
      apply (scope_ok_upd s _ t (th_pass (thr s t)) u m');
        [reflexivity|reflexivity|reflexivity|exact (proj2 (proj2 (IG u m' Hm')))].
    + intros c Hc Hco. destruct (IT c Hc) as [_ [m' [Hm' Hmc]]]. rewrite Hco in Hm'.
      exists m'. split; [exact Hm'|exact Hmc].
    + simpl. intros Ha. destruct (II t Ha) as [_ Hg]. congruence.
    + exact (ID t).
  - (* SGcKeep: an entry moves from a walked list to a to-space list *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H1. apply in_mid. left. reflexivity.
      * apply IV. rewrite H1. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H1, !cntin_app, !cntin_cons. reflexivity.
    + intros x t' d Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin]; [discriminate|].
      apply IW; [|exact Hd]. rewrite H1. apply in_mid. right. exact Hin.
    + exact IT.
  - (* SGrainRetry: the grain reads the header again *)
    apply (inv_same_thr s); [reflexivity|exact I|ust|ust|ust|ust].
    + intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
      * apply (IV e). rewrite H. apply in_mid. left. reflexivity.
      * apply IV. rewrite H. apply in_mid. right. exact Hin.
    + intros c Hc. rewrite IC by exact Hc. rewrite H, !cntin_app, !cntin_cons. reflexivity.
    + intros x t d' Hin Hd. apply in_mid in Hin. destruct Hin as [->|Hin].
      * simpl in Hd. injection Hd as <- <-.
        apply (IW e k d); [rewrite H; apply in_mid; left; reflexivity|].
        rewrite H0. reflexivity.
      * apply IW; [|exact Hd]. rewrite H. apply in_mid. right. exact Hin.
    + exact IT.
Qed.

Lemma inv_reach route keep own s0 s :
  route = true -> keep = true -> own = true ->
  Inv route s0 -> reach route keep own s0 s -> Inv route s.
Proof.
  intros Hr Hk Ho I0 R. induction R as [|s s' R IH Hs]; [exact I0|].
  exact (inv_step route keep own s s' Hr Hk Ho IH Hs).
Qed.
