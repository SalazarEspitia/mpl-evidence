(** * What the invariant gives, with the route, PR 278 and ownership
    ([route] = [keep] = [own] = true), for every thread at once. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Paths.

(** Non-vacuity: a state with only list entries, each valid and counted, no clear and no
    collection in progress on any thread, every floor at its base and every stolen task
    below its fork, satisfies the invariant. *)
Lemma inv_init route s :
  (forall e, In e (ents s) -> valid s e /\ is_list (ew e) = true) ->
  (forall c, live s c = true -> cnt s c = cntin c (gen s c) (ents s)) ->
  (forall t, stk (thr s t) = [] /\ floor (thr s t) = tb (thr s t) /\ gc (thr s t) = None) ->
  (forall c, tosp s c = false) ->
  (forall x p F, act (thr s x) = true -> par (thr s x) = Some (p, F) -> F < td (thr s x)) ->
  PInv s ->
  Inv route s.
Proof.
  intros Hv Hc Hth Ht Hd HP. split; [split|exact HP].
  - intros e Hin. exact (proj1 (Hv e Hin)).
  - exact Hc.
  - intros e t d Hin Hw. destruct (Hv e Hin) as [_ Hl]. destruct (ew e); simpl in *; discriminate.
  - intros _ t. destruct (Hth t) as [Hs [Hf _]]. rewrite Hs, Hf. split; reflexivity.
  - intros t m Hm. destruct (Hth t) as [_ [_ Hg]]. congruence.
  - intros c Hc'. rewrite Ht in Hc'. discriminate.
  - intros t _. destruct (Hth t) as [Hs [_ Hg]]. split; assumption.
  - exact Hd.
Qed.

(** P1, for every use of an entry by any thread: the serial clear's read and CAS (es.c:56,
    :68), a grain's read and CAS (es.c:278, :289), copySuspect's read (hhc.c:1202): the
    entry is in the state, so its chunk is live, in the generation it was made in. *)
Theorem P1_reach s0 s e :
  Inv true s0 -> reach true true true s0 s -> In e (ents s) -> valid s e.
Proof.
  intros I0 R Hin.
  apply (i_valid _ _ (inv_reach true true true s0 s eq_refl eq_refl eq_refl I0 R)). exact Hin.
Qed.

