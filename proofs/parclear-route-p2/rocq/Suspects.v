(** * The collection's phases, the suspect bit, and the grain's decision (with the route
    and PR 278).

    Three invariants on top of [Inv] (Invariant.v) and [WInv] (Words.v):
    - [PInv]: the phases of T's collection.  The to-space lists hold entries only once its
      suspects pass has begun ([gp]), and [gp] is set only during a collection.  So the
      copy phase never meets an entry the pass has visited ([copy_no_tospace_entry]), and
      [SGcCopy]'s premise that says so is redundant.  [PInv] holds for every value of
      [route] and [keep].
    - [SInv]: the suspect bit.  The header of an entry's object has bit 30 set
      ([marked]); there is one entry per object; each object has one header; a grain holds
      the header it read, with the bit set; an output's unpin depth is below its clear's
      depth.
    - The grain's decision ([grain_decides], [grain_cas]): with the route, the word a grain
      read is its object's header, so "not ready" and the output's index are the header's
      pin and unpin depth, and the CAS succeeds exactly when the header has not changed
      since the read (es.c:277-303). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Theorems Words Runs.

(** ** The phases of T's collection *)

Record PInv (s : state) : Prop := {
  p_gp : gp s = true -> exists m, gc s = Some m;
  p_to : forall e k L, In e (ents s) -> ew e = PTo k L -> gp s = true }.

Lemma to_mid s l1 e l2 e' :
  PInv s -> ents s = l1 ++ e :: l2 -> (forall k L, ew e' = PTo k L -> gp s = true) ->
  forall x k L, In x (l1 ++ e' :: l2) -> ew x = PTo k L -> gp s = true.
Proof.
  intros P He He' x k L Hin Hw. apply in_mid in Hin. destruct Hin as [->|Hin].
  - exact (He' k L Hw).
  - apply (p_to s P x k L); [rewrite He; apply in_mid; right; exact Hin|exact Hw].
Qed.

Lemma to_del s l1 e l2 :
  PInv s -> ents s = l1 ++ e :: l2 ->
  forall x k L, In x (l1 ++ l2) -> ew x = PTo k L -> gp s = true.
Proof.
  intros P He x k L Hin Hw.
  apply (p_to s P x k L); [rewrite He; apply in_mid; right; exact Hin|exact Hw].
Qed.

Lemma to_map s (f : entry -> entry) :
  PInv s -> (forall y k L, ew (f y) = PTo k L -> ew y = PTo k L) ->
  forall x k L, In x (map f (ents s)) -> ew x = PTo k L -> gp s = true.
Proof.
  intros P Hf x k L Hin Hw. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
  exact (p_to s P y k L Hy (Hf y k L Hw)).
Qed.

Lemma take_to d y k L : ew (take_place d y) = PTo k L -> ew y = PTo k L.
Proof.
  destruct y as [o c g w a]. unfold take_place. simpl.
  destruct w as [[|k'] L'|z|z w|z u|k' L']; simpl; auto.
  destruct (L' =? d); simpl; auto. intros H; discriminate H.
Qed.

Lemma commit_to d y k L : ew (commit_place d y) = PTo k L -> ew y = PTo k L.
Proof.
  destruct y as [o c g w a]. unfold commit_place. simpl.
  destruct w as [k' L'|z|z w|z u|k' L']; simpl; auto.
  destruct (z =? d); simpl; auto. intros H; discriminate H.
Qed.

Lemma end_not_to y k L : ew (end_place y) <> PTo k L.
Proof. destruct y as [o c g w a]. unfold end_place. simpl. destruct w; simpl; discriminate. Qed.

(** Every step keeps the phase invariant, on main and with the route. *)
Lemma pinv_step route keep s s' : PInv s -> step route keep s s' -> PInv s'.
Proof.
  intros P Hs. pose proof (p_gp s P) as PG. pose proof (p_to s P) as PT.
  destruct Hs; split; simpl.
  (* SAlloc *)
  - assumption.
  - assumption.
  (* SAdd *)
  - exact PG.
  - intros x k' L' [<-|Hin] Hw; [discriminate|exact (PT x k' L' Hin Hw)].
  (* SPromote *)
  - assumption.
  - assumption.
  (* SMoveList *)
  - exact PG.
  - apply (to_mid s l1 e l2 _ P H). intros k' L'' Hw. discriminate.
  (* SClearList *)
  - exact PG.
  - exact (to_del s l1 e l2 P H).
  (* SPush *)
  - assumption.
  - assumption.
  (* STake *)
  - exact PG.
  - apply (to_map s _ P). intros y. apply take_to.
  (* SGrainRead *)
  - exact PG.
  - apply (to_mid s l1 e l2 _ P H). intros k' L' Hw. discriminate.
  (* SGrainClear *)
  - exact PG.
  - exact (to_del s l1 e l2 P H).
  (* SGrainOut *)
  - exact PG.
  - apply (to_mid s l1 e l2 _ P H). intros k' L' Hw. discriminate.
  (* SCommit *)
  - exact PG.
  - apply (to_map s _ P). intros y. apply commit_to.
  (* SPop *)
  - assumption.
  - assumption.
  (* SGcBegin: no collection, so no pass and no to-space entry *)
  - discriminate.
  - intros x k L Hin Hw. destruct (PG (PT x k L Hin Hw)) as [m' Hm]. congruence.
  (* SGcMove: in the pass *)
  - exact PG.
  - apply (to_mid s l1 e l2 _ P H0). intros k' L' _. exact H8.
  (* SGcDrop *)
  - exact PG.
  - exact (to_del s l1 e l2 P H0).
  (* SGcFree *)
  - assumption.
  - assumption.
  (* SGcEnd: the to-space lists are T's lists again *)
  - discriminate.
  - intros x k L Hin Hw. apply in_map_iff in Hin. destruct Hin as [y [<- _]].
    exfalso. exact (end_not_to y k L Hw).
  (* SCcFree, SAllocObj, SHdr, SGcCopy *)
  - assumption.
  - assumption.
  - assumption.
  - assumption.
  - assumption.
  - assumption.
  - assumption.
  - assumption.
  (* SGcPass *)
  - intros _. exists m. exact H.
  - intros. reflexivity.
  (* SGcKeep *)
  - exact PG.
  - apply (to_mid s l1 e l2 _ P H1). intros k' L' _. exact H0.
  (* SGrainRetry *)
  - exact PG.
  - apply (to_mid s l1 e l2 _ P H). intros k' L' Hw. discriminate.
Qed.

Lemma pinv_reach route keep s0 s : PInv s0 -> reach route keep s0 s -> PInv s.
Proof.
  intros P0 R. induction R as [|s s' R IH Hs]; [exact P0|].
  exact (pinv_step route keep s s' IH Hs).
Qed.

(** The copy phase meets no entry the pass has visited: while [gp] is [false] there is no
    entry in a to-space list.  So [SGcCopy]'s last premise is redundant, on main as with the
    route. *)
Theorem copy_no_tospace_entry route keep s0 s :
  PInv s0 -> reach route keep s0 s -> gp s = false ->
  forall e k L, In e (ents s) -> ew e <> PTo k L.
Proof.
  intros P0 R Hg e k L Hin Hw. pose proof (pinv_reach route keep s0 s P0 R) as P.
  rewrite (p_to s P e k L Hin Hw) in Hg. discriminate.
Qed.

(** ** The suspect bit *)

(** The header of an entry's object has bit 30 set: the word at the entry's address, or,
    for an entry the running collection has still to retarget, the word its forwarding
    pointer leads to (the copy). *)
Definition marked (s : state) (e : entry) : Prop :=
  exists p, wd s (ec e) (ea e) = WObj (eo e) true p \/
            exists n a', wd s (ec e) (ea e) = WFwd n a' /\ wd s n a' = WObj (eo e) true p.

(** Each object has at most one header. *)
Definition uniq_hdr (f : nat -> nat -> word) : Prop :=
  forall c a c' a' o, hdr (f c a) o -> hdr (f c' a') o -> c = c' /\ a = a'.

Record SInv (s : state) : Prop := {
  s_uniq : uniq_hdr (wd s);
  (** one entry per object *)
  s_nodup : NoDup (map eo (ents s));
  s_bit : forall e, In e (ents s) -> marked s e;
  (** a grain holds its object's header, as read, with the suspect bit set *)
  s_held : forall e d w, In e (ents s) -> ew e = PHeld d w -> exists p, w = WObj (eo e) true p;
  s_out : forall e d u, In e (ents s) -> ew e = POut d u -> u < d }.

Lemma updw_cases f c a w x y :
  (x = c /\ y = a /\ updw f c a w x y = w) \/ ((x <> c \/ y <> a) /\ updw f c a w x y = f x y).
Proof.
  unfold updw. destruct (Nat.eqb_spec x c) as [E1|E1]; destruct (Nat.eqb_spec y a) as [E2|E2];
    simpl; [left; auto|right; auto|right; auto|right; auto].
Qed.

Lemma hdr_wobj o b p o' : hdr (WObj o b p) o' -> o' = o.
Proof. intros [b' [p' H]]. injection H as E _ _. symmetry. exact E. Qed.

Lemma uniq_sub f g :
  (forall c a o, hdr (g c a) o -> hdr (f c a) o) -> uniq_hdr f -> uniq_hdr g.
Proof. intros S U c a c' a' o H1 H2. exact (U c a c' a' o (S _ _ _ H1) (S _ _ _ H2)). Qed.

Lemma uniq_upd f c a w :
  (forall o, hdr w o -> hdr (f c a) o) -> uniq_hdr f -> uniq_hdr (updw f c a w).
Proof.
  intros Hw U. apply (uniq_sub f); [|exact U]. intros x y o H.
  destruct (updw_cases f c a w x y) as [(-> & -> & E)|(_ & E)]; rewrite E in H; auto.
Qed.

Lemma uniq_upd_fresh f c a o w :
  (forall o', hdr w o' -> o' = o) -> (forall x y, ~ hdr (f x y) o) -> uniq_hdr f ->
  uniq_hdr (updw f c a w).
Proof.
  intros Hw Hf U x y x' y' o0 H1 H2.
  destruct (updw_cases f c a w x y) as [(-> & -> & E1)|(N1 & E1)];
    destruct (updw_cases f c a w x' y') as [(-> & -> & E2)|(N2 & E2)];
    rewrite ?E1 in H1; rewrite ?E2 in H2.
  - split; reflexivity.
  - exfalso. rewrite (Hw o0 H1) in H2. exact (Hf _ _ H2).
  - exfalso. rewrite (Hw o0 H2) in H1. exact (Hf _ _ H1).
  - exact (U _ _ _ _ _ H1 H2).
Qed.

Lemma uniq_copy f c a n a' o b p b' p' :
  f c a = WObj o b p -> f n a' = WNone -> uniq_hdr f ->
  uniq_hdr (updw (updw f n a' (WObj o b' p')) c a (WFwd n a')).
Proof.
  intros Hc Hn U.
  assert (K : forall x y o0, hdr (updw (updw f n a' (WObj o b' p')) c a (WFwd n a') x y) o0 ->
                (x = n /\ y = a' /\ o0 = o) \/ ((x <> c \/ y <> a) /\ hdr (f x y) o0)).
  { intros x y o0 H.
    destruct (updw_cases (updw f n a' (WObj o b' p')) c a (WFwd n a') x y)
      as [(_ & _ & E)|(N & E)]; rewrite E in H; [exfalso; exact (hdr_fwd _ _ _ H)|].
    destruct (updw_cases f n a' (WObj o b' p') x y) as [(-> & -> & E')|(_ & E')];
      rewrite E' in H;
      [left; split; [reflexivity|split; [reflexivity|exact (hdr_wobj _ _ _ _ H)]]
      |right; split; assumption]. }
  assert (Ho : hdr (f c a) o) by (rewrite Hc; apply hdr_obj).
  intros x y x' y' o0 H1 H2.
  destruct (K _ _ _ H1) as [(-> & -> & E1)|(N1 & F1)];
    destruct (K _ _ _ H2) as [(-> & -> & E2)|(N2 & F2)].
  - split; reflexivity.
  - exfalso. subst o0. destruct (U _ _ _ _ _ F2 Ho) as [-> ->].
    destruct N2 as [N2|N2]; exact (N2 eq_refl).
  - exfalso. subst o0. destruct (U _ _ _ _ _ F1 Ho) as [-> ->].
    destruct N1 as [N1|N1]; exact (N1 eq_refl).
  - exact (U _ _ _ _ _ F1 F2).
Qed.

Lemma marked_wd s s' e : wd s' = wd s -> marked s e -> marked s' e.
Proof. intros Hw. unfold marked. rewrite Hw. auto. Qed.

Lemma marked_hdr s e : marked s e -> exists x y q, wd s x y = WObj (eo e) true q.
Proof.
  intros [q [A|(n & a' & _ & T)]]; [exists (ec e), (ea e), q|exists n, a', q]; assumption.
Qed.

Lemma marked_at s e : marked s e -> at_object s e -> exists p, wd s (ec e) (ea e) = WObj (eo e) true p.
Proof.
  intros [q [A|(n & a' & F & _)]] Ha; [exists q; exact A|].
  exfalso. unfold at_object in Ha. rewrite F in Ha. exact (hdr_fwd _ _ _ Ha).
Qed.

(** A write at one address keeps an entry marked if that address held neither a forwarding
    pointer nor the marked header of the entry's object, or held that header and still
    does. *)
Lemma marked_upd s s' e c a :
  marked s e -> (forall x y, x <> c \/ y <> a -> wd s' x y = wd s x y) ->
  (forall p, wd s c a = WObj (eo e) true p -> exists p', wd s' c a = WObj (eo e) true p') ->
  (forall n a', wd s c a <> WFwd n a') ->
  marked s' e.
Proof.
  intros [q M] Hs Hc Hf. unfold marked.
  assert (D : forall x y : nat, (x = c /\ y = a) \/ (x <> c \/ y <> a)).
  { intros x y. destruct (Nat.eq_dec x c); destruct (Nat.eq_dec y a); auto. }
  destruct M as [A|(n & a' & F & T)].
  - destruct (D (ec e) (ea e)) as [[E1 E2]|N].
    + rewrite E1, E2 in A |- *. destruct (Hc q A) as [p' A']. exists p'. left. exact A'.
    + exists q. left. rewrite (Hs _ _ N). exact A.
  - destruct (D (ec e) (ea e)) as [[E1 E2]|N].
    + exfalso. rewrite E1, E2 in F. exact (Hf n a' F).
    + destruct (D n a') as [[E1 E2]|N'].
      * subst n a'. destruct (Hc q T) as [p' T']. exists p'. right. exists c, a.
        rewrite (Hs _ _ N). split; assumption.
      * exists q. right. exists n, a'. rewrite (Hs _ _ N), (Hs _ _ N'). split; assumption.
Qed.

(** A block made a chunk again: its words are nothing. *)
Lemma marked_alloc s s' e n :
  marked s e -> (forall x y, x <> n -> wd s' x y = wd s x y) -> ec e <> n ->
  (forall n0 a0, wd s (ec e) (ea e) = WFwd n0 a0 -> n0 <> n) -> marked s' e.
Proof.
  intros [q [A|(n0 & a0 & F & T)]] Hs Hn Hf; unfold marked.
  - exists q. left. rewrite (Hs _ _ Hn). exact A.
  - exists q. right. exists n0, a0. rewrite (Hs _ _ Hn), (Hs _ _ (Hf n0 a0 F)).
    split; assumption.
Qed.

(** The collection's copy: the marked header moves to the copy, under the pointer. *)
Lemma marked_copy s e c a n a' o b p b' p' :
  wd s c a = WObj o b p -> wd s n a' = WNone -> b' = b ->
  (forall n0 a0, wd s (ec e) (ea e) = WFwd n0 a0 -> n0 <> c) ->
  marked s e -> marked (copy_st s c a n a' o b' p') e.
Proof.
  intros Hc Hn Hb Hf [q M]. unfold copy_st, set_wd, marked. simpl.
  set (g := updw (updw (wd s) n a' (WObj o b' p')) c a (WFwd n a')).
  assert (Hnc : n <> c \/ a' <> a).
  { destruct (Nat.eq_dec n c) as [->|E]; [|left; exact E].
    destruct (Nat.eq_dec a' a) as [->|E]; [|right; exact E]. congruence. }
  assert (G : forall x y, (x <> c \/ y <> a) -> (x <> n \/ y <> a') -> g x y = wd s x y).
  { intros x y N1 N2. unfold g. rewrite (updw_neq _ c a _ x y N1). exact (updw_neq _ n a' _ x y N2). }
  assert (Gn : g n a' = WObj o b' p').
  { unfold g. rewrite (updw_neq _ c a _ n a' Hnc). apply updw_eq. }
  assert (D : forall x y x' y' : nat, (x = x' /\ y = y') \/ (x <> x' \/ y <> y')).
  { intros x y x' y'. destruct (Nat.eq_dec x x'); destruct (Nat.eq_dec y y'); auto. }
  destruct M as [A|(n0 & a0 & F & T)].
  - destruct (D (ec e) (ea e) c a) as [[E1 E2]|N1].
    + rewrite E1, E2 in A |- *. rewrite Hc in A. injection A as Eo Eb _.
      exists p'. right. exists n, a'. split; [unfold g; apply updw_eq|].
      rewrite Gn, Hb, Eb, Eo. reflexivity.
    + destruct (D (ec e) (ea e) n a') as [[E1 E2]|N2].
      * exfalso. rewrite E1, E2, Hn in A. discriminate.
      * exists q. left. rewrite (G _ _ N1 N2). exact A.
  - assert (N1 : ec e <> c \/ ea e <> a).
    { destruct (D (ec e) (ea e) c a) as [[E1 E2]|N]; [|exact N].
      rewrite E1, E2, Hc in F. discriminate. }
    assert (N2 : ec e <> n \/ ea e <> a').
    { destruct (D (ec e) (ea e) n a') as [[E1 E2]|N]; [|exact N].
      rewrite E1, E2, Hn in F. discriminate. }
    assert (N3 : n0 <> c \/ a0 <> a) by (left; exact (Hf n0 a0 F)).
    assert (N4 : n0 <> n \/ a0 <> a').
    { destruct (D n0 a0 n a') as [[E1 E2]|N]; [|exact N].
      rewrite E1, E2, Hn in T. discriminate. }
    exists q. right. exists n0, a0. rewrite (G _ _ N1 N2), (G _ _ N3 N4). split; assumption.
Qed.

(** *** Generic preservation *)

Lemma sinv_same s s' : ents s' = ents s -> wd s' = wd s -> SInv s -> SInv s'.
Proof.
  intros He Hw [U N B H O]. split.
  - rewrite Hw. exact U.
  - rewrite He. exact N.
  - intros e Hin. rewrite He in Hin. exact (marked_wd s s' e Hw (B e Hin)).
  - rewrite He. exact H.
  - rewrite He. exact O.
Qed.

Definition keeps (f : entry -> entry) : Prop :=
  forall y, eo (f y) = eo y /\ ec (f y) = ec y /\ ea (f y) = ea y /\
            (forall d w, ew (f y) = PHeld d w -> ew y = PHeld d w) /\
            (forall d u, ew (f y) = POut d u -> ew y = POut d u).

Lemma keeps_take d : keeps (take_place d).
Proof.
  intros [o c g w a]. unfold take_place. simpl.
  destruct w as [[|k] L|z|z w'|z u|k L]; simpl; try (repeat split; auto; fail).
  destruct (L =? d); simpl; repeat split; intros; try discriminate; auto.
Qed.

Lemma keeps_commit d : keeps (commit_place d).
Proof.
  intros [o c g w a]. unfold commit_place. simpl.
  destruct w as [k L|z|z w'|z u|k L]; simpl; try (repeat split; auto; fail).
  destruct (z =? d); simpl; repeat split; intros; try discriminate; auto.
Qed.

Lemma keeps_end : keeps end_place.
Proof.
  intros [o c g w a]. unfold end_place. simpl.
  destruct w; simpl; repeat split; intros; try discriminate; auto.
Qed.

Lemma sinv_map s s' f :
  keeps f -> ents s' = map f (ents s) -> wd s' = wd s -> SInv s -> SInv s'.
Proof.
  intros K He Hw [U N B H O]. split.
  - rewrite Hw. exact U.
  - rewrite He, map_map. rewrite (map_ext (fun y => eo (f y)) eo); [exact N|].
    intros y. exact (proj1 (K y)).
  - intros x Hin. rewrite He in Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (K y) as (E1 & E2 & E3 & _). unfold marked. rewrite Hw, E1, E2, E3. exact (B y Hy).
  - intros x d w Hin Hx. rewrite He in Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (K y) as (E1 & _ & _ & K4 & _). rewrite E1. exact (H y d w Hy (K4 d w Hx)).
  - intros x d u Hin Hx. rewrite He in Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (K y) as (_ & _ & _ & _ & K5). exact (O y d u Hy (K5 d u Hx)).
Qed.

Lemma map_eo_mid (l1 l2 : list entry) e e' :
  eo e' = eo e -> map eo (l1 ++ e' :: l2) = map eo (l1 ++ e :: l2).
Proof. intros E. rewrite !map_app. simpl. rewrite E. reflexivity. Qed.

Lemma sinv_mid s s' l1 e l2 e' :
  ents s = l1 ++ e :: l2 -> ents s' = l1 ++ e' :: l2 -> wd s' = wd s -> eo e' = eo e ->
  marked s e' -> (forall d w, ew e' = PHeld d w -> exists p, w = WObj (eo e) true p) ->
  (forall d u, ew e' = POut d u -> u < d) -> SInv s -> SInv s'.
Proof.
  intros He He' Hw Eo M Hh Ho [U N B H O]. split.
  - rewrite Hw. exact U.
  - rewrite He', (map_eo_mid l1 l2 e e' Eo), <- He. exact N.
  - intros x Hin. rewrite He' in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + exact (marked_wd s s' e' Hw M).
    + apply (marked_wd s s' x Hw). apply B. rewrite He. apply in_mid. right. exact Hin.
  - intros x d w Hin Hx. rewrite He' in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + rewrite Eo. exact (Hh d w Hx).
    + apply (H x d w); [rewrite He; apply in_mid; right; exact Hin|exact Hx].
  - intros x d u Hin Hx. rewrite He' in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + exact (Ho d u Hx).
    + apply (O x d u); [rewrite He; apply in_mid; right; exact Hin|exact Hx].
Qed.

Lemma nodup_del (l1 l2 : list entry) e :
  NoDup (map eo (l1 ++ e :: l2)) -> NoDup (map eo (l1 ++ l2)).
Proof. rewrite !map_app. simpl. apply NoDup_remove_1. Qed.

Lemma nodup_notin (l1 l2 : list entry) e x :
  NoDup (map eo (l1 ++ e :: l2)) -> In x (l1 ++ l2) -> eo x <> eo e.
Proof.
  rewrite !map_app. simpl. intros N Hin E. apply (NoDup_remove_2 _ _ _ N).
  rewrite <- map_app, <- E. apply in_map. exact Hin.
Qed.

Lemma sinv_del_gen s s' l1 e l2 :
  ents s = l1 ++ e :: l2 -> ents s' = l1 ++ l2 -> uniq_hdr (wd s') ->
  (forall x, In x (l1 ++ l2) -> marked s x -> marked s' x) -> SInv s -> SInv s'.
Proof.
  intros He He' U' Mk [U N B H O]. split.
  - exact U'.
  - rewrite He'. rewrite He in N. exact (nodup_del l1 l2 e N).
  - intros x Hin. rewrite He' in Hin. apply Mk; [exact Hin|].
    apply B. rewrite He. apply in_mid. right. exact Hin.
  - intros x d w Hin Hx. rewrite He' in Hin.
    apply (H x d w); [rewrite He; apply in_mid; right; exact Hin|exact Hx].
  - intros x d u Hin Hx. rewrite He' in Hin.
    apply (O x d u); [rewrite He; apply in_mid; right; exact Hin|exact Hx].
Qed.

(** A successful clear on its object's header: the bit goes off, and the entry goes. *)
Lemma sinv_clear s l1 e l2 :
  ents s = l1 ++ e :: l2 -> at_object s e -> SInv s -> SInv (clear_st s (l1 ++ l2) e).
Proof.
  intros He A S. pose proof (s_nodup s S) as N. rewrite He in N.
  apply (sinv_del_gen s (clear_st s (l1 ++ l2) e) l1 e l2 He eq_refl); [|intros x Hin Mx|exact S].
  - apply uniq_upd; [|exact (s_uniq s S)].
    intros o Ho. destruct (wd s (ec e) (ea e)) as [|o0 b0 p0|n0 a0]; simpl in Ho; try exact Ho.
    rewrite (hdr_wobj _ _ _ _ Ho). apply hdr_obj.
  - apply (marked_upd s _ x (ec e) (ea e) Mx).
    + intros x0 y0 Nx. unfold clear_st, set_wd. simpl. exact (updw_neq _ _ _ _ _ _ Nx).
    + intros p Ex. exfalso. apply (nodup_notin l1 l2 e x N Hin).
      apply (hdr_inj (wd s (ec e) (ea e))); [rewrite Ex; apply hdr_obj|exact A].
    + intros n a' F. unfold at_object in A. rewrite F in A. exact (hdr_fwd _ _ _ A).
Qed.

(** An entry at a forwarding pointer is pending: the pointer leads to a live to-space
    chunk. *)
Lemma fwd_tosp s e n a :
  WInv s -> In e (ents s) -> wd s (ec e) (ea e) = WFwd n a -> live s n = true /\ tosp s n = true.
Proof.
  intros W Hin F. destruct (W e Hin) as [A|P].
  - exfalso. unfold at_object in A. rewrite F in A. exact (hdr_fwd _ _ _ A).
  - destruct P as (m & L & n0 & a0 & _ & _ & _ & _ & _ & P6 & P7 & P8 & _).
    rewrite F in P6. injection P6 as <- <-. split; assumption.
Qed.

Lemma not_ready_lt d w u : not_ready d w u = true -> u < d.
Proof.
  destruct w as [|o b [u'|]|n a]; simpl; intros H; try discriminate;
    try (apply Nat.ltb_lt; exact H).
  apply andb_true_iff in H. destruct H as [_ H]. apply Nat.ltb_lt. exact H.
Qed.

(** *** Every step keeps [SInv] (with the route) *)

Ltac nope := let H := fresh in intros ? ? H; discriminate H.

Lemma sinv_step route keep base s s' :
  route = true -> Inv route base s -> WInv s -> SInv s -> step route keep s s' -> SInv s'.
Proof.
  intros Hr I W S Hs. subst route. pose proof (i_valid _ _ _ I) as IV.
  pose proof (s_uniq s S) as U. pose proof (s_nodup s S) as N. pose proof (s_bit s S) as B.
  pose proof (s_held s S) as SH. pose proof (s_out s S) as SO.
  destruct Hs.
  - (* SAlloc: the block was free; no entry, and no copy, is in it *)
    split; unfold alloc_st; simpl.
    + apply (uniq_sub (wd s)); [|exact U]. intros x y o Hh. cbv beta in Hh.
      destruct (x =? n); [exfalso; exact (hdr_none _ Hh)|exact Hh].
    + exact N.
    + intros x Hin. apply (marked_alloc s _ x n (B x Hin)).
      * intros x0 y0 Hx. simpl. rewrite (proj2 (Nat.eqb_neq _ _) Hx). reflexivity.
      * intros E. destruct (IV x Hin) as [Hl _]. congruence.
      * intros n0 a0 F E. subst n0. destruct (fwd_tosp s x n a0 W Hin F) as [Hl _]. congruence.
    + exact SH.
    + exact SO.
  - (* SAdd: the bit was off, so the object had no entry *)
    subst b. split; unfold add_st; simpl.
    + apply uniq_upd; [|exact U]. intros o' Ho. rewrite H0. rewrite (hdr_wobj _ _ _ _ Ho). apply hdr_obj.
    + constructor; [|exact N]. intros Hin. apply in_map_iff in Hin. destruct Hin as [x [Ex Hin]].
      destruct (marked_hdr s x (B x Hin)) as (x0 & y0 & q & Hq).
      assert (Hu : x0 = c /\ y0 = a).
      { apply (U x0 y0 c a o); [rewrite Hq, Ex; apply hdr_obj|rewrite H0; apply hdr_obj]. }
      destruct Hu as [-> ->]. rewrite H0, Ex in Hq. discriminate.
    + intros x [<-|Hin].
      * exists p. left. simpl. apply updw_eq.
      * apply (marked_upd s _ x c a (B x Hin)).
        -- intros x0 y0 Nx. simpl. exact (updw_neq _ _ _ _ _ _ Nx).
        -- intros q Eq. rewrite H0 in Eq. discriminate.
        -- intros n a' F. rewrite H0 in F. discriminate.
    + intros x d w [<-|Hin] Hx; [discriminate|exact (SH x d w Hin Hx)].
    + intros x d u [<-|Hin] Hx; [discriminate|exact (SO x d u Hin Hx)].
  - (* SPromote *)
    apply (sinv_same s); [reflexivity|reflexivity|exact S].
  - (* SMoveList *)
    eapply (sinv_mid s _ l1 e l2 _ H); [reflexivity|reflexivity|reflexivity| | |nope|exact S].
    + exact (B e ltac:(rewrite H; apply in_mid; left; reflexivity)).
    + nope.
  - (* SClearList: on its object's header (P2) *)
    apply (sinv_clear s l1 e l2 H); [|exact S].
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    apply (not_pend_at s e (W e He)). destruct H1 as [H1|H1]; [right|left; exact H1].
    intros L0 Hw. rewrite H0 in Hw. injection Hw as E _. exact (H1 E).
  - (* SPush *)
    apply (sinv_same s); [reflexivity|reflexivity|exact S].
  - (* STake *)
    apply (sinv_map s _ (take_place d)); [apply keeps_take|reflexivity|reflexivity|exact S].
  - (* SGrainRead: the grain reads its object's header, with the bit set *)
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    assert (A : at_object s e).
    { apply (not_pend_at s e (W e He)). right. intros L0 Hw. rewrite H0 in Hw. discriminate. }
    eapply (sinv_mid s _ l1 e l2 _ H); [reflexivity|reflexivity|reflexivity|exact (B e He)| |nope|exact S].
    intros d' w Hw. simpl in Hw. injection Hw as _ <-. exact (marked_at s e (B e He) A).
  - (* SGrainClear: on its object's header (P2_window) *)
    apply (sinv_clear s l1 e l2 H); [|exact S].
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    apply (not_pend_at s e (W e He)). right. intros L0 Hw. rewrite H0 in Hw. discriminate.
  - (* SGrainOut: an output below the clear's depth *)
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    eapply (sinv_mid s _ l1 e l2 _ H); [reflexivity|reflexivity|reflexivity|exact (B e He)|nope| |exact S].
    intros d' u' Hw. simpl in Hw. injection Hw as <- <-. exact (not_ready_lt d w u H1).
  - (* SCommit *)
    apply (sinv_map s _ (commit_place (fd f))); [apply keeps_commit|reflexivity|reflexivity|exact S].
  - (* SPop *)
    apply (sinv_same s); [reflexivity|reflexivity|exact S].
  - (* SGcBegin *)
    apply (sinv_same s); [reflexivity|reflexivity|exact S].
  - (* SGcMove: the entry goes to the copy, which is marked *)
    assert (He : In e (ents s)) by (rewrite H0; apply in_mid; left; reflexivity).
    eapply (sinv_mid s _ l1 e l2 _ H0); [reflexivity|reflexivity|reflexivity| |nope|nope|exact S].
    destruct (B e He) as [q [A|(n0 & a0 & F & T)]]; [rewrite H7 in A; discriminate|].
    rewrite H7 in F. injection F as <- <-. exists q. left. exact T.
  - (* SGcDrop *)
    eapply (sinv_del_gen s _ l1 e l2 H0); [reflexivity|exact U|intros x _ Mx; exact Mx|exact S].
  - (* SGcFree *)
    apply (sinv_same s); [reflexivity|reflexivity|exact S].
  - (* SGcEnd *)
    apply (sinv_map s _ end_place); [apply keeps_end|reflexivity|reflexivity|exact S].
  - (* SCcFree *)
    apply (sinv_same s); [reflexivity|reflexivity|exact S].
  - (* SAllocObj: a fresh object at a slot that held nothing *)
    split; unfold allocobj_st, set_wd; simpl.
    + apply (uniq_upd_fresh _ c a o); [intros o' Ho; exact (hdr_wobj _ _ _ _ Ho)| |exact U].
      intros x y [b [q Hq]]. exact (H1 x y b q Hq).
    + exact N.
    + intros x Hin. apply (marked_upd s _ x c a (B x Hin)).
      * intros x0 y0 Nx. simpl. exact (updw_neq _ _ _ _ _ _ Nx).
      * intros q Eq. rewrite H0 in Eq. discriminate.
      * intros n a' F. rewrite H0 in F. discriminate.
    + exact SH.
    + exact SO.
  - (* SHdr: pin bits change; the suspect bit is never cleared here *)
    split; unfold hdr_st, set_wd; simpl.
    + apply uniq_upd; [|exact U]. intros o' Ho. rewrite H0. rewrite (hdr_wobj _ _ _ _ Ho). apply hdr_obj.
    + exact N.
    + intros x Hin. apply (marked_upd s _ x c a (B x Hin)).
      * intros x0 y0 Nx. simpl. exact (updw_neq _ _ _ _ _ _ Nx).
      * intros q Eq. rewrite H0 in Eq. injection Eq as Eo Eb _. subst o b.
        exists p'. simpl. rewrite updw_eq, (H1 eq_refl). reflexivity.
      * intros n a' F. rewrite H0 in F. discriminate.
    + exact SH.
    + exact SO.
  - (* SGcCopy: the marked header moves to the copy *)
    split.
    + unfold copy_st, set_wd. simpl. exact (uniq_copy (wd s) c a n a' o b p b' p' H3 H6 U).
    + exact N.
    + intros x Hin. apply (marked_copy s x c a n a' o b p b' p' H3 H6 H9); [|exact (B x Hin)].
      intros n0 a0 F E. subst n0. destruct (fwd_tosp s x c a0 W Hin F) as [_ Ht]. congruence.
    + exact SH.
    + exact SO.
  - (* SGcPass *)
    apply (sinv_same s); [reflexivity|reflexivity|exact S].
  - (* SGcKeep *)
    assert (He : In e (ents s)) by (rewrite H1; apply in_mid; left; reflexivity).
    eapply (sinv_mid s _ l1 e l2 _ H1); [reflexivity|reflexivity|reflexivity|exact (B e He)|nope|nope|exact S].
  - (* SGrainRetry: the grain reads the header again; still its object's, with the bit set *)
    assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
    assert (A : at_object s e).
    { apply (not_pend_at s e (W e He)). right. intros L0 Hw. rewrite H0 in Hw. discriminate. }
    eapply (sinv_mid s _ l1 e l2 _ H); [reflexivity|reflexivity|reflexivity|exact (B e He)| |nope|exact S].
    intros d' w' Hw. simpl in Hw. injection Hw as _ <-. exact (marked_at s e (B e He) A).
Qed.

Lemma sinv_reach base s0 s :
  Inv true base s0 -> WInv s0 -> SInv s0 -> reach true true s0 s -> SInv s.
Proof.
  intros I0 W0 S0 R. induction R as [|s s' R IH Hs]; [exact S0|].
  destruct (winv_reach base s0 s I0 W0 R) as [I W].
  exact (sinv_step true true base s s' eq_refl I W IH Hs).
Qed.

(** Non-vacuity: a state whose entries are all in lists, each at its object's header with the
    bit set, one per object, with one header per object, satisfies [SInv]. *)
Lemma sinv_init s :
  uniq_hdr (wd s) -> NoDup (map eo (ents s)) ->
  (forall e, In e (ents s) -> is_list (ew e) = true /\
                              exists p, wd s (ec e) (ea e) = WObj (eo e) true p) ->
  SInv s.
Proof.
  intros U N H. split; [exact U|exact N| | |].
  - intros e Hin. destruct (H e Hin) as [_ [p Hp]]. exists p. left. exact Hp.
  - intros e d w Hin Hw. destruct (H e Hin) as [Hl _]. rewrite Hw in Hl. discriminate.
  - intros e d u Hin Hw. destruct (H e Hin) as [Hl _]. rewrite Hw in Hl. discriminate.
Qed.

(** ** The theorems: [Inv true base s0], [WInv s0] and [SInv s0] are the start; [reach true
    true] is main with the route and PR 278. *)

(** The suspect bit: the header of every entry's object has bit 30 set (at the entry's
    address, or at the copy its forwarding pointer leads to, while the collection has the
    entry still to retarget). *)
Theorem suspect_bit base s0 s e :
  Inv true base s0 -> WInv s0 -> SInv s0 -> reach true true s0 s -> In e (ents s) -> marked s e.
Proof. intros I0 W0 S0 R. exact (s_bit s (sinv_reach base s0 s I0 W0 S0 R) e). Qed.

(** One entry per object (ES_add stores an entry only when its mark set the bit,
    es.c:100-104, and only a clear that removes the entry turns the bit off). *)
Theorem one_entry_per_object base s0 s :
  Inv true base s0 -> WInv s0 -> SInv s0 -> reach true true s0 s -> NoDup (map eo (ents s)).
Proof. intros I0 W0 S0 R. exact (s_nodup s (sinv_reach base s0 s I0 W0 S0 R)). Qed.

(** Every successful clear (a grain's, or the serial one) finds its object's header with the
    suspect bit set and leaves it with the bit off and the pin as it was; no other entry of
    that object is left. *)
Theorem clear_flips_bit base s0 s l1 e l2 :
  Inv true base s0 -> WInv s0 -> SInv s0 -> reach true true s0 s -> ents s = l1 ++ e :: l2 ->
  ((exists d w, ew e = PHeld d w) \/ (exists k L, ew e = PList k L /\ (k <> 0 \/ gc s = None))) ->
  exists p, wd s (ec e) (ea e) = WObj (eo e) true p /\
            wd (clear_st s (l1 ++ l2) e) (ec e) (ea e) = WObj (eo e) false p /\
            forall x, In x (l1 ++ l2) -> eo x <> eo e.
Proof.
  intros I0 W0 S0 R He Hc.
  pose proof (sinv_reach base s0 s I0 W0 S0 R) as S.
  assert (Hin : In e (ents s)) by (rewrite He; apply in_mid; left; reflexivity).
  destruct (clear_on_header base s0 s l1 e l2 I0 W0 R He Hc) as (b & p & Hb & _).
  assert (A : at_object s e) by (unfold at_object; rewrite Hb; apply hdr_obj).
  destruct (marked_at s e (s_bit s S e Hin) A) as [q Hq]. rewrite Hb in Hq.
  injection Hq as Eb Ep. subst b q. exists p. split; [exact Hb|]. split.
  - unfold clear_st, set_wd. simpl. rewrite updw_eq, Hb. reflexivity.
  - intros x Hx. pose proof (s_nodup s S) as N. rewrite He in N. exact (nodup_notin l1 l2 e x N Hx).
Qed.

(** The grain's decision is the header's: the word a grain holds is its object's header with
    the suspect bit set (read at es.c:278); it is not ready, for output [u], exactly when the
    header is pinned (PIN_ANY) with unpin depth [u] below the clear's depth (es.c:279-285);
    it is ready exactly when it is not pinned below that depth. *)
Theorem grain_decides base s0 s e d w :
  Inv true base s0 -> WInv s0 -> SInv s0 -> reach true true s0 s -> In e (ents s) ->
  ew e = PHeld d w ->
  exists p, w = WObj (eo e) true p /\
    (forall u, not_ready d w u = true <-> p = Some u /\ u < d) /\
    (ready d w = true <-> forall u, p = Some u -> d <= u).
Proof.
  intros I0 W0 S0 R Hin Hw.
  destruct (s_held s (sinv_reach base s0 s I0 W0 S0 R) e d w Hin Hw) as [p ->].
  exists p. split; [reflexivity|]. split.
  - intros u. destruct p as [u'|]; simpl.
    + rewrite andb_true_iff, Nat.eqb_eq, Nat.ltb_lt. split.
      * intros [-> H]. split; [reflexivity|exact H].
      * intros [E H]. injection E as ->. split; [reflexivity|exact H].
    + split; [discriminate|intros [E _]; discriminate].
  - destruct p as [u'|]; simpl.
    + rewrite Nat.leb_le. split.
      * intros H u E. injection E as <-. exact H.
      * intros H. exact (H u' eq_refl).
    + split; [intros _ u E; discriminate|reflexivity].
Qed.

Lemma opt_eqb_eq x y : opt_eqb x y = true <-> x = y.
Proof.
  destruct x as [a|]; destruct y as [b|]; simpl; split; intros H; try discriminate; auto.
  - apply Nat.eqb_eq in H. subst. reflexivity.
  - injection H as ->. apply Nat.eqb_refl.
Qed.

(** The grain's CAS (es.c:289) succeeds exactly when the header is the one it read: then the
    clear ([SGrainClear]) is enabled and the retry ([SGrainRetry]) is not; otherwise the
    retry is, and the grain reads the header again (es.c:294-303). *)
Theorem grain_cas base s0 s e d w :
  Inv true base s0 -> WInv s0 -> SInv s0 -> reach true true s0 s -> In e (ents s) ->
  ew e = PHeld d w ->
  (same_bits w (wd s (ec e) (ea e)) = true <-> w = wd s (ec e) (ea e)).
Proof.
  intros I0 W0 S0 R Hin Hw.
  destruct (s_held s (sinv_reach base s0 s I0 W0 S0 R) e d w Hin Hw) as [p ->].
  assert (A : at_object s e).
  { apply (P2_window base s0 s e d I0 W0 R Hin). rewrite Hw. reflexivity. }
  destruct A as [b [q A]]. rewrite A. simpl.
  rewrite andb_true_iff, opt_eqb_eq. split.
  - intros [Eb ->]. destruct b; [reflexivity|discriminate].
  - intros E. injection E as Eb Eq. subst. split; reflexivity.
Qed.

(** Every output is for a depth below its clear's: the commit (es.c:344-361) puts each "not
    ready" entry in a list shallower than the one being cleared. *)
Theorem out_shallower base s0 s e d u :
  Inv true base s0 -> WInv s0 -> SInv s0 -> reach true true s0 s -> In e (ents s) ->
  ew e = POut d u -> u < d.
Proof. intros I0 W0 S0 R. exact (s_out s (sinv_reach base s0 s I0 W0 S0 R) e d u). Qed.

(** ** A run: the CAS fails, the grain reads again and finds the object not ready.

    From Runs.v's [s0] (object 1 at slot 0 of chunk 1, depth 2, a suspect, its entry in T's
    list at depth 2): the clear at depth 2 takes the list; a grain reads the header; an
    entangled reader pins the object with unpin depth 1 (pin.c:57-133); the grain's CAS
    fails, it reads the header again, finds it pinned below 2 and puts the entry in output
    1; the commit puts it in T's list at depth 1; the call returns.  The object is still a
    suspect, with its one entry. *)
Lemma s0_sinv : SInv s0.
Proof.
  apply sinv_init.
  - intros c a c' a' o H1 H2. destruct H1 as [b [p H1]]. destruct H2 as [b' [p' H2]].
    simpl in H1, H2.
    destruct (c =? 1) eqn:E1; destruct (a =? 0) eqn:E2; simpl in H1; try discriminate;
    destruct (c' =? 1) eqn:E3; destruct (a' =? 0) eqn:E4; simpl in H2; try discriminate.
    apply Nat.eqb_eq in E1, E2, E3, E4. subst. split; reflexivity.
  - repeat constructor. intros [].
  - intros e [<-|[]]. split; [reflexivity|exists None; reflexivity].
Qed.

Theorem route_retry_out :
  exists s, reach true true s0 s /\ stk s = [] /\ floor s = 1 /\
    ents s = [mkE 1 1 1 (PList 0 1) 0] /\ wd s 1 0 = WObj 1 true (Some 1) /\ SInv s.
Proof.
  assert (H : exists s, reach true true s0 s /\ stk s = [] /\ floor s = 1 /\
                ents s = [mkE 1 1 1 (PList 0 1) 0] /\ wd s 1 0 = WObj 1 true (Some 1)).
  { eexists. split.
    - eapply reach_cons; [apply (SPush true true s0 2); reflexivity|].
      eapply reach_cons;
      [eapply (STake true true _ 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
       lazy; intros e [He|[]] _; subst e; lia|].
      eapply reach_cons; [eapply (SGrainRead true true _ [] (mkE 1 1 1 (PCS 2) 0) [] 2); reflexivity|].
      eapply reach_cons; [eapply (SHdr true true _ 1 0 1 true None true (Some 1));
                          [reflexivity|reflexivity|intros _; reflexivity]|].
      eapply reach_cons;
      [eapply (SGrainRetry true true _ [] (mkE 1 1 1 (PHeld 2 (WObj 1 true None)) 0) [] 2);
       [reflexivity|reflexivity|reflexivity|lazy; discriminate]|].
      eapply reach_cons;
      [eapply (SGrainOut true true _ [] (mkE 1 1 1 (PHeld 2 (WObj 1 true (Some 1))) 0) [] 2 1);
       reflexivity|].
      eapply reach_cons; [eapply (SCommit true true _ (mkF 2 1) []); reflexivity|].
      eapply reach_cons; [eapply (SPop true true _ (mkF 2 1) []); [reflexivity|reflexivity|];
                          right; lazy; intros e [He|[]]; subst e; discriminate|].
      apply R0.
    - lazy. repeat split. }
  destruct H as [s [R H]]. exists s. split; [exact R|]. split; [exact (proj1 H)|].
  split; [exact (proj1 (proj2 H))|]. split; [exact (proj1 (proj2 (proj2 H)))|].
  split; [exact (proj2 (proj2 (proj2 H)))|].
  apply (sinv_reach 1 s0 s (s0_inv true)); [|exact s0_sinv|exact R].
  apply winv_init. intros e [<-|[]]. apply hdr_obj.
Qed.

(** ** Which collection wrote a forwarding pointer (ghost: [gcn], [fw])

    Every entry the running collection has still to retarget is at a forwarding pointer
    that this collection wrote.  So the pointer copySuspect follows (hhc.c:1202-1204) is
    never one an earlier collection left: F1 of check.py, stated with the collection's
    number.  ([early_restore_F1_stale] in WordRuns.v: with the floor restored early, it is
    one.) *)
Definition FInv (s : state) : Prop :=
  forall e, In e (ents s) -> pend s e -> fw s (ec e) (ea e) = gcn s.

(** Every entry of the new state at a forwarding pointer comes from an entry of the old state
    at the same address, where the word was the same pointer. *)
Definition fwd_from (s s' : state) : Prop :=
  forall x n a, In x (ents s') -> wd s' (ec x) (ea x) = WFwd n a ->
    exists y, In y (ents s) /\ ec y = ec x /\ ea y = ea x /\ wd s (ec x) (ea x) = WFwd n a.

Lemma pend_fwd s e : pend s e -> exists n a, wd s (ec e) (ea e) = WFwd n a.
Proof. intros (m & L & n & a & _ & _ & _ & _ & _ & P6 & _). exists n, a. exact P6. Qed.

Lemma finv_gen s s' :
  WInv s -> FInv s -> fw s' = fw s -> gcn s' = gcn s -> fwd_from s s' -> FInv s'.
Proof.
  intros W F Hf Hg Hb x Hin P. destruct (pend_fwd s' x P) as (n & a & Hx).
  destruct (Hb x n a Hin Hx) as (y & Hy & E1 & E2 & Hw).
  destruct (W y Hy) as [A|Py].
  - exfalso. unfold at_object in A. rewrite E1, E2, Hw in A. exact (hdr_fwd _ _ _ A).
  - rewrite Hf, Hg, <- E1, <- E2. exact (F y Hy Py).
Qed.

Lemma fwd_same s s' :
  (forall x, In x (ents s') -> In x (ents s)) -> wd s' = wd s -> fwd_from s s'.
Proof. intros He Hw x n a Hin Hx. exists x. rewrite Hw in Hx. auto. Qed.

Lemma fwd_mid s s' l1 e l2 e' :
  ents s = l1 ++ e :: l2 -> ents s' = l1 ++ e' :: l2 -> ec e' = ec e -> ea e' = ea e ->
  wd s' = wd s -> fwd_from s s'.
Proof.
  intros He He' Ec Ea Hw x n a Hin Hx. rewrite Hw in Hx. rewrite He' in Hin.
  apply in_mid in Hin. destruct Hin as [->|Hin].
  - exists e. rewrite Ec, Ea in Hx |- *. split; [rewrite He; apply in_mid; left; reflexivity|auto].
  - exists x. split; [rewrite He; apply in_mid; right; exact Hin|auto].
Qed.

Lemma fwd_map s s' (f : entry -> entry) :
  (forall y, ec (f y) = ec y /\ ea (f y) = ea y) -> ents s' = map f (ents s) -> wd s' = wd s ->
  fwd_from s s'.
Proof.
  intros K He Hw x n a Hin Hx. rewrite Hw in Hx. rewrite He in Hin.
  apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. destruct (K y) as [E1 E2].
  exists y. rewrite E1, E2 in Hx |- *. auto.
Qed.

(** A write at one address that puts no forwarding pointer there. *)
Lemma fwd_upd s s' c a :
  (forall x, In x (ents s') -> In x (ents s)) ->
  (forall x y, x <> c \/ y <> a -> wd s' x y = wd s x y) ->
  (forall n a', wd s' c a = WFwd n a' -> wd s c a = WFwd n a') -> fwd_from s s'.
Proof.
  intros He Hs Hc x n a' Hin Hx. exists x. split; [exact (He x Hin)|]. split; [reflexivity|].
  split; [reflexivity|].
  destruct (Nat.eq_dec (ec x) c) as [E1|E1]; [destruct (Nat.eq_dec (ea x) a) as [E2|E2]|].
  - rewrite E1, E2 in Hx |- *. exact (Hc n a' Hx).
  - rewrite <- (Hs _ _ (or_intror E2)). exact Hx.
  - rewrite <- (Hs _ _ (or_introl E1)). exact Hx.
Qed.

Lemma finv_step route keep base s s' :
  route = true -> Inv route base s -> WInv s -> FInv s -> step route keep s s' -> FInv s'.
Proof.
  intros Hr I W F Hs. subst route. pose proof (i_valid _ _ _ I) as IV.
  assert (Sub : forall l1 e l2 x, ents s = l1 ++ e :: l2 -> In x (l1 ++ l2) -> In x (ents s)).
  { intros l1 e l2 x He Hin. rewrite He. apply in_mid. right. exact Hin. }
  destruct Hs;
    try (apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|];
         apply (fwd_same s); [intros x Hx; exact Hx|reflexivity]; fail).
  - (* SAlloc *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    intros x n0 a0 Hin Hx. exists x. split; [exact Hin|]. split; [reflexivity|]. split; [reflexivity|].
    assert (Hn : ec x <> n) by (intros E; destruct (IV x Hin) as [Hl _]; congruence).
    unfold alloc_st in Hx. simpl in Hx. rewrite (proj2 (Nat.eqb_neq _ _) Hn) in Hx. exact Hx.
  - (* SAdd *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    intros x n a' [<-|Hin] Hx.
    + exfalso. unfold add_st in Hx. simpl in Hx. rewrite updw_eq in Hx. discriminate.
    + exists x. split; [exact Hin|]. split; [reflexivity|]. split; [reflexivity|].
      unfold add_st in Hx. simpl in Hx.
      destruct (updw_cases (wd s) c a (WObj o true p) (ec x) (ea x)) as [(_ & _ & E)|(_ & E)];
        rewrite E in Hx; [discriminate|exact Hx].
  - (* SMoveList *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    eapply (fwd_mid s _ l1 e l2 _ H); reflexivity.
  - (* SClearList *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    apply (fwd_upd s _ (ec e) (ea e)); [intros x Hx; exact (Sub l1 e l2 x H Hx)| |].
    + intros x0 y0 N0. unfold clear_st, set_wd. simpl. exact (updw_neq _ _ _ _ _ _ N0).
    + intros n0 a0 Hc. unfold clear_st, set_wd in Hc. simpl in Hc. rewrite updw_eq in Hc.
      destruct (wd s (ec e) (ea e)); simpl in Hc; congruence.
  - (* STake *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    apply (fwd_map s _ (take_place d)); [|reflexivity|reflexivity].
    intros y. destruct (take_place_same d y) as (E1 & E2 & _). auto.
  - (* SGrainRead *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    eapply (fwd_mid s _ l1 e l2 _ H); reflexivity.
  - (* SGrainClear *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    apply (fwd_upd s _ (ec e) (ea e)); [intros x Hx; exact (Sub l1 e l2 x H Hx)| |].
    + intros x0 y0 N0. unfold clear_st, set_wd. simpl. exact (updw_neq _ _ _ _ _ _ N0).
    + intros n0 a0 Hc. unfold clear_st, set_wd in Hc. simpl in Hc. rewrite updw_eq in Hc.
      destruct (wd s (ec e) (ea e)); simpl in Hc; congruence.
  - (* SGrainOut *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    eapply (fwd_mid s _ l1 e l2 _ H); reflexivity.
  - (* SCommit *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    apply (fwd_map s _ (commit_place (fd f))); [|reflexivity|reflexivity].
    intros y. destruct (commit_place_same (fd f) y) as (E1 & E2 & _). auto.
  - (* SGcBegin: no collection was running, so no entry was at a forwarding pointer *)
    intros x Hin P. exfalso. destruct (pend_fwd _ x P) as (n & a & Hx).
    destruct (W x Hin) as [A|Px].
    + unfold at_object in A. simpl in Hx. rewrite Hx in A. exact (hdr_fwd _ _ _ A).
    + destruct Px as (m0 & _ & _ & _ & Hg & _). congruence.
  - (* SGcMove: the moved entry is at the copy's header *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    assert (He : In e (ents s)) by (rewrite H0; apply in_mid; left; reflexivity).
    intros x n0 a0 Hin Hx. simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + exfalso. simpl in Hx. destruct (W e He) as [A|P].
      * unfold at_object in A. rewrite H7 in A. exact (hdr_fwd _ _ _ A).
      * destruct P as (m0 & L0 & n1 & a1 & _ & _ & _ & _ & _ & P6 & _ & _ & P9).
        rewrite H7 in P6. injection P6 as <- <-. rewrite Hx in P9. exact (hdr_fwd _ _ _ P9).
    + exists x. split; [rewrite H0; apply in_mid; right; exact Hin|auto].
  - (* SGcDrop *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    apply (fwd_same s); [intros x Hx; exact (Sub l1 e l2 x H0 Hx)|reflexivity].
  - (* SGcEnd: no collection is running *)
    intros x Hin P. exfalso. destruct P as (m0 & _ & _ & _ & Hg & _). discriminate.
  - (* SAllocObj *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    apply (fwd_upd s _ c a); [intros x Hx; exact Hx| |].
    + intros x0 y0 N0. unfold allocobj_st, set_wd. simpl. exact (updw_neq _ _ _ _ _ _ N0).
    + intros n0 a0 Hc. unfold allocobj_st, set_wd in Hc. simpl in Hc. rewrite updw_eq in Hc.
      discriminate.
  - (* SHdr *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    apply (fwd_upd s _ c a); [intros x Hx; exact Hx| |].
    + intros x0 y0 N0. unfold hdr_st, set_wd. simpl. exact (updw_neq _ _ _ _ _ _ N0).
    + intros n0 a0 Hc. unfold hdr_st, set_wd in Hc. simpl in Hc. rewrite updw_eq in Hc.
      discriminate.
  - (* SGcCopy: the running collection writes the pointer *)
    intros x Hin P. simpl in Hin |- *. unfold updf.
    destruct (Nat.eqb_spec (ec x) c) as [E1|E1]; destruct (Nat.eqb_spec (ea x) a) as [E2|E2];
      simpl; try reflexivity;
      (destruct (pend_fwd _ x P) as (n0 & a0 & Hx); simpl in Hx;
       assert (Nx : ec x <> c \/ ea x <> a) by (first [left; exact E1|right; exact E2]);
       rewrite (updw_neq _ c a _ _ _ Nx) in Hx;
       assert (Nn : ec x <> n \/ ea x <> a')
         by (destruct (Nat.eq_dec (ec x) n) as [En|En]; [|left; exact En];
             destruct (Nat.eq_dec (ea x) a') as [Ea|Ea]; [|right; exact Ea];
             rewrite En, Ea, updw_eq in Hx; discriminate);
       rewrite (updw_neq _ n a' _ _ _ Nn) in Hx;
       destruct (W x Hin) as [A|Px];
       [exfalso; unfold at_object in A; rewrite Hx in A; exact (hdr_fwd _ _ _ A)
       |exact (F x Hin Px)]).
  - (* SGcKeep *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    eapply (fwd_mid s _ l1 e l2 _ H1); reflexivity.
  - (* SGrainRetry *)
    apply (finv_gen s); [exact W|exact F|reflexivity|reflexivity|].
    eapply (fwd_mid s _ l1 e l2 _ H); reflexivity.
Qed.

Lemma finv_reach base s0 s :
  Inv true base s0 -> WInv s0 -> FInv s0 -> reach true true s0 s -> FInv s.
Proof.
  intros I0 W0 F0 R. induction R as [|s s' R IH Hs]; [exact F0|].
  destruct (winv_reach base s0 s I0 W0 R) as [I W].
  exact (finv_step true true base s s' eq_refl I W IH Hs).
Qed.

(** A start with no collection running satisfies [FInv]. *)
Lemma finv_init s : gc s = None -> FInv s.
Proof. intros Hg e _ P. destruct P as (m & _ & _ & _ & Hm & _). congruence. Qed.

(** F, with the collection's number: the forwarding pointer under an entry of a list the
    running collection walks was written by that collection, not an earlier one. *)
Theorem F_current base s0 s e m L n a' :
  Inv true base s0 -> WInv s0 -> FInv s0 -> reach true true s0 s -> In e (ents s) ->
  gc s = Some m -> ew e = PList 0 L -> m <= L -> wd s (ec e) (ea e) = WFwd n a' ->
  fw s (ec e) (ea e) = gcn s.
Proof.
  intros I0 W0 F0 R Hin Hg Hw HL Hf. apply (finv_reach base s0 s I0 W0 F0 R e Hin).
  destruct (P2_reach base s0 s e I0 W0 R Hin) as [A|P]; [|exact P].
  exfalso. unfold at_object in A. rewrite Hf in A. exact (hdr_fwd _ _ _ A).
Qed.
