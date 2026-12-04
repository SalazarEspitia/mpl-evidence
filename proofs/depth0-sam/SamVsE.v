(** * Design S against design E: where S falls short.

    In the collecting phase S is a fragment of E ([sam_fragment_of_E]).  The difference is the
    first [GC_copyThread]: in E the phase goes on and the root heap stays collectable; in S the
    phase ends there, and the root heap is never collected again. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems Sanity.
From D0S Require Import SamModel SamSafety.

Section General.
Variable P : nat.
Hypothesis HP : 0 < P.

(** What S covers: as long as the program makes no thread copy and doesn't boot the scheduler,
    the phase goes on (and by [sam_root_heap_collectable] the root heap stays collectable). *)
Theorem sam_phase_persists l s s' : sreachable P s -> beforeBoot s -> sstep P l s s' ->
  l <> LCopyEnd -> l <> LSetDepth -> l <> LParallelInit -> beforeBoot s'.
Proof.
  intros R B St N1 N2 N3.
  assert (D : beforeBoot s' \/ ~ beforeBoot s').
  { unfold beforeBoot. destruct (bootStarted s'), (procInit s'); intuition congruence. }
  destruct D as [D|D]; [exact D|].
  destruct (sam_phase_end P HP l s s' R B St D) as (_ & [[L _]|[[L _]|[L _]]]); congruence.
Qed.

(** E: a thread copy before the boot leaves the phase on, and [HM_HH_canCollectRootHeap] holds
    after it. *)
Theorem E_copy_keeps_phase s s' : reachable P s -> beforeBoot s -> step P LCopyEnd s s' ->
  beforeBoot s' /\ deque s' 0 = false /\
  exists tr, thr s' (cur s' 0) = Some tr /\ th_depth tr = Some 0 /\ th_heap tr = Some H /\ hdepth s' H = 0.
Proof.
  intros R B St. assert (B' : beforeBoot s').
  { pose proof (step_F P _ _ _ St ltac:(discriminate) ltac:(discriminate) ltac:(discriminate) ltac:(discriminate)) as E.
    unfold F in E. injection E as E1 E2 _. unfold beforeBoot. rewrite E1, E2. exact B. }
  split; [exact B'|].
  exact (S4_root_heap_collectable P HP s' (reach_step P s LCopyEnd s' R St) B').
Qed.

(** S: a thread copy in the phase is a cliff.  Whatever runs after it, no collection of the
    root heap is a step again. *)
Theorem S_copy_is_a_cliff s s' s1 s2 : sreachable P s -> beforeBoot s -> sstep P LCopyEnd s s' ->
  sstar P s' s1 -> ~ sstep P LCollect s1 s2.
Proof.
  intros R B St Sr. apply (sam_no_collection_after P HP s' s1 s2); auto.
  - eapply sreach_step; eauto.
  - exact (sam_copy_ends_phase P HP s s' R B St).
Qed.

End General.

(** ** A concrete program, two processors: copy the original thread (GC_copyThread, both
    halves), as [MLton.Thread.Basic.copy] does, and as the basis does for the C-call handler
    threads of a program that has an [_export] and for the signal handler threads. *)

Definition s0 : St := init_state 2.
Definition s1 : St := set_slot s0 (upd_slot (slot s0) 0 slSaved (Some T0)).

(** Under S: a heap of its own (heap 2) for the copy, and the flag. *)
Definition s2S : St :=
  let s0' := set_bootStarted (set_slot s1 (upd_slot (slot s1) 0 slSaved None)) true in
  let sa := new_chunk (new_chunk (new_heap s0' 2 0) 4 2 true) 5 2 false in
  let sb := new_obj sa 5 4 KStack (edge sa (th_stack tr0)) in
  let sc := new_obj sb 4 5 (KThread (mkThr (Some 2) (Some 5) (Some 0) 5 0 0 false false true))
                    (fun b => b = 5) in
  add_edge sc (th_stack tr0) 4.

(** Under E: no heap for the copy; its stack in a chunk of its own in H. *)
Definition s2E : St :=
  let s0' := set_slot s1 (upd_slot (slot s1) 0 slSaved None) in
  let sa := new_chunk s0' 4 H true in
  let sb := new_obj sa 5 4 KStack (edge sa (th_stack tr0)) in
  let sc := new_obj sb 4 0 (KThread (mkThr None None (Some 0) 5 0 0 false false true)) (fun b => b = 5) in
  count (add_edge sc (th_stack tr0) 4) 0 0.

Lemma E_step1 : step 2 LCopyBegin s0 s1.
Proof.
  apply SCopyBegin.
  - lia.
  - reflexivity.
  - exact (mr_cur s0 0).
  - unfold thr. simpl. discriminate.
  - reflexivity.
Qed.

Lemma E_step2 : step 2 LCopyEnd s1 s2E.
Proof.
  assert (E : s2E = (let s0' := set_slot s1 (upd_slot (slot s1) 0 slSaved None) in
       if bb_view s1 false then
         let sa := new_chunk s0' 4 H true in
         let sb := new_obj sa 5 4 KStack (edge sa (th_stack tr0)) in
         let sc := new_obj sb 4 0 (KThread (mkThr None None (Some 0) 5 0 0 false false true)) (fun b => b = 5) in
         count (add_edge sc (th_stack tr0) 4) 0 0
       else
         let sa := new_chunk (new_chunk (new_heap s0' 2 0) 4 2 true) 5 2 false in
         let sb := new_obj sa 5 4 KStack (edge sa (th_stack tr0)) in
         let sc := new_obj sb 4 5 (KThread (mkThr (Some 2) (Some 5) (Some 0) 5 0 0 false false false)) (fun b => b = 5) in
         add_edge sc (th_stack tr0) 4)) by reflexivity.
  rewrite E. apply (SCopyEnd 2 s1 0 false 4 5 4 5 2 0 T0 tr0 tr0 H 0); try reflexivity.
  - lia.
  - split; [intros _; reflexivity | discriminate].
  - discriminate.
  - discriminate.
Qed.

Lemma S_step1 : sstep 2 LCopyBegin s0 s1.
Proof. apply MShared; [reflexivity | exact E_step1]. Qed.

Lemma S_step2 : sstep 2 LCopyEnd s1 s2S.
Proof.
  assert (E : s2S =
      (let s0 := set_slot s1 (upd_slot (slot s1) 0 slSaved None) in
       let s0' := if bb_view s1 false then set_bootStarted s0 true else s0 in
       let sa := new_chunk (new_chunk (new_heap s0' 2 0) 4 2 true) 5 2 false in
       let sb := new_obj sa 5 4 KStack (edge sa (th_stack tr0)) in
       let sc := new_obj sb 4 5
                   (KThread (mkThr (Some 2) (Some 5) (Some 0) 5 0 0 false false (bb_view s1 false)))
                   (fun b => b = 5) in
       add_edge sc (th_stack tr0) 4)) by reflexivity.
  rewrite E. apply (MCopyEnd 2 s1 0 false 4 5 4 5 2 T0 tr0 tr0); try reflexivity.
  - lia.
  - split; [intros _; reflexivity | discriminate].
  - discriminate.
  - discriminate.
Qed.

(** The same two steps of the same program.  Under E the phase is still on and the root heap
    can be collected; under S the phase is over and the root heap is never collected again. *)
Theorem copy_run_E :
  reachable 2 s2E /\ beforeBoot s2E /\ deque s2E 0 = false /\
  exists tr, thr s2E (cur s2E 0) = Some tr /\ th_depth tr = Some 0 /\ th_heap tr = Some H /\ hdepth s2E H = 0.
Proof.
  assert (R1 : reachable 2 s1).
  { eapply reach_step; [apply reach_init; exact (init_state_init 2 ltac:(lia)) | exact E_step1]. }
  split; [eapply reach_step; [exact R1 | exact E_step2]|].
  apply (E_copy_keeps_phase 2 ltac:(lia) s1 s2E R1); [split; reflexivity | exact E_step2].
Qed.

Theorem copy_run_S :
  sreachable 2 s2S /\ ~ beforeBoot s2S /\
  forall s3 s4, sstar 2 s2S s3 -> ~ sstep 2 LCollect s3 s4.
Proof.
  assert (R1 : sreachable 2 s1).
  { eapply sreach_step; [apply sreach_init; exact (init_state_init 2 ltac:(lia)) | exact S_step1]. }
  split; [eapply sreach_step; [exact R1 | exact S_step2]|].
  split; [intros [X _]; discriminate X|].
  intros s3 s4. apply (S_copy_is_a_cliff 2 ltac:(lia) s1 s2S s3 s4 R1); [split; reflexivity | exact S_step2].
Qed.
