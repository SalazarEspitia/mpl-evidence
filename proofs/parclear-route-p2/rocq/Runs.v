(** * Runs: without the route (main 8fc581924), the window frees a chunk under an entry
    held by a grain; the stale uncount then lets a CC free an unrelated chunk with a live
    entry; without PR 278 a CC frees a chunk under an entry.  With the route and PR 278, a
    full parallel clear and a collection after it (non-vacuity). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Theorems.

Lemma reach_cons route keep s0 s1 s :
  step route keep s0 s1 -> reach route keep s1 s -> reach route keep s0 s.
Proof.
  intros H R. induction R as [|s s' R IH St].
  - eapply RS; [apply R0|exact H].
  - eapply RS; [exact IH|exact St].
Qed.

(** A new object's name is fresh: no word of a concrete state is a header of it. *)
Ltac fresh_obj :=
  let H := fresh "H" in
  intros ? ? ? ? H; cbn in H;
  repeat (match type of H with context [Nat.eqb ?x ?y] => destruct (Nat.eqb x y) end; cbn in H);
  discriminate.

(** Chunk 1 is in T's heap at depth 2; object 1, at its slot 0, is a suspect, its entry in
    T's list at depth 2, counted.  T's floor is 1. *)
Definition s0 : state :=
  mkS (fun c => c =? 1) (fun c => if c =? 1 then 1 else 0) (fun c => if c =? 1 then 1 else 0)
      (fun c => if c =? 1 then 2 else 0) (fun _ => false) [mkE 1 1 1 (PList 0 2) 0] [] 1 None
      (fun c a => if (c =? 1) && (a =? 0) then WObj 1 true None else WNone) false 0
      (fun _ _ => 0).

Lemma s0_inv route : Inv route 1 s0.
Proof.
  apply inv_init; try reflexivity.
  - intros e [<-|[]]. split; [split; reflexivity|reflexivity].
  - intros c Hc. lazy in Hc. destruct c as [|[|c]]; try discriminate. reflexivity.
Qed.

(** The run on main, steps 1-5: the parallel clear at depth 2 (S.sml:988-993), the take
    (es.c:229-231), a thief's grain reads the header (es.c:278), T allocates and its
    local collection claims depth 2 (its floor is 1) and frees chunk 1 (hhc.c:744): the
    entry the grain holds is not in any list it walks. *)
Ltac run_main_window :=
  eapply reach_cons; [apply (SPush false true s0 2); reflexivity|];
  eapply reach_cons;
  [eapply (STake false true _ 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
   lazy; intros e [He|[]] _; subst e; lia|];
  eapply reach_cons; [eapply (SGrainRead false true _ [] (mkE 1 1 1 (PCS 2) 0) [] 2); reflexivity|];
  eapply reach_cons; [eapply (SGcBegin false true _ 2); [reflexivity|lazy; lia]|].

(** P1 fails: the grain's CAS (es.c:289) is on a freed chunk. *)
Theorem main_window_P1 :
  exists s, reach false true s0 s /\
    exists e, In e (ents s) /\ ew e = PHeld 2 (WObj 1 true None) /\ ~ valid s e.
Proof.
  eexists. split.
  - run_main_window.
    eapply reach_cons;
    [eapply (SGcFree false true _ 1 2); [reflexivity|reflexivity|reflexivity|lazy; lia|];
     lazy; intros e [He|[]] _; subst e; reflexivity|].
    apply R0.
  - exists (mkE 1 1 1 (PHeld 2 (WObj 1 true None)) 0). simpl. split; [left; reflexivity|].
    split; [reflexivity|]. intros [H _]. discriminate.
Qed.

(** The free sees count 1: the debug assertion (chunk.c:189, 548946fe0) fires. *)
Theorem main_free_nonzero :
  exists s s', reach false true s0 s /\ step false true s s' /\
    live s 1 = true /\ live s' 1 = false /\ cnt s 1 = 1.
Proof.
  eexists. eexists. split; [|split].
  - run_main_window. apply R0.
  - eapply (SGcFree false true _ 1 2); [reflexivity|reflexivity|reflexivity|lazy; lia|].
    lazy; intros e [He|[]] _; subst e; reflexivity.
  - split; [reflexivity|split; reflexivity].
Qed.

(** Count drift, then upstream issue 261's failure on a chunk the window never touched:
    after the free, the block is a chunk again (chunk.c:112, count 0) and another thread
    allocates object 2 at the same address and adds a suspect entry for it (count 1); the
    grain's CAS succeeds on the word there (it clears object 2's suspect bit) and its
    uncount (es.c:291) lands on the new chunk (count 0); a CC frees that chunk under PR
    278's rule (cc.c:1030), while the new entry still points into it. *)
Theorem main_drift_cc :
  exists s, reach false true s0 s /\
    exists e, In e (ents s) /\ ew e = PList 1 1 /\ ~ valid s e.
Proof.
  eexists. split.
  - run_main_window.
    eapply reach_cons;
    [eapply (SGcFree false true _ 1 2); [reflexivity|reflexivity|reflexivity|lazy; lia|];
     lazy; intros e [He|[]] _; subst e; reflexivity|].
    eapply reach_cons; [eapply (SGcPass false true _ 2); reflexivity|].
    eapply reach_cons; [eapply (SGcEnd false true _ 2); [reflexivity| |reflexivity];
                        lazy; intros e L [He|[]] Hw; subst e; discriminate|].
    eapply reach_cons; [eapply (SAlloc false true _ 1 1 false); [reflexivity|discriminate]|].
    eapply reach_cons; [eapply (SAllocObj false true _ 1 0 2); [reflexivity|reflexivity|]; fresh_obj|].
    eapply reach_cons; [eapply (SAdd false true _ 2 1 1 1 0 false None); reflexivity|].
    eapply reach_cons;
    [eapply (SGrainClear false true _ [mkE 2 1 2 (PList 1 1) 0]
               (mkE 1 1 1 (PHeld 2 (WObj 1 true None)) 0) [] 2); reflexivity|].
    eapply reach_cons; [eapply (SCcFree false true _ 1); [reflexivity|reflexivity|]; intros _; reflexivity|].
    apply R0.
  - exists (mkE 2 1 2 (PList 1 1) 0). simpl. split; [left; reflexivity|]. split; [reflexivity|].
    intros [H _]. discriminate.
Qed.

(** Without PR 278 (with or without the route), a CC frees a chunk under another thread's
    entry (upstream issue 261), from a state where the invariant holds. *)
Definition s0x : state :=
  mkS (fun c => c =? 1) (fun c => if c =? 1 then 1 else 0) (fun c => if c =? 1 then 1 else 0)
      (fun c => if c =? 1 then 1 else 0) (fun _ => false) [mkE 1 1 1 (PList 1 1) 0] [] 1 None
      (fun c a => if (c =? 1) && (a =? 0) then WObj 1 true None else WNone) false 0
      (fun _ _ => 0).

Theorem nokeep_cc :
  Inv true 1 s0x /\
  exists s, reach true false s0x s /\ exists e, In e (ents s) /\ ~ valid s e.
Proof.
  split.
  - apply inv_init; try reflexivity.
    + intros e [<-|[]]. split; [split; reflexivity|reflexivity].
    + intros c Hc. lazy in Hc. destruct c as [|[|c]]; try discriminate. reflexivity.
  - eexists. split.
    + eapply reach_cons; [eapply (SCcFree true false s0x 1); [reflexivity|reflexivity|discriminate]|].
      apply R0.
    + exists (mkE 1 1 1 (PList 1 1) 0). simpl. split; [left; reflexivity|]. intros [H _]. discriminate.
Qed.

(** Non-vacuity of the route: the same start, the parallel clear raises the floor to 3
    (S.sml:998), the grain clears the entry, commit, delete and restore (S.sml:1029), and
    then a local collection at depth 2 frees chunk 1 with count 0. *)
Theorem route_run :
  exists s, reach true true s0 s /\ live s 1 = false /\ floor s = 1 /\ ents s = [] /\ stk s = [].
Proof.
  eexists. split.
  - eapply reach_cons; [apply (SPush true true s0 2); reflexivity|].
    eapply reach_cons;
    [eapply (STake true true _ 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
     lazy; intros e [He|[]] _; subst e; lia|].
    eapply reach_cons; [eapply (SGrainRead true true _ [] (mkE 1 1 1 (PCS 2) 0) [] 2); reflexivity|].
    eapply reach_cons;
    [eapply (SGrainClear true true _ [] (mkE 1 1 1 (PHeld 2 (WObj 1 true None)) 0) [] 2); reflexivity|].
    eapply reach_cons; [eapply (SCommit true true _ (mkF 2 1) []); reflexivity|].
    eapply reach_cons; [eapply (SPop true true _ (mkF 2 1) []); [reflexivity|reflexivity|];
                        right; lazy; intros e []|].
    eapply reach_cons; [eapply (SGcBegin true true _ 2); [reflexivity|lazy; lia]|].
    eapply reach_cons; [eapply (SGcFree true true _ 1 2); [reflexivity|reflexivity|reflexivity|lazy; lia|];
                        lazy; intros e []|].
    eapply reach_cons; [eapply (SGcPass true true _ 2); reflexivity|].
    eapply reach_cons; [eapply (SGcEnd true true _ 2); [reflexivity| |reflexivity]; lazy; intros e L []|].
    apply R0.
  - split; [reflexivity|split; [reflexivity|split; reflexivity]].
Qed.

(** And during that run's window the floor is 3: a collection could not have claimed 2. *)
Theorem route_window_floor :
  exists s, reach true true s0 s /\ stk s = [mkF 2 1] /\ floor s = 3 /\
    ents s = [mkE 1 1 1 (PHeld 2 (WObj 1 true None)) 0] /\ forall m, floor s <= m -> 2 < m.
Proof.
  eexists. split.
  - eapply reach_cons; [apply (SPush true true s0 2); reflexivity|].
    eapply reach_cons;
    [eapply (STake true true _ 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
     lazy; intros e [He|[]] _; subst e; lia|].
    eapply reach_cons; [eapply (SGrainRead true true _ [] (mkE 1 1 1 (PCS 2) 0) [] 2); reflexivity|].
    apply R0.
  - split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|]. simpl. intros m H. lia.
Qed.
