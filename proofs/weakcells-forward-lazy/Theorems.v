(** * The theorems: P2 with its forwarding case, lemma S, invariant F, and the two facts
    (C4, D1) as theorems of the model.  Every theorem holds for any restriction [wbok] of the
    write barrier's entangled branch that keeps its unpin depth at most the source's depth
    ([wb_sound]); [wb_bounded] is one ([wb_bounded_sound]).  For [wb_code], the code's rule,
    see Runs.v. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve.

Section Theorems.
Variable wbok : state -> nat -> nat -> Prop.
Hypothesis Hwb : wb_sound wbok.

(** ** P2: an entry, when used, refers to the right object *)

(** Every entry outside a taken clear set, whose chunk is not freed, is at the header of the
    object it was made for, and that address is the only one that holds the object: it is
    the object's live copy.  This covers every use: [clear_suspect]'s read and CAS, the
    entangled add's [mark_suspect] (A1(c)), [copySuspect]'s read, and the clear's re-store
    after a failed CAS (the proof's "second door", 8.4 case 4). *)
Theorem P2_entry s l e :
  reachable wbok s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin /\
              (forall a2 p2, wd s a2 = WObj (eo e) p2 -> a2 = ea e).
Proof.
  intros Hr Hin Hk Hd. pose proof (inv_reachable wbok s Hwb Hr) as HI.
  destruct (i_ents s HI l e Hin) as [_ [_ [H|[[H _]|[pin [Hw _]]]]]]; [contradiction | contradiction |].
  exists pin. split; auto. intros a2 p2 H2. exact (i_uniq s HI a2 (ea e) (eo e) p2 pin H2 Hw).
Qed.

(** In a taken clear set's input, an entry is at its object's header or at a forwarding
    pointer; [clear_suspect_par_safe] drops it there ([entanglement-suspects.c:532-540]) and
    never follows it. *)
Theorem P2_clear_set s l e :
  reachable wbok s -> In (l, e) (ents s) -> lk l = KCS -> cst (chunk_of s (ea e)) <> Dead ->
  (exists pin, wd s (ea e) = WObj (eo e) pin) \/ (exists a' g, wd s (ea e) = WFwd a' g).
Proof.
  intros Hr Hin Hk Hd. pose proof (inv_reachable wbok s Hwb Hr) as HI.
  destruct (i_ents s HI l e Hin) as [_ [_ [H|[[_ H]|[pin [Hw _]]]]]]; [contradiction | right; auto | left; eauto].
Qed.

(** The entangled add's second half ([mark_suspect], [entanglement-suspects.c:226]) lands on
    the header of the object it pinned (A1(c), for the read barrier). *)
Theorem A1c_entangled_add s t L e :
  reachable wbok s -> In (mkloc KHeldE t L, e) (ents s) -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin.
Proof.
  intros Hr Hin Hd. destruct (P2_entry s _ e Hr Hin ltac:(discriminate) Hd) as [pin [H _]]. eauto.
Qed.

(** ** Lemma S: the scope of a collection *)

(** When a local collection forwards an object, every entry for that address is in a list
    the collection's suspects pass walks (in the collecting thread's chain, at the object's
    depth), or in the input of a taken clear set. *)
Theorem lemma_S s T m cp up a l e :
  reachable wbok s -> collect_pre s T m cp up -> In a cp -> In (l, e) (ents s) -> ea e = a ->
  lk l = KCS \/
  (lk l = KList /\ lt l = T /\ lL l = cdep (chunk_of s a) /\ walkedb T m l = true).
Proof.
  intros Hr Hpre Ha Hin Hea. pose proof (inv_reachable wbok s Hwb Hr) as HI.
  destruct (collect_entry_at_copy s T m cp up HI (pre_weak _ _ _ _ _ Hpre) a l e Ha Hin Hea) as [H|[Hw [Ht HL]]]; auto.
  right. repeat split; auto.
  unfold walkedb in Hw. rewrite !andb_true_iff in Hw. destruct Hw as [[Hk _] _].
  apply kind_eqb_true; auto.
Qed.

(** ** Invariant F, and P2 for [copySuspect]'s forwarding case (F1) *)

(** When [copySuspect] meets a forwarding pointer, the running collection wrote it
    ([g = gc s]); the scope test passes (so its drop branch, [hierarchical-heap-collection.c:1245-1248], is never taken);
    and the pointer leads to the object's copy in the collection's to-space: a header of the
    same object, unpinned, in a live chunk of the collecting thread, and the only address
    that holds the object after the collection.  So F1 is not reachable. *)
Theorem P2_copySuspect s T m cp up fate l e a' g :
  reachable wbok s -> collect_pre s T m cp up -> In (l, e) (ents s) -> walkedb T m l = true ->
  cst (chunk_of s (ea e)) <> Dead -> cwd s (gc s) cp up (ea e) = WFwd a' g ->
  g = gc s /\ scope_test s T m (chunk_of s (ea e)) = true /\
  wd (collect_post s T m cp up fate) a' = WObj (eo e) None /\
  cst (chunk_of (collect_post s T m cp up fate) a') = Live /\
  cown (chunk_of (collect_post s T m cp up fate) a') = T /\
  (forall a2 p2, wd (collect_post s T m cp up fate) a2 = WObj (eo e) p2 -> a2 = a').
Proof.
  intros Hr Hpre Hin Hw Hd Hf. pose proof (inv_reachable wbok s Hwb Hr) as HI.
  destruct (collect_follow s T m cp up HI (pre_weak _ _ _ _ _ Hpre) l e a' g Hin Hw Hd Hf) as [Hcp [Ea [Eg [Elt EL]]]].
  subst a' g.
  destruct (cp_copyable s T m cp up (pre_weak _ _ _ _ _ Hpre) _ Hcp) as [Hl [Ho [Hm [Hc [o [pin [Hwo Hu]]]]]]].
  assert (Hlk : lk l <> KCS).
  { unfold walkedb in Hw. intro E. rewrite E in Hw. discriminate. }
  destruct (P2_entry s l e Hr Hin Hlk Hd) as [pin' [Hw' _]].
  rewrite Hwo in Hw'. injection Hw' as Eo Ep. subst o pin'.
  assert (Hw2 : wd (collect_post s T m cp up fate) (fresh s + ea e) = WObj (eo e) None).
  { cbn [wd collect_post]. rewrite (cwd_new s T m cp up) by (auto using pre_weak). rewrite Hwo. reflexivity. }
  pose proof (inv_collect s T m cp up fate HI (pre_weak _ _ _ _ _ Hpre)) as HI'.
  split; [reflexivity|]. split.
  { unfold scope_test. rewrite Ho, Nat.eqb_refl. simpl.
    apply andb_true_iff; split; [apply andb_true_iff; split; apply Nat.leb_le; lia|].
    rewrite Hl. reflexivity. }
  split; [exact Hw2|].
  unfold chunk_of at 1 2. cbn [chk ach collect_post].
  rewrite cach_new by auto. rewrite cchk_new by auto.
  split; [reflexivity|]. split; [reflexivity|].
  intros a2 p2 H2. exact (i_uniq _ HI' a2 (fresh s + ea e) (eo e) p2 None H2 Hw2).
Qed.

(** ** The two facts S rests on, as theorems *)

(** C4: a thread's collection never reaches a depth at or above a fork of its own with a
    stolen side, here as: the scope lies strictly below the fork that separates it from any
    other active thread.  From the model's scope rule (claim a level only if the fork there
    has no thread on its other side) and the shape of the paths. *)
Theorem C4 s T m x :
  reachable wbok s -> active s T -> scope_ok s T m -> x <> T -> active s x -> fd s T x < m.
Proof. intros Hr. apply scope_fd. exact (inv_reachable wbok s Hwb Hr). Qed.

(** D1 (as D1'): for a live object of another thread's heap that is concurrent for the
    reader, [lcaHeapDepth(reader, label of its chunk)] is the depth of the fork that
    separates the two threads, and the object lies strictly deeper.  From the chunk labels:
    a chunk keeps the label of the thread that made it, and promotion only moves it to the
    heap of an ancestor on that label's path. *)
Theorem D1 s t c :
  reachable wbok s -> cst (chk s c) <> Dead -> fd s t (cown (chk s c)) < cdep (chk s c) ->
  lca (path s t) (clab (chk s c)) = fd s t (cown (chk s c)).
Proof.
  intros Hr Hd Hlt. apply D1_lca; auto. exact (i_chunk s (inv_reachable wbok s Hwb Hr) c Hd).
Qed.

(** Where upstream issue 270 sits: at a state where the invariant holds, an unpin depth of the
    write barrier's entangled branch that is deeper than the writer ([assign.c:217] with
    [u > currentDepth]) is deeper than the source object too, which is what [wb_sound]
    excludes. *)
Theorem wb270_beyond_source s t a u :
  Inv s -> active s t -> cst (chunk_of s a) = Live ->
  (cown (chunk_of s a) = t \/ cdep (chunk_of s a) <= fd s t (cown (chunk_of s a))) ->
  cur s t < u -> cdep (chunk_of s a) < u.
Proof.
  intros HI Ht Hl Hord Hu.
  destruct (i_chunk s HI (ach s a)) as [_ [_ [Hc _]]]; [unfold chunk_of in Hl; rewrite Hl; discriminate|].
  pose proof (fd_le_cur s t (cown (chunk_of s a))).
  destruct Hord as [E|E]; [unfold chunk_of in *; rewrite E in Hc; lia | lia].
Qed.

End Theorems.

(** The theorems for the bounded write barrier, by name. *)
Corollary P2_entry_bounded s l e :
  reachable wb_bounded s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin /\ (forall a2 p2, wd s a2 = WObj (eo e) p2 -> a2 = ea e).
Proof. apply P2_entry. exact wb_bounded_sound. Qed.

Corollary P2_copySuspect_bounded s T m cp up fate l e a' g :
  reachable wb_bounded s -> collect_pre s T m cp up -> In (l, e) (ents s) -> walkedb T m l = true ->
  cst (chunk_of s (ea e)) <> Dead -> cwd s (gc s) cp up (ea e) = WFwd a' g ->
  g = gc s /\ scope_test s T m (chunk_of s (ea e)) = true /\
  wd (collect_post s T m cp up fate) a' = WObj (eo e) None /\
  cst (chunk_of (collect_post s T m cp up fate) a') = Live /\
  cown (chunk_of (collect_post s T m cp up fate) a') = T /\
  (forall a2 p2, wd (collect_post s T m cp up fate) a2 = WObj (eo e) p2 -> a2 = a').
Proof. apply P2_copySuspect. exact wb_bounded_sound. Qed.

Corollary lemma_S_bounded s T m cp up a l e :
  reachable wb_bounded s -> collect_pre s T m cp up -> In a cp -> In (l, e) (ents s) -> ea e = a ->
  lk l = KCS \/ (lk l = KList /\ lt l = T /\ lL l = cdep (chunk_of s a) /\ walkedb T m l = true).
Proof. apply lemma_S. exact wb_bounded_sound. Qed.
