(** * What the invariant gives, with the route and PR 278 ([route] = [keep] = true). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant.

(** Non-vacuity: a state with only list entries, each valid and counted, no clear in
    progress and the floor at its base, satisfies the invariant. *)
Lemma inv_init route base s :
  (forall e, In e (ents s) -> valid s e /\ is_list (ew e) = true) ->
  (forall c, live s c = true -> cnt s c = cntin c (gen s c) (ents s)) ->
  stk s = [] -> floor s = base -> gc s = None -> (forall c, tosp s c = false) ->
  Inv route base s.
Proof.
  intros Hv Hc Hs Hf Hg Ht. split.
  - intros e Hin. exact (proj1 (Hv e Hin)).
  - exact Hc.
  - intros e d Hin Hd. destruct (Hv e Hin) as [_ Hl]. destruct (ew e); simpl in *; discriminate.
  - intros _. rewrite Hs, Hf. split; reflexivity.
  - intros m Hm. congruence.
  - intros c Hc'. rewrite Ht in Hc'. discriminate.
Qed.

(** P1, for every use of an entry: the serial clear's read and CAS (es.c:56, :68), a
    grain's read and CAS (es.c:278, :289), copySuspect's read (hhc.c:1202): the entry is in
    the state, so its chunk is live, in the generation it was made in. *)
Theorem P1_reach base s0 s e :
  Inv true base s0 -> reach true true s0 s -> In e (ents s) -> valid s e.
Proof.
  intros I0 R Hin. apply (i_valid _ _ _ (inv_reach true true base s0 s eq_refl eq_refl I0 R)).
  exact Hin.
Qed.

(** The counts are exact: a live chunk's count is the number of entries into it. *)
Theorem count_exact base s0 s c :
  Inv true base s0 -> reach true true s0 s -> live s c = true ->
  cnt s c = cntin c (gen s c) (ents s).
Proof.
  intros I0 R Hl. apply (i_count _ _ _ (inv_reach true true base s0 s eq_refl eq_refl I0 R)).
  exact Hl.
Qed.

(** No uncount below zero: every uncount (es.c:70, :291, hhc.c:1207, :1215) is through an
    entry, and the entry's chunk counts it, so [assert(old > 0)] (es.h:25) holds and the
    release build never wraps. *)
Theorem no_underflow route base s e :
  Inv route base s -> In e (ents s) -> 1 <= cnt s (ec e).
Proof.
  intros I Hin. destruct (i_valid _ _ _ I e Hin) as [Hl Hg].
  rewrite (i_count _ _ _ I _ Hl). unfold cntin.
  assert (Hf : In e (filter (into (ec e) (gen s (ec e))) (ents s))).
  { apply filter_In. split; [exact Hin|]. apply into_true. split; [reflexivity|exact (eq_sym Hg)]. }
  destruct (filter (into (ec e) (gen s (ec e))) (ents s)); [destruct Hf|simpl; lia].
Qed.

(** No entry points into a chunk whose count is zero. *)
Lemma zero_count_no_entry route base s c :
  Inv route base s -> live s c = true -> cnt s c = 0 -> forall e, In e (ents s) -> ec e <> c.
Proof.
  intros I Hl H0 e Hin Hec. pose proof (no_underflow route base s e I Hin). rewrite Hec in H.
  lia.
Qed.

(** The window, with the route: an entry out of the lists for a clear at depth d (in the
    clear set, in a grain, in an output) points into a chunk shallower than T's floor, so no
    collection of T (which claims depths >= the floor, hhc.c:256) has it in its scope. *)
Theorem window_out_of_scope base s e d m :
  Inv true base s -> In e (ents s) -> fdepth (ew e) = Some d -> gc s = Some m ->
  cd s (ec e) < m.
Proof.
  intros I Hin Hd Hm. pose proof (window_floor true base s e d I eq_refl Hin Hd).
  pose proof (i_gc _ _ _ I m Hm). lia.
Qed.

(** Every free by T's collection sees a zero count and no entry (chunk.c:189), given the
    premise of the step (no list entry into the chunk: the pass and assumption S). *)
Theorem lgc_free_zero base s c m :
  Inv true base s -> gc s = Some m -> live s c = true -> m <= cd s c ->
  (forall e, In e (ents s) -> ec e = c -> is_list (ew e) = false) ->
  cnt s c = 0 /\ forall e, In e (ents s) -> ec e <> c.
Proof.
  intros I Hm Hl Hcd Hlist.
  assert (Hno : forall e, In e (ents s) -> ec e <> c).
  { intros e Hin Hec. specialize (Hlist e Hin Hec).
    destruct (fdepth (ew e)) as [d|] eqn:Hd.
    - pose proof (window_out_of_scope base s e d m I Hin Hd Hm) as Hw. rewrite Hec in Hw. lia.
    - destruct (ew e); simpl in Hd, Hlist; discriminate. }
  split; [|exact Hno].
  rewrite (i_count _ _ _ I c Hl). apply cntin_none. intros e Hin. apply into_false.
  intros [Hec _]. exact (Hno e Hin Hec).
Qed.

(** A concurrent collection with PR 278's rule frees only chunks no entry points into, even
    while a parallel clear is in progress at the same depth. *)
Theorem cc_free_no_entry base s c :
  Inv true base s -> live s c = true -> cnt s c = 0 -> forall e, In e (ents s) -> ec e <> c.
Proof. intros I. exact (zero_count_no_entry true base s c I). Qed.

(** The floor: while a parallel clear at depth d is in progress the floor is at least
    d+1 (for every nested one); popping a clear sets the floor back to the value its push
    read (last in, first out); with no clear in progress the floor is at its base. *)
Theorem floor_nested base s f :
  Inv true base s -> In f (stk s) -> S (fd f) <= floor s.
Proof.
  intros I Hf. destruct (i_floor _ _ _ I eq_refl) as [Hfl Hok]. rewrite Hfl.
  exact (tv_ge_frames base (stk s) Hok f Hf).
Qed.

Lemma cons_neq {A} (x : A) l : x :: l <> l.
Proof. intros H. apply (f_equal (@length A)) in H. simpl in H. lia. Qed.

Lemma cons2_neq {A} (x y : A) l : x :: y :: l <> l.
Proof. intros H. apply (f_equal (@length A)) in H. simpl in H. lia. Qed.

Theorem floor_lifo keep base s s' f r :
  Inv true base s -> stk s = f :: r -> step true keep s s' -> stk s' = r ->
  floor s = Nat.max (fold f) (S (fd f)) /\ floor s' = fold f /\ fold f = tv base r.
Proof.
  intros I Hs St Hs'. destruct (i_floor _ _ _ I eq_refl) as [Hfl Hok]. rewrite Hs in Hfl, Hok.
  destruct Hok as [Hf Hr].
  destruct St; unfold alloc_st, add_st, promote_st, clear_st, drop_st, push_st, take_st,
    commit_st, pop_st, gcbegin_st, move_st, free_st, gcend_st, allocobj_st, hdr_st, copy_st,
    set_wd, set_ents, set_cnt in *; simpl in Hs' |- *;
    rewrite ?Hs in Hs'.
  all: try (exfalso; exact (cons_neq _ _ Hs')).
  - exfalso. exact (cons2_neq _ _ _ Hs').
  - rewrite Hs in H. injection H as <- <-. simpl. split; [exact Hfl|]. split; [reflexivity|exact Hf].
Qed.

Theorem floor_restored base s :
  Inv true base s -> stk s = [] -> floor s = base.
Proof.
  intros I Hs. destruct (i_floor _ _ _ I eq_refl) as [Hfl _]. rewrite Hfl, Hs. reflexivity.
Qed.
