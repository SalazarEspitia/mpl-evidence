(** * The model is not vacuous: an initial state exists for every processor count, and from
    it a thread can be copied and switched to; a collection can start in every reachable state
    before the boot.  Only [collect_enabled] uses an axiom (classical logic, to decide which
    objects of an arbitrary heap are reachable); nothing in Theorems.v depends on this file. *)

From Stdlib Require Import Arith Lia Bool PeanoNat ClassicalEpsilon.
From D0E Require Import Model Invariant Preserve Theorems.

Section Sanity.
Variable P : nat.
Hypothesis HP : 0 < P.

Definition qtr (p : Proc) : Thr := mkThr (Some (Q p)) (Some (2 * p)) (Some 0) (qstack p) 0 0 false false true.
Definition tr0 : Thr := mkThr (Some H) (Some 0) (Some 0) S0 0 0 true false true.

(** The state initWorld and duplicateWorld leave: objects 0 and 1 (the original thread and its
    stack, chunks 0 and 1 of H), and for p = 1 .. P-1 objects 2p and 2p+1 (chunks 2p and 2p+1 of
    Q_p). *)
Definition init_state : St :=
  mkSt
    (fun o => if Nat.eqb o 0 then Some (mkObj 0 (KThread tr0))
              else if Nat.eqb o 1 then Some (mkObj 1 KStack)
              else if (2 <=? o) && (o <? 2 * P) then
                     (if Nat.even o then Some (mkObj o (KThread (qtr (Nat.div2 o)))) else Some (mkObj o KStack))
              else None)
    (fun a b => (a = 0 /\ b = 1) \/ (2 <= a < 2 * P /\ Nat.even a = true /\ b = S a))
    (fun c => if c <? 2 then Some H else if c <? 2 * P then Some (Nat.div2 c) else None)
    (fun c => if Nat.eqb c 0 then false else if Nat.eqb c 1 then true
              else if c <? 2 * P then negb (Nat.even c) else false)
    (fun h => h <? P) (fun _ => 0) (fun _ _ => False) (fun _ => False) (fun _ => False)
    (fun p => if Nat.eqb p 0 then 0 else 2 * p) (fun _ _ => None) (fun p => Nat.eqb p 0)
    (fun _ => false) (fun _ => false) (fun _ => None) false false 0 0.

Lemma even_2p p : Nat.even (2 * p) = true.
Proof. rewrite Nat.even_mul. reflexivity. Qed.

Lemma even_2p1 p : Nat.even (2 * p + 1) = false.
Proof. rewrite Nat.even_add, even_2p. reflexivity. Qed.

Lemma div2_2p p : Nat.div2 (2 * p) = p.
Proof. apply Nat.div2_double. Qed.

Lemma div2_2p1 p : Nat.div2 (2 * p + 1) = p.
Proof. rewrite Nat.add_1_r. apply Nat.div2_succ_double. Qed.

Lemma init_state_init : init P init_state.
Proof.
  assert (Rng : forall p, 1 <= p < P -> (2 <=? 2 * p) && (2 * p <? 2 * P) = true /\
                                        (2 <=? 2 * p + 1) && (2 * p + 1 <? 2 * P) = true).
  { intros p Hp. split; apply andb_true_intro; split; [apply Nat.leb_le | apply Nat.ltb_lt | apply Nat.leb_le | apply Nat.ltb_lt]; lia. }
  unfold init. split; [|split; [|split; [|split; [|split; [|split]]]]].
  - exists 0, 1. simpl. repeat split; reflexivity.
  - intros p Hp. destruct (Rng p Hp) as [R1 R2]. exists (2 * p), (2 * p + 1).
    unfold qthread, qstack, init_state. cbn [objs chk single cur hlive hdepth edge].
    destruct (Nat.eqb_spec (2 * p) 0); [lia|]. destruct (Nat.eqb_spec (2 * p) 1); [lia|].
    destruct (Nat.eqb_spec (2 * p + 1) 0); [lia|]. destruct (Nat.eqb_spec (2 * p + 1) 1); [lia|].
    rewrite R1, R2, even_2p, even_2p1, div2_2p.
    replace (2 * p <? 2) with false by (symmetry; apply Nat.ltb_ge; lia).
    replace (2 * p + 1 <? 2) with false by (symmetry; apply Nat.ltb_ge; lia).
    replace (2 * p <? 2 * P) with true by (symmetry; apply Nat.ltb_lt; lia).
    replace (2 * p + 1 <? 2 * P) with true by (symmetry; apply Nat.ltb_lt; lia).
    rewrite div2_2p1. unfold Q.
    destruct (Nat.eqb_spec p 0); [lia|].
    split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
    split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
    split; [apply Nat.ltb_lt; lia|]. split; [reflexivity|]. split.
    + intro b. split.
      * intros [[E _] | (_ & _ & E)]; [lia|]. rewrite E. lia.
      * intros ->. right. split; [lia|]. split; [first [apply even_2p | reflexivity] | lia].
    + intros b [[E _] | (_ & E & _)]; [lia|]. first [discriminate | rewrite even_2p1 in E; discriminate].
  - intros o ob E N0 N1 Qo. exfalso. unfold init_state in E. cbn [objs] in E.
    destruct (Nat.eqb_spec o 0); [contradiction|]. destruct (Nat.eqb_spec o 1); [contradiction|].
    rewrite (isQ_iff P o) in Qo.
    destruct ((2 <=? o) && (o <? 2 * P)) eqn:R; [|discriminate].
    apply andb_prop in R as [R1 R2]. apply Nat.leb_le in R1. apply Nat.ltb_lt in R2. lia.
  - intro b. simpl. unfold T0, S0. split; [intros [[_ E] | (E & _)]; [exact E | lia] | intros ->; left; auto].
  - intros a b Eab La Qa. rewrite (isQ_iff P a) in Qa. simpl in Eab.
    destruct Eab as [[-> ->] | (Ra & _)]; [|lia].
    split; [unfold live; simpl; discriminate | rewrite (isQ_iff P); lia].
  - intros g G. destruct G.
  - repeat split; try reflexivity; try (intros; reflexivity); try (intros ? ? X; exact X);
      try (intros ? X; exact X); try (apply Nat.ltb_lt; exact HP).
