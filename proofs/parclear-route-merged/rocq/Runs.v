(** * Runs.  Without the route (main 8fc581924), the window frees a chunk under an entry
    held by a grain; the stale uncount then lets a CC free an unrelated chunk with a live
    entry; without PR 278 a CC frees a chunk under an entry; without ownership (C4) another
    thread's collection frees a chunk under a clear-set entry, with the route on.  With the
    route, PR 278 and ownership: a full parallel clear and a collection after it; and two
    threads with their clear sets out at once while the clearing thread (one level deeper)
    and a thief each collect (non-vacuity). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Theorems.

Lemma reach_cons route keep own s0 s1 s :
  step route keep own s0 s1 -> reach route keep own s1 s -> reach route keep own s0 s.
Proof.
  intros H R. induction R as [|s s' R IH St].
  - eapply RS; [apply R0|exact H].
  - eapply RS; [exact IH|exact St].
Qed.

(** Thread 0 is T: the root, at depth 2, floor 1.  Thread 1 is the task stolen at T's
    fork at depth 1, also at depth 2, floor 1.  No other thread exists yet. *)
Definition th0 : nat -> thread :=
  fun t => if t =? 0 then mkT true None 2 1 1 [] None false 0
           else if t =? 1 then mkT true (Some (0, 1)) 2 1 1 [] None false 0
           else mkT false None 0 1 1 [] None false 0.

(** The words of a state where object 1 is at slot 0 of chunk 1, a suspect, not pinned. *)
Definition wd1 : nat -> nat -> word :=
  fun c a => if (c =? 1) && (a =? 0) then WObj 1 true None else WNone.

(** A new object's name is fresh: no word of a concrete state is a header of it. *)
Ltac fresh_obj :=
  let H := fresh "H" in
  intros ? ? ? ? H; cbn in H; try (unfold wd1 in H; cbn in H);
  repeat (match type of H with context [Nat.eqb ?x ?y] => destruct (Nat.eqb x y) end; cbn in H);
  discriminate.

(** Chunk 1 is in T's heap at depth 2; object 1, at its slot 0, is a suspect, its entry in
    T's list at depth 2, counted. *)
Definition s0 : state :=
  mkS (fun c => c =? 1) (fun c => if c =? 1 then 1 else 0) (fun c => if c =? 1 then 1 else 0)
      (fun c => if c =? 1 then 2 else 0) (fun _ => 0) (fun _ => false)
      [mkE 1 1 1 (PList 0 2) 0] th0 wd1 (fun _ _ => (0, 0)).

Lemma s0_inv route : Inv route s0.
Proof.
  apply inv_init.
  - intros e [<-|[]]. split; [split; reflexivity|reflexivity].
  - intros c Hc. lazy in Hc. destruct c as [|[|c]]; try discriminate. reflexivity.
  - intros t. destruct t as [|[|t]]; repeat split.
  - intros c. reflexivity.
  - intros x p F Ha Hp. destruct x as [|[|x]]; lazy in Ha, Hp.
    + discriminate Hp.
    + injection Hp as E1 E2. subst p F. lazy. lia.
    + discriminate Ha.
Qed.

(** The deque's part of a collection's scope, for the threads of these runs. *)
Ltac scope_tac :=
  split;
  [ intros p F Hp; lazy in Hp;
    first [discriminate Hp | (injection Hp; intros; subst; lazy; lia)]
  | intros x F Ha Hp; destruct x as [|[|[|x]]]; lazy in Ha, Hp;
    first [discriminate Ha | discriminate Hp | (injection Hp; intros; subst; lazy; lia)] ].

(** The run on main, steps 1-4: the parallel clear at depth 2 (S.sml:988-993), the take
    (es.c:229-231), a thief's grain reads the header (es.c:278), T's local collection
    claims depth 2 (its floor is 1).  It then frees chunk 1 (hhc.c:744): the entry the
    grain holds is not in any list it walks. *)
Ltac run_window r k o :=
  eapply reach_cons; [apply (SPush r k o s0 0 2); reflexivity|];
  eapply reach_cons;
  [eapply (STake r k o _ 0 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
   lazy; intros e [He|[]] _; subst e; split; [reflexivity|simpl; lia]|];
  eapply reach_cons;
  [eapply (SGrainRead r k o _ [] (mkE 1 1 1 (PCS 0 2) 0) [] 0 2); reflexivity|].

Ltac run_main_window :=
  run_window false true true;
  eapply reach_cons;
  [eapply (SGcBegin false true true _ 0 2); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|].

Ltac main_free :=
  eapply (SGcFree false true true _ 0 1 2);
  [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
  lazy; intros e [He|[]] _; subst e; reflexivity.

(** P1 fails: the grain's CAS (es.c:289) is on a freed chunk. *)
Theorem main_window_P1 :
  exists s, reach false true true s0 s /\
    exists e, In e (ents s) /\ ew e = PHeld 0 2 (WObj 1 true None) /\ ~ valid s e.
Proof.
  eexists. split.
  - run_main_window. eapply reach_cons; [main_free|]. apply R0.
  - exists (mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0). simpl. split; [left; reflexivity|]. split; [reflexivity|].
    intros [H _]. discriminate.
Qed.

(** The free sees count 1: the debug assertion (chunk.c:189, 548946fe0) fires. *)
Theorem main_free_nonzero :
  exists s s', reach false true true s0 s /\ step false true true s s' /\
    live s 1 = true /\ live s' 1 = false /\ cnt s 1 = 1.
Proof.
  eexists. eexists. split; [|split].
  - run_main_window. apply R0.
  - main_free.
  - split; [reflexivity|split; reflexivity].
Qed.

(** Count drift, then upstream issue 261's failure on a chunk the window never touched:
    after the free, the block is a chunk again, of thread 1 (chunk.c:112, count 0), and
    thread 1 allocates object 2 at the same address and adds a suspect entry for it (count
    1); the grain's CAS succeeds on the word there (it clears object 2's suspect bit) and its
    uncount (es.c:291) lands on the new chunk (count 0); a CC frees that chunk under PR 278's
    rule (cc.c:1030), while thread 1's entry still points into it. *)
Theorem main_drift_cc :
  exists s, reach false true true s0 s /\
    exists e, In e (ents s) /\ ew e = PList 1 2 /\ ~ valid s e.
Proof.
  eexists. split.
  - run_main_window. eapply reach_cons; [main_free|].
    eapply reach_cons; [eapply (SGcPass false true true _ 0 2); reflexivity|].
    eapply reach_cons; [eapply (SGcEnd false true true _ 0 2); [reflexivity| |reflexivity];
                        lazy; intros e L [He|[]] Hw; subst e; discriminate|].
    eapply reach_cons;
    [eapply (SAlloc false true true _ 1 1 2 false); [reflexivity|reflexivity|discriminate]|].
    eapply reach_cons;
    [eapply (SAllocObj false true true _ 1 0 2); [reflexivity|reflexivity|]; fresh_obj|].
    eapply reach_cons; [eapply (SAdd false true true _ 2 1 1 2 0 false None); reflexivity|].
    eapply reach_cons;
    [eapply (SGrainClear false true true _ [mkE 2 1 2 (PList 1 2) 0]
               (mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0) [] 0 2 (WObj 1 true None));
     reflexivity|].
    eapply reach_cons;
    [eapply (SCcFree false true true _ 1); [reflexivity|reflexivity|]; intros _; reflexivity|].
    apply R0.
  - exists (mkE 2 1 2 (PList 1 2) 0). simpl. split; [left; reflexivity|]. split; [reflexivity|].
    intros [H _]. discriminate.
Qed.

(** Without PR 278 (with or without the route), a CC frees a chunk under another thread's
    list entry (upstream issue 261), from a state where the invariant holds. *)
Definition s0x : state :=
  mkS (fun c => c =? 1) (fun c => if c =? 1 then 1 else 0) (fun c => if c =? 1 then 1 else 0)
      (fun c => if c =? 1 then 1 else 0) (fun _ => 0) (fun _ => false)
      [mkE 1 1 1 (PList 1 1) 0] th0 wd1 (fun _ _ => (0, 0)).

Theorem nokeep_cc :
  Inv true s0x /\
  exists s, reach true false true s0x s /\ exists e, In e (ents s) /\ ~ valid s e.
Proof.
  split.
  - apply inv_init.
    + intros e [<-|[]]. split; [split; reflexivity|reflexivity].
    + intros c Hc. lazy in Hc. destruct c as [|[|c]]; try discriminate. reflexivity.
    + intros t. destruct t as [|[|t]]; repeat split.
    + intros c. reflexivity.
    + intros x p F Ha Hp. destruct x as [|[|x]]; lazy in Ha, Hp.
      * discriminate Hp.
      * injection Hp as E1 E2. subst p F. lazy. lia.
      * discriminate Ha.
  - eexists. split.
    + eapply reach_cons;
      [eapply (SCcFree true false true s0x 1); [reflexivity|reflexivity|discriminate]|].
      apply R0.
    + exists (mkE 1 1 1 (PList 1 1) 0). simpl. split; [left; reflexivity|]. intros [H _]. discriminate.
Qed.

(** Without ownership (assumption C4 dropped: a collection may free a chunk of another
    thread's chain that is at a depth in its scope), the route does not close the window:
    T's floor is 3, but thread 1, T's sibling at depth 2, collects depth 2 and frees chunk
    1 under the entry a grain of T's clear holds.  The floor is T's; it does not bind
    thread 1. *)
Theorem noC4_window_P1 :
  exists s, reach true true false s0 s /\ floor (thr s 0) = 3 /\
    exists e, In e (ents s) /\ ew e = PHeld 0 2 (WObj 1 true None) /\ ~ valid s e.
Proof.
  eexists. split; [|split].
  - run_window true true false.
    eapply reach_cons;
    [eapply (SGcBegin true true false _ 1 2); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|].
    eapply reach_cons;
    [eapply (SGcFree true true false _ 1 1 2);
     [reflexivity|reflexivity|reflexivity|lazy; lia|intros E; discriminate E|];
     lazy; intros e [He|[]] _; subst e; reflexivity|].
    apply R0.
  - reflexivity.
  - exists (mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0). simpl. split; [left; reflexivity|].
    split; [reflexivity|]. intros [H _]. discriminate.
Qed.

(** Non-vacuity of the route: the same start, the parallel clear raises T's floor to 3
    (S.sml:998), the grain clears the entry, commit, delete and restore (S.sml:1029), and
    then a local collection at depth 2 frees chunk 1 with count 0. *)
Theorem route_run :
  exists s, reach true true true s0 s /\ live s 1 = false /\ floor (thr s 0) = 1 /\
    ents s = [] /\ stk (thr s 0) = [].
Proof.
  eexists. split.
  - run_window true true true.
    eapply reach_cons;
    [eapply (SGrainClear true true true _ [] (mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0) [] 0 2
               (WObj 1 true None)); reflexivity|].
    eapply reach_cons; [eapply (SCommit true true true _ 0 (mkF 2 1) []); reflexivity|].
    eapply reach_cons; [eapply (SPop true true true _ 0 (mkF 2 1) []); [reflexivity|reflexivity|];
                        right; lazy; intros e []|].
    eapply reach_cons;
    [eapply (SGcBegin true true true _ 0 2); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|].
    eapply reach_cons;
    [eapply (SGcFree true true true _ 0 1 2);
     [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
     lazy; intros e []|].
    eapply reach_cons; [eapply (SGcPass true true true _ 0 2); reflexivity|].
    eapply reach_cons; [eapply (SGcEnd true true true _ 0 2); [reflexivity| |reflexivity];
                        lazy; intros e L []|].
    apply R0.
  - split; [reflexivity|split; [reflexivity|split; reflexivity]].
Qed.

(** And during that run's window the floor is 3: a collection of T could not have claimed 2. *)
Theorem route_window_floor :
  exists s, reach true true true s0 s /\ stk (thr s 0) = [mkF 2 1] /\ floor (thr s 0) = 3 /\
    ents s = [mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0] /\ forall m, floor (thr s 0) <= m -> 2 < m.
Proof.
  eexists. split.
  - run_window true true true. apply R0.
  - split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|]. simpl. intros m H. lia.
Qed.

(** ** Several threads clearing and collecting at once

    Thread 1 allocates chunk 4 at depth 2, adds a suspect in it, goes parallel at depth 2
    and takes its list.  T goes parallel at depth 2 (floor 3); a heartbeat promotes a frame
    of T (depth 3, S.sml:637) before the take; T takes its list; thread 2 steals the fork
    at depth 2 and starts at depth 3.  With both clear sets out: T allocates chunk 2 at
    depth 3, collects depth 3 and frees it; the thief allocates chunk 3 at depth 3, collects
    depth 3 and frees it; the thief's grain reads T's entry. *)
Ltac run_multi_window :=
  eapply reach_cons;
  [eapply (SAlloc true true true _ 4 1 2 false); [reflexivity|reflexivity|discriminate]|];
  eapply reach_cons;
  [eapply (SAllocObj true true true _ 4 0 4); [reflexivity|reflexivity|]; fresh_obj|];
  eapply reach_cons; [eapply (SAdd true true true _ 4 4 1 2 0 false None); reflexivity|];
  eapply reach_cons; [eapply (SPush true true true _ 1 2); reflexivity|];
  eapply reach_cons;
  [eapply (STake true true true _ 1 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
   intros e Hin Hw; lazy in Hin; destruct Hin as [He|[He|[]]]; subst e;
   first [discriminate Hw | (split; [reflexivity|lazy; lia])]|];
  eapply reach_cons; [eapply (SPush true true true _ 0 2); reflexivity|];
  eapply reach_cons; [eapply (SFork true true true _ 0); reflexivity|];
  eapply reach_cons;
  [eapply (STake true true true _ 0 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
   intros e Hin Hw; lazy in Hin; destruct Hin as [He|[He|[]]]; subst e;
   first [discriminate Hw | (split; [reflexivity|lazy; lia])]|];
  eapply reach_cons;
  [eapply (SSteal true true true _ 0 2 2 1);
   [reflexivity|reflexivity|lazy; lia|intros m Hm; lazy in Hm; discriminate Hm|];
   intros y Ha; destruct y as [|[|[|y]]]; lazy in Ha |- *;
   first [discriminate Ha | (intros E; discriminate E)]|];
  eapply reach_cons;
  [eapply (SAlloc true true true _ 2 0 3 false); [reflexivity|reflexivity|discriminate]|];
  eapply reach_cons;
  [eapply (SGcBegin true true true _ 0 3); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|];
  eapply reach_cons;
  [eapply (SGcFree true true true _ 0 2 3);
   [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
   intros e Hin Hc; lazy in Hin; destruct Hin as [He|[He|[]]]; subst e; discriminate Hc|];
  eapply reach_cons; [eapply (SGcPass true true true _ 0 3); reflexivity|];
  eapply reach_cons;
  [eapply (SGcEnd true true true _ 0 3); [reflexivity| |reflexivity];
   intros e L Hin Hw; lazy in Hin; destruct Hin as [He|[He|[]]]; subst e; discriminate Hw|];
  eapply reach_cons;
  [eapply (SAlloc true true true _ 3 2 3 false); [reflexivity|reflexivity|discriminate]|];
  eapply reach_cons;
  [eapply (SGcBegin true true true _ 2 3); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|];
  eapply reach_cons;
  [eapply (SGcFree true true true _ 2 3 3);
   [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
   intros e Hin Hc; lazy in Hin; destruct Hin as [He|[He|[]]]; subst e; discriminate Hc|];
  eapply reach_cons; [eapply (SGcPass true true true _ 2 3); reflexivity|];
  eapply reach_cons;
  [eapply (SGcEnd true true true _ 2 3); [reflexivity| |reflexivity];
   intros e L Hin Hw; lazy in Hin; destruct Hin as [He|[He|[]]]; subst e; discriminate Hw|];
  eapply reach_cons;
  [eapply (SGrainRead true true true _ [mkE 4 4 1 (PCS 1 2) 0] (mkE 1 1 1 (PCS 0 2) 0) [] 0 2);
   reflexivity|].

(** In the window: both clear sets are out, both floors are 3, T is at depth 3, and the
    two collections have freed chunks 2 and 3 while chunks 1 and 4 stay. *)
Theorem route_window_collections :
  exists s, reach true true true s0 s /\
    ents s = [mkE 4 4 1 (PCS 1 2) 0; mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0] /\
    stk (thr s 0) = [mkF 2 1] /\ stk (thr s 1) = [mkF 2 1] /\
    floor (thr s 0) = 3 /\ floor (thr s 1) = 3 /\ td (thr s 0) = 3 /\
    par (thr s 2) = Some (0, 2) /\ td (thr s 2) = 3 /\
    live s 1 = true /\ live s 4 = true /\ live s 2 = false /\ live s 3 = false.
Proof.
  eexists. split.
  - run_multi_window. apply R0.
  - repeat split.
Qed.

(** The rest of that run: the thief's grain clears T's entry, the thief ends and T joins
    it (back at depth 2), T commits and restores its floor; an entangled reader pins object
    4 with unpin depth 1 (pin.c:57-133), so a grain of thread 1's clear finds its entry not
    ready, and thread 1 commits it to its list at depth 1 and restores its floor. *)
Theorem route_multi_run :
  exists s, reach true true true s0 s /\
    ents s = [mkE 4 4 1 (PList 1 1) 0] /\
    stk (thr s 0) = [] /\ stk (thr s 1) = [] /\ floor (thr s 0) = 1 /\ floor (thr s 1) = 1 /\
    td (thr s 0) = 2 /\ act (thr s 2) = false /\ cnt s 4 = 1 /\ cnt s 1 = 0.
Proof.
  eexists. split.
  - run_multi_window.
    eapply reach_cons;
    [eapply (SGrainClear true true true _ [mkE 4 4 1 (PCS 1 2) 0]
               (mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0) [] 0 2 (WObj 1 true None));
     reflexivity|].
    eapply reach_cons;
    [eapply (SJoin true true true _ 0 2 2);
     [discriminate|reflexivity|reflexivity|reflexivity|reflexivity|reflexivity|reflexivity
     |reflexivity|reflexivity| | ];
     [intros y G Ha; destruct y as [|[|[|y]]]; lazy in Ha |- *;
      first [discriminate Ha | (intros E; discriminate E)]
     |intros q G Hp; lazy in Hp; discriminate Hp]|].
    eapply reach_cons; [eapply (SCommit true true true _ 0 (mkF 2 1) []); reflexivity|].
    eapply reach_cons;
    [eapply (SPop true true true _ 0 (mkF 2 1) []); [reflexivity|reflexivity|];
     right; intros e Hin; lazy in Hin; destruct Hin as [He|[]]; subst e; lazy;
     intros E; discriminate E|].
    eapply reach_cons;
    [eapply (SHdr true true true _ 4 0 4 true None true (Some 1));
     [reflexivity|reflexivity|intros _; reflexivity]|].
    eapply reach_cons;
    [eapply (SGrainRead true true true _ [] (mkE 4 4 1 (PCS 1 2) 0) [] 1 2); reflexivity|].
    eapply reach_cons;
    [eapply (SGrainOut true true true _ [] (mkE 4 4 1 (PHeld 1 2 (WObj 4 true (Some 1))) 0) [] 1 2 1
               (WObj 4 true (Some 1))); reflexivity|].
    eapply reach_cons; [eapply (SCommit true true true _ 1 (mkF 2 1) []); reflexivity|].
    eapply reach_cons;
    [eapply (SPop true true true _ 1 (mkF 2 1) []); [reflexivity|reflexivity|];
     right; intros e Hin; lazy in Hin; destruct Hin as [He|[]]; subst e; lazy;
     intros E; discriminate E|].
    apply R0.
  - repeat split.
Qed.
