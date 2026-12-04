(** * P2: the word under an entry is its object's header (with the route, PR 278 and
    ownership), against every thread's collections.

    Model.v has one word per object: its header, or the forwarding pointer a local
    collection of some thread wrote over it ([SGcCopy]).  Here: the invariant on words
    ([WInv]), that every step keeps it given the invariant of Invariant.v ([winv_step]), and
    what it gives.

    The one place where an entry may be at a forwarding pointer is by design: between a
    collection's copy of an object and its suspects pass (hhc.c:677-693), an entry of a list
    that pass walks (the collecting thread's own) is at the pointer the running collection
    wrote, and copySuspect follows it (hhc.c:1202-1208).  [pendt s t e] is that case for
    thread [t]'s collection, with what copySuspect relies on, and (a ghost) the collection's
    number in the pointer's mark ([fw]).  Everywhere else, and always for an entry out of
    the lists (a clear set, a grain, an output, of any thread), the entry is at its
    object's header.

    Why, in one line: a collection copies only objects of chunks of its own chain in its
    scope ([SGcCopy]: [co c = t], m <= depth), and an entry out of the lists for a clear of
    thread k points into a chunk of k's chain shallower than k's floor
    ([window_out_of_scope], Theorems.v): not the collecting thread's chain if k is another
    thread, below its scope if not.  For list entries the copy has the free premise's other half as
    its premise (lemma S). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Theorems.

(** An entry thread [t]'s running collection has still to retarget: it is in a list the
    collection walks ([t]'s, at a depth >= m), its chunk is a from-space chunk of [t]'s chain
    in scope, and the word under it is a forwarding pointer to a slot of a live to-space
    chunk of [t] that holds the object's header (its copy); that pointer was written by this
    collection of [t] (the ghost mark [fw]: [t] and its collection number). *)
Definition pendt (s : state) (t : nat) (e : entry) : Prop :=
  exists m L n a',
    gc (thr s t) = Some m /\ ew e = PList t L /\ m <= L /\
    co s (ec e) = t /\ tosp s (ec e) = false /\ m <= cd s (ec e) /\
    wd s (ec e) (ea e) = WFwd n a' /\
    live s n = true /\ tosp s n = true /\ co s n = t /\ hdr (wd s n a') (eo e) /\
    fw s (ec e) (ea e) = (t, gcn (thr s t)).

Definition pend (s : state) (e : entry) : Prop := exists t, pendt s t e.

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

Lemma updf_eq f c a v : updf f c a v c a = v.
Proof. unfold updf. rewrite !Nat.eqb_refl. reflexivity. Qed.

Lemma updf_neq f c a v c0 a0 : c0 <> c \/ a0 <> a -> updf f c a v c0 a0 = f c0 a0.
Proof.
  intros H. unfold updf.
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

(** An entry that is not in a list of a thread that is collecting is at its object. *)
Lemma not_pend_at s e :
  at_object s e \/ pend s e -> (forall t L, ew e = PList t L -> gc (thr s t) = None) ->
  at_object s e.
Proof.
  intros [A|P] H; [exact A|]. exfalso.
  destruct P as (t & m & L & n & a' & Hg & Hw & _). rewrite (H t L Hw) in Hg. discriminate.
Qed.

Lemma out_not_list e k d : fwin (ew e) = Some (k, d) -> forall t L, ew e <> PList t L.
Proof. intros Hd t L Hw. rewrite Hw in Hd. discriminate. Qed.

(** A step that changes no collection in progress, no chunk's to-space mark, depth,
    liveness or owner, no pointer's mark, and changes the words as [wpres] allows, keeps an
    entry's case. *)
Lemma keep_fields s s' e :
  (forall c, tosp s' c = tosp s c) -> (forall c, cd s' c = cd s c) ->
  (forall c, live s' c = live s c) -> (forall c, co s' c = co s c) -> fw s' = fw s ->
  wpres (wd s) (wd s') ->
  (forall t m, gc (thr s t) = Some m -> gc (thr s' t) = Some m /\ gcn (thr s' t) = gcn (thr s t)) ->
  at_object s e \/ pend s e -> at_object s' e \/ pend s' e.
Proof.
  intros Ht Hc Hl Ho Hf Wp Hg [A|P].
  - left. exact (proj1 (Wp _ _) _ A).
  - right. destruct P as (t & m & L & n & a' & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9 & P10 & P11 & P12).
    destruct (Hg t m P1) as [G1 G2].
    exists t, m, L, n, a'.
    split; [exact G1|]. split; [exact P2|]. split; [exact P3|]. split; [rewrite Ho; exact P4|].
    split; [rewrite Ht; exact P5|]. split; [rewrite Hc; exact P6|].
    split; [exact (proj2 (Wp _ _) _ _ P7)|].
    split; [rewrite Hl; exact P8|]. split; [rewrite Ht; exact P9|]. split; [rewrite Ho; exact P10|].
    split; [exact (proj1 (Wp _ _) _ P11)|]. rewrite Hf, G2. exact P12.
Qed.

(** The collections in progress after a step that changes no thread record, or one thread's
    record in a way that keeps its collection and its number. *)
Lemma gc_keep_same s s' :
  thr s' = thr s ->
  forall t m, gc (thr s t) = Some m -> gc (thr s' t) = Some m /\ gcn (thr s' t) = gcn (thr s t).
Proof. intros E t m Hm. rewrite E. split; [exact Hm|reflexivity]. Qed.

Lemma gc_keep_set s s' t v :
  thr s' = updt (thr s) t v ->
  (forall m, gc (thr s t) = Some m -> gc v = Some m /\ gcn v = gcn (thr s t)) ->
  forall u m, gc (thr s u) = Some m -> gc (thr s' u) = Some m /\ gcn (thr s' u) = gcn (thr s u).
Proof.
  intros E H u m Hm. rewrite E. destruct (Nat.eq_dec u t) as [->|Hne].
  - rewrite updt_eq. exact (H m Hm).
  - rewrite updt_neq by exact Hne. split; [exact Hm|reflexivity].
Qed.

Lemma take_place_same t d y :
  ec (take_place t d y) = ec y /\ ea (take_place t d y) = ea y /\ eo (take_place t d y) = eo y.
Proof.
  unfold take_place. destruct (ew y) as [k L|k z|k z w|k z u|k L]; auto.
  destruct ((k =? t) && (L =? d)); auto.
Qed.

Lemma commit_place_same t d y :
  ec (commit_place t d y) = ec y /\ ea (commit_place t d y) = ea y /\ eo (commit_place t d y) = eo y.
Proof.
  unfold commit_place. destruct (ew y) as [k L|k z|k z w|k z u|k L]; auto.
  destruct ((k =? t) && (z =? d)); auto.
Qed.

Lemma join_place_same x p y :
  ec (join_place x p y) = ec y /\ ea (join_place x p y) = ea y /\ eo (join_place x p y) = eo y.
Proof.
  unfold join_place. destruct (ew y) as [k L|k z|k z w|k z u|k L]; auto.
  destruct (k =? x); auto.
Qed.

(** A renaming of places, as at a take or a commit: an entry's case carries over if the
    renaming keeps its address and object and leaves alone every list entry of a thread
    that is collecting. *)
Lemma winv_map s s' (f : entry -> entry) :
  WInv s -> ents s' = map f (ents s) ->
  live s' = live s -> cd s' = cd s -> co s' = co s -> tosp s' = tosp s -> thr s' = thr s ->
  wd s' = wd s -> fw s' = fw s ->
  (forall y, ec (f y) = ec y /\ ea (f y) = ea y /\ eo (f y) = eo y) ->
  (forall y t L m, ew y = PList t L -> gc (thr s t) = Some m -> f y = y) ->
  WInv s'.
Proof.
  intros W He Hl Hc Ho Ht Hth Hw Hf K Hk x Hin. rewrite He in Hin.
  apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
  destruct (W y Hy) as [A|P].
  - left. destruct (K y) as (E1 & E2 & E3). unfold at_object. rewrite Hw, E1, E2, E3. exact A.
  - right. destruct P as (t & m & L & n & a' & P1 & P2 & P).
    rewrite (Hk y t L m P2 P1). exists t, m, L, n, a'. rewrite Hl, Hc, Ho, Ht, Hth, Hw, Hf.
    split; [exact P1|split; [exact P2|exact P]].
Qed.

(** ** Preservation *)

Ltac conjs := repeat match goal with |- _ /\ _ => split end.

Ltac keep s W := apply (keep_fields s);
  [intros; reflexivity|intros; reflexivity|intros; reflexivity|intros; reflexivity|reflexivity
  |apply wpres_refl|exact (gc_keep_same _ _ eq_refl)|apply W].
(** For a step that changes one thread record: one of a thread that is not collecting
    ([keepn]), or the phase of a collecting thread ([keepp]). *)
Ltac keepn s W := apply (keep_fields s);
  [intros; reflexivity|intros; reflexivity|intros; reflexivity|intros; reflexivity|reflexivity
  |apply wpres_refl|eapply gc_keep_set; [reflexivity|intros m0 Hm0; congruence]|apply W].
Ltac keepp s W := apply (keep_fields s);
  [intros; reflexivity|intros; reflexivity|intros; reflexivity|intros; reflexivity|reflexivity
  |apply wpres_refl|eapply gc_keep_set; [reflexivity|intros m0 Hm0; split; [exact Hm0|reflexivity]]
  |apply W].
(** For a step that changes only the words, as [wpres] allows. *)
Ltac keepw s := apply (keep_fields s);
  [intros; reflexivity|intros; reflexivity|intros; reflexivity|intros; reflexivity|reflexivity
  | |exact (gc_keep_same _ _ eq_refl)| ].

Lemma winv_step route keep own s s' :
  route = true -> own = true -> Inv route s -> WInv s -> step route keep own s s' -> WInv s'.
Proof.
  intros Hr Ho I W Hs. subst route own. pose proof (i_valid _ _ I) as IV.
  destruct Hs.
  - (* SAlloc: the block was free, so no entry and no copy is in it *)
    intros x Hin.
    assert (Hx : ec x <> n). { intros E. destruct (IV x Hin) as [Hl _]. congruence. }
    destruct (W x Hin) as [A|P].
    + left. unfold at_object, alloc_st. simpl. rewrite (proj2 (Nat.eqb_neq _ _) Hx). exact A.
    + right. destruct P as (t0 & m & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9 & P10 & P11 & P12).
      assert (Hn : n0 <> n) by congruence.
      exists t0, m, L, n0, a0. unfold alloc_st. simpl.
      rewrite !updb_neq, !updn_neq by assumption.
      rewrite (proj2 (Nat.eqb_neq _ _) Hx), (proj2 (Nat.eqb_neq _ _) Hn).
      repeat (split; [assumption|]). assumption.
  - (* SAdd *)
    intros x Hin. simpl in Hin. destruct Hin as [<-|Hin].
    + left. unfold at_object, add_st. simpl. rewrite updw_eq. apply hdr_obj.
    + keepw s; [|exact (W x Hin)].
      apply (wpres_upd_hdr _ _ _ o); [rewrite H0; apply hdr_obj|apply hdr_obj].
  - (* SPromote: not during the owner's collection, so no entry pending into the chunk *)
    intros x Hin. destruct (W x Hin) as [A|P]; [left; exact A|right].
    destruct P as (t0 & m & L & n & a' & P1 & P2 & P3 & P4 & P5 & P6 & P).
    assert (Hx : ec x <> c). { intros E. rewrite <- E, P4 in H. congruence. }
    exists t0, m, L, n, a'. unfold promote_st. simpl. rewrite updn_neq by exact Hx.
    repeat (split; [assumption|]). exact P.
  - (* SMoveList: not while the list's thread collects *)
    intros x Hin. simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
      apply (not_pend_at s e (W e He)).
      intros t0 L0 Hw. rewrite H0 in Hw. injection Hw as <- _. exact H1.
    + keep s W. rewrite H. apply in_mid. right. exact Hin.
  - (* SClearList *)
    intros x Hin. simpl in Hin.
    keepw s; [apply wpres_clr|].
    apply W. rewrite H. apply in_mid. right. exact Hin.
  - (* SPush *)
    intros x Hin. keepn s W. exact Hin.
  - (* STake: the taken list's thread is not collecting *)
    eapply (winv_map s _ (take_place t d) W); try reflexivity.
    + intros y. exact (take_place_same t d y).
    + intros y t0 L m Hw Hm. unfold take_place. rewrite Hw.
      destruct (Nat.eqb_spec t0 t) as [E|E]; [subst t0; congruence|reflexivity].
  - (* SGrainRead *)
    intros x Hin. simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
      apply (not_pend_at s e (W e He)). intros t0 L0 Hw. rewrite H0 in Hw. discriminate.
    + keep s W. rewrite H. apply in_mid. right. exact Hin.
  - (* SGrainClear *)
    intros x Hin. simpl in Hin.
    keepw s; [apply wpres_clr|].
    apply W. rewrite H. apply in_mid. right. exact Hin.
  - (* SGrainOut *)
    intros x Hin. simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
      apply (not_pend_at s e (W e He)). intros t0 L0 Hw. rewrite H0 in Hw. discriminate.
    + keep s W. rewrite H. apply in_mid. right. exact Hin.
  - (* SCommit: outputs are not list entries *)
    eapply (winv_map s _ (commit_place t (fd f)) W); try reflexivity.
    + intros y. exact (commit_place_same t (fd f) y).
    + intros y t0 L m Hw Hm. unfold commit_place. rewrite Hw. reflexivity.
  - (* SPop *)
    intros x Hin. keepn s W. exact Hin.
  - (* SGcBegin: t was not collecting *)
    intros x Hin. keepn s W. exact Hin.
  - (* SGcMove: the entry goes where the pointer under it leads, to the object's copy *)
    intros x Hin. simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + assert (He : In e (ents s)) by (rewrite H0; apply in_mid; left; reflexivity).
      destruct (W e He) as [A|P].
      * exfalso. unfold at_object in A. rewrite H7 in A. exact (hdr_fwd _ _ _ A).
      * destruct P as (t0 & m0 & L0 & n0 & a0 & _ & _ & _ & _ & _ & _ & P7 & _ & _ & _ & P11 & _).
        rewrite H7 in P7. injection P7 as <- <-. left. exact P11.
    + keep s W. rewrite H0. apply in_mid. right. exact Hin.
  - (* SGcDrop *)
    intros x Hin. simpl in Hin. keep s W. rewrite H0. apply in_mid. right. exact Hin.
  - (* SGcFree: a from-space chunk; a copy is in to-space *)
    intros x Hin. destruct (W x Hin) as [A|P]; [left; exact A|right].
    destruct P as (t0 & m0 & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9 & P).
    assert (Hn : n0 <> c) by congruence.
    exists t0, m0, L, n0, a0. unfold free_st. simpl. rewrite updb_neq by exact Hn.
    repeat (split; [assumption|]). exact P.
  - (* SGcEnd: the pass has visited every entry of t's walked lists, so none of t's is
       pending; t's to-space lists become its lists, at the same addresses; other
       threads' pending entries are untouched (their chunks are not t's) *)
    intros x Hin. simpl in Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (end_place_same t y) as (E1 & _ & E3 & E4 & _).
    destruct (W y Hy) as [A|P].
    + left. unfold at_object. change (hdr (wd s (ec (end_place t y)) (ea (end_place t y)))
                                        (eo (end_place t y))).
      rewrite E1, E3, E4. exact A.
    + destruct P as (t0 & m0 & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9 & P10 & P11 & P12).
      destruct (Nat.eq_dec t0 t) as [->|Hne].
      * exfalso. rewrite H in P1. injection P1 as <-. specialize (H0 y L Hy P2). lia.
      * right. assert (Ey : end_place t y = y).
        { unfold end_place. rewrite P2. reflexivity. }
        rewrite Ey. exists t0, m0, L, n0, a0. unfold gcend_st. simpl.
        rewrite updt_neq by exact Hne. rewrite P4, P5, P10, P9.
        destruct (Nat.eqb_spec t0 t) as [E|_]; [contradiction|].
        conjs; try assumption; reflexivity.
  - (* SCcFree: not a to-space chunk *)
    intros x Hin. destruct (W x Hin) as [A|P]; [left; exact A|right].
    destruct P as (t0 & m0 & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9 & P).
    assert (Hn : n0 <> c) by congruence.
    exists t0, m0, L, n0, a0. unfold free_st. simpl. rewrite updb_neq by exact Hn.
    repeat (split; [assumption|]). exact P.
  - (* SFork *)
    intros x Hin. keepn s W. exact Hin.
  - (* SUnfork *)
    intros x Hin. keepn s W. exact Hin.
  - (* SSteal: the new thread's slot was idle *)
    intros x0 Hin. destruct (i_idle _ _ I x H0) as [_ Hgx].
    keepn s W. exact Hin.
  - (* SJoin: neither thread is collecting, so no entry is pending on either *)
    intros y0 Hin. simpl in Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (join_place_same x p y) as (E1 & E2 & E3).
    destruct (W y Hy) as [A|P].
    + left. unfold at_object. change (hdr (wd s (ec (join_place x p y)) (ea (join_place x p y)))
                                        (eo (join_place x p y))).
      rewrite E1, E2, E3. exact A.
    + destruct P as (t0 & m0 & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9 & P10 & P11 & P12).
      assert (Hx : t0 <> x) by (intros ->; congruence).
      assert (Hp : t0 <> p) by (intros ->; congruence).
      right. assert (Ey : join_place x p y = y).
      { unfold join_place. rewrite P2. destruct (Nat.eqb_spec t0 x); [contradiction|reflexivity]. }
      rewrite Ey. exists t0, m0, L, n0, a0. unfold join_st. simpl.
      rewrite !updt_neq by assumption. rewrite P4, P10.
      destruct (Nat.eqb_spec t0 x) as [E|_]; [contradiction|].
      conjs; try assumption; reflexivity.
  - (* SAllocObj *)
    intros x Hin.
    keepw s; [apply wpres_upd_none; exact H0|exact (W x Hin)].
  - (* SHdr *)
    intros x Hin.
    keepw s; [|exact (W x Hin)].
    apply (wpres_upd_hdr _ _ _ o); [rewrite H0; apply hdr_obj|apply hdr_obj].
  - (* SGcCopy: the case of the merge.  An entry at the copied object out of the lists
       would point into a chunk of t's chain in t's scope: [window_out_of_scope] says no
       clear set, grain or output of any thread does *)
    intros x Hin. assert (Hcn : n <> c) by congruence.
    change (In x (ents s)) in Hin.
    destruct (W x Hin) as [A|P].
    + destruct (Nat.eq_dec (ec x) c) as [Ec|Ec]; [destruct (Nat.eq_dec (ea x) a) as [Ea|Ea]|].
      * (* an entry at the object that is copied *)
        assert (Eo : o = eo x).
        { unfold at_object in A. rewrite Ec, Ea, H3 in A. exact (hdr_inj _ _ _ (hdr_obj o b p) A). }
        destruct (fwin (ew x)) as [[k d]|] eqn:Hd.
        -- (* out of the lists: its chunk is not in t's collection's scope *)
           exfalso. apply (window_out_of_scope s x k d t m I Hin Hd H).
           rewrite Ec. split; [exact (H11 eq_refl)|exact H2].
        -- (* in a list: one this collection walks (the premise) *)
           destruct (ew x) as [k L|k z|k z w0|k z u|k L] eqn:Ew; try discriminate.
           ++ destruct (H7 x Hin Ec Ea k L Ew) as [Ek HL]. subst k.
              right. exists t, m, L, n, a'. unfold copy_st, set_wd. simpl.
              rewrite Ec, Ea, updw_eq, (updw_neq _ c a _ n a' (or_introl Hcn)), updw_eq, updf_eq.
              split; [exact H|]. split; [exact Ew|]. split; [exact HL|].
              split; [exact (H11 eq_refl)|]. split; [exact H1|]. split; [exact H2|].
              split; [reflexivity|]. split; [exact H4|]. split; [exact H5|]. split; [exact H12|].
              split; [rewrite Eo; apply hdr_obj|reflexivity].
           ++ (* in a to-space list: excluded by the premise *)
              exfalso. exact (H10 x Hin Ec Ea k L Ew).
      * left. apply copy_keep_hdr; [exact A|exact H6|right; exact Ea].
      * left. apply copy_keep_hdr; [exact A|exact H6|left; exact Ec].
    + right. destruct P as (t0 & m0 & L & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9 & P10 & P11 & P12).
      assert (Hn : n0 <> c) by congruence.
      assert (Nx : ec x <> c \/ ea x <> a).
      { destruct (Nat.eq_dec (ec x) c) as [Ec|Ec]; [|left; exact Ec].
        destruct (Nat.eq_dec (ea x) a) as [Ea|Ea]; [|right; exact Ea].
        rewrite Ec, Ea, H3 in P7. discriminate. }
      exists t0, m0, L, n0, a0. unfold copy_st, set_wd. simpl.
      repeat (split; [assumption|]).
      split; [exact (copy_keep_fwd _ _ _ _ _ _ _ _ _ _ _ _ _ _ P7 H6 H3)|].
      repeat (split; [assumption|]).
      split; [apply copy_keep_hdr; [exact P11|exact H6|left; exact Hn]|].
      rewrite updf_neq by exact Nx. exact P12.
  - (* SGcPass: t's phase only *)
    intros x Hin. keepp s W. exact Hin.
  - (* SGcKeep: an entry at a header goes to the to-space list, at the same address *)
    intros x Hin. simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H1; apply in_mid; left; reflexivity).
      destruct (W e He) as [A|P]; [exact A|exfalso].
      destruct P as (t0 & m0 & L0 & n0 & a0 & _ & _ & _ & _ & _ & _ & P7 & _).
      exact (H4 n0 a0 P7).
    + keep s W. rewrite H1. apply in_mid. right. exact Hin.
  - (* SGrainRetry *)
    intros x Hin. simpl in Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + left. assert (He : In e (ents s)) by (rewrite H; apply in_mid; left; reflexivity).
      apply (not_pend_at s e (W e He)). intros t0 L0 Hw. rewrite H0 in Hw. discriminate.
    + keep s W. rewrite H. apply in_mid. right. exact Hin.
Qed.

Lemma winv_reach s0 s :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> Inv true s /\ WInv s.
Proof.
  intros I0 W0 R. induction R as [|s s' R IH Hs]; [split; assumption|].
  destruct IH as [I W]. split.
  - exact (inv_step true true true s s' eq_refl eq_refl eq_refl I Hs).
  - exact (winv_step true true true s s' eq_refl eq_refl I W Hs).
Qed.

(** Non-vacuity: a state in which every entry is at its object satisfies the invariant. *)
Lemma winv_init s : (forall e, In e (ents s) -> at_object s e) -> WInv s.
Proof. intros H e Hin. left. exact (H e Hin). Qed.

(** ** The theorems.  [Inv true s0] and [WInv s0] are the start; [reach true true true] is
    main with the route, PR 278 and ownership; every thread clears and collects. *)

(** P2, in full: every entry is at the header of the object it was made for, or it is an
    entry of a list some thread's running collection walks, at the forwarding pointer that
    collection wrote, which leads to that object's copy in the thread's to-space. *)
Theorem P2_reach s0 s e :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> In e (ents s) ->
  at_object s e \/ pend s e.
Proof. intros I0 W0 R. exact (proj2 (winv_reach s0 s I0 W0 R) e). Qed.

(** P2 in the window: an entry out of the lists for any thread's clear (in a clear set,
    held by a grain, in an output) is at its object's header, also while that thread and
    every other thread collect.  So a grain's header read (es.c:278), its "not ready" test
    (es.c:279-285) and its CAS (es.c:289) are on the header of the entry's object. *)
Theorem P2_window s0 s e k d :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> In e (ents s) ->
  fwin (ew e) = Some (k, d) -> at_object s e.
Proof.
  intros I0 W0 R Hin Hd.
  apply (not_pend_at s e (P2_reach s0 s e I0 W0 R Hin)).
  intros t L Hw. exfalso. exact (out_not_list e k d Hd t L Hw).
Qed.

(** P2 with no collection in progress: every entry, in every list. *)
Theorem P2_idle s0 s e :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> In e (ents s) ->
  (forall t, gc (thr s t) = None) -> at_object s e.
Proof.
  intros I0 W0 R Hin Hg.
  apply (not_pend_at s e (P2_reach s0 s e I0 W0 R Hin)). intros t L _. exact (Hg t).
Qed.

(** P2 for the serial clear and the list moves (es.c:56-77, [SClearList], [SMoveList]): an
    entry of a list whose thread is not collecting. *)
Theorem P2_list s0 s e k L :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> In e (ents s) ->
  ew e = PList k L -> gc (thr s k) = None -> at_object s e.
Proof.
  intros I0 W0 R Hin Hw Hk.
  apply (not_pend_at s e (P2_reach s0 s e I0 W0 R Hin)).
  intros t L0 Hw0. rewrite Hw in Hw0. injection Hw0 as <- _. exact Hk.
Qed.

(** P2 for the lists of a collecting thread that its collection does not walk (depths
    above its scope). *)
Theorem P2_unwalked s0 s e t L m :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> In e (ents s) ->
  ew e = PList t L -> gc (thr s t) = Some m -> L < m -> at_object s e.
Proof.
  intros I0 W0 R Hin Hw Hg HL.
  destruct (P2_reach s0 s e I0 W0 R Hin) as [A|P]; [exact A|exfalso].
  destruct P as (t0 & m0 & L0 & n & a' & P1 & P2 & P3 & _).
  rewrite Hw in P2. injection P2 as <- <-. rewrite Hg in P1. injection P1 as <-. lia.
Qed.

(** No CAS of bit 30 on a forwarding pointer: every successful clear, a grain's
    ([SGrainClear]) or the serial one ([SClearList]), of any thread, finds its object's
    header and leaves that header with the suspect bit off and the pin as it was. *)
Theorem clear_on_header s0 s l1 e l2 :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> ents s = l1 ++ e :: l2 ->
  ((exists k d w, ew e = PHeld k d w) \/ (exists k L, ew e = PList k L /\ gc (thr s k) = None)) ->
  exists b p, wd s (ec e) (ea e) = WObj (eo e) b p /\
              wd (clear_st s (l1 ++ l2) e) (ec e) (ea e) = WObj (eo e) false p.
Proof.
  intros I0 W0 R He Hc.
  assert (Hin : In e (ents s)) by (rewrite He; apply in_mid; left; reflexivity).
  assert (A : at_object s e).
  { destruct Hc as [[k [d [w Hd]]]|[k [L [Hw Hk]]]].
    - apply (P2_window s0 s e k d I0 W0 R Hin). rewrite Hd. reflexivity.
    - exact (P2_list s0 s e k L I0 W0 R Hin Hw Hk). }
  destruct A as [b [p A]]. exists b, p. split; [exact A|].
  unfold clear_st, set_wd. simpl. rewrite updw_eq, A. reflexivity.
Qed.

(** F: the forwarding pointer copySuspect follows (hhc.c:1202-1204).  When an entry of a
    list thread [t]'s running collection walks is at a forwarding pointer, the entry's chunk
    is a from-space chunk of [t]'s chain in the collection's scope and the pointer leads to
    a slot of a live to-space chunk of [t] that holds the header of the entry's object.
    These are [SGcMove]'s premises (and two more facts, the owners): the step is enabled at
    every forwarding pointer the pass meets, and it never follows a pointer another
    collection wrote into a chunk that has since been freed or reused. *)
Theorem F_copySuspect s0 s e t m L n a' :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> In e (ents s) ->
  gc (thr s t) = Some m -> ew e = PList t L -> m <= L -> wd s (ec e) (ea e) = WFwd n a' ->
  tosp s (ec e) = false /\ m <= cd s (ec e) /\ live s n = true /\ tosp s n = true /\
  hdr (wd s n a') (eo e) /\ co s (ec e) = t /\ co s n = t.
Proof.
  intros I0 W0 R Hin Hg Hw HL Hf.
  destruct (P2_reach s0 s e I0 W0 R Hin) as [A|P].
  - exfalso. unfold at_object in A. rewrite Hf in A. exact (hdr_fwd _ _ _ A).
  - destruct P as (t0 & m0 & L0 & n0 & a0 & P1 & P2 & P3 & P4 & P5 & P6 & P7 & P8 & P9 & P10 & P11 & _).
    rewrite Hw in P2. injection P2 as <- <-.
    rewrite Hg in P1. injection P1 as <-. rewrite Hf in P7. injection P7 as <- <-.
    repeat (split; [assumption|]). assumption.
Qed.

(** So copySuspect's forwarded branch can always be taken as the C takes it, with no test
    but "the word is a forwarding pointer": in the suspects pass, the step is enabled. *)
Theorem copySuspect_follows s0 s l1 e l2 t m L n a' :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> ents s = l1 ++ e :: l2 ->
  gc (thr s t) = Some m -> gp (thr s t) = true -> ew e = PList t L -> m <= L ->
  wd s (ec e) (ea e) = WFwd n a' ->
  step true true true s (move_st s (l1 ++ mkE (eo e) n (gen s n) (PTo t L) a' :: l2) n (ec e)).
Proof.
  intros I0 W0 R He Hg Hp Hw HL Hf.
  assert (Hin : In e (ents s)) by (rewrite He; apply in_mid; left; reflexivity).
  destruct (F_copySuspect s0 s e t m L n a' I0 W0 R Hin Hg Hw HL Hf) as (F1 & F2 & F3 & F4 & _).
  exact (SGcMove true true true s t l1 e l2 m n L a' Hg He Hw HL F1 F2 F3 F4 Hf Hp).
Qed.

(** The end of [t]'s suspects pass ([SGcEnd]'s premise): once no entry is left in a list
    [t]'s collection walks, every entry is at its object's header, except entries pending
    on another thread's running collection (in that thread's own walked lists).  So no
    entry [t]'s collection walked, now in its to-space lists, nor of any list of [t], nor
    out of the lists, is at a forwarding pointer when [t]'s collection ends.  This was a
    premise of [SGcEnd] in the first one-thread version; with the phases it follows. *)
Theorem pass_over s0 s t m :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> gc (thr s t) = Some m ->
  (forall e L, In e (ents s) -> ew e = PList t L -> L < m) ->
  forall e, In e (ents s) -> at_object s e \/ exists u, u <> t /\ pendt s u e.
Proof.
  intros I0 W0 R Hg Hno e Hin.
  destruct (P2_reach s0 s e I0 W0 R Hin) as [A|[u P]]; [left; exact A|right].
  exists u. split; [|exact P]. intros ->.
  destruct P as (m0 & L & n & a' & P1 & P2 & P3 & _).
  rewrite Hg in P1. injection P1 as <-. specialize (Hno e L Hin P2). lia.
Qed.

(** The entries copySuspect has visited and stored in a to-space list (of any thread) are
    at their objects' headers: the copy's, or the original's if it was kept. *)
Theorem P2_tospace s0 s e k L :
  Inv true s0 -> WInv s0 -> reach true true true s0 s -> In e (ents s) -> ew e = PTo k L ->
  at_object s e.
Proof.
  intros I0 W0 R Hin Hw.
  apply (not_pend_at s e (P2_reach s0 s e I0 W0 R Hin)).
  intros t L0 Hw0. rewrite Hw in Hw0. discriminate.
Qed.

(** No thread's collection copies an object under an entry that is out of the lists: such
    an entry points into a chunk that is not in any collection's from-space (a chunk of the
    collecting thread's chain at a depth in its scope).  So the premise of [SGcCopy] needs
    to speak of list entries only. *)
Theorem copy_not_in_window s0 s e t m :
  Inv true s0 -> reach true true true s0 s -> In e (ents s) -> gc (thr s t) = Some m ->
  co s (ec e) = t -> m <= cd s (ec e) -> fwin (ew e) = None.
Proof.
  intros I0 R Hin Hg Hco Hcd. destruct (fwin (ew e)) as [[k d]|] eqn:Hd; [exfalso|reflexivity].
  apply (window_out_of_scope s e k d t m
           (inv_reach true true true s0 s eq_refl eq_refl eq_refl I0 R) Hin Hd Hg).
  split; assumption.
Qed.