Qed.

Theorem init_exists : exists s, init P s.
Proof. exists init_state. exact init_state_init. Qed.

(** A collection of the root heap can start in every reachable state before the boot, given a
    free chunk for its to-space. *)
Theorem collect_enabled s tc : reachable P s -> beforeBoot s -> chk s tc = None ->
  exists s', step P LCollect s s'.
Proof.
  intros R B Ct.
  destruct (S4_root_heap_collectable P HP s R B) as (Dq & tr & T & Hd & Hh & HdH).
  destruct (reachable_running P HP s R) as [R0 _].
  set (Lv := fun o => if excluded_middle_informative (creach P s H o) then true else false).
  set (Kc := fun c => if excluded_middle_informative
                           (exists o ob, objs s o = Some ob /\ o_chunk ob = c /\ creach P s H o) then true else false).
  exists (collect s 0 H Lv Kc (fun c => Nat.eqb c tc) (fun _ => tc) tc 0).
  apply (SCollect P s 0 (bootStarted s) H tr Lv Kc (fun c => Nat.eqb c tc) (fun _ => tc) tc 0).
  - exact HP.
  - exact R0.
  - split; [intros _; reflexivity | auto].
  - exact Dq.
  - unfold bb_view. destruct B as [B1 B2]. rewrite B1, B2. reflexivity.
  - exact T.
  - exact Hd.
  - exact Hh.
  - exact HdH.
  - intro o. unfold Lv. destruct (excluded_middle_informative (creach P s H o)); split; congruence || tauto.
  - intro c. unfold Kc. destruct (excluded_middle_informative _); split; congruence || tauto.
  - intros c E. apply Nat.eqb_eq in E. subst. exact Ct.
  - intro. apply Nat.eqb_refl.
  - apply Nat.eqb_refl.
Qed.

End Sanity.

(** A concrete run, for two processors: from the start, copy the original thread
    (GC_copyThread, both halves), then switch to the copy (Prim.switchTo).  Every step is
    before the boot, and the switch changes the running thread: S2 is not vacuous. *)
Section Run.
Let P2 := 2.
Let HP2 : 0 < P2 := ltac:(unfold P2; lia).

Let s0 := init_state P2.
Let s1 := set_slot s0 (upd_slot (slot s0) 0 slSaved (Some T0)).

Lemma run_step1 : step P2 LCopyBegin s0 s1.
Proof.
  apply SCopyBegin.
  - exact HP2.
  - reflexivity.
  - exact (mr_cur s0 0).
  - unfold thr. simpl. discriminate.
  - reflexivity.
Qed.

Let tnew := mkThr None None (Some 0) 5 0 0 false false true.
Let s2 :=
  let s0' := set_slot s1 (upd_slot (slot s1) 0 slSaved None) in
  let sa := new_chunk s0' 4 H true in
  let sb := new_obj sa 5 4 KStack (edge sa (th_stack (tr0))) in
  let sc := new_obj sb 4 0 (KThread tnew) (fun b => b = 5) in
  count (add_edge sc (th_stack tr0) 4) 0 0.

Lemma run_step2 : step P2 LCopyEnd s1 s2.
Proof.
  assert (E : s2 = (let s0' := set_slot s1 (upd_slot (slot s1) 0 slSaved None) in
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
  rewrite E. apply (SCopyEnd P2 s1 0 false 4 5 4 5 2 0 T0 tr0 tr0 H 0); try reflexivity.
  - exact HP2.
  - split; [intros _; reflexivity | discriminate].
  - discriminate.
  - discriminate.
Qed.

Let fr := mkFresh 3 6 6 7.

Lemma run_step3 : step P2 LSwitch s2 (gc_switch s2 0 false 4 fr).
Proof.
  apply SSwitch.
  - exact HP2.
  - reflexivity.
  - split; [intros _; reflexivity | discriminate].
  - (* the copy is held by the running thread's stack *)
    apply (mr_edge s2 0 1 4); [apply (mr_edge s2 0 0 1); [exact (mr_cur s2 0) | simpl; auto] | simpl; auto].
  - exists tnew. split; reflexivity.
  - repeat split; try reflexivity. discriminate.
Qed.

Theorem run_switches :
  reachable P2 (gc_switch s2 0 false 4 fr) /\ beforeBoot (gc_switch s2 0 false 4 fr) /\
  cur (gc_switch s2 0 false 4 fr) 0 = 4 /\ cur s2 0 = T0.
Proof.
  split.
  - eapply reach_step; [eapply reach_step; [eapply reach_step; [apply reach_init|]|]|].
    + exact (init_state_init P2 HP2).
    + exact run_step1.
    + exact run_step2.
    + exact run_step3.
  - split; [split; reflexivity|]. split; reflexivity.
Qed.

End Run.
