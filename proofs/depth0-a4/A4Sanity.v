(** * The A4 layer isn't vacuous, and what the clause [a5] is for.

    - [xinit_exists]: an initial state exists for every processor count.
    - [run_root_label]: a concrete run (two processors) before the boot in which a chunk gets the
      root's state (so [A4_decheck_ok] isn't only about bogus labels), a thread is copied and
      switched to, the root's state moves to it, and a read is taken.
    - [decheck_can_fail_without_a5]: without the clause [a5], a run before the boot can make
      [decheck] say "entangled": the running thread takes the left child's label of a fork
      (decheckSetTid), allocates a chunk, then takes the right child's label.  Even then the read
      barrier returns at its first test and no object is a suspect. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems Sanity Checker A4.

Definition tid0 : Oid -> Tid := fun o => if Nat.eqb o T0 then root_tid else bogus.

Definition x_init (P : nat) : X := mkX (init_state P) tid0 (fun _ => bogus) (fun _ => false).

Theorem xinit_exists P : 0 < P -> exists x, xinit P x.
Proof.
  intros HP. exists (x_init P). split; [exact (init_state_init P HP)|].
  split; [reflexivity|]. split; [intro; left; reflexivity | reflexivity].
Qed.

Lemma x_init_reach a5 : xreach 2 a5 (x_init 2).
Proof.
  apply xr_init. split; [exact (init_state_init 2 ltac:(lia))|].
  split; [reflexivity|]. split; [intro; left; reflexivity | reflexivity].
Qed.

Ltac prem := first [ reflexivity | lia | discriminate
                   | split; [intros _; reflexivity | discriminate]
                   | (intros ? []) ].

(** The sync depths of a thread whose last [decheckSetTid] was the right child at tree depth 1:
    [syncDepths[1] = 1] (decheck.c:155), everything else 0 (new-object.c:149, :264). *)
Definition sd_right : nat -> nat := fun i => if Nat.eqb i 1 then 1 else 0.

(** The two children of a fork from the root (GC_HH_decheckFork, decheck.c:98-125, with
    path 1 and depth 0): path (1 & ~1) | 2 = 2 and (1 | 1) | 2 = 3, depth 0 + 32 + 1 = 33. *)
Definition left_tid : Tid := mkTid 2 33.
Definition right_tid : Tid := mkTid 3 33.

Theorem decheck_can_fail_without_a5 :
  exists x, xreach 2 false x /\ beforeBoot (xs x) /\
    objs (xs x) 10 = Some (mkObj 8 KNormal) /\ mreach (xs x) 0 10 /\
    decheck true sd_right (tid x (cur (xs x) 0)) (lbl x 8) = false /\
    (forall x', xstep 2 false XLRead x x' -> x' = x) /\
    (forall o, susp x o = false).
Proof.
  pose proof (x_init_reach false) as R0.
  (* decheckSetTid(left) before the boot: allowed only without the clause *)
  eassert (R1 : xreach 2 false _).
  { eapply xr_step; [exact R0|]. eapply (XSetTid 2 false _ _ _ _ 0 false left_tid); prem. }
  (* HM_HH_extend: chunk 8 gets the left label *)
  eassert (R2 : xreach 2 false _).
  { eapply xr_step; [exact R1|]. eapply (XExtend 2 false _ _ _ _ 0 8 0 9 _ H 0); prem. }
  (* an object (10) in chunk 8 *)
  eassert (R3 : xreach 2 false _).
  { eapply xr_step; [exact R2|]. eapply (XAlloc 2 false _ _ _ _ 0 10 0 (fun _ => False) _ 8); prem. }
  (* decheckSetTid(right) *)
  eassert (R4 : xreach 2 false _).
  { eapply xr_step; [exact R3|]. eapply (XSetTid 2 false _ _ _ _ 0 false right_tid); prem. }
  eexists. split; [exact R4|].
  assert (B : beforeBoot (xs ltac:(match type of R4 with xreach _ _ ?x => exact x end)))
    by (split; reflexivity).
  split; [exact B|]. split; [reflexivity|]. split.
  { apply (mr_edge _ 0 S0 10).
    - apply (mr_edge _ 0 T0 S0); [exact (mr_cur _ 0) | cbn; auto 10].
    - cbn; auto 10. }
  split; [vm_compute; reflexivity|]. split.
  - intros x' St. exact (A4_read_changes_nothing 2 ltac:(lia) false _ x' R4 B St).
  - exact (A4_no_suspects_without_a5 2 ltac:(lia) false _ R4 B).
Qed.

(** With the clause: a chunk gets the root's state (HM_HH_extend), a thread is copied (its
    stack's chunk gets the current chunk's state, the thread DECHECK_BOGUS_TID) and switched
    to (it gets the root's state, the old thread DECHECK_BOGUS_TID), then a read is taken; every
    step is before the boot. *)
Theorem run_root_label :
  exists x x', xreach 2 true x /\ xstep 2 true XLRead x x' /\ beforeBoot (xs x) /\
    lbl x 8 = root_tid /\ lbl x 4 = root_tid /\ cur (xs x) 0 = 4 /\
    tid x 4 = root_tid /\ tid x T0 = bogus /\
    is_bogus (tid x 4) = false /\ is_bogus (lbl x 8) = false.
Proof.
  pose proof (x_init_reach true) as R0.
  eassert (R1 : xreach 2 true _).
  { eapply xr_step; [exact R0|]. eapply (XExtend 2 true _ _ _ _ 0 8 0 9 _ H 0); prem. }
  eassert (R2 : xreach 2 true _).
  { eapply xr_step; [exact R1|]. eapply (XCopyBegin 2 true _ _ _ _ 0 T0); try prem.
    exact (mr_cur _ 0). }
  eassert (R3 : xreach 2 true _).
  { eapply xr_step; [exact R2|].
    eapply (XCopyEnd 2 true _ _ _ _ 0 false 4 5 4 5 2 0 T0 _ _ H 8); prem. }
  eassert (R4 : xreach 2 true _).
  { eapply xr_step; [exact R3|].
    eapply (XSwitch 2 true _ _ _ _ 0 false 4 (mkFresh 3 6 6 7)); try prem.
    - apply (mr_edge _ 0 S0 4).
      + apply (mr_edge _ 0 T0 S0); [exact (mr_cur _ 0) | cbn; auto 10].
      + cbn; auto 10.
    - eexists; split; reflexivity.
    - repeat split; try reflexivity. discriminate. }
  eexists. eexists. split; [exact R4|]. split.
  { eapply (XRead 2 true _ _ _ _ 0 4 4 H _ true (fun _ => 0) (fun _ => False) (fun _ _ => False) (fun _ => false));
      try prem.
    - exact (mr_cur _ 0).
    - exact (mr_cur _ 0). }
  split; [split; reflexivity|].
  repeat split; vm_compute; reflexivity.
Qed.
