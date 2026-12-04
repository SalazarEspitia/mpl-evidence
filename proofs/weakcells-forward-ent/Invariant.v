(** * The invariant, and the lemmas about paths, chunks and entries it rests on. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model.

(** ** Paths *)

Lemma lcp_sym p q : lcp p q = lcp q p.
Proof.
  revert q; induction p as [|a p IH]; intros [|b q]; simpl; auto.
  destruct a, b; simpl; rewrite ?IH; reflexivity.
Qed.

Lemma lcp_le_l p q : lcp p q <= length p.
Proof.
  revert q; induction p as [|a p IH]; intros [|b q]; simpl; try lia.
  destruct (Bool.eqb a b); [specialize (IH q); lia | lia].
Qed.

Lemma lcp_self p : lcp p p = length p.
Proof. induction p as [|a p IH]; simpl; auto. destruct a; simpl; rewrite IH; auto. Qed.

Lemma prefix_cons a p q : prefix (a :: p) (a :: q) <-> prefix p q.
Proof.
  split; intros [r Hr]; exists r; [inversion Hr; auto | simpl; congruence].
Qed.

Lemma prefix_app p r : prefix p (p ++ r).
Proof. exists r; reflexivity. Qed.

Lemma prefix_trans a b c : prefix a b -> prefix b c -> prefix a c.
Proof. intros [r1 H1] [r2 H2]; exists (r1 ++ r2); subst; rewrite app_assoc; reflexivity. Qed.

Lemma lcp_notprefix_lt p q : ~ prefix p q -> lcp p q < length p.
Proof.
  revert q; induction p as [|a p IH]; intros q H.
  - exfalso; apply H; exists q; reflexivity.
  - destruct q as [|b q]; simpl; [lia|].
    destruct (Bool.eqb a b) eqn:E; [|lia].
    apply Bool.eqb_prop in E; subst b.
    assert (~ prefix p q) as H' by (intro Hp; apply H, prefix_cons, Hp).
    specialize (IH q H'); lia.
Qed.

Lemma lcp_app_notprefix p q r : ~ prefix p q -> lcp (p ++ r) q = lcp p q.
Proof.
  revert q; induction p as [|a p IH]; intros q H.
  - exfalso; apply H; exists q; reflexivity.
  - destruct q as [|b q]; simpl; [reflexivity|].
    destruct (Bool.eqb a b) eqn:E; [|reflexivity].
    apply Bool.eqb_prop in E; subst b.
    rewrite IH; [reflexivity|]. intro Hp; apply H, prefix_cons, Hp.
Qed.

(** The step that makes D1 a theorem: a label that agrees with the owner's path on the first
    [k] bits gives the same common prefix as the owner, for any path that leaves the owner's
    within those [k] bits. *)
Lemma lcp_firstn k l1 l2 x : firstn k l1 = firstn k l2 -> lcp x l2 < k -> lcp x l1 = lcp x l2.
Proof.
  revert k l1 l2; induction x as [|a x IH]; intros k l1 l2 Hf Hl; [reflexivity|].
  destruct k as [|k]; [lia|].
  destruct l2 as [|b l2].
  - destruct l1 as [|c l1]; [reflexivity|]. discriminate.
  - destruct l1 as [|c l1]; [discriminate|].
    simpl in Hf. inversion Hf; subst c.
    simpl in Hl |- *. destruct (Bool.eqb a b); [|reflexivity].
    f_equal. apply (IH k); auto; lia.
Qed.

Lemma prefix_app_one x p b : prefix x (p ++ [b]) -> prefix x p \/ x = p ++ [b].
Proof.
  intros [r Hr]. induction r as [|c r _] using rev_ind.
  - right. rewrite app_nil_r in Hr. auto.
  - left. rewrite app_assoc in Hr. apply app_inj_tail in Hr as [Hr _]. exists r; auto.
Qed.

Lemma not_prefix_sides p b : ~ prefix (p ++ [b]) (p ++ [negb b]).
Proof.
  intros [r Hr]. rewrite <- app_assoc in Hr. apply app_inv_head in Hr.
  destruct b, r; simpl in Hr; discriminate.
Qed.

Lemma lcp_sides p b : lcp (p ++ [b]) (p ++ [negb b]) = length p.
Proof.
  induction p as [|a p IH]; simpl.
  - destruct b; reflexivity.
  - destruct a; simpl; rewrite IH; reflexivity.
Qed.

Lemma firstn_app_le {A} n (l1 l2 : list A) : n <= length l1 -> firstn n (l1 ++ l2) = firstn n l1.
Proof.
  intros H. rewrite firstn_app. replace (n - length l1) with 0 by lia. simpl. apply app_nil_r.
Qed.

(** ** Threads *)

Lemma path_some s t p : thr s t = Some p -> path s t = p.
Proof. unfold path; intros ->; reflexivity. Qed.

Lemma active_some s t : active s t -> exists p, thr s t = Some p.
Proof. unfold active; destruct (thr s t); [eauto | congruence]. Qed.

Lemma fd_sym s t x : fd s t x = fd s x t.
Proof. unfold fd; rewrite lcp_sym; reflexivity. Qed.

Lemma fd_le_cur s t x : fd s t x <= cur s t.
Proof. unfold fd, cur. pose proof (lcp_le_l (path s t) (path s x)). lia. Qed.

(** ** The invariant *)

(** A chunk that is not dead belongs to an active thread, at a depth between 0 and the
    thread's, and its label agrees with the owner's path above the chunk's depth.  Depth 0
    is the global heap (added on 2026-12-03, Lazy.v; before that the bound was 1, and the
    second clause is kept, now trivial, so that the proofs keep their shape). *)
Definition chunk_ok (s : state) (ch : chunk) : Prop :=
  active s (cown ch) /\ 0 <= cdep ch /\ cdep ch <= cur s (cown ch) /\
  cdep ch <= S (length (clab ch)) /\
  firstn (pred (cdep ch)) (clab ch) = firstn (pred (cdep ch)) (path s (cown ch)).

(** "The fork of [t]'s path at depth [d] has a thread on its other side": some other active
    thread separates from [t] at depth [d].  It is what stops [t]'s collections above depth
    [d] ([scope_ok], Model.v). *)
Definition stolen (s : state) (t d : nat) : Prop :=
  exists x, x <> t /\ active s x /\ fd s t x = d.

(** The depth facts an entry keeps (proof section 8.2, sharpened; generalized on 2026-12-03
    for [make_entangled]'s walk, Walk.v, and again the same day for depth 0 and for objects
    of a third thread's heap, Lazy.v).  With [L] the entry's depth and [dX] the object's,
    one of three cases holds.

    [goodA], the case of Walk.v:
    - the object is in the entry's chain, or it is ancestor data for the entry's thread down
      to [min L dX];
    - an entry shallower than its object ([L < dX]): the object is pinned at most at [L];
    - an entry deeper than its object ([dX < L], which only the walk makes): every fork of
      the entry's thread at depths [dX .. L-1] has a thread on its other side, so that thread
      cannot collect depth [dX];
    - a grain's output is shallower than its object, or the fork at the object's depth has
      a thread on its other side. *)
Definition goodA (s : state) (l : loc) (ch : chunk) (pin : option nat) : Prop :=
  active s (lt l) /\
  (lt l = cown ch \/ Nat.min (lL l) (cdep ch) <= fd s (lt l) (cown ch)) /\
  (lL l < cdep ch -> exists ud, pin = Some ud /\ ud <= lL l) /\
  (forall d, cdep ch <= d -> d < lL l -> stolen s (lt l) d) /\
  (lk l = KOut -> cdep ch <= lL l -> stolen s (lt l) (cdep ch)).

(** [goodB], an object of another thread's heap that is concurrent for the entry's thread
    (deeper than the fork [fd] that separates the two), with an entry that may be deeper
    than that fork: the object is pinned at or below the fork.  Its owner cannot unpin it
    while the two threads are apart, whatever the entry's depth is; the entry's depth is at
    least the unpin depth and at most its thread's depth, which is what the join of the two
    threads needs to bring the entry back to [goodA]. *)
Definition goodB (s : state) (l : loc) (ch : chunk) (pin : option nat) : Prop :=
  active s (lt l) /\
  exists ud, pin = Some ud /\ ud <= fd s (lt l) (cown ch) /\ fd s (lt l) (cown ch) < cdep ch /\
             ud <= lL l /\ lL l <= cur s (lt l).

(** An object of depth 0 (the global heap): nothing is required of its entries.  No local
    collection has depth 0 in its scope after the boot ([scope_ok], Model.v), and the one
    before the boot runs when there is no entry (Lazy.v). *)
Definition good (s : state) (l : loc) (ch : chunk) (pin : option nat) : Prop :=
  cdep ch = 0 \/ goodA s l ch pin \/ goodB s l ch pin.

(** Invariant F, in the form the proof needs: an entry whose chunk is not freed is at the
    header of the object it was made for, except in a taken clear set's input, where it may
    be at a forwarding pointer. *)
Definition entry_ok (s : state) (l : loc) (e : entry) : Prop :=
  cst (chunk_of s (ea e)) = Dead \/
  (lk l = KCS /\ exists a' g, wd s (ea e) = WFwd a' g) \/
  (exists pin, wd s (ea e) = WObj (eo e) pin /\ good s l (chunk_of s (ea e)) pin).

Record Inv (s : state) : Prop := {
  i_pf : forall t x p px, t <> x -> thr s t = Some p -> thr s x = Some px -> ~ prefix p px;
  i_chunk : forall c, cst (chk s c) <> Dead -> chunk_ok s (chk s c);
  i_freshc : forall c, fresh s <= c -> cst (chk s c) = Dead;
  i_word : forall a, wd s a <> WNone -> a < fresh s;
  i_oid : forall a o p, wd s a = WObj o p -> o < fresh s;
  i_uniq : forall a1 a2 o p1 p2, wd s a1 = WObj o p1 -> wd s a2 = WObj o p2 -> a1 = a2;
  i_fwd : forall a a' g, wd s a = WFwd a' g -> g < gc s;
  i_ents : forall l e, In (l, e) (ents s) ->
             ea e < fresh s /\ ach s (ea e) < fresh s /\ entry_ok s l e
}.

Lemma inv_init : Inv s0.
Proof.
  constructor; simpl.
  - intros t x p px Hne Ht Hx.
    destruct (Nat.eqb_spec t 0), (Nat.eqb_spec x 0); subst; congruence.
  - intros c H. contradiction.
  - intros c _. reflexivity.
  - intros a H. contradiction.
  - intros; discriminate.
  - intros; discriminate.
  - intros; discriminate.
  - intros l e [].
Qed.

(** ** Lemmas the preservation proofs share *)

Lemma live_lt_fresh s c : Inv s -> cst (chk s c) <> Dead -> c < fresh s.
Proof.
  intros HI H. destruct (Nat.lt_ge_cases c (fresh s)); auto.
  exfalso; apply H, (i_freshc s HI); auto.
Qed.

Lemma wobj_lt_fresh s a o p : Inv s -> wd s a = WObj o p -> a < fresh s.
Proof. intros HI H. apply (i_word s HI). rewrite H; discriminate. Qed.

(** C4, as the proof uses it: a collection's scope lies strictly below every fork that
    separates its thread from another active thread. *)
Lemma scope_fd s T m x :
  Inv s -> active s T -> scope_ok s T m -> x <> T -> active s x -> fd s T x < m.
Proof.
  intros HI HT [H1 [H2 H3]] Hx Hax.
  assert (fd s T x < cur s T) as Hlt.
  { unfold fd, cur. destruct (active_some s T HT) as [pT ET]. destruct (active_some s x Hax) as [px EX].
    rewrite (path_some _ _ _ ET), (path_some _ _ _ EX).
    pose proof (i_pf s HI T x pT px (not_eq_sym Hx) ET EX) as Hp.
    apply lcp_notprefix_lt in Hp. lia. }
  destruct (Nat.lt_ge_cases (fd s T x) m) as [|Hge]; auto.
  exfalso. apply (H3 (fd s T x) Hge Hlt x Hx Hax). reflexivity.
Qed.

(** A fork with a thread on its other side is above the thread's current depth. *)
Lemma stolen_lt_cur s t d : Inv s -> active s t -> stolen s t d -> d < cur s t.
Proof.
  intros HI HT [x [Hx [Hax E]]]. subst d. unfold fd, cur.
  destruct (active_some s t HT) as [pT ET]. destruct (active_some s x Hax) as [px EX].
  rewrite (path_some _ _ _ ET), (path_some _ _ _ EX).
  pose proof (i_pf s HI t x pT px (not_eq_sym Hx) ET EX) as Hp.
  apply lcp_notprefix_lt in Hp. lia.
Qed.

(** So a collection's scope holds no such fork. *)
Lemma scope_not_stolen s T m d :
  Inv s -> active s T -> scope_ok s T m -> m <= d -> stolen s T d -> False.
Proof.
  intros HI HT Hsc Hm Hst. pose proof (stolen_lt_cur s T d HI HT Hst) as Hlt.
  destruct Hsc as [_ [_ H3]]. destruct Hst as [x [Hx [Hax E]]].
  exact (H3 d Hm Hlt x Hx Hax E).
Qed.

(** D1 (in the form D1', README.md): for an object of another
    thread's heap that is concurrent for the reader (deeper than the fork that separates
    them), [lcaHeapDepth(reader, label)] is the depth of that fork. *)
Lemma D1_lca s t ch :
  chunk_ok s ch -> fd s t (cown ch) < cdep ch ->
  lca (path s t) (clab ch) = fd s t (cown ch).
Proof.
  intros [_ [Hd1 [_ [_ Hlab]]]] Hlt. unfold lca, fd. f_equal.
  apply (lcp_firstn (pred (cdep ch))); auto. unfold fd in Hlt. lia.
Qed.

Lemma good_chunk_eq s l ch ch' pin :
  cown ch' = cown ch -> cdep ch' = cdep ch -> good s l ch pin -> good s l ch' pin.
Proof. intros E1 E2. unfold good, goodA, goodB. rewrite E1, E2. auto. Qed.

Lemma chunk_ok_fields s ch ch' :
  cown ch' = cown ch -> cdep ch' = cdep ch -> clab ch' = clab ch -> chunk_ok s ch -> chunk_ok s ch'.
Proof. intros E1 E2 E3. unfold chunk_ok. rewrite E1, E2, E3. auto. Qed.

(** A lower unpin depth keeps every entry's facts. *)
Lemma good_newpin s l ch pin u : good s l ch pin -> good s l ch (Some (newpin pin u)).
Proof.
  intros [H0|[[H1 [H2 [H3 [H4 H5]]]]|[H1 [ud [E [B1 [B2 [B3 B4]]]]]]]].
  - left; exact H0.
  - right; left. refine (conj H1 (conj H2 (conj _ (conj H4 H5)))).
    intros Hlt. destruct (H3 Hlt) as [ud [-> Hud]].
    exists (Nat.min ud u). simpl. split; [reflexivity|lia].
  - right; right. subst pin. split; [exact H1|]. exists (Nat.min ud u). simpl.
    refine (conj eq_refl (conj _ (conj B2 (conj _ B4)))); lia.
Qed.

(** An unpinned object, or one pinned at or below its depth, has no entry shallower than
    its depth (and is not in the case [goodB]). *)
Lemma good_unpinnable_ge s l ch pin :
  good s l ch pin -> unpinnable pin (cdep ch) -> cdep ch <= lL l.
Proof.
  intros [H0|[[_ [_ [H3 _]]]|[_ [ud [E [B1 [B2 _]]]]]]] Hu.
  - lia.
  - destruct (Nat.lt_ge_cases (lL l) (cdep ch)) as [Hlt|]; [|lia].
    destruct (H3 Hlt) as [ud [-> Hud]]. simpl in Hu. lia.
  - subst pin. simpl in Hu. lia.
Qed.

Lemma entry_ok_rekind s l l' e :
  entry_ok s l e -> lk l <> KCS -> lk l' <> KOut -> lt l' = lt l -> lL l' = lL l ->
  entry_ok s l' e.
Proof.
  intros [H|[[Hk _]|[pin [Hw Hg]]]] Hcs Hout Ht HL; [left; auto | contradiction |].
  right; right; exists pin; split; auto.
  destruct Hg as [H0|[[G1 [G2 [G3 [G4 G5]]]]|GB]].
  - left; exact H0.
  - right; left. unfold goodA. rewrite Ht, HL.
    refine (conj G1 (conj G2 (conj G3 (conj G4 _)))). intros H; contradiction.
  - right; right. unfold goodB in *. rewrite Ht, HL. exact GB.
Qed.

Lemma in_split_cases {A} (x y : A) l1 l2 : In x (l1 ++ y :: l2) -> x = y \/ In x (l1 ++ l2).
Proof.
  intros H. apply in_app_iff in H as [H|[H|H]]; [right; apply in_app_iff; auto | left; auto |
    right; apply in_app_iff; auto].
Qed.

Lemma in_split_keep {A} (x y : A) l1 l2 : In x (l1 ++ l2) -> In x (l1 ++ y :: l2).
Proof. intros H. apply in_app_iff in H as [H|H]; apply in_app_iff; simpl; auto. Qed.

Lemma in_split_mid {A} (y : A) l1 l2 : In y (l1 ++ y :: l2).
Proof. apply in_app_iff; simpl; auto. Qed.

(** A step that changes only the entries keeps the invariant if every new entry is fine. *)
Lemma inv_set_ents s L :
  Inv s ->
  (forall l e, In (l, e) L -> ea e < fresh s /\ ach s (ea e) < fresh s /\ entry_ok s l e) ->
  Inv (set_ents s L).
Proof. intros HI H. destruct HI; constructor; auto. Qed.

(** Replacing one entry by another at the same address. *)
Lemma inv_replace s l1 l2 x y :
  Inv s -> ents s = l1 ++ x :: l2 ->
  (entry_ok s (fst x) (snd x) -> entry_ok s (fst y) (snd y)) -> ea (snd y) = ea (snd x) ->
  Inv (set_ents s (l1 ++ y :: l2)).
Proof.
  intros HI E Hok Hea. apply inv_set_ents; auto.
  intros l e Hin. apply in_split_cases in Hin as [Hin|Hin].
  - destruct y as [ly ey]; simpl in *. inversion Hin; subst.
    destruct x as [lx ex]; simpl in *.
    destruct (i_ents s HI lx ex) as [B1 [B2 B3]]; [rewrite E; apply in_split_mid|].
    rewrite Hea; auto.
  - apply (i_ents s HI). rewrite E. apply in_split_keep; auto.
Qed.