(** The counts are exact: a live chunk's count is the number of entries into it. *)
Theorem count_exact s0 s c :
  Inv true s0 -> reach true true true s0 s -> live s c = true ->
  cnt s c = cntin c (gen s c) (ents s).
Proof.
  intros I0 R Hl.
  apply (i_count _ _ (inv_reach true true true s0 s eq_refl eq_refl eq_refl I0 R)). exact Hl.
Qed.

(** No uncount below zero: every uncount (es.c:70, :291, hhc.c:1207, :1215) is through an
    entry, and the entry's chunk counts it, so [assert(old > 0)] (es.h:25) holds and the
    release build never wraps. *)
Theorem no_underflow route s e :
  Inv route s -> In e (ents s) -> 1 <= cnt s (ec e).
Proof.
  intros I Hin. destruct (i_valid _ _ I e Hin) as [Hl Hg].
  rewrite (i_count _ _ I _ Hl). unfold cntin.
  assert (Hf : In e (filter (into (ec e) (gen s (ec e))) (ents s))).
  { apply filter_In. split; [exact Hin|]. apply into_true. split; [reflexivity|exact (eq_sym Hg)]. }
  destruct (filter (into (ec e) (gen s (ec e))) (ents s)); [destruct Hf|simpl; lia].
Qed.

(** No entry points into a chunk whose count is zero. *)
Lemma zero_count_no_entry route s c :
  Inv route s -> live s c = true -> cnt s c = 0 -> forall e, In e (ents s) -> ec e <> c.
Proof.
  intros I Hl H0 e Hin Hec. pose proof (no_underflow route s e I Hin). rewrite Hec in H.
  lia.
Qed.

(** ** C4, from ownership and the scope rules *)

(** The chunk under an entry that is out of the lists for thread t's clear is in t's own
    chain: it was when t took the list (T1), and a chunk leaves a chain only at the join
    that ends its thread, which a thread with a clear in progress does not reach. *)
Theorem C4_window_own s e t d :
  Inv true s -> In e (ents s) -> fwin (ew e) = Some (t, d) -> co s (ec e) = t.
Proof. intros I Hin Hd. exact (proj1 (i_window _ _ I e t d Hin Hd)). Qed.

(** The window, with the route, against every thread's collection: an entry out of the
    lists for thread t's clear at depth d (in the clear set, in a grain, in an output)
    points into a chunk that no local collection in progress has in its from-space.  The
    from-space of thread x's collection is x's own chunks at depths >= its minimum
    (hhc.c:375-380).  For x = t the chunk is shallower than t's floor (hhc.c:256); for any
    other x it is not x's chunk. *)
Theorem window_out_of_scope s e t d x m :
  Inv true s -> In e (ents s) -> fwin (ew e) = Some (t, d) -> gc (thr s x) = Some m ->
  ~ (co s (ec e) = x /\ m <= cd s (ec e)).
Proof.
  intros I Hin Hd Hm [Hx Hmc]. destruct (window_floor s e t d I Hin Hd) as [Hco Hfl].
  rewrite Hco in Hx. subst x. destruct (i_gc _ _ I t m Hm) as [Hfm _]. lia.
Qed.

(** The one-thread form: the clearing thread's own collection claims only depths below
    the chunk. *)
Corollary window_below_own_scope s e t d m :
  Inv true s -> In e (ents s) -> fwin (ew e) = Some (t, d) -> gc (thr s t) = Some m ->
  cd s (ec e) < m.
Proof.
  intros I Hin Hd Hm. destruct (window_floor s e t d I Hin Hd) as [_ Hfl].
  destruct (i_gc _ _ I t m Hm) as [Hfm _]. lia.
Qed.

(** A stolen task's collection claims only depths below the fork it was stolen at, and
    the task stays below that fork ("thieves collect depth d+1 and deeper"). *)
Theorem C4_thief_scope s x p F m :
  Inv true s -> par (thr s x) = Some (p, F) -> gc (thr s x) = Some m ->
  F < m /\ m <= td (thr s x).
Proof.
  intros I Hp Hm. destruct (i_gc _ _ I x m Hm) as [_ [Htd [S1 _]]]. split; [exact (S1 p F Hp)|exact Htd].
Qed.

(** So, without using ownership: a task stolen at a fork of thread t at depth d or deeper
    (a fork inside t's clear at depth d is at depth d: processLoop's simpleParFork,
    S.sml:1015-1017, or a promoted frame, S.sml:637) never has the chunk under an entry of
    that clear in its collection's depths. *)
Theorem C4_clear_thief s e t d x F m :
  Inv true s -> In e (ents s) -> fwin (ew e) = Some (t, d) ->
  par (thr s x) = Some (t, F) -> d <= F -> gc (thr s x) = Some m -> cd s (ec e) < m.
Proof.
  intros I Hin Hd Hp HdF Hm. destruct (i_window _ _ I e t d Hin Hd) as [_ [Hcd _]].
  destruct (C4_thief_scope s x t F m I Hp Hm) as [HF _]. lia.
Qed.

Theorem C4_thief_depth s x p F :
  Inv true s -> act (thr s x) = true -> par (thr s x) = Some (p, F) -> F < td (thr s x).
Proof. intros I. exact (i_depth _ _ I x p F). Qed.

(** A thread's collection claims only depths below every fork of its own whose stolen
    side is still running. *)
Theorem C4_parent_scope s p x F m :
  Inv true s -> gc (thr s p) = Some m -> act (thr s x) = true -> par (thr s x) = Some (p, F) ->
  F < m.
Proof.
  intros I Hm Ha Hp. destruct (i_gc _ _ I p m Hm) as [_ [_ [_ S2]]]. exact (S2 x F Ha Hp).
Qed.

(** While a parallel clear of thread t at depth d is in progress, t's own collections (at
    a fork inside the clear, or after a heartbeat promoted a frame of t) claim only depths
    d+1 and deeper ("the clear's own forks collect depth d+1 and deeper"). *)
Theorem C4_own_fork_scope s t f m :
  Inv true s -> In f (stk (thr s t)) -> gc (thr s t) = Some m -> fd f < m.
Proof.
  intros I Hf Hm. destruct (i_floor _ _ I eq_refl t) as [Hfl Hok].
  pose proof (tv_ge_frames _ _ Hok f Hf). destruct (i_gc _ _ I t m Hm) as [Hfm _]. lia.
Qed.

(** A chunk changes chain only at the join that ends the thread that owned it: that
    thread has no parallel clear and no collection in progress, and it is gone after the
    step. *)
Theorem own_change route keep own s s' cc :
  step route keep own s s' -> live s cc = true ->
  co s' cc = co s cc \/
  (exists F, par (thr s (co s cc)) = Some (co s' cc, F) /\ stk (thr s (co s cc)) = [] /\
             gc (thr s (co s cc)) = None /\ act (thr s' (co s cc)) = false).
Proof.
  intros St Hl. destruct St; try (left; reflexivity).
  - (* SAlloc *) left. unfold alloc_st; simpl. destruct (Nat.eq_dec cc n) as [E|Hne].
    + rewrite E in Hl. congruence.
    + rewrite updn_neq by exact Hne. reflexivity.
  - (* SJoin *)
    change (co (join_st s p x F) cc) with (if co s cc =? x then p else co s cc).
    destruct (Nat.eqb_spec (co s cc) x) as [E|E]; [|left; reflexivity].
    right. exists F. rewrite E. split; [exact H2|split; [exact H5|split; [exact H6|]]].
    rewrite join_thr. destruct (Nat.eqb_spec x p) as [E1|E1]; [contradiction|].
    rewrite Nat.eqb_refl. reflexivity.
Qed.

(** ** Frees *)

(** Every free by any thread's collection sees a zero count and no entry (chunk.c:189),
    given that no list entry points into the chunk.  In this model that is no longer a
    premise of SGcFree: [free_zero_step] derives it from the two the step keeps
    (isPinnedInFreedChunk and G) and lemma S ([Paths.free_premise]). *)
Theorem lgc_free_zero s t c m :
  Inv true s -> gc (thr s t) = Some m -> live s c = true -> m <= cd s c -> co s c = t ->
  (forall e, In e (ents s) -> ec e = c -> is_list (ew e) = false) ->
  cnt s c = 0 /\ forall e, In e (ents s) -> ec e <> c.
Proof.
  intros I Hm Hl Hcd Hco Hlist.
  assert (Hno : forall e, In e (ents s) -> ec e <> c).
  { intros e Hin Hec. specialize (Hlist e Hin Hec).
    destruct (fwin (ew e)) as [[t' d]|] eqn:Hd.
    - apply (window_out_of_scope s e t' d t m I Hin Hd Hm). rewrite Hec. split; assumption.
    - destruct (ew e); simpl in Hd, Hlist; discriminate. }
  split; [|exact Hno].
  rewrite (i_count _ _ I c Hl). apply cntin_none. intros e Hin. apply into_false.
  intros [Hec _]. exact (Hno e Hin Hec).
Qed.

(** A concurrent collection with PR 278's rule frees only chunks no entry points into, even
    while parallel clears are in progress at the same depth. *)
Theorem cc_free_no_entry s c :
  Inv true s -> live s c = true -> cnt s c = 0 -> forall e, In e (ents s) -> ec e <> c.
Proof. intros I. exact (zero_count_no_entry true s c I). Qed.

(** Every step that frees a chunk, whichever thread or collector takes it, frees it with
    count zero and no entry of any thread into it. *)
Theorem free_zero_step s s' cc :
  Inv true s -> step true true true s s' -> live s cc = true -> live s' cc = false ->
  cnt s cc = 0 /\ forall e, In e (ents s) -> ec e <> cc.
Proof.
  intros I St Hl Hl'. destruct St; try (exfalso; change (live s cc = false) in Hl'; congruence).
  - (* SAlloc *) exfalso. unfold alloc_st in Hl'; simpl in Hl'.
    destruct (Nat.eq_dec cc n) as [E|Hne]; [rewrite E in Hl; congruence|].
    rewrite updb_neq in Hl' by exact Hne. congruence.
  - (* SGcFree *) unfold free_st in Hl'; simpl in Hl'.
    destruct (Nat.eq_dec cc c) as [E|Hne]; [|rewrite updb_neq in Hl' by exact Hne; congruence].
    rewrite E. apply (lgc_free_zero s t c m I H H0 H2 (H3 eq_refl)).
    exact (free_premise s t m c I H H0 (H3 eq_refl) H2 H4 H5).
  - (* SCcFree *) unfold free_st in Hl'; simpl in Hl'.
    destruct (Nat.eq_dec cc c) as [E|Hne]; [|rewrite updb_neq in Hl' by exact Hne; congruence].
    rewrite E. split; [exact (H1 eq_refl)|exact (zero_count_no_entry true s c I H (H1 eq_refl))].
Qed.

(** ** The floors, one per thread *)

(** While a parallel clear of thread t at depth d is in progress t's floor is at least
    d+1 (for every nested one); popping a clear sets the floor back to the value its push
    read (last in, first out); with no clear in progress the floor is at its base; no
    other thread's step changes it. *)
Theorem floor_nested s t f :
  Inv true s -> In f (stk (thr s t)) -> S (fd f) <= floor (thr s t).
Proof.
  intros I Hf. destruct (i_floor _ _ I eq_refl t) as [Hfl Hok]. rewrite Hfl.
  exact (tv_ge_frames _ _ Hok f Hf).
Qed.

Lemma cons_neq {A} (x : A) l : x :: l <> l.
Proof. intros H. apply (f_equal (@length A)) in H. simpl in H. lia. Qed.

Lemma cons2_neq {A} (x y : A) l : x :: y :: l <> l.
Proof. intros H. apply (f_equal (@length A)) in H. simpl in H. lia. Qed.

Lemma thr_set_thr s t v y : thr (set_thr s t v) y = updt (thr s) t v y.
Proof. reflexivity. Qed.

Lemma thr_gcend s t y : thr (gcend_st s t) y = updt (thr s) t (th_gc (thr s t) None) y.
Proof. reflexivity. Qed.

(** What one step does to one thread's stack of clears and its floor: nothing; a push
    (the thread's own); a pop (its own); or the thread is started as a stolen task. *)
Lemma step_thread keep own s s' u :
  step true keep own s s' ->
  (stk (thr s' u) = stk (thr s u) /\ floor (thr s' u) = floor (thr s u) /\
   tb (thr s' u) = tb (thr s u)) \/
  (exists d, stk (thr s' u) = mkF d (floor (thr s u)) :: stk (thr s u) /\
             floor (thr s' u) = Nat.max (floor (thr s u)) (S d) /\
             tb (thr s' u) = tb (thr s u)) \/
  (exists f r, stk (thr s u) = f :: r /\ stk (thr s' u) = r /\ floor (thr s' u) = fold f /\
               tb (thr s' u) = tb (thr s u)) \/
  (act (thr s u) = false /\ act (thr s' u) = true /\ stk (thr s' u) = [] /\
   floor (thr s' u) = tb (thr s' u)).
Proof.
  intros St. destruct St; try (left; repeat split; reflexivity).
  - (* SPush *) unfold push_st. rewrite !thr_set_thr. destruct (Nat.eq_dec u t) as [E|Hne].
    + rewrite E, !updt_eq. right. left. exists d. repeat split.
    + rewrite !updt_neq by exact Hne. left. repeat split.
  - (* SPop *) unfold pop_st. rewrite !thr_set_thr. destruct (Nat.eq_dec u t) as [E|Hne].
    + rewrite E, !updt_eq. right. right. left. exists f, r. split; [exact H|repeat split].
    + rewrite !updt_neq by exact Hne. left. repeat split.
  - (* SGcBegin *) unfold gcbegin_st. rewrite !thr_set_thr.
    destruct (Nat.eq_dec u t) as [E|Hne];
      [rewrite E, !updt_eq|rewrite !updt_neq by exact Hne]; left; repeat split.
  - (* SGcEnd *) rewrite !thr_gcend.
    destruct (Nat.eq_dec u t) as [E|Hne];
      [rewrite E, !updt_eq|rewrite !updt_neq by exact Hne]; left; repeat split.
  - (* SFork *) unfold depth_st. rewrite !thr_set_thr.
    destruct (Nat.eq_dec u t) as [E|Hne];
      [rewrite E, !updt_eq|rewrite !updt_neq by exact Hne]; left; repeat split.
  - (* SUnfork *) unfold depth_st. rewrite !thr_set_thr.
    destruct (Nat.eq_dec u t) as [E|Hne];
      [rewrite E, !updt_eq|rewrite !updt_neq by exact Hne]; left; repeat split.
  - (* SSteal *) unfold steal_st. rewrite !thr_set_thr. destruct (Nat.eq_dec u x) as [E|Hne].
    + rewrite E, !updt_eq. right. right. right. split; [exact H0|repeat split].
    + rewrite !updt_neq by exact Hne. left. repeat split.
  - (* SJoin *) rewrite !join_thr.
    destruct (Nat.eqb_spec u p) as [E1|E1]; [rewrite E1; left; repeat split|].
    destruct (Nat.eqb_spec u x) as [E2|E2]; [rewrite E2|]; left; repeat split.
Qed.

Theorem floor_lifo keep own s s' t f r :
  Inv true s -> stk (thr s t) = f :: r -> step true keep own s s' -> stk (thr s' t) = r ->
  floor (thr s t) = Nat.max (fold f) (S (fd f)) /\ floor (thr s' t) = fold f /\
  fold f = tv (tb (thr s t)) r.
Proof.
  intros I Hs St Hs'. destruct (i_floor _ _ I eq_refl t) as [Hfl Hok]. rewrite Hs in Hfl, Hok.
  destruct Hok as [Hf Hr].
  destruct (step_thread keep own s s' t St)
    as [[E _]|[[d [E _]]|[[f0 [r0 [E1 [E2 [E3 _]]]]]|[Ha _]]]].
  - exfalso. rewrite Hs', Hs in E. exact (cons_neq _ _ (eq_sym E)).
  - exfalso. rewrite Hs', Hs in E. exact (cons2_neq _ _ _ (eq_sym E)).
  - rewrite Hs in E1. injection E1 as E4 E5. subst f0 r0.
    split; [exact Hfl|split; [exact E3|exact Hf]].
  - exfalso. destruct (i_idle _ _ I t Ha) as [Hn _]. congruence.
Qed.

Theorem floor_restored s t :
  Inv true s -> stk (thr s t) = [] -> floor (thr s t) = tb (thr s t).
Proof.
  intros I Hs. destruct (i_floor _ _ I eq_refl t) as [Hfl _]. rewrite Hfl, Hs. reflexivity.
Qed.

(** A thread's floor is its own: a step that leaves a running thread's stack of clears as
    it is (any step of another thread, and its own steps other than a push or a pop)
    leaves its floor as it is. *)
Theorem floor_private keep own s s' t :
  step true keep own s s' -> act (thr s t) = true -> stk (thr s' t) = stk (thr s t) ->
  floor (thr s' t) = floor (thr s t).
Proof.
  intros St Ha Hs.
  destruct (step_thread keep own s s' t St)
    as [[_ [E _]]|[[d [E _]]|[[f0 [r0 [E1 [E2 _]]]]|[Hf _]]]].
  - exact E.
  - exfalso. rewrite Hs in E. exact (cons_neq _ _ (eq_sym E)).
  - exfalso. rewrite Hs, E1 in E2. exact (cons_neq _ _ E2).
  - congruence.
Qed.
