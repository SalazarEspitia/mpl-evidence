(** * P2: the word under an entry is its object's header (with the route and PR 278).

    Model.v has one word per object: its header, or the forwarding pointer a local
    collection of T wrote over it ([SGcCopy]).  Here: the invariant on words ([WInv]), that
    every step keeps it given the invariant of Invariant.v ([winv_step]), and what it
    gives.

    The one place where an entry may be at a forwarding pointer is by design: between the
    collection's copy of an object and its suspects pass (hhc.c:677-693), an entry of a
    list that pass walks is at the pointer the running collection wrote, and copySuspect
    follows it (hhc.c:1202-1208).  [pend] is that case, with what copySuspect relies on.
    Everywhere else, and always for an entry out of the lists (a clear set, a grain, an
    output), the entry is at its object's header.

    Why, in one line: a collection copies only objects of chunks in its scope
    ([SGcCopy]: m <= depth), and an entry out of the lists points into a chunk shallower
    than the floor, which is at most m ([window_out_of_scope]).  For list entries the copy
    has the free premise's other half as its premise (lemma S). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Theorems.

(** An entry the running collection has still to retarget: it is in a list the collection
    walks, its chunk is from-space in scope, and the word under it is a forwarding pointer
    to a slot of a live to-space chunk that holds the object's header (its copy). *)
Definition pend (s : state) (e : entry) : Prop :=
  exists m L n a',
    gc s = Some m /\ ew e = PList 0 L /\ m <= L /\
    tosp s (ec e) = false /\ m <= cd s (ec e) /\
    wd s (ec e) (ea e) = WFwd n a' /\
    live s n = true /\ tosp s n = true /\ hdr (wd s n a') (eo e).

Definition WInv (s : state) : Prop :=
  forall e, In e (ents s) -> at_object s e \/ pend s e.

(** ** Words *)

Lemma updw_eq f c a w : updw f c a w c a = w.
Proof. unfold updw. rewrite !Nat.eqb_refl. reflexivity. Qed.

Lemma updw_neq f c a w c0 a0 : c0 <> c \/ a0 <> a -> updw f c a w c0 a0 = f c0 a0.
Proof.
  intros H. unfold updw.
  destruct (Nat.eqb_spec c0 c) as [E1|E1]; destruct (Nat.eqb_spec a0 a) as [E2|E2]; simpl;
    try reflexivity.
  exfalso. destruct H as [H|H]; [exact (H E1)|exact (H E2)].
Qed.

Lemma hdr_inj w o o' : hdr w o -> hdr w o' -> o = o'.
Proof. intros [b [p H]] [b' [p' H']]. rewrite H in H'. injection H' as E _ _. exact E. Qed.

Lemma hdr_fwd n a o : ~ hdr (WFwd n a) o.
Proof. intros [b [p H]]. discriminate. Qed.

Lemma hdr_none o : ~ hdr WNone o.
Proof. intros [b [p H]]. discriminate. Qed.

Lemma hdr_obj o b p : hdr (WObj o b p) o.
Proof. exists b, p. reflexivity. Qed.

(** A change of the words that keeps every header a header of the same object and every
    forwarding pointer as it is. *)
Definition wpres (f g : nat -> nat -> word) : Prop :=
  forall c a, (forall o, hdr (f c a) o -> hdr (g c a) o) /\
              (forall n a', f c a = WFwd n a' -> g c a = WFwd n a').

Lemma wpres_refl f : wpres f f.
Proof. intros c a. split; auto. Qed.

(** A header gets other bits (a mark, a pin, an unpin). *)
Lemma wpres_upd_hdr f c a o w' : hdr (f c a) o -> hdr w' o -> wpres f (updw f c a w').
Proof.
  intros Hh Hw' c0 a0. unfold updw.
  destruct (Nat.eqb_spec c0 c) as [E1|E1]; destruct (Nat.eqb_spec a0 a) as [E2|E2]; simpl;
    try (split; auto; fail).
  subst c0 a0. split.
  - intros o0 H0. rewrite <- (hdr_inj _ _ _ Hh H0). exact Hw'.
  - intros n a' Hf. exfalso. rewrite Hf in Hh. exact (hdr_fwd _ _ _ Hh).
Qed.

(** A free slot gets a word. *)
Lemma wpres_upd_none f c a w' : f c a = WNone -> wpres f (updw f c a w').
Proof.
  intros Hn c0 a0. unfold updw.
  destruct (Nat.eqb_spec c0 c) as [E1|E1]; destruct (Nat.eqb_spec a0 a) as [E2|E2]; simpl;
    try (split; auto; fail).
  subst c0 a0. rewrite Hn. split.
  - intros o0 H0. exfalso. exact (hdr_none _ H0).
  - intros n a' Hf. discriminate.
Qed.

(** A clear's CAS. *)
Lemma wpres_clr f c a : wpres f (updw f c a (clr (f c a))).
Proof.
  intros c0 a0. unfold updw.
  destruct (Nat.eqb_spec c0 c) as [E1|E1]; destruct (Nat.eqb_spec a0 a) as [E2|E2]; simpl;
    try (split; auto; fail).
  subst c0 a0. destruct (f c a) as [|o b p|n0 a1]; simpl; split; auto.
  - intros o0 [b0 [p0 H]]. injection H as -> _ ->. apply hdr_obj.
  - intros n a' H. discriminate.
Qed.

(** The copy's two writes leave every other header and every forwarding pointer alone. *)
Lemma copy_keep_hdr f c a n a' w1 w2 c0 a0 o0 :
  hdr (f c0 a0) o0 -> f n a' = WNone -> c0 <> c \/ a0 <> a ->
  hdr (updw (updw f n a' w1) c a w2 c0 a0) o0.
Proof.
  intros Hh Hn Hne. rewrite updw_neq by exact Hne. unfold updw.
  destruct (Nat.eqb_spec c0 n) as [E1|E1]; destruct (Nat.eqb_spec a0 a') as [E2|E2]; simpl;
    try exact Hh.
  exfalso. subst c0 a0. rewrite Hn in Hh. exact (hdr_none _ Hh).
Qed.

Lemma copy_keep_fwd f c a n a' w1 w2 c0 a0 n0 a1 o b p :
  f c0 a0 = WFwd n0 a1 -> f n a' = WNone -> f c a = WObj o b p ->
  updw (updw f n a' w1) c a w2 c0 a0 = WFwd n0 a1.
Proof.
  intros Hf Hn Hc. unfold updw.
  destruct (Nat.eqb_spec c0 c) as [E1|E1]; destruct (Nat.eqb_spec a0 a) as [E2|E2]; simpl;
    destruct (Nat.eqb_spec c0 n) as [E3|E3]; destruct (Nat.eqb_spec a0 a') as [E4|E4]; simpl;
    try exact Hf; exfalso; subst; congruence.
Qed.

(** ** Entries *)

(** With no collection of T in progress, or for an entry that is not in a list of T, the
    entry is at its object. *)
Lemma not_pend_at s e :
  at_object s e \/ pend s e -> (gc s = None \/ forall L, ew e <> PList 0 L) -> at_object s e.
Proof.
  intros [A|P] H; [exact A|]. exfalso.
  destruct P as (m & L & n & a' & Hg & Hw & _). destruct H as [H|H].
  - congruence.
  - exact (H L Hw).
Qed.

Lemma out_not_list e d : fdepth (ew e) = Some d -> forall L, ew e <> PList 0 L.
Proof. intros Hd L Hw. rewrite Hw in Hd. discriminate. Qed.

(** A step that changes none of the collection, the chunks' to-space mark, depth and
    liveness, and changes the words as [wpres] allows, keeps an entry's case. *)
Lemma keep_fields s s' e :
  gc s' = gc s -> (forall c, tosp s' c = tosp s c) -> (forall c, cd s' c = cd s c) ->
  (forall c, live s' c = live s c) -> wpres (wd s) (wd s') ->
  at_object s e \/ pend s e -> at_object s' e \/ pend s' e.
Proof.
  intros Hg Ht Hc Hl Wp [A|P].
  - left. exact (proj1 (Wp _ _) _ A).
  - right. destruct P as (m & L & n & a' & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9).
    exists m, L, n, a'. rewrite Hg, !Ht, Hc, Hl.
    repeat (split; [assumption|]). split; [exact (proj2 (Wp _ _) _ _ P6)|].
    repeat (split; [assumption|]). exact (proj1 (Wp _ _) _ P9).
Qed.

Lemma take_place_same d y :
  ec (take_place d y) = ec y /\ ea (take_place d y) = ea y /\ eo (take_place d y) = eo y.
Proof.
  unfold take_place. destruct (ew y) as [[|k] L|z|z w|z u|k L]; auto. destruct (L =? d); auto.
Qed.

Lemma commit_place_same d y :
  ec (commit_place d y) = ec y /\ ea (commit_place d y) = ea y /\ eo (commit_place d y) = eo y.
Proof.
  unfold commit_place. destruct (ew y) as [k L|z|z w|z u|k L]; auto. destruct (z =? d); auto.
Qed.

(** ** Preservation *)

Ltac keep W := apply (keep_fields _ _ _ eq_refl); try (intros; reflexivity); try apply wpres_refl;
               try apply W.

Lemma winv_step route keep base s s' :
  route = true -> Inv route base s -> WInv s -> step route keep s s' -> WInv s'.
Proof.
  intros Hr I W Hs. subst route. pose proof (i_valid _ _ _ I) as IV.
  destruct Hs; intros x Hin.
  - (* SAlloc: the block was free, so no entry and no copy is in it *)
    assert (Hx : ec x <> n). { intros E. destruct (IV x Hin) as [Hl _]. congruence. }
    destruct (W x Hin) as [A|P].
    + left. unfold at_object, alloc_st. simpl. rewrite (proj2 (Nat.eqb_neq _ _) Hx). exact A.
    + right. destruct P as (m & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9).
      assert (Hn : n0 <> n) by congruence.
      exists m, L, n0, a0. unfold alloc_st. simpl.
      rewrite !updb_neq, !updn_neq by assumption.
      rewrite (proj2 (Nat.eqb_neq _ _) Hx), (proj2 (Nat.eqb_neq _ _) Hn).
      repeat (split; [assumption|]). assumption.
  - (* SAdd *)
    simpl in Hin. destruct Hin as [<-|Hin].
    + left. unfold at_object, add_st. simpl. rewrite updw_eq. apply hdr_obj.
    + apply (keep_fields s); try (intros; reflexivity); [|exact (W x Hin)].
      apply (wpres_upd_hdr _ _ _ o); [rewrite H0; apply hdr_obj|apply hdr_obj].
  - (* SPromote: no collection in progress *)
    left. exact (not_pend_at s x (W x Hin) (or_introl H)).
  - (* SMoveList *)
    simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
      apply (not_pend_at s e (W e He)).
      destruct H1 as [H1|H1]; [right|left; exact H1].
      intros L0 Hw. rewrite H0 in Hw. injection Hw as E _. exact (H1 E).
    + keep W. rewrite H. apply in_mid. right. exact Hin.
  - (* SClearList *)
    simpl in Hin.
    apply (keep_fields s); try (intros; reflexivity); [apply wpres_clr|].
    apply W. rewrite H. apply in_mid. right. exact Hin.
  - (* SPush *)
    keep W. exact Hin.
  - (* STake: no collection in progress *)
    simpl in Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    pose proof (not_pend_at s y (W y Hy) (or_introl H1)) as A.
    destruct (take_place_same d y) as (E1 & E2 & E3).
    left. change (hdr (wd s (ec (take_place d y)) (ea (take_place d y))) (eo (take_place d y))).
    rewrite E1, E2, E3. exact A.
  - (* SGrainRead *)
    simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
      apply (not_pend_at s e (W e He)). right. intros L0 Hw. rewrite H0 in Hw. discriminate.
    + keep W. rewrite H. apply in_mid. right. exact Hin.
  - (* SGrainClear *)
    simpl in Hin.
    apply (keep_fields s); try (intros; reflexivity); [apply wpres_clr|].
    apply W. rewrite H. apply in_mid. right. exact Hin.
  - (* SGrainOut *)
    simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
      apply (not_pend_at s e (W e He)). right. intros L0 Hw. rewrite H0 in Hw. discriminate.
    + keep W. rewrite H. apply in_mid. right. exact Hin.
  - (* SCommit: no collection in progress *)
    simpl in Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    pose proof (not_pend_at s y (W y Hy) (or_introl H0)) as A.
    destruct (commit_place_same (fd f) y) as (E1 & E2 & E3).
    left. change (hdr (wd s (ec (commit_place (fd f) y)) (ea (commit_place (fd f) y)))
                      (eo (commit_place (fd f) y))).
    rewrite E1, E2, E3. exact A.
  - (* SPop *)
    keep W. exact Hin.
  - (* SGcBegin: no collection was in progress *)
    left. exact (not_pend_at s x (W x Hin) (or_introl H)).
  - (* SGcMove: the entry goes where the pointer under it leads, to the object's copy *)
    simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + assert (He : In e (ents s)) by (rewrite H0; apply in_mid; left; reflexivity).
      destruct (W e He) as [A|P].
      * exfalso. unfold at_object in A. rewrite H7 in A. exact (hdr_fwd _ _ _ A).
      * destruct P as (m0 & L0 & n0 & a0 & _ & _ & _ & _ & _ & P6 & _ & _ & P9).
        rewrite H7 in P6. injection P6 as <- <-. left. exact P9.
    + keep W. rewrite H0. apply in_mid. right. exact Hin.
  - (* SGcDrop *)
    simpl in Hin. keep W. rewrite H0. apply in_mid. right. exact Hin.
  - (* SGcFree: a from-space chunk; a copy is in to-space *)
    destruct (W x Hin) as [A|P]; [left; exact A|right].
    destruct P as (m0 & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9).
    assert (Hn : n0 <> c) by congruence.
    exists m0, L, n0, a0. unfold free_st. simpl. rewrite updb_neq by exact Hn.
    repeat (split; [assumption|]). assumption.
  - (* SGcEnd: the pass has visited every entry of the walked lists, so none is pending;
       the to-space lists become T's lists, at the same addresses *)
    simpl in Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (end_place_same y) as (E1 & _ & E3 & E4 & _).
    left. change (hdr (wd s (ec (end_place y)) (ea (end_place y))) (eo (end_place y))).
    rewrite E1, E3, E4.
    destruct (W y Hy) as [A|P]; [exact A|exfalso].
    destruct P as (m0 & L & n0 & a0 & P1 & P2 & P3 & _).
    rewrite H in P1. injection P1 as <-. specialize (H0 y L Hy P2). lia.
  - (* SCcFree: not a to-space chunk *)
    destruct (W x Hin) as [A|P]; [left; exact A|right].
    destruct P as (m0 & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9).
    assert (Hn : n0 <> c) by congruence.
    exists m0, L, n0, a0. unfold free_st. simpl. rewrite updb_neq by exact Hn.
    repeat (split; [assumption|]). assumption.
  - (* SAllocObj *)
    apply (keep_fields s); try (intros; reflexivity); [|exact (W x Hin)].
    apply wpres_upd_none. exact H0.
  - (* SHdr *)
    apply (keep_fields s); try (intros; reflexivity); [|exact (W x Hin)].
    apply (wpres_upd_hdr _ _ _ o); [rewrite H0; apply hdr_obj|apply hdr_obj].
  - (* SGcCopy: the route's case *)
    assert (Hcn : n <> c) by congruence.
    change (In x (ents s)) in Hin.
    destruct (W x Hin) as [A|P].
    + destruct (Nat.eq_dec (ec x) c) as [Ec|Ec]; [destruct (Nat.eq_dec (ea x) a) as [Ea|Ea]|].
      * (* an entry at the object that is copied *)
        assert (Eo : o = eo x).
        { unfold at_object in A. rewrite Ec, Ea, H3 in A. exact (hdr_inj _ _ _ (hdr_obj o b p) A). }
        destruct (fdepth (ew x)) as [d|] eqn:Hd.
        -- (* out of the lists: its chunk is not in the collection's scope *)
           exfalso. pose proof (window_out_of_scope base s x d m I Hin Hd H) as Hw.
           rewrite Ec in Hw. lia.
        -- (* in a list: one this collection walks (the premise) *)
           destruct (ew x) as [k L|z|z w0|z u|k L] eqn:Ew; try discriminate.
           ++ destruct (H7 x Hin Ec Ea k L Ew) as [-> HL].
              right. exists m, L, n, a'. unfold copy_st, set_wd. simpl.
              rewrite Ec, Ea, updw_eq, (updw_neq _ c a _ n a' (or_introl Hcn)), updw_eq.
              repeat (split; [assumption|]). split; [reflexivity|].
              repeat (split; [assumption|]). rewrite Eo. apply hdr_obj.
           ++ (* in a to-space list: none in the copy phase (the last premise) *)
              exfalso. exact (H10 x Hin Ec Ea k L Ew).
      * left. apply copy_keep_hdr; [exact A|exact H6|right; exact Ea].
      * left. apply copy_keep_hdr; [exact A|exact H6|left; exact Ec].
    + right. destruct P as (m0 & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9).
      assert (Hn : n0 <> c) by congruence.
      exists m0, L, n0, a0. unfold copy_st, set_wd. simpl.
      repeat (split; [assumption|]).
      split; [exact (copy_keep_fwd _ _ _ _ _ _ _ _ _ _ _ _ _ _ P6 H6 H3)|].
      repeat (split; [assumption|]).
      apply copy_keep_hdr; [exact P9|exact H6|left; exact Hn].
  - (* SGcPass *)
    keep W. exact Hin.
  - (* SGcKeep: an entry at a header goes to the to-space list, at the same address *)
    simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H1; apply in_mid; left; reflexivity).
      destruct (W e He) as [A|P]; [exact A|exfalso].
      destruct P as (m0 & L0 & n0 & a0 & _ & _ & _ & _ & _ & P6 & _).
      exact (H4 n0 a0 P6).
    + keep W. rewrite H1. apply in_mid. right. exact Hin.
  - (* SGrainRetry *)
    simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
      apply (not_pend_at s e (W e He)). right. intros L0 Hw. rewrite H0 in Hw. discriminate.
    + keep W. rewrite H. apply in_mid. right. exact Hin.
Qed.

Lemma winv_reach base s0 s :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> Inv true base s /\ WInv s.
Proof.
  intros I0 W0 R. induction R as [|s s' R IH Hs]; [split; assumption|].
  destruct IH as [I W]. split.
  - exact (inv_step true true base s s' eq_refl eq_refl I Hs).
  - exact (winv_step true true base s s' eq_refl I W Hs).
Qed.

(** Non-vacuity: a state in which every entry is at its object satisfies the invariant. *)
Lemma winv_init s : (forall e, In e (ents s) -> at_object s e) -> WInv s.
Proof. intros H e Hin. left. exact (H e Hin). Qed.

(** ** The theorems.  [Inv true base s0] and [WInv s0] are the start; [reach true true] is
    main with the route and PR 278. *)

(** P2, in full: every entry is at the header of the object it was made for, or it is an
    entry of a list the running collection of T walks, at the forwarding pointer that
    leads to that object's copy in to-space. *)
Theorem P2_reach base s0 s e :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> In e (ents s) ->
  at_object s e \/ pend s e.
Proof. intros I0 W0 R. exact (proj2 (winv_reach base s0 s I0 W0 R) e). Qed.

(** P2 in the window: an entry out of the lists (in a clear set, held by a grain, in an
    output) is at its object's header, also while T collects (at depths below the clear's).
    So a grain's header read (es.c:278), its "not ready" test (es.c:279-285) and its CAS
    (es.c:289) are on the header of the entry's object. *)
Theorem P2_window base s0 s e d :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> In e (ents s) ->
  fdepth (ew e) = Some d -> at_object s e.
Proof.
  intros I0 W0 R Hin Hd.
  exact (not_pend_at s e (P2_reach base s0 s e I0 W0 R Hin) (or_intror (out_not_list e d Hd))).
Qed.

(** P2 with no collection of T in progress: every entry, in every list. *)
Theorem P2_idle base s0 s e :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> In e (ents s) -> gc s = None ->
  at_object s e.
Proof.
  intros I0 W0 R Hin Hg.
  exact (not_pend_at s e (P2_reach base s0 s e I0 W0 R Hin) (or_introl Hg)).
Qed.

(** P2 for the serial clear and the list moves (es.c:56-77, [SClearList], [SMoveList]): an
    entry another thread has in its list, or one T has while it is not collecting. *)
Theorem P2_list base s0 s e k L :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> In e (ents s) ->
  ew e = PList k L -> (k <> 0 \/ gc s = None) -> at_object s e.
Proof.
  intros I0 W0 R Hin Hw Hk.
  apply (not_pend_at s e (P2_reach base s0 s e I0 W0 R Hin)).
  destruct Hk as [Hk|Hk]; [right|left; exact Hk].
  intros L0 Hw0. rewrite Hw in Hw0. injection Hw0 as E _. exact (Hk E).
Qed.

(** P2 for the lists of T that its collection does not walk (depths above its scope). *)
Theorem P2_unwalked base s0 s e L m :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> In e (ents s) ->
  ew e = PList 0 L -> gc s = Some m -> L < m -> at_object s e.
Proof.
  intros I0 W0 R Hin Hw Hg HL.
  destruct (P2_reach base s0 s e I0 W0 R Hin) as [A|P]; [exact A|exfalso].
  destruct P as (m0 & L0 & n & a' & P1 & P2 & P3 & _).
  rewrite Hw in P2. injection P2 as <-. rewrite Hg in P1. injection P1 as <-. lia.
Qed.

(** No CAS of bit 30 on a forwarding pointer: every successful clear, a grain's
    ([SGrainClear]) or the serial one ([SClearList]), finds its object's header and leaves
    that header with the suspect bit off and the pin as it was. *)
Theorem clear_on_header base s0 s l1 e l2 :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> ents s = l1 ++ e :: l2 ->
  ((exists d w, ew e = PHeld d w) \/ (exists k L, ew e = PList k L /\ (k <> 0 \/ gc s = None))) ->
  exists b p, wd s (ec e) (ea e) = WObj (eo e) b p /\
              wd (clear_st s (l1 ++ l2) e) (ec e) (ea e) = WObj (eo e) false p.
Proof.
  intros I0 W0 R He Hc.
  assert (Hin : In e (ents s)) by (rewrite He; apply in_mid; left; reflexivity).
  assert (A : at_object s e).
  { destruct Hc as [[d [w Hd]]|[k [L [Hw Hk]]]].
    - apply (P2_window base s0 s e d I0 W0 R Hin). rewrite Hd. reflexivity.
    - exact (P2_list base s0 s e k L I0 W0 R Hin Hw Hk). }
  destruct A as [b [p A]]. exists b, p. split; [exact A|].
  unfold clear_st, set_wd. simpl. rewrite updw_eq, A. reflexivity.
Qed.

(** F: the forwarding pointer copySuspect follows (hhc.c:1202-1204).  When an entry of a
    list the running collection walks is at a forwarding pointer, the entry's chunk is
    from-space in the collection's scope and the pointer leads to a slot of a live to-space
    chunk that holds the header of the entry's object.  These are [SGcMove]'s premises: the
    step is enabled at every forwarding pointer the pass meets, and it never follows a
    pointer an earlier collection wrote into a chunk that has since been freed or reused. *)
Theorem F_copySuspect base s0 s e m L n a' :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> In e (ents s) ->
  gc s = Some m -> ew e = PList 0 L -> m <= L -> wd s (ec e) (ea e) = WFwd n a' ->
  tosp s (ec e) = false /\ m <= cd s (ec e) /\ live s n = true /\ tosp s n = true /\
  hdr (wd s n a') (eo e).
Proof.
  intros I0 W0 R Hin Hg Hw HL Hf.
  destruct (P2_reach base s0 s e I0 W0 R Hin) as [A|P].
  - exfalso. unfold at_object in A. rewrite Hf in A. exact (hdr_fwd _ _ _ A).
  - destruct P as (m0 & L0 & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9).
    rewrite Hg in P1. injection P1 as <-. rewrite Hf in P6. injection P6 as <- <-.
    repeat (split; [assumption|]). assumption.
Qed.

(** So copySuspect's forwarded branch can always be taken as the C takes it, with no test
    but "the word is a forwarding pointer": in the suspects pass, the step is enabled. *)
Theorem copySuspect_follows base s0 s l1 e l2 m L n a' :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> ents s = l1 ++ e :: l2 ->
  gc s = Some m -> gp s = true -> ew e = PList 0 L -> m <= L ->
  wd s (ec e) (ea e) = WFwd n a' ->
  step true true s (move_st s (l1 ++ mkE (eo e) n (gen s n) (PTo 0 L) a' :: l2) n (ec e)).
Proof.
  intros I0 W0 R He Hg Hp Hw HL Hf.
  assert (Hin : In e (ents s)) by (rewrite He; apply in_mid; left; reflexivity).
  destruct (F_copySuspect base s0 s e m L n a' I0 W0 R Hin Hg Hw HL Hf) as (F1 & F2 & F3 & F4 & _).
  exact (SGcMove true true s l1 e l2 m n L a' Hg He Hw HL F1 F2 F3 F4 Hf Hp).
Qed.

(** The end of the suspects pass ([SGcEnd]'s premise): once no entry is left in a list the
    collection walks, every entry is at its object's header.  So no entry of a list the
    collection walked, now in its to-space lists, nor of any other list, is at a forwarding
    pointer when the collection ends.  This was a premise of [SGcEnd] (a reading of
    hhc.c:677-693); with the phases it follows. *)
Theorem pass_over base s0 s m :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> gc s = Some m ->
  (forall e L, In e (ents s) -> ew e = PList 0 L -> L < m) ->
  forall e, In e (ents s) -> at_object s e.
Proof.
  intros I0 W0 R Hg Hno e Hin.
  destruct (P2_reach base s0 s e I0 W0 R Hin) as [A|P]; [exact A|exfalso].
  destruct P as (m0 & L & n & a' & P1 & P2 & P3 & _).
  rewrite Hg in P1. injection P1 as <-. specialize (Hno e L Hin P2). lia.
Qed.

(** The entries copySuspect has visited and stored in the to-space lists are at their
    objects' headers: the copy's, or the original's if it was kept. *)
Theorem P2_tospace base s0 s e k L :
  Inv true base s0 -> WInv s0 -> reach true true s0 s -> In e (ents s) -> ew e = PTo k L ->
  at_object s e.
Proof.
  intros I0 W0 R Hin Hw.
  apply (not_pend_at s e (P2_reach base s0 s e I0 W0 R Hin)). right.
  intros L0 Hw0. rewrite Hw in Hw0. discriminate.
Qed.

(** The collection copies no object under an entry that is out of the lists: such an entry
    points into a chunk that is not in the collection's scope.  So the premise of [SGcCopy]
    needs to speak of list entries only. *)
Theorem copy_not_in_window base s0 s e m :
  Inv true base s0 -> reach true true s0 s -> In e (ents s) -> gc s = Some m ->
  m <= cd s (ec e) -> fdepth (ew e) = None.
Proof.
  intros I0 R Hin Hg Hcd. destruct (fdepth (ew e)) as [d|] eqn:Hd; [exfalso|reflexivity].
  pose proof (window_out_of_scope base s e d m
                (inv_reach true true base s0 s eq_refl eq_refl I0 R) Hin Hd Hg). lia.
Qed.
