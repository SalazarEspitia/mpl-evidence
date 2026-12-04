(** * Design S: safety.  In the collecting phase E's invariant J1-J5 holds, the only threads are
      the original one, the other processors' initial ones and copyCurrent prototypes, every
      thread switch is a switch to the running thread, and a collection frees only what is
      unreachable.  The phase ends at the boot or at the first thread copy, and never returns. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems.
From D0S Require Import SamModel.

(** ** Which thread objects a step can make or change *)

(** [PM s s']: every thread of [s'] that isn't a prototype was a thread of [s], and not a
    prototype there. *)
Definition PM (s s' : St) : Prop :=
  forall t tr', thr s' t = Some tr' -> th_proto tr' = false ->
    exists tr, thr s t = Some tr /\ th_proto tr = false.

Lemma PM_refl s : PM s s.
Proof. intros t tr T Pf. eauto. Qed.

Lemma PM_trans a b c : PM a b -> PM b c -> PM a c.
Proof. intros X Y t tr T Pf. destruct (Y t tr T Pf) as (tr1 & T1 & P1). eauto. Qed.

Lemma PM_objs s s' : objs s' = objs s -> PM s s'.
Proof. intros E t tr'. unfold thr. rewrite E. eauto. Qed.

Lemma PM_map_thr s t f : (forall tr, th_proto (f tr) = th_proto tr) -> PM s (map_thr s t f).
Proof.
  intros Hf x tr' T Pf. rewrite map_thr_thr in T. destruct (Nat.eqb x t); [|eauto].
  destruct (thr s x) as [tr|] eqn:E; [|discriminate]. simpl in T. injection T as <-.
  rewrite Hf in Pf. eauto.
Qed.

Lemma PM_new_obj s o c k E :
  (forall t, k = KThread t -> th_proto t = true) -> PM s (new_obj s o c k E).
Proof.
  intros Hk x tr' T Pf. rewrite new_obj_thr in T. destruct (Nat.eqb x o); [|eauto].
  destruct k; try discriminate. injection T as <-. rewrite (Hk t eq_refl) in Pf. discriminate.
Qed.

Lemma PM_collect s p h Lv Kc ts mv tc n : PM s (collect s p h Lv Kc ts mv tc n).
Proof.
  intros x tr' T Pf. unfold thr in *. unfold collect in T. cbn [objs set_gAlloc set_gSurv set_objs] in T.
  destruct (objs s x) as [[c k]|]; [|discriminate]. cbn [o_chunk o_kind] in T.
  destruct (inHb s h c).
  - destruct (Lv x); [|discriminate]. destruct (Nat.eqb x (cur s p)).
    + destruct k; try discriminate. injection T as <-. simpl in Pf. eauto.
    + destruct k; try discriminate. injection T as <-. eauto.
  - destruct k; try discriminate. injection T as <-. eauto.
Qed.

Ltac pm_objs s s1 := apply (PM_trans s s1); [|apply PM_objs; reflexivity].

Ltac pm_step :=
  match goal with
  | |- PM ?s ?s => apply PM_refl
  | |- PM _ (if ?b then _ else _) => destruct b
  | |- PM _ (match ?x with _ => _ end) => destruct x
  | |- PM ?s (map_thr ?s1 _ _) =>
      apply (PM_trans s s1); [|apply PM_map_thr; intros []; reflexivity]
  | |- PM ?s (new_obj ?s1 _ _ _ _) =>
      apply (PM_trans s s1);
      [|apply PM_new_obj; let Hk := fresh in intros ? Hk;
        first [discriminate Hk | injection Hk as <-; reflexivity]]
  | |- PM ?s (set_edge ?s1 _) => pm_objs s s1
  | |- PM ?s (set_chk ?s1 _) => pm_objs s s1
  | |- PM ?s (set_single ?s1 _) => pm_objs s s1
  | |- PM ?s (set_hlive ?s1 _) => pm_objs s s1
  | |- PM ?s (set_hdepth ?s1 _) => pm_objs s s1
  | |- PM ?s (set_rem ?s1 _) => pm_objs s s1
  | |- PM ?s (set_pinned ?s1 _) => pm_objs s s1
  | |- PM ?s (set_globals ?s1 _) => pm_objs s s1
  | |- PM ?s (set_cur ?s1 _) => pm_objs s s1
  | |- PM ?s (set_slot ?s1 _) => pm_objs s s1
  | |- PM ?s (set_running ?s1 _) => pm_objs s s1
  | |- PM ?s (set_deque ?s1 _) => pm_objs s s1
  | |- PM ?s (set_inSig ?s1 _) => pm_objs s s1
  | |- PM ?s (set_abandoned ?s1 _) => pm_objs s s1
  | |- PM ?s (set_bootStarted ?s1 _) => pm_objs s s1
  | |- PM ?s (set_procInit ?s1 _) => pm_objs s s1
  | |- PM ?s (set_gAlloc ?s1 _) => pm_objs s s1
  | |- PM ?s (set_gSurv ?s1 _) => pm_objs s s1
  | |- PM ?s (add_edge ?s1 _ _) => pm_objs s s1
  | |- PM ?s (set_out ?s1 _ _) => pm_objs s s1
  | |- PM ?s (new_chunk ?s1 _ _ _) => pm_objs s s1
  | |- PM ?s (new_heap ?s1 _ _) => pm_objs s s1
  end.

Section Sam.
Variable P : nat.
Hypothesis HP : 0 < P.
#[local] Abbreviation isQ := (isQ P).
#[local] Abbreviation Inv := (Inv P).
#[local] Abbreviation sstep := (sstep P).
#[local] Abbreviation sreachable := (sreachable P).

(** A step S shares with E makes no thread that can be switched to: the only thread it can make
    is a copyCurrent prototype. *)
Lemma shared_PM l s s' : step P l s s' -> shared l = true -> beforeBoot s -> PM s s'.
Proof.
  intros St Sh Bb. destruct St; try discriminate Sh; cbv zeta; unfold count, restack;
    try (repeat pm_step; fail).
  - apply PM_collect.
  - exfalso. destruct Bb as [B1 B2].
    match goal with X : bootStarted _ = true \/ procInit _ = true |- _ => destruct X; congruence end.
Qed.

(** ** The invariant of the collecting phase *)

(** K: the running thread of processor 0 is the original thread, and every thread object that
    isn't a prototype is the original thread or another processor's initial thread.  So H is
    the only heap SML code has, and no thread exists that a switch could go to. *)
Definition Kp (s : St) : Prop :=
  cur s 0 = T0 /\ forall t tr, thr s t = Some tr -> th_proto tr = false -> ~ isQ t -> t = T0.

Definition SInv (s : St) : Prop := Inv s /\ Kp s.

Lemma target_is_cur s t : Kp s -> ok_target s t -> ~ isQ t -> t = cur s 0.
Proof. intros [C K] (tt & T & Pf) Q. rewrite C. eapply K; eauto. Qed.

Lemma inv_msw s t : Inv s -> t = cur s 0 -> Inv (msw s 0 t).
Proof.
  intros I E. apply inv_cur_same; [exact I|]. intro p. unfold upd.
  destruct (Nat.eqb_spec p 0); subst; reflexivity.
Qed.

Lemma Kp_msw s t : Kp s -> t = cur s 0 -> Kp (msw s 0 t).
Proof. intros [C K] E. split; [unfold msw, upd; simpl; congruence|exact K]. Qed.

Lemma sinv_msw s t : Inv s -> Kp s -> ok_target s t -> ~ isQ t -> SInv (msw s 0 t).
Proof.
  intros I K Ok Q. pose proof (target_is_cur s t K Ok Q) as E.
  split; [apply inv_msw | apply Kp_msw]; auto.
Qed.

Lemma Kp_init s : init P s -> Kp s.
Proof.
  intro Init. pose proof Init as (_ & _ & Oth & _ & _ & _ & C0 & _). split; [exact C0|].
  intros t tr T Pf Q. destruct (Nat.eq_dec t T0) as [|N0]; [assumption|]. exfalso.
  destruct (thr_objs s t tr T) as (c & E).
  destruct (Nat.eq_dec t S0) as [->|N1].
  - destruct Init as ((c0 & c1 & _ & E1 & _) & _). rewrite E1 in E. discriminate.
  - destruct (Oth t _ E N0 N1 Q) as (Kn & _). simpl in Kn. discriminate.
Qed.

(** ** The flag and the phase *)

Lemma sstep_mono l s s' : sstep l s s' ->
  (bootStarted s = true -> bootStarted s' = true) /\ (procInit s = true -> procInit s' = true) /\
  (forall p, running s p = true -> running s' p = true).
Proof.
  intro St. destruct St as [l s s' Sh St| | | | | | | | |]; [exact (step_mono P l s s' St)|..];
    cbv zeta; repeat match goal with |- context [if ?b then _ else _] => destruct b end;
    simpl; auto.
Qed.

(** The collecting phase is a prefix of every run: no step turns it back on. *)
Theorem sam_phase_prefix l s s' : sstep l s s' -> beforeBoot s' -> beforeBoot s.
Proof.
  intros St [B1 B2]. destruct (sstep_mono l s s' St) as (M1 & M2 & _). split.
  - destruct (bootStarted s) eqn:E; [rewrite M1 in B1; auto|reflexivity].
  - destruct (procInit s) eqn:E; [rewrite M2 in B2; auto|reflexivity].
Qed.

(** A1 as the model has it: processor 0 always runs; any other only after Parallel_init. *)
Lemma sreachable_running s : sreachable s ->
  running s 0 = true /\ (forall p, p <> 0 -> running s p = true -> procInit s = true).
Proof.
  induction 1 as [s Init | s l s' R IH St].
  - exact (reachable_running P HP s (reach_init P s Init)).
  - destruct IH as [R0 Rp].
    assert (Gen : running s' = running s -> procInit s' = procInit s ->
                  running s' 0 = true /\ (forall p, p <> 0 -> running s' p = true -> procInit s' = true)).
    { intros E1 E2. rewrite E1, E2. auto. }
    destruct St as [l s s' Sh St| | | | | | | | |];
      try (apply Gen; cbv zeta;
           repeat match goal with |- context [if ?b then _ else _] => destruct b end; reflexivity).
    destruct (step_mono P l s s' St) as (M1 & M2 & M3).
    assert (GenF : F s' = F s -> running s' 0 = true /\ (forall p, p <> 0 -> running s' p = true -> procInit s' = true)).
    { unfold F. intro E. injection E as E1 E2 E3. rewrite E2, E3. auto. }
    destruct l; try discriminate Sh; try (apply GenF; apply (step_F P _ _ _ St); discriminate).
    + inversion St; subst. cbn zeta.
      destruct (bb_view s vb && Nat.ltb 0 d && match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end);
        simpl; auto.
    + inversion St; subst. destruct (procInit s) eqn:E; simpl; auto.
    + inversion St; subst. simpl. split; [rewrite upd_neq by lia; exact R0|].
      intros q Nq Rq. auto.
    + inversion St; subst. auto.
Qed.

(** The test of a processor that runs is the global "the phase is on". *)
Lemma sbb_view_running s p vb :
  sreachable s -> running s p = true -> view_ok s p vb -> (bb_view s vb = true <-> beforeBoot s).
Proof.
  intros R Rp V. destruct (Nat.eq_dec p 0) as [->|Np].
  - apply bb_view0. exact V.
  - destruct (sreachable_running s R) as [_ Rq]. pose proof (Rq p Np Rp) as Pi.
    unfold bb_view, beforeBoot. rewrite Pi. destruct vb; simpl; split; try discriminate; intros [_ X]; discriminate.
Qed.

(** ** Every step keeps the invariant while the phase is on *)

Theorem sinv_step l s s' : SInv s -> beforeBoot s -> beforeBoot s' -> sstep l s s' -> SInv s'.
Proof.
  intros [I K] B B' St.
  assert (Slot0 : forall n o, slot s 0 n = Some o -> live s o /\ ~ isQ o)
    by (intros n o; exact (i_slot _ _ I 0 n o HP)).
  assert (Cur0 : live s (cur s 0) /\ ~ isQ (cur s 0))
    by exact (conj (inv_cur0_live P s I) (i_cur0 _ _ I)).
  Local Ltac at0 I B :=
    match goal with R : running _ ?p = true |- _ => pose proof (inv_p0 P _ I p B R); subst p end.
  destruct St as [l s s' Sh St
                 | s p vb o so cs ct h' src trs tr Pp Rp V
                 | s p t Pp Rp M Ok | s p hT Pp Rp Sv Sl Ok | s p t Pp Rp Sl Ok
                 | s p hT Pp Rp Is Sv Sl Ok | s p hT Pp Rp Is Sv Sl Ok | s p t Pp Rp Is M Ok
                 | s p t tt tc hh Pp Rp M Tt Nt Hh | s p t hh hc tc Pp Rp Sl Ab].
  - (* a step shared with E *)
    split; [exact (inv_step P HP l s s' I B B' St)|].
    destruct K as [C K]. pose proof (shared_PM l s s' St Sh B) as Mo. split.
    + assert (Nl : is_switch l = false \/ l = LAfterBoot) by (destruct l; try discriminate Sh; auto).
      destruct Nl as [Nl | ->]; [rewrite (cur_changes_only_by_switch P l s s' St Nl); exact C|].
      exfalso. inversion St; subst. destruct B as [B1 B2].
      match goal with X : bootStarted s = true \/ procInit s = true |- _ => destruct X; congruence end.
    + intros t tr' T Pf Q. destruct (Mo t tr' T Pf) as (tr0 & T0' & Pf0). eapply K; eauto.
  - (* the copy ends the phase *)
    exfalso. at0 I B. cbv zeta in B'. rewrite (proj2 (bb_view0 s vb V) B) in B'.
    destruct B' as [X _]. simpl in X. discriminate.
  - at0 I B. apply sinv_msw; auto. exact (proj2 (inv_mreach0 P s I t M)).
  - at0 I B. apply sinv_msw; auto; [|exact (proj2 (Slot0 _ _ Sl))].
    apply inv_set_slot; [exact I|]. intros x [= <-]. exact Cur0.
  - at0 I B. apply sinv_msw; auto; [|exact (proj2 (Slot0 _ _ Sl))].
    apply inv_set_slot; [exact I|]. discriminate.
  - at0 I B. apply sinv_msw; auto; [|exact (proj2 (Slot0 _ _ Sl))].
    apply inv_set_inSig. apply inv_set_slot; [exact I|]. intros x [= <-]. exact Cur0.
  - at0 I B. apply sinv_msw; auto; [|exact (proj2 (Slot0 _ _ Sl))].
    apply inv_set_inSig. apply inv_set_slot; [exact I|]. intros x [= <-]. exact Cur0.
  - at0 I B. apply sinv_msw; auto; [|exact (proj2 (inv_mreach0 P s I t M))].
    apply inv_set_inSig. exact I.
  - (* the handler's enter needs a second thread with a heap: there is none *)
    exfalso. at0 I B. pose proof (proj2 (inv_mreach0 P s I t M)) as Qt.
    rewrite (inv_nonQ_thr_heapless P s I t tt Tt Nt Qt) in Hh. discriminate.
  - exfalso. at0 I B. exact (i_abandoned _ _ I 0 hh Ab).
Qed.

(** ** The results *)

(** S-1.  E's invariant (J1-J5) and K hold at every point of the collecting phase. *)
Theorem sam_invariant s : sreachable s -> beforeBoot s -> SInv s.
Proof.
  induction 1 as [s Init | s l s' R IH St]; intro B'.
  - split; [exact (inv_init P HP s Init) | exact (Kp_init s Init)].
  - pose proof (sam_phase_prefix l s s' St B') as B.
    exact (sinv_step l s s' (IH B) B B' St).
Qed.

(** S-2.  One heap, one thread: the original thread runs, it holds H at depth 0 with its
    current chunk in H and the counters of everything allocated since the last collection; every
    other thread object is another processor's initial thread or a copyCurrent prototype (no
    heap, no chunk); every live object is in H or is a Q_p object; nothing is remembered or
    pinned. *)
Theorem sam_one_heap s : sreachable s -> beforeBoot s ->
  cur s 0 = T0 /\
  (exists tr c, thr s T0 = Some tr /\ th_heap tr = Some H /\ th_depth tr = Some 0 /\
                th_chunk tr = Some c /\ chk s c = Some H /\
                th_alloc tr = gAlloc s /\ th_surv tr = gSurv s) /\
  (forall t tr, thr s t = Some tr -> t <> T0 -> ~ isQ t ->
                th_proto tr = true /\ th_heap tr = None /\ th_chunk tr = None) /\
  (forall o, live s o -> ~ isQ o -> hof s o = Some H) /\
  (forall h o, ~ rem s h o /\ ~ pinned s o).
Proof.
  intros R B. destruct (sam_invariant s R B) as [I [C K]].
  split; [exact C|]. split; [|split; [|split]].
  - destruct (i_holder _ _ I) as (tr & c & T & Hh & Hd & Hc & Cc & _ & _ & _ & Al & Su).
    rewrite C in T. exists tr, c. repeat split; auto.
  - intros t tr T N Q. split.
    + destruct (th_proto tr) eqn:E; [reflexivity|]. exfalso. apply N. eapply K; eauto.
    + rewrite <- C in N. destruct (i_heapless _ _ I t tr T N Q) as (A & B0 & _). auto.
  - exact (i_inH _ _ I).
  - intros h o. split; [apply (i_rem _ _ I) | apply (i_pin _ _ I)].
Qed.

Definition is_sw (l : Label) : bool :=
  match l with
  | LSwitch | LCallFromC | LReturnToC | LSigSwitch | LSwitchToSigSML | LSigReturn => true
  | _ => false
  end.

(** S-3.  Thread switching is [main]'s, and in the phase it moves nothing: a switch is a switch
    to the running thread, and leaves every object, chunk, heap and pointer as it was. *)
Theorem sam_switch_moves_nothing l s s' : sreachable s -> beforeBoot s -> sstep l s s' ->
  is_sw l = true ->
  (forall p, cur s' p = cur s p) /\ objs s' = objs s /\ edge s' = edge s /\ chk s' = chk s /\
  hlive s' = hlive s /\ globals s' = globals s /\ bootStarted s' = bootStarted s.
Proof.
  intros R B St Sw. destruct (sam_invariant s R B) as [I K].
  assert (Slot0 : forall n o, slot s 0 n = Some o -> live s o /\ ~ isQ o)
    by (intros n o; exact (i_slot _ _ I 0 n o HP)).
  assert (Gen : forall s0 t, cur s0 = cur s -> t = cur s 0 ->
            forall p, cur (msw s0 0 t) p = cur s p).
  { intros s0 t E Et p. simpl. rewrite E. unfold upd. destruct (Nat.eqb_spec p 0); subst; reflexivity. }
  destruct St as [l s s' Sh St
                 | s p vb o so cs ct h' src trs tr Pp Rp V
                 | s p t Pp Rp M Ok | s p hT Pp Rp Sv Sl Ok | s p t Pp Rp Sl Ok
                 | s p hT Pp Rp Is Sv Sl Ok | s p hT Pp Rp Is Sv Sl Ok | s p t Pp Rp Is M Ok
                 | s p t tt tc hh Pp Rp M Tt Nt Hh | s p t hh hc tc Pp Rp Sl Ab];
    try discriminate Sw; try (destruct l; discriminate);
    at0 I B; (split; [apply Gen; [reflexivity|apply target_is_cur; auto;
                                  first [exact (proj2 (inv_mreach0 P s I _ M)) | exact (proj2 (Slot0 _ _ Sl))]]
                     |repeat split]).
Qed.

(** S-4.  A collection of the root heap happens only in the phase ... *)
Theorem sam_collect_only_in_phase s s' : sreachable s -> sstep LCollect s s' -> beforeBoot s.
Proof.
  intros R St. inversion St as [l s0 s0' Sh St0 | | | | | | | | |]; subst.
  inversion St0; subst.
  match goal with Rr : running s ?p = true, V : view_ok s ?p ?vb, Bb : bb_view s ?vb = true |- _ =>
    exact (proj1 (sbb_view_running s p vb R Rr V) Bb) end.
Qed.

Lemma scollect_E s s' : sstep LCollect s s' -> step P LCollect s s'.
Proof. intro St. inversion St; subst. assumption. Qed.

(** ... it can always run there ([HM_HH_canCollectRootHeap] holds), ... *)
Theorem sam_root_heap_collectable s : sreachable s -> beforeBoot s ->
  deque s 0 = false /\
  exists tr, thr s (cur s 0) = Some tr /\ th_depth tr = Some 0 /\ th_heap tr = Some H /\ hdepth s H = 0.
Proof.
  intros R B. destruct (sam_invariant s R B) as [I _]. split; [apply (i_deque _ _ I)|].
  destruct (i_holder _ _ I) as (tr & c & T & Hh & Hd & _). exists tr. split; [auto|]. split; [auto|].
  split; [auto|]. exact (proj2 (i_hH _ _ I)).
Qed.

(** ... and it is safe: nothing reachable from the roots (the globals, every [GC_state] slot,
    every processor's current thread) is freed; only unreachable objects of H are; the other
    processors' initial objects are untouched; no pointer is left to a freed object; and the
    invariant holds after it. *)
Theorem sam_collection_safe s s' : sreachable s -> sstep LCollect s s' ->
  (forall o, reachFrom s (root P s) o -> live s' o) /\
  (forall o, live s o -> ~ live s' o -> ~ isQ o /\ ~ reachFrom s (root P s) o) /\
  (forall o, isQ o -> objs s' o = objs s o) /\
  (forall a b, edge s' a b -> live s' a -> live s' b) /\
  beforeBoot s' /\ SInv s'.
Proof.
  intros R St0. pose proof (sam_collect_only_in_phase s s' R St0) as B.
  destruct (sam_invariant s R B) as [I K].
  pose proof (scollect_E s s' St0) as St.
  assert (B' : beforeBoot s').
  { pose proof (step_F P _ _ _ St ltac:(discriminate) ltac:(discriminate) ltac:(discriminate) ltac:(discriminate)) as E.
    unfold F in E. injection E as E1 E2 _. unfold beforeBoot. rewrite E1, E2. exact B. }
  pose proof (sinv_step _ _ _ (conj I K) B B' St0) as SI'. pose proof (proj1 SI') as I'.
  inversion St; subst.
  match goal with Rr : running s ?p = true |- _ => pose proof (inv_p0 P s I p B Rr); subst p end.
  match goal with T : thr s (cur s 0) = Some tr, Hh0 : th_heap tr = Some h |- _ =>
    pose proof (inv_holder_heap P s I tr T) as Hh; rewrite Hh in Hh0; injection Hh0 as <- end.
  split; [|split; [|split; [|split; [|split]]]]; auto.
  - intros o Ro. eapply collect_keeps_reachable; eauto.
  - intros o Lo Lo'. eapply collect_frees; eauto.
  - intros o Qo. eapply col_objs_Q; eauto.
  - intros a b Eab La. exact (proj1 (i_edge _ _ I' a b Eab La)).
Qed.

(** S-5.  What ends the phase: the boot ([GC_HH_setDepth] moving the original thread off depth
    0, or [Parallel_init]), or the first [GC_copyThread].  The invariant holds just before. *)
Theorem sam_phase_end l s s' : sreachable s -> beforeBoot s -> sstep l s s' -> ~ beforeBoot s' ->
  SInv s /\
  ((l = LSetDepth /\ bootStarted s' = true) \/ (l = LParallelInit /\ procInit s' = true) \/
   (l = LCopyEnd /\ bootStarted s' = true)).
Proof.
  intros R B St NB'. pose proof (sam_invariant s R B) as SI. split; [exact SI|].
  destruct SI as [I K].
  destruct St as [l s s' Sh St
                 | s p vb o so cs ct h' src trs tr Pp Rp V
                 | s p t Pp Rp M Ok | s p hT Pp Rp Sv Sl Ok | s p t Pp Rp Sl Ok
                 | s p hT Pp Rp Is Sv Sl Ok | s p hT Pp Rp Is Sv Sl Ok | s p t Pp Rp Is M Ok
                 | s p t tt tc hh Pp Rp M Tt Nt Hh | s p t hh hc tc Pp Rp Sl Ab];
    try (exfalso; apply NB'; exact B).
  - assert (R1 : forall X : Prop, (F s' = F s -> X)) .
    { intros X E. exfalso. unfold F in E. injection E as E1 E2 _. apply NB'. unfold beforeBoot. rewrite E1, E2. exact B. }
    destruct l; try discriminate Sh;
      try (apply R1; apply (step_F P _ _ _ St); discriminate).
    + left. split; [reflexivity|].
      destruct (bootStarted s') eqn:E; [reflexivity|]. exfalso. apply NB'. split; [exact E|].
      inversion St; subst. cbv zeta.
      destruct (bb_view s vb && Nat.ltb 0 d && match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end);
        simpl; exact (proj2 B).
    + right; left. split; [reflexivity|]. inversion St; subst. destruct B as [_ Pi]. rewrite Pi. reflexivity.
    + exfalso. inversion St; subst. destruct B as [_ Pi]. congruence.
    + exfalso. inversion St; subst. destruct B as [B1 B2].
      match goal with X : bootStarted s = true \/ procInit s = true |- _ => destruct X; congruence end.
  - right; right. split; [reflexivity|]. at0 I B. cbv zeta.
    rewrite (proj2 (bb_view0 s vb V) B). reflexivity.
Qed.

(** S-6.  The first thread copy in the phase ends it: the cliff. *)
Theorem sam_copy_ends_phase s s' : sreachable s -> beforeBoot s -> sstep LCopyEnd s s' -> ~ beforeBoot s'.
Proof.
  intros R B St [B1 _]. destruct (sam_invariant s R B) as [I K].
  inversion St as [l s0 s0' Sh St0 | s0 p vb o so cs ct h' src trs tr Pp Rp V | | | | | | | |]; subst.
  - discriminate Sh.
  - at0 I B. cbv zeta in B1. rewrite (proj2 (bb_view0 s vb V) B) in B1. simpl in B1. discriminate.
Qed.

(** S-7.  Once the phase has ended, the root heap is never collected again, whatever runs. *)
Inductive sstar : St -> St -> Prop :=
| sstar_refl s : sstar s s
| sstar_step s l s1 s2 : sstar s s1 -> sstep l s1 s2 -> sstar s s2.

Lemma sstar_reachable s s1 : sreachable s -> sstar s s1 -> sreachable s1.
Proof.
  intros R St. induction St as [s|s l s1 s2 St IH S2]; [exact R|].
  exact (sreach_step P s1 l s2 (IH R) S2).
Qed.

Lemma sstar_after s s1 : ~ beforeBoot s -> sstar s s1 -> ~ beforeBoot s1.
Proof.
  intros NB St. induction St as [|s l s1 s2 St IH S2]; [exact NB|].
  intro B2. apply (IH NB). exact (sam_phase_prefix l s1 s2 S2 B2).
Qed.

Theorem sam_no_collection_after s s1 s2 :
  sreachable s -> ~ beforeBoot s -> sstar s s1 -> ~ sstep LCollect s1 s2.
Proof.
  intros R NB St C. apply (sstar_after s s1 NB St).
  exact (sam_collect_only_in_phase s1 s2 (sstar_reachable s s1 R St) C).
Qed.

(** S-8.  In the phase S is a fragment of E: a step of S that stays in the phase is a step of
    E's model, or a switch to the running thread.  (E's collection, counters and invariant are
    S's; what E adds is what happens when a second thread exists.) *)
Theorem sam_fragment_of_E l s s' : sreachable s -> beforeBoot s -> beforeBoot s' -> sstep l s s' ->
  step P l s s' \/ (is_sw l = true /\ forall p, cur s' p = cur s p).
Proof.
  intros R B B' St. destruct (sam_invariant s R B) as [I K].
  destruct (is_sw l) eqn:Sw.
  - right. split; [reflexivity|]. exact (proj1 (sam_switch_moves_nothing l s s' R B St Sw)).
  - left. destruct St as [l s s' Sh St
                 | s p vb o so cs ct h' src trs tr Pp Rp V
                 | s p t Pp Rp M Ok | s p hT Pp Rp Sv Sl Ok | s p t Pp Rp Sl Ok
                 | s p hT Pp Rp Is Sv Sl Ok | s p hT Pp Rp Is Sv Sl Ok | s p t Pp Rp Is M Ok
                 | s p t tt tc hh Pp Rp M Tt Nt Hh | s p t hh hc tc Pp Rp Sl Ab];
      try discriminate Sw.
    + exact St.
    + exfalso. at0 I B. cbv zeta in B'. rewrite (proj2 (bb_view0 s vb V) B) in B'.
      destruct B' as [X _]. simpl in X. discriminate.
    + exfalso. at0 I B. pose proof (proj2 (inv_mreach0 P s I t M)) as Qt.
      rewrite (inv_nonQ_thr_heapless P s I t tt Tt Nt Qt) in Hh. discriminate.
    + exfalso. at0 I B. exact (i_abandoned _ _ I 0 hh Ab).
Qed.

(** The counters (E's J5), for the cost layer: the running thread's counters are the ghost
    counters of everything allocated since the last collection of H. *)
Theorem sam_J5 s : sreachable s -> beforeBoot s ->
  (exists tr, thr s (cur s 0) = Some tr /\ th_alloc tr = gAlloc s /\ th_surv tr = gSurv s /\ th_dck tr = true) /\
  (forall t tr, thr s t = Some tr -> t <> cur s 0 -> ~ isQ t -> th_alloc tr = 0 /\ th_surv tr = 0 /\ th_dck tr = false).
Proof.
  intros R B. destruct (sam_invariant s R B) as [I _]. split.
  - destruct (i_holder _ _ I) as (tr & c & T & _ & _ & _ & _ & _ & _ & Dk & Al & Su). exists tr. auto.
  - intros t tr T N Q'. destruct (i_heapless _ _ I t tr T N Q') as (_ & _ & A & S' & D). auto.
Qed.

End Sam.
