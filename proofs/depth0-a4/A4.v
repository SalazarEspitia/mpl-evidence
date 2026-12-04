(** * Design E (MPLLang/mpl issue 115): assumption A4 as theorems.

    A4 said: before the boot nothing is entangled, and there is no suspect (and no pin, and no
    concurrent collection).  On the layer of [Checker.v], which has the read barrier, the
    chunks' and threads' checker state and the suspects, this file proves:
    - part 2, the checker: before the boot the running thread's state is the root's and every
      other thread's is DECHECK_BOGUS_TID ([A4_thread_states]); every chunk's state is one of
      the two ([A4_chunk_labels]); so [decheck] succeeds for every reader and every object
      ([A4_decheck_ok]).  This needs the clause [a5] of [Checker.v] (no [decheckSetTid] or
      [decheckJoin] before the boot);
    - the read barrier returns at its first test before the boot, whatever the labels: every
      object a mutator holds is at depth 0 ([A4_read_depth_guard]), so a read changes nothing
      ([A4_read_changes_nothing]), with or without that clause;
    - part 1: no object is a suspect before the boot ([A4_no_suspects], from part 2 and J2), also
      without the clause ([A4_no_suspects_without_a5]);
    - every run of this layer is a run of level 1 ([xreach_reachable]), so every level-1 theorem
      holds of it, J3 (no pin, no remembered entry) included; they are restated at the end with
      their statements unchanged. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems Checker.

Section A4.
Variable P : nat.
Hypothesis HP : 0 < P.

(** ** The layer's runs are level-1 runs *)

(** Every wrapped step is the level-1 step it wraps. *)
Lemma xstep_base a5 l x x' : xstep P a5 (XL l) x x' -> step P l (xs x) (xs x').
Proof.
  intro St. inversion St; subst; cbn [xs]; try rewrite xs_xgc_switch; cbn [xs].
  all: first [ econstructor; eauto; fail
             | eapply SSigSwitch; eauto
             | eapply SSwitchToSigSML; eauto
             | match goal with Hr : running ?s ?p = true |- step _ LSetSlot _ _ =>
                 eapply (SSetSlot P s p); eauto end ].
Qed.

(** What the read and the label setter do to the level-1 state. *)
Lemma xstep_new_base a5 l x x' : xstep P a5 l x x' -> (l = XLRead \/ l = XLSetTid) ->
  xs x' = xs x \/
  exists Pn Rm, xs x' = set_pinned (set_rem (xs x) (fun h o => rem (xs x) h o \/ Rm h o))
                                   (fun o => pinned (xs x) o \/ Pn o).
Proof.
  intros St Hl. destruct St; try (destruct Hl; discriminate); cbn [xs]; auto.
  repeat match goal with |- context [if ?b then _ else _] => destruct b end.
  all: first [ left; reflexivity | right; do 2 eexists; reflexivity ].
Qed.

Lemma xstep_new_flags a5 l x x' : xstep P a5 l x x' -> (l = XLRead \/ l = XLSetTid) ->
  bootStarted (xs x') = bootStarted (xs x) /\ procInit (xs x') = procInit (xs x) /\
  running (xs x') = running (xs x) /\ cur (xs x') = cur (xs x).
Proof.
  intros St Hl. destruct (xstep_new_base a5 l x x' St Hl) as [-> | (Pn & Rm & ->)]; auto.
Qed.

(** "Before the boot" is a prefix of every run of the layer too. *)
Lemma xstep_prefix a5 l x x' : xstep P a5 l x x' -> beforeBoot (xs x') -> beforeBoot (xs x).
Proof.
  intros St B. destruct l as [l| |].
  - exact (beforeBoot_prefix P l _ _ (xstep_base a5 l x x' St) B).
  - destruct (xstep_new_flags a5 XLRead x x' St (or_introl eq_refl)) as (E1 & E2 & _).
    unfold beforeBoot in *. rewrite <- E1, <- E2. exact B.
  - destruct (xstep_new_flags a5 XLSetTid x x' St (or_intror eq_refl)) as (E1 & E2 & _).
    unfold beforeBoot in *. rewrite <- E1, <- E2. exact B.
Qed.

Lemma not_beforeBoot s : ~ beforeBoot s -> bootStarted s = true \/ procInit s = true.
Proof.
  intro N. unfold beforeBoot in N.
  destruct (bootStarted s), (procInit s); try (left; reflexivity); try (right; reflexivity).
  exfalso. apply N. split; reflexivity.
Qed.

(** ** The read barrier returns at once before the boot (assign.c:47, :18) *)

(** Every object the mutator of a running processor holds is in a heap at depth 0: the read
    barrier's and [Assignable_decheckObjptr]'s first test returns. *)
Lemma read_guard s p o ho :
  reachable P s -> beforeBoot s -> running s p = true -> mreach s p o -> hof s o = Some ho ->
  hdepth s ho = 0.
Proof.
  intros R B Rp M Ho. pose proof (S1_invariant P HP s R B) as I.
  pose proof (inv_p0 P s I p B Rp) as ->.
  rewrite (inv_mreach0_H P s I o M) in Ho. injection Ho as <-. exact (proj2 (i_hH _ _ I)).
Qed.

(** A read's outcome, from a level-1 state that is reachable. *)
Lemma xread_reach s ti lb su p o ho ob mg sd Pn Rm Sp :
  reachable P s -> running s p = true -> mreach s p o -> hof s o = Some ho ->
  reachable P (xs (if Nat.eqb (hdepth s ho) 0 || negb (su o) then mkX s ti lb su
                   else if decheck mg sd (ti (cur s p)) (lb (o_chunk ob)) then mkX s ti lb su
                   else entangled (mkX s ti lb su) Pn Rm Sp)).
Proof.
  intros R Rp M Ho.
  destruct (Nat.eqb (hdepth s ho) 0 || negb (su o)) eqn:G; [exact R|].
  destruct (decheck mg sd (ti (cur s p)) (lb (o_chunk ob))); [exact R|].
  assert (NB : ~ beforeBoot s).
  { intro B. rewrite (read_guard s p o ho R B Rp M Ho) in G. discriminate. }
  destruct (reachable_running P HP s R) as [R0 Rq].
  eapply reach_step; [exact R|]. cbn [entangled xs].
  apply SAfterBoot; cbn; auto. exact (not_beforeBoot s NB).
Qed.

(** Every run of the layer, with or without the clause [a5], is a run of level 1.  A read's
    entangled outcome can't happen before the boot (the first test returns); after the boot it
    is one of the changes [SAfterBoot] allows. *)
Theorem xreach_reachable a5 x : xreach P a5 x -> reachable P (xs x).
Proof.
  induction 1 as [x I | l x x' R IH St].
  - apply reach_init. exact (proj1 I).
  - destruct l as [l| |].
    + eapply reach_step; [exact IH | exact (xstep_base a5 l x x' St)].
    + inversion St; subst. cbn [xs] in IH. eapply xread_reach; eauto.
    + inversion St; subst. exact IH.
Qed.

(** ** Part 2: the checker's state before the boot *)

(** [KT]: the running thread of processor 0 has the root's state, every other object
    DECHECK_BOGUS_TID.  [KC]: every chunk has one of the two.  [NS]: no object is a suspect. *)
Definition KT (x : X) : Prop :=
  tid x (cur (xs x) 0) = root_tid /\ forall t, t <> cur (xs x) 0 -> tid x t = bogus.
Definition KC (x : X) : Prop := forall c, lbl x c = bogus \/ lbl x c = root_tid.
Definition NS (x : X) : Prop := forall o, susp x o = false.

Lemma KT_any x t : KT x -> tid x t = bogus \/ tid x t = root_tid.
Proof. intros [E O]. destruct (Nat.eq_dec t (cur (xs x) 0)) as [->|N]; auto. Qed.

(** [decheck] succeeds when the reader's and the allocator's states are each bogus or the
    root's: a bogus one returns at decheck.c:585 or :593, two root states have the same
    normalized path (:302). *)
Lemma decheck_two mg sd r a :
  (r = bogus \/ r = root_tid) -> (a = bogus \/ a = root_tid) -> decheck mg sd r a = true.
Proof. intros [-> | ->] [-> | ->]; destruct mg; reflexivity. Qed.

Lemma upd_two (f : nat -> Tid) c v :
  (forall c', f c' = bogus \/ f c' = root_tid) -> (v = bogus \/ v = root_tid) ->
  forall c', upd f c v c' = bogus \/ upd f c v c' = root_tid.
Proof. intros F V c'. unfold upd. destruct (Nat.eqb c' c); auto. Qed.

Lemma lazy_lbl_two s1 tid1 lbl0 t fr :
  (forall c, lbl0 c = bogus \/ lbl0 c = root_tid) -> (tid1 t = bogus \/ tid1 t = root_tid) ->
  forall c, lazy_lbl s1 tid1 lbl0 t fr c = bogus \/ lazy_lbl s1 tid1 lbl0 t fr c = root_tid.
Proof.
  intros K T. unfold lazy_lbl. destruct (thr s1 t) as [tr|]; [|exact K].
  destruct (th_heap tr); [exact K|].
  apply upd_two; [apply upd_two; [exact K | left; reflexivity] | exact T].
Qed.

Lemma KT_frame s s' tid0 tid' lbl0 lbl' susp0 susp' :
  cur s' 0 = cur s 0 -> (forall t, tid' t = tid0 t) ->
  KT (mkX s tid0 lbl0 susp0) -> KT (mkX s' tid' lbl' susp').
Proof.
  intros Ec Et [K0 K1]. unfold KT in *. cbn [xs tid] in *. rewrite Ec, Et. split; [exact K0|].
  intros t N. rewrite Et. apply K1. exact N.
Qed.

Lemma KT_new s s' tid0 lbl0 lbl' susp0 susp' o :
  cur s' 0 = cur s 0 -> o <> cur s 0 ->
  KT (mkX s tid0 lbl0 susp0) -> KT (mkX s' (upd tid0 o bogus) lbl' susp').
Proof.
  intros Ec No [K0 K1]. unfold KT in *. cbn [xs tid] in *. rewrite Ec. split.
  - rewrite upd_neq by (intro E; apply No; auto). exact K0.
  - intros t N. unfold upd. destruct (Nat.eqb t o); [reflexivity|]. apply K1. exact N.
Qed.

(** A switch before the boot hands the root's state to the thread switched to. *)
Lemma KT_xgc_switch x1 vb t fr :
  beforeBoot (xs x1) -> view_ok (xs x1) 0 vb -> thr (xs x1) (cur (xs x1) 0) <> None -> KT x1 ->
  KT (xgc_switch x1 0 vb t fr).
Proof.
  intros B V Tc [K0 K1]. unfold xgc_switch, KT. cbn [xs tid].
  rewrite (proj2 (bb_view0 _ _ V) B).
  assert (Cur : forall s1, cur (switch_to s1 0 t fr) 0 = t) by (intro; reflexivity).
  rewrite Cur. unfold ho_tid.
  destruct (Nat.eqb_spec (cur (xs x1) 0) t) as [E|N].
  - subst t. split; auto.
  - destruct (thr (xs x1) (cur (xs x1) 0)) eqn:T; [|contradiction].
    split.
    + rewrite upd_neq by (intro E; apply N; auto). rewrite upd_eq. exact K0.
    + intros u Nu. unfold upd. destruct (Nat.eqb_spec u (cur (xs x1) 0)); [reflexivity|].
      destruct (Nat.eqb_spec u t); [contradiction|]. apply K1. exact n.
Qed.

Lemma KC_xgc_switch x1 p vb t fr :
  KC x1 -> KT (xgc_switch x1 p vb t fr) -> KC (xgc_switch x1 p vb t fr).
Proof.
  intros K T. pose proof (KT_any _ t T) as Tt. unfold KC, xgc_switch in *. cbn [lbl tid] in *.
  apply lazy_lbl_two; [exact K | exact Tt].
Qed.

Ltac cur_same :=
  cbn zeta;
  repeat match goal with
         | |- context [if ?b then _ else _] => destruct b
         | |- context [match ?e with _ => _ end] => destruct e
         end; reflexivity.

Ltac sw_tac B Kt Kc Ns I :=
  match goal with |- KT (xgc_switch ?x1 0 ?vb ?t ?fr) /\ _ =>
    let KS := fresh "KS" in
    assert (KS : KT (xgc_switch x1 0 vb t fr));
    [ apply KT_xgc_switch; cbn [xs];
      [ exact B
      | match goal with V : view_ok _ 0 _ |- _ => exact V end
      | match type of I with Inv _ ?s0 =>
          let tr0 := fresh "tr0" in let c0 := fresh "c0" in let T0' := fresh "T0'" in
          let E := fresh "E" in let E' := fresh "E'" in
          destruct (i_holder _ _ I) as (tr0 & c0 & T0' & _); intro E;
          assert (E' : thr s0 (cur s0 0) = None) by exact E; rewrite T0' in E'; discriminate end
      | exact Kt ]
    | split; [exact KS | split; [apply KC_xgc_switch; [exact Kc | exact KS] | exact Ns]] ]
  end.

(** Every step before the boot keeps KT, KC and NS (with the clause [a5]). *)
Lemma K_step l x x' :
  reachable P (xs x) -> beforeBoot (xs x) -> KT x -> KC x -> NS x ->
  xstep P true l x x' -> KT x' /\ KC x' /\ NS x'.
Proof.
  intros R B Kt Kc Ns St.
  pose proof (S1_invariant P HP _ R B) as I.
  destruct St; cbn [xs] in R, B, I;
    try match goal with Hr : running ?s ?p = true |- _ =>
          let E := fresh "E" in pose proof (inv_p0 P s I p B Hr) as E; subst p end.
  (* XAlloc *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc | exact Ns].
  (* XExtend *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [|exact Ns].
    unfold KC; cbn [lbl]. apply upd_two; [exact Kc | apply (KT_any _ _ Kt)].
  (* XAllocLarge *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [|exact Ns].
    unfold KC; cbn [lbl]. apply upd_two; [exact Kc | apply (KT_any _ _ Kt)].
  (* XWrite: before the boot both objects are in H (J2), so no suspect *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc|].
    unfold same_heap.
    match goal with Ms : mreach s 0 src, Md : mreach s 0 dst |- _ =>
      rewrite (inv_mreach0_H P s I src Ms), (inv_mreach0_H P s I dst Md) end.
    rewrite Nat.eqb_refl. exact Ns.
  (* XSetGlobal, XSetSlot, XReadSlot, XCopyBegin *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc | exact Ns].
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc | exact Ns].
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc | exact Ns].
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc | exact Ns].
  (* XCopyEnd: the new thread is bogus; the stack's chunk gets the current chunk's state *)
  - split.
    + eapply (KT_new s); [cur_same | | exact Kt].
      intro E. pose proof (inv_cur0_live P s I) as L. rewrite <- E in L. contradiction.
    + split; [|exact Ns]. unfold KC; cbn [lbl].
      destruct (bb_view s vb).
      * apply upd_two; [exact Kc | apply Kc].
      * apply upd_two; [apply upd_two; [exact Kc|] |]; left; reflexivity.
  (* XCopyCurrent *)
  - split.
    + eapply (KT_new s); [cur_same | | exact Kt].
      intro E. pose proof (inv_cur0_live P s I) as L. rewrite <- E in L. contradiction.
    + split; [exact Kc | exact Ns].
  (* XGrowStack *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [|exact Ns].
    unfold KC; cbn [lbl]. apply upd_two; [exact Kc | apply Kc].
  (* the six switches *)
  - sw_tac B Kt Kc Ns I.
  - sw_tac B Kt Kc Ns I.
  - sw_tac B Kt Kc Ns I.
  - sw_tac B Kt Kc Ns I.
  - sw_tac B Kt Kc Ns I.
  - sw_tac B Kt Kc Ns I.
  (* XHandlerEnter: the thread entered has no heap before the boot (J1) *)
  - assert (Hn : th_heap tt = None).
    { match goal with Mt : mreach s 0 t, Tt : thr s t = Some tt, Nt : t <> cur s 0 |- _ =>
        destruct (inv_mreach0 P s I t Mt) as [_ Qt];
        exact (proj1 (i_heapless _ _ I t tt Tt Nt Qt)) end. }
    rewrite Hn. split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|].
    split; [exact Kc | exact Ns].
  (* XHandlerLeave: no enter with a heap is pending before the boot *)
  - assert (An : a = None).
    { destruct a as [hh|]; [|reflexivity]. exfalso.
      match goal with Ab : abandoned s 0 = Some (Some hh) |- _ => exact (i_abandoned _ _ I 0 hh Ab) end. }
    subst a. split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|].
    split; [exact Kc | exact Ns].
  (* XSetDepth, XParallelInit *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc | exact Ns].
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc | exact Ns].
  (* XProcStart: only once Parallel_init has run *)
  - exfalso. destruct B as [_ B2]. congruence.
  (* XRegisterDeque *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [exact Kc | exact Ns].
  (* XCollect *)
  - split; [eapply (KT_frame s); [cur_same | reflexivity | exact Kt]|]. split; [|exact Ns].
    intro c. cbn [lbl]. destruct (ts c) eqn:Tc; [|apply Kc].
    match goal with Hl : forall c, ts c = true -> _ |- _ =>
      destruct (Hl c Tc) as [(c0 & _ & ->) | [-> | ->]] end.
    + apply Kc.
    + apply (KT_any _ _ Kt).
    + left; reflexivity.
  (* XAfterBoot *)
  - exfalso. destruct B as [B1 B2].
    match goal with Hb : bootStarted s = true \/ procInit s = true |- _ => destruct Hb; congruence end.
  (* XRead: part 2 makes decheck succeed, so the entangled outcome is not taken *)
  - destruct (Nat.eqb (hdepth s ho) 0 || negb (su o)); [split; [exact Kt | split; [exact Kc | exact Ns]]|].
    assert (D : decheck mg sd (ti (cur s 0)) (lb (o_chunk ob)) = true)
      by (apply decheck_two; [apply (KT_any _ _ Kt) | apply Kc]).
    rewrite D.
    split; [exact Kt | split; [exact Kc | exact Ns]].
  (* XSetTid: only after the boot *)
  - exfalso.
    match goal with V : view_ok s 0 vb, A : true = true -> bb_view s vb = false |- _ =>
      rewrite (proj2 (bb_view0 s vb V) B) in A; discriminate (A eq_refl) end.
Qed.

(** ** The theorems: part 2 *)

Lemma xinit_K x : xinit P x -> KT x /\ KC x /\ NS x.
Proof.
  intros (Init & Ti & Lc & Sn). destruct Init as (_ & _ & _ & _ & _ & _ & Cu0 & _).
  split; [|split; [exact Lc | exact Sn]]. unfold KT. rewrite Cu0. split.
  - rewrite Ti, Nat.eqb_refl. reflexivity.
  - intros t N. rewrite Ti. destruct (Nat.eqb_spec t T0); [contradiction | reflexivity].
Qed.

Lemma K_reach x : xreach P true x -> beforeBoot (xs x) -> KT x /\ KC x /\ NS x.
Proof.
  induction 1 as [x I | l x x' R IH St]; intro B'.
  - apply xinit_K. exact I.
  - pose proof (xstep_prefix true l x x' St B') as B.
    destruct (IH B) as (Kt & Kc & Ns).
    exact (K_step l x x' (xreach_reachable true x R) B Kt Kc Ns St).
Qed.

(** Part 2, the threads: before the boot the running thread has the root's checker state
    ([decheckInit]'s), handed on by every switch, and every other thread object has
    DECHECK_BOGUS_TID: the threads made before the boot get it when they are made, and a thread
    that hands the heap over is left with it. *)
Theorem A4_thread_states x : xreach P true x -> beforeBoot (xs x) ->
  tid x (cur (xs x) 0) = root_tid /\ forall t, t <> cur (xs x) 0 -> tid x t = bogus.
Proof. intros R B. exact (proj1 (K_reach x R B)). Qed.

(** The assertion of [handOverHeapBeforeBoot] that the receiver's state is bogus
    (switch-thread.c:80) holds: every thread a switch before the boot can hand the heap to (any
    thread but the running one) has DECHECK_BOGUS_TID. *)
Theorem A4_handover_receiver_bogus x t : xreach P true x -> beforeBoot (xs x) ->
  t <> cur (xs x) 0 -> is_bogus (tid x t) = true.
Proof. intros R B N. rewrite (proj2 (A4_thread_states x R B) t N). reflexivity. Qed.

(** Part 2, the chunks: before the boot every chunk's state is DECHECK_BOGUS_TID or the
    root's. *)
Theorem A4_chunk_labels x : xreach P true x -> beforeBoot (xs x) ->
  forall c, lbl x c = bogus \/ lbl x c = root_tid.
Proof. intros R B. exact (proj1 (proj2 (K_reach x R B))). Qed.

(** Part 2: before the boot [decheck] succeeds for every reader and every chunk, whatever the
    sync depths and whether entanglement is managed or not. *)
Theorem A4_decheck_ok x : xreach P true x -> beforeBoot (xs x) ->
  forall mg sd t c, decheck mg sd (tid x t) (lbl x c) = true.
Proof.
  intros R B mg sd t c. destruct (K_reach x R B) as (Kt & Kc & _).
  apply decheck_two; [apply (KT_any _ _ Kt) | apply Kc].
Qed.

(** The case of a read: the running thread of a processor that runs, any object [v]. *)
Theorem A4_read_decheck_ok x p v ob mg sd : xreach P true x -> beforeBoot (xs x) ->
  p < P -> running (xs x) p = true -> objs (xs x) v = Some ob ->
  decheck mg sd (tid x (cur (xs x) p)) (lbl x (o_chunk ob)) = true.
Proof. intros R B _ _ _. apply (A4_decheck_ok x R B). Qed.

(** ** The theorems: part 1 *)

(** Part 1, from part 2 and J2: before the boot no object is a suspect.  The write barrier's
    suspect add is in its cross-heap branch, which J2 excludes; the read barrier's is in its
    entangled branch, which part 2 excludes. *)
Theorem A4_no_suspects x : xreach P true x -> beforeBoot (xs x) -> forall o, susp x o = false.
Proof. intros R B. exact (proj2 (proj2 (K_reach x R B))). Qed.

(** ** Without the clause [a5] *)

(** The read barrier's first test returns before the boot: every object a mutator holds is in a
    heap at depth 0 (assign.c:47 for a read, :18 for a compare-and-swap). *)
Theorem A4_read_depth_guard a5 x p o ho : xreach P a5 x -> beforeBoot (xs x) ->
  running (xs x) p = true -> mreach (xs x) p o -> hof (xs x) o = Some ho -> hdepth (xs x) ho = 0.
Proof. intros R. exact (read_guard (xs x) p o ho (xreach_reachable a5 x R)). Qed.

(** So a read before the boot changes nothing: no decheck call, no pin, no remembered entry, no
    suspect, whatever the checker's labels are. *)
Theorem A4_read_changes_nothing a5 x x' : xreach P a5 x -> beforeBoot (xs x) ->
  xstep P a5 XLRead x x' -> x' = x.
Proof.
  intros R B St. pose proof (xreach_reachable a5 x R) as Rs. inversion St; subst.
  cbn [xs] in Rs, B.
  match goal with Rp : running s p = true, M : mreach s p o, Ho : hof s o = Some ho |- _ =>
    rewrite (read_guard s p o ho Rs B Rp M Ho) end.
  reflexivity.
Qed.

Lemma NS_step a5 l x x' :
  reachable P (xs x) -> beforeBoot (xs x) -> NS x -> xstep P a5 l x x' -> NS x'.
Proof.
  intros R B Ns St.
  pose proof (S1_invariant P HP _ R B) as I.
  destruct St; cbn [xs] in R, B, I; try exact Ns.
  (* XWrite: J2 *)
  - match goal with Hr : running s ?p = true |- _ => pose proof (inv_p0 P s I p B Hr) as E; subst p end.
    unfold NS; cbn [susp]. unfold same_heap.
    match goal with Ms : mreach s 0 src, Md : mreach s 0 dst |- _ =>
      rewrite (inv_mreach0_H P s I src Ms), (inv_mreach0_H P s I dst Md) end.
    rewrite Nat.eqb_refl. exact Ns.
  (* XAfterBoot *)
  - exfalso. destruct B as [B1 B2].
    match goal with Hb : bootStarted s = true \/ procInit s = true |- _ => destruct Hb; congruence end.
  (* XRead: it acts only on an object that is already a suspect (assign.c:47) *)
  - assert (So : su o = false) by exact (Ns o). rewrite So, orb_true_r. exact Ns.
Qed.

(** Part 1 without the clause [a5]: even if [decheckSetTid] ran before the boot, no object
    would be a suspect.  The write barrier's add is excluded by J2, and the read barrier acts
    only on an object that is already a suspect, so it can't make the first one. *)
Theorem A4_no_suspects_without_a5 a5 x : xreach P a5 x -> beforeBoot (xs x) ->
  forall o, susp x o = false.
Proof.
  intro R. induction R as [x I | l x x' R IH St]; intro B'.
  - exact (proj2 (proj2 (proj2 I))).
  - pose proof (xstep_prefix a5 l x x' St B') as B.
    exact (NS_step a5 l x x' (xreach_reachable a5 x R) B (IH B) St).
Qed.

(** ** Level 1's theorems hold of this layer, with their statements unchanged

    Each is the level-1 theorem of the same name (Theorems.v) applied to [xs x], through
    [xreach_reachable]; [s] is [xs x] and, for a step, [s'] is [xs x'].  They hold with or
    without the clause [a5].  J3 now says something A4 used to assume: the read barrier is in the
    model, and still nothing is pinned or remembered before the boot. *)

Section Lift.
Variable a5 : bool.

Theorem X_S1_invariant x : xreach P a5 x -> let s := xs x in beforeBoot s -> Inv P s.
Proof. intros R s. exact (S1_invariant P HP s (xreach_reachable a5 x R)). Qed.

Theorem X_J1 x : xreach P a5 x -> let s := xs x in beforeBoot s ->
  (exists tr c, thr s (cur s 0) = Some tr /\ th_heap tr = Some H /\ th_depth tr = Some 0 /\
                th_chunk tr = Some c /\ chk s c = Some H) /\
  (forall p, 1 <= p < P -> cur s p = qthread p /\
     exists tq, thr s (qthread p) = Some tq /\ th_heap tq = Some (Q p)) /\
  (forall t tr, thr s t = Some tr -> t <> cur s 0 -> ~ isQ P t -> th_heap tr = None /\ th_chunk tr = None).
Proof. intros R s. exact (J1 P HP s (xreach_reachable a5 x R)). Qed.

Theorem X_J1_unique_holder x t tr : xreach P a5 x -> let s := xs x in beforeBoot s ->
  thr s t = Some tr -> th_heap tr = Some H -> t = cur s 0.
Proof. intros R s. exact (J1_unique_holder P HP s t tr (xreach_reachable a5 x R)). Qed.

Theorem X_J2 x : xreach P a5 x -> let s := xs x in beforeBoot s ->
  forall o, reachFrom s (root P s) o ->
    hof s o = Some H \/
    (exists p, 1 <= p < P /\ (o = qthread p \/ o = qstack p) /\ hof s o = Some (Q p)).
Proof. intros R s. exact (J2 P HP s (xreach_reachable a5 x R)). Qed.

Theorem X_J2_only_through_current x : xreach P a5 x -> let s := xs x in beforeBoot s ->
  forall o, reachFrom s (fun r => root P s r /\ forall p, 1 <= p < P -> r <> cur s p) o -> hof s o = Some H.
Proof. intros R s. exact (J2_only_through_current P HP s (xreach_reachable a5 x R)). Qed.

Theorem X_J3 x : xreach P a5 x -> let s := xs x in beforeBoot s ->
  forall h o, ~ rem s h o /\ ~ pinned s o.
Proof. intros R s. exact (J3 P HP s (xreach_reachable a5 x R)). Qed.

Theorem X_J4 x : xreach P a5 x -> let s := xs x in beforeBoot s ->
  forall t tr, thr s t = Some tr -> th_proto tr = false ->
  exists ob, objs s (th_stack tr) = Some ob /\ single s (o_chunk ob) = true /\
             forall o' ob', objs s o' = Some ob' -> o_chunk ob' = o_chunk ob -> o' = th_stack tr.
Proof. intros R s. exact (J4 P HP s (xreach_reachable a5 x R)). Qed.

Theorem X_J5 x : xreach P a5 x -> let s := xs x in beforeBoot s ->
  (exists tr, thr s (cur s 0) = Some tr /\ th_alloc tr = gAlloc s /\ th_surv tr = gSurv s /\ th_dck tr = true) /\
  (forall t tr, thr s t = Some tr -> t <> cur s 0 -> ~ isQ P t -> th_alloc tr = 0 /\ th_surv tr = 0 /\ th_dck tr = false).
Proof. intros R s. exact (J5 P HP s (xreach_reachable a5 x R)). Qed.

Theorem X_S2_switch_hands_over l x x' : xreach P a5 x -> xstep P a5 (XL l) x x' ->
  let s := xs x in let s' := xs x' in
  beforeBoot s' -> cur s' 0 <> cur s 0 ->
  is_switch l = true /\
  exists ta tb, thr s (cur s 0) = Some ta /\ thr s' (cur s' 0) = Some tb /\ th_heap ta = Some H /\
    th_heap tb = th_heap ta /\ th_chunk tb = th_chunk ta /\ th_depth tb = th_depth ta /\
    th_alloc tb = th_alloc ta /\ th_surv tb = th_surv ta /\ th_dck tb = th_dck ta /\
    thr s' (cur s 0) = Some (giveup ta).
Proof.
  intros R St s s'. exact (S2_switch_hands_over P HP l s s' (xreach_reachable a5 x R) (xstep_base a5 l x x' St)).
Qed.

Theorem X_S4_collect_only_before_boot x x' : xreach P a5 x -> xstep P a5 (XL LCollect) x x' ->
  beforeBoot (xs x).
Proof.
  intros R St. exact (S4_collect_only_before_boot P HP _ _ (xreach_reachable a5 x R) (xstep_base a5 _ x x' St)).
Qed.

Theorem X_S4_root_heap_collectable x : xreach P a5 x -> let s := xs x in beforeBoot s ->
  deque s 0 = false /\
  exists tr, thr s (cur s 0) = Some tr /\ th_depth tr = Some 0 /\ th_heap tr = Some H /\ hdepth s H = 0.
Proof. intros R s. exact (S4_root_heap_collectable P HP s (xreach_reachable a5 x R)). Qed.

Theorem X_S4_root_set_complete x x' : xreach P a5 x -> xstep P a5 (XL LCollect) x x' ->
  let s := xs x in let s' := xs x' in
  (forall o, reachFrom s (root P s) o -> live s' o) /\
  (forall o, live s o -> ~ live s' o -> ~ isQ P o /\ ~ reachFrom s (root P s) o) /\
  (forall o, isQ P o -> objs s' o = objs s o) /\
  (forall a b, edge s' a b -> live s' a -> live s' b).
Proof.
  intros R St s s'. exact (S4_root_set_complete P HP s s' (xreach_reachable a5 x R) (xstep_base a5 _ x x' St)).
Qed.

Theorem X_S5_boot_moment l x x' : xreach P a5 x -> xstep P a5 (XL l) x x' ->
  let s := xs x in let s' := xs x' in
  beforeBoot s -> ~ beforeBoot s' ->
  Inv P s /\
  (l = LSetDepth /\ bootStarted s' = true /\
     (exists d tr, 0 < d /\ thr s (cur s 0) = Some tr /\ th_heap tr = Some H /\
                   thr s' (cur s 0) = Some (with_depth d tr)) \/
   l = LParallelInit /\ procInit s' = true).
Proof.
  intros R St s s' B. exact (S5_boot_moment P HP l s s' (xreach_reachable a5 x R) B (xstep_base a5 l x x' St)).
Qed.

(** The new steps never end the phase: only a level-1 step does (with [X_S5_boot_moment],
    only the boot's two steps). *)
Theorem X_new_steps_keep_phase l x x' : xstep P a5 l x x' -> (l = XLRead \/ l = XLSetTid) ->
  (beforeBoot (xs x') <-> beforeBoot (xs x)).
Proof.
  intros St Hl. destruct (xstep_new_flags a5 l x x' St Hl) as (E1 & E2 & _).
  unfold beforeBoot. rewrite E1, E2. tauto.
Qed.

Theorem X_reachable_running x : xreach P a5 x ->
  running (xs x) 0 = true /\ (forall p, p <> 0 -> running (xs x) p = true -> procInit (xs x) = true).
Proof. intro R. exact (reachable_running P HP _ (xreach_reachable a5 x R)). Qed.

(** The rest of level 1's theorems about runs, lifted the same way.  ([S6_lazy_frame] is about
    level-1 functions alone and needs no lifting.) *)
Theorem X_beforeBoot_prefix l x x' : xstep P a5 l x x' -> beforeBoot (xs x') -> beforeBoot (xs x).
Proof. exact (xstep_prefix a5 l x x'). Qed.

Theorem X_others_never_before_boot x p vb : xreach P a5 x ->
  p <> 0 -> running (xs x) p = true -> bb_view (xs x) vb = false.
Proof. intro R. apply (xreach_reachable a5 x) in R. eapply others_never_before_boot; eauto. Qed.

Theorem X_cur_changes_only_by_switch l x x' : xstep P a5 (XL l) x x' ->
  is_switch l = false -> cur (xs x') = cur (xs x).
Proof. intro St. apply (xstep_base a5) in St. eapply cur_changes_only_by_switch; eauto. Qed.

Theorem X_S3_copy_before_boot x x' : xreach P a5 x -> xstep P a5 (XL LCopyEnd) x x' ->
  let s := xs x in let s' := xs x' in beforeBoot s ->
  exists o so cs tr, objs s o = None /\ thr s' o = Some tr /\ heapless_ok tr /\
    th_depth tr = Some 0 /\ th_pre tr = true /\ th_proto tr = false /\ th_stack tr = so /\
    chk s cs = None /\ objs s' so = Some (mkObj cs KStack) /\ chk s' cs = Some H /\ single s' cs = true /\
    (exists n, gAlloc s' = gAlloc s + n) /\ slot s' 0 slSaved = None.
Proof.
  intros R St s s' B. apply (xreach_reachable a5 x) in R. apply (xstep_base a5) in St.
  eapply S3_copy_before_boot; eauto.
Qed.

Theorem X_S3_collection_inside_copy x x' src : xreach P a5 x -> xstep P a5 (XL LCollect) x x' ->
  let s := xs x in let s' := xs x' in
  slot s 0 slSaved = Some src -> live s' src /\ slot s' 0 slSaved = Some src.
Proof.
  intros R St s s' Sv. apply (xreach_reachable a5 x) in R. apply (xstep_base a5) in St.
  eapply S3_collection_inside_copy; eauto.
Qed.

Theorem X_S5_no_handover_after_boot x p vb t fr : xreach P a5 x ->
  let s := xs x in running s p = true -> view_ok s p vb -> ~ beforeBoot s ->
  gc_switch s p vb t fr = switch_to s p t fr /\ sig_switch s p vb t fr = switch_to s p t fr.
Proof. intros R s Rp V NB. apply (xreach_reachable a5 x) in R. eapply S5_no_handover_after_boot; eauto. Qed.

Theorem X_S5_no_root_collection_after_boot x x' : xreach P a5 x -> ~ beforeBoot (xs x) ->
  ~ xstep P a5 (XL LCollect) x x'.
Proof.
  intros R NB St. apply (xreach_reachable a5 x) in R. apply (xstep_base a5) in St.
  eapply S5_no_root_collection_after_boot; eauto.
Qed.

Theorem X_S5_copy_after_boot_has_heap x x' : xreach P a5 x -> ~ beforeBoot (xs x) ->
  xstep P a5 (XL LCopyEnd) x x' ->
  exists o tr, objs (xs x) o = None /\ thr (xs x') o = Some tr /\ th_heap tr <> None.
Proof.
  intros R NB St. apply (xreach_reachable a5 x) in R. apply (xstep_base a5) in St.
  eapply S5_copy_after_boot_has_heap; eauto.
Qed.

Theorem X_S6_no_lazy_heap_before_boot x vb t tt fr : xreach P a5 x ->
  let s := xs x in beforeBoot s -> view_ok s 0 vb -> thr s t = Some tt -> ~ isQ P t ->
  gc_switch s 0 vb t fr = set_cur (handover s (cur s 0) t) (upd (cur s) 0 t).
Proof. intros R s B V T Q. apply (xreach_reachable a5 x) in R. eapply S6_no_lazy_heap_before_boot; eauto. Qed.

End Lift.

End A4.
