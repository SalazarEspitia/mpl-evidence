(** * Runs with words: P2 fails on main (a grain reads and CASes a forwarding pointer, in a
    chunk that is never freed); with the route a collection runs inside the window, copies
    an object, and the grain still finds its header; with two threads collecting at once
    beside two clear sets out, each collection copies an object and follows its own
    pointer; with the floor restored before the commit (the mutant route-early of check.py)
    an entry ends at a stale forwarding pointer, and the next collection finds that pointer
    leading into a chunk it freed.

    The one-thread runs of parclear-route-p2 are here with thread 0 as T; [s0] (Runs.v) has a
    second thread running beside T, [s0w] and [s0e] have T alone. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Theorems Words Runs Suspects.

(** ** Main (no route): check.py's pinned.main, 4 and 5 steps.

    From Runs.v's [s0] (object 1 at slot 0 of chunk 1, T's, depth 2, its entry in T's list
    at depth 2): T's parallel clear takes the list; T's collection claims depth 2 (its floor
    is 1), copies object 1 to chunk 2 and keeps chunk 1 (another object pinned in it would
    do that; the model's collection frees only what a step frees); the grain then reads the
    forwarding pointer (es.c:278).  The entry is valid: P1 holds, P2 does not. *)
Ltac run_main_copy :=
  eapply reach_cons; [apply (SPush false true true s0 0 2); reflexivity|];
  eapply reach_cons;
  [eapply (STake false true true _ 0 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
   lazy; intros e [He|[]] _; subst e; split; [reflexivity|simpl; lia]|];
  eapply reach_cons;
  [eapply (SGcBegin false true true _ 0 2); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|];
  eapply reach_cons;
  [eapply (SAlloc false true true _ 2 0 2 true); [reflexivity|reflexivity|];
   intros _; exists 2; split; [reflexivity|lia]|];
  eapply reach_cons;
  [eapply (SGcCopy false true true _ 0 2 1 0 1 true None 2 0 true None);
   [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
   |reflexivity| |reflexivity|reflexivity| |intros _; reflexivity|reflexivity];
   intros e Hin _ _ k L Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate|];
  eapply reach_cons; [eapply (SGcPass false true true _ 0 2); reflexivity|];
  eapply reach_cons;
  [eapply (SGcEnd false true true _ 0 2); [reflexivity| |reflexivity];
   intros e L Hin Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate|];
  eapply reach_cons;
  [eapply (SGrainRead false true true _ [] (mkE 1 1 1 (PCS 0 2) 0) [] 0 2); reflexivity|].

Theorem main_window_P2 :
  exists s, reach false true true s0 s /\
    exists e, In e (ents s) /\ ew e = PHeld 0 2 (WFwd 2 0) /\ valid s e /\ gc (thr s 0) = None /\
              wd s (ec e) (ea e) = WFwd 2 0 /\ ~ at_object s e.
Proof.
  eexists. split.
  - run_main_copy. apply R0.
  - exists (mkE 1 1 1 (PHeld 0 2 (WFwd 2 0)) 0). simpl. split; [left; reflexivity|].
    split; [reflexivity|]. split; [split; reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
    intros [b [p H]]. discriminate.
Qed.

(** The stray write: the grain's CAS (es.c:289) is enabled on that word, a forwarding
    pointer, and its uncount (es.c:291) takes the count of chunk 1 to 0 while the object's
    copy, still marked a suspect, is in chunk 2 with no entry and count 0. *)
Theorem main_stray_cas :
  exists s s', reach false true true s0 s /\ step false true true s s' /\
    wd s 1 0 = WFwd 2 0 /\ ents s' = [] /\ wd s' 2 0 = WObj 1 true None /\ cnt s' 2 = 0.
Proof.
  eexists. eexists. split; [|split].
  - run_main_copy. apply R0.
  - eapply (SGrainClear false true true _ [] (mkE 1 1 1 (PHeld 0 2 (WFwd 2 0)) 0) [] 0 2 (WFwd 2 0));
      reflexivity.
  - lazy. repeat split.
Qed.

(** The suspect bit on main: the grain's CAS succeeds on object 2's header, which has the
    same bits as the header it read of object 1 (the C's CAS compares bits, not objects),
    and clears object 2's suspect bit while object 2's entry stays in thread 1's list.
    With the route, [suspect_bit] (Suspects.v) rules this out. *)
Theorem main_bit_lost :
  exists s, reach false true true s0 s /\
    exists e, In e (ents s) /\ ew e = PList 1 1 /\ valid s e /\
              wd s (ec e) (ea e) = WObj (eo e) false None.
Proof.
  eexists. split.
  - eapply reach_cons; [apply (SPush false true true s0 0 2); reflexivity|].
    eapply reach_cons;
    [eapply (STake false true true _ 0 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
     lazy; intros e [He|[]] _; subst e; split; [reflexivity|simpl; lia]|].
    eapply reach_cons;
    [eapply (SGrainRead false true true _ [] (mkE 1 1 1 (PCS 0 2) 0) [] 0 2); reflexivity|].
    eapply reach_cons;
    [eapply (SGcBegin false true true _ 0 2); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|].
    eapply reach_cons;
    [eapply (SGcFree false true true _ 0 1 2);
     [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
     lazy; intros e [He|[]] _; subst e; reflexivity|].
    eapply reach_cons; [eapply (SGcPass false true true _ 0 2); reflexivity|].
    eapply reach_cons; [eapply (SGcEnd false true true _ 0 2); [reflexivity| |reflexivity];
                        lazy; intros e L [He|[]] Hw; subst e; discriminate|].
    eapply reach_cons;
    [eapply (SAlloc false true true _ 1 1 1 false); [reflexivity|reflexivity|discriminate]|].
    eapply reach_cons;
    [eapply (SAllocObj false true true _ 1 0 2); [reflexivity|reflexivity|]; fresh_obj|].
    eapply reach_cons; [eapply (SAdd false true true _ 2 1 1 1 0 false None); reflexivity|].
    eapply reach_cons;
    [eapply (SGrainClear false true true _ [mkE 2 1 2 (PList 1 1) 0]
               (mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0) [] 0 2 (WObj 1 true None)); reflexivity|].
    apply R0.
  - exists (mkE 2 1 2 (PList 1 1) 0). simpl. split; [left; reflexivity|].
    split; [reflexivity|]. split; [split; reflexivity|]. reflexivity.
Qed.

(** ** The route: a collection inside the window (non-vacuity of [P2_window] and
    [F_copySuspect]), T alone.

    Chunk 1 at depth 2 holds object 1, chunk 2 at depth 3 holds object 2, both in T's chain
    (T is at depth 3: it forked inside processLoop, S.sml:1003-1018, or a heartbeat
    promoted a frame); each has an entry in T's list at its depth.  T's floor is 1. *)
Definition thw : nat -> thread :=
  fun t => if t =? 0 then mkT true None 3 1 1 [] None false 0
           else mkT false None 0 1 1 [] None false 0.

Definition s0w : state :=
  mkS (fun c => (c =? 1) || (c =? 2)) (fun c => if (c =? 1) || (c =? 2) then 1 else 0)
      (fun c => if (c =? 1) || (c =? 2) then 1 else 0)
      (fun c => if c =? 1 then 2 else if c =? 2 then 3 else 0) (fun _ => 0) (fun _ => false)
      [mkE 1 1 1 (PList 0 2) 0; mkE 2 2 1 (PList 0 3) 0] thw
      (fun c a => if (c =? 1) && (a =? 0) then WObj 1 true None
                  else if (c =? 2) && (a =? 0) then WObj 2 true None else WNone)
      (fun _ _ => (0, 0)).

Lemma s0w_inv : Inv true s0w /\ WInv s0w.
Proof.
  split.
  - apply inv_init.
    + intros e [<-|[<-|[]]]; (split; [split; reflexivity|reflexivity]).
    + intros c Hc. lazy in Hc. destruct c as [|[|[|c]]]; try discriminate; reflexivity.
    + intros t. destruct t as [|t]; repeat split.
    + intros c. reflexivity.
    + intros x p F Ha Hp. destruct x as [|x]; lazy in Ha, Hp; discriminate.
  - apply winv_init. intros e [<-|[<-|[]]]; apply hdr_obj.
Qed.

(** T's clear at depth 2 raises the floor to 3 and takes the list; a grain reads object 1's
    header; T's collection claims depth 3 (not 2: the floor), copies object 2 into the
    to-space chunk 3, copySuspect follows the forwarding pointer and retargets the entry,
    chunk 2 is freed with count 0, the collection ends; the grain's CAS then clears the
    suspect bit of object 1's header. *)
Theorem route_window_gc :
  exists s, reach true true true s0w s /\
    stk (thr s 0) = [mkF 2 1] /\ floor (thr s 0) = 3 /\ gc (thr s 0) = None /\
    ents s = [mkE 2 3 1 (PList 0 3) 0] /\ live s 2 = false /\ cnt s 3 = 1 /\
    wd s 1 0 = WObj 1 false None /\ wd s 2 0 = WFwd 3 0 /\ wd s 3 0 = WObj 2 true None.
Proof.
  eexists. split.
  - eapply reach_cons; [apply (SPush true true true s0w 0 2); reflexivity|].
    eapply reach_cons;
    [eapply (STake true true true _ 0 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
     intros e Hin Hw; lazy in Hin; destruct Hin as [<-|[<-|[]]]; lazy in Hw |- *;
     first [discriminate|(split; [reflexivity|lia])]|].
    eapply reach_cons;
    [eapply (SGrainRead true true true _ [] (mkE 1 1 1 (PCS 0 2) 0) [mkE 2 2 1 (PList 0 3) 0] 0 2);
     reflexivity|].
    eapply reach_cons;
    [eapply (SGcBegin true true true _ 0 3); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|].
    eapply reach_cons;
    [eapply (SAlloc true true true _ 3 0 3 true); [reflexivity|reflexivity|];
     intros _; exists 3; split; [reflexivity|lia]|].
    eapply reach_cons;
    [eapply (SGcCopy true true true _ 0 3 2 0 2 true None 3 0 true None);
     [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
     |reflexivity| |reflexivity|reflexivity| |intros _; reflexivity|reflexivity];
     [intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[<-|[]]];
      [discriminate|injection Hw as <- <-; split; [reflexivity|lia]]
     |intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[<-|[]]]; discriminate]|].
    eapply reach_cons; [eapply (SGcPass true true true _ 0 3); reflexivity|].
    eapply reach_cons;
    [eapply (SGcMove true true true _ 0 [mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0]
               (mkE 2 2 1 (PList 0 3) 0) [] 3 3 3 0);
     [reflexivity|reflexivity|reflexivity|lia|reflexivity|lazy; lia|reflexivity|reflexivity
     |reflexivity|reflexivity]|].
    eapply reach_cons;
    [eapply (SGcFree true true true _ 0 2 3);
     [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
     intros e Hin Hc; lazy in Hin; destruct Hin as [<-|[<-|[]]]; discriminate|].
    eapply reach_cons;
    [eapply (SGcEnd true true true _ 0 3); [reflexivity| |reflexivity];
     intros e L Hin Hw; lazy in Hin; destruct Hin as [<-|[<-|[]]]; discriminate|].
    eapply reach_cons;
    [eapply (SGrainClear true true true _ [] (mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0)
               [mkE 2 3 1 (PList 0 3) 0] 0 2 (WObj 1 true None)); reflexivity|].
    apply R0.
  - lazy. repeat split.
Qed.

(** [fresh_obj] for states with more layers of words: case on each test without unfolding
    [Nat.eqb] (cbn would turn the tests into matches the case split does not see). *)
Ltac fresh_obj2 :=
  let H := fresh "H" in
  intros ? ? ? ? H; cbn -[Nat.eqb] in H;
  repeat (first [progress (unfold updw, wd1 in H)
                | match type of H with context [if ?b then _ else _] => destruct b end];
          cbn -[Nat.eqb] in H);
  discriminate.

(** ** Two threads collecting at once, beside two clear sets (non-vacuity of [winv_step]'s
    copy case against more than one collector, and of [pendt] for two threads at once).

    From Runs.v's [s0]: thread 1 allocates chunk 4 at depth 2 and object 4 in it, adds it
    as a suspect, goes parallel at depth 2 and takes its list.  T goes parallel at depth 2
    (floor 3), is promoted to depth 3 (S.sml:637) and takes its list; thread 2 steals T's
    fork at depth 2 and starts at depth 3.  T allocates chunk 2 at depth 3 with object 2 in
    it, a suspect in T's list at depth 3; the thief does the same with chunk 3, object 3 and
    its own list.  Then both collect depth 3 at the same time: T begins, gets to-space chunk
    5 and copies object 2 there; the thief begins, gets to-space chunk 6 and copies object 3
    there.  At that point (below) both clear sets are out, each collection has an entry of
    its own walked list at the pointer it wrote, and the clear-set entries are at their
    headers. *)
Ltac run_two_copies :=
  eapply reach_cons;
  [eapply (SAlloc true true true _ 4 1 2 false); [reflexivity|reflexivity|discriminate]|];
  eapply reach_cons;
  [eapply (SAllocObj true true true _ 4 0 4); [reflexivity|reflexivity|]; fresh_obj2|];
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
  [eapply (SAllocObj true true true _ 2 0 2); [reflexivity|reflexivity|]; fresh_obj2|];
  eapply reach_cons; [eapply (SAdd true true true _ 2 2 0 3 0 false None); reflexivity|];
  eapply reach_cons;
  [eapply (SAlloc true true true _ 3 2 3 false); [reflexivity|reflexivity|discriminate]|];
  eapply reach_cons;
  [eapply (SAllocObj true true true _ 3 0 3); [reflexivity|reflexivity|]; fresh_obj2|];
  eapply reach_cons; [eapply (SAdd true true true _ 3 3 2 3 0 false None); reflexivity|];
  eapply reach_cons;
  [eapply (SGcBegin true true true _ 0 3); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|];
  eapply reach_cons;
  [eapply (SAlloc true true true _ 5 0 3 true); [reflexivity|reflexivity|];
   intros _; exists 3; split; [reflexivity|lia]|];
  eapply reach_cons;
  [eapply (SGcCopy true true true _ 0 3 2 0 2 true None 5 0 true None);
   [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
   |reflexivity| |reflexivity|reflexivity| |intros _; reflexivity|reflexivity];
   intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[<-|[<-|[<-|[]]]]];
   first [discriminate Hc | discriminate Hw | (injection Hw as <- <-; split; [reflexivity|lia])]|];
  eapply reach_cons;
  [eapply (SGcBegin true true true _ 2 3); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]|];
  eapply reach_cons;
  [eapply (SAlloc true true true _ 6 2 3 true); [reflexivity|reflexivity|];
   intros _; exists 3; split; [reflexivity|lia]|];
  eapply reach_cons;
  [eapply (SGcCopy true true true _ 2 3 3 0 3 true None 6 0 true None);
   [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
   |reflexivity| |reflexivity|reflexivity| |intros _; reflexivity|reflexivity];
   intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[<-|[<-|[<-|[]]]]];
   first [discriminate Hc | discriminate Hw | (injection Hw as <- <-; split; [reflexivity|lia])]|].

Theorem route_two_collections :
  exists s, reach true true true s0 s /\
    gc (thr s 0) = Some 3 /\ gc (thr s 2) = Some 3 /\ par (thr s 2) = Some (0, 2) /\
    ents s = [mkE 3 3 1 (PList 2 3) 0; mkE 2 2 1 (PList 0 3) 0;
              mkE 4 4 1 (PCS 1 2) 0; mkE 1 1 1 (PCS 0 2) 0] /\
    stk (thr s 0) = [mkF 2 1] /\ stk (thr s 1) = [mkF 2 1] /\
    pendt s 0 (mkE 2 2 1 (PList 0 3) 0) /\ pendt s 2 (mkE 3 3 1 (PList 2 3) 0) /\
    at_object s (mkE 4 4 1 (PCS 1 2) 0) /\ at_object s (mkE 1 1 1 (PCS 0 2) 0).
Proof.
  eexists. split.
  - run_two_copies. apply R0.
  - split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
    split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
    split; [|split; [|split; exists true, None; reflexivity]].
    + exists 3, 3, 5, 0.
      split; [reflexivity|]. split; [reflexivity|]. split; [lia|]. split; [reflexivity|].
      split; [reflexivity|]. split; [apply Nat.leb_le; reflexivity|]. split; [reflexivity|].
      split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
      split; [exists true, None; reflexivity|vm_compute; reflexivity].
    + exists 3, 3, 6, 0.
      split; [reflexivity|]. split; [reflexivity|]. split; [lia|]. split; [reflexivity|].
      split; [reflexivity|]. split; [apply Nat.leb_le; reflexivity|]. split; [reflexivity|].
      split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
      split; [exists true, None; reflexivity|vm_compute; reflexivity].
Qed.

(** The rest of that run: both suspects passes follow their own pointers (T's entry to
    chunk 5, the thief's to chunk 6), both collections free their from-space chunks with
    count 0 and end, and then the thief's grain reads T's clear-set entry and its CAS
    clears object 1's suspect bit, on its header. *)
Theorem route_two_collections_run :
  exists s, reach true true true s0 s /\
    ents s = [mkE 3 6 1 (PList 2 3) 0; mkE 2 5 1 (PList 0 3) 0; mkE 4 4 1 (PCS 1 2) 0] /\
    gc (thr s 0) = None /\ gc (thr s 2) = None /\
    live s 2 = false /\ live s 3 = false /\ cnt s 5 = 1 /\ cnt s 6 = 1 /\
    wd s 2 0 = WFwd 5 0 /\ wd s 5 0 = WObj 2 true None /\ fw s 2 0 = (0, 1) /\
    wd s 3 0 = WFwd 6 0 /\ wd s 6 0 = WObj 3 true None /\ fw s 3 0 = (2, 1) /\
    wd s 1 0 = WObj 1 false None.
Proof.
  eexists. split.
  - run_two_copies.
    eapply reach_cons; [eapply (SGcPass true true true _ 0 3); reflexivity|].
    eapply reach_cons;
    [eapply (SGcMove true true true _ 0 [mkE 3 3 1 (PList 2 3) 0] (mkE 2 2 1 (PList 0 3) 0)
               [mkE 4 4 1 (PCS 1 2) 0; mkE 1 1 1 (PCS 0 2) 0] 3 5 3 0);
     [reflexivity|reflexivity|reflexivity|lia|reflexivity|lazy; lia|reflexivity|reflexivity
     |reflexivity|reflexivity]|].
    eapply reach_cons;
    [eapply (SGcFree true true true _ 0 2 3);
     [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
     intros e Hin Hc; lazy in Hin; destruct Hin as [<-|[<-|[<-|[<-|[]]]]]; discriminate Hc|].
    eapply reach_cons; [eapply (SGcPass true true true _ 2 3); reflexivity|].
    eapply reach_cons;
    [eapply (SGcMove true true true _ 2 [] (mkE 3 3 1 (PList 2 3) 0)
               [mkE 2 5 1 (PTo 0 3) 0; mkE 4 4 1 (PCS 1 2) 0; mkE 1 1 1 (PCS 0 2) 0] 3 6 3 0);
     [reflexivity|reflexivity|reflexivity|lia|reflexivity|lazy; lia|reflexivity|reflexivity
     |reflexivity|reflexivity]|].
    eapply reach_cons;
    [eapply (SGcFree true true true _ 2 3 3);
     [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
     intros e Hin Hc; lazy in Hin; destruct Hin as [<-|[<-|[<-|[<-|[]]]]]; discriminate Hc|].
    eapply reach_cons;
    [eapply (SGcEnd true true true _ 0 3); [reflexivity| |reflexivity];
     intros e L Hin Hw; lazy in Hin; destruct Hin as [<-|[<-|[<-|[<-|[]]]]]; discriminate Hw|].
    eapply reach_cons;
    [eapply (SGcEnd true true true _ 2 3); [reflexivity| |reflexivity];
     intros e L Hin Hw; lazy in Hin; destruct Hin as [<-|[<-|[<-|[<-|[]]]]]; discriminate Hw|].
    eapply reach_cons;
    [eapply (SGrainRead true true true _ [mkE 3 6 1 (PList 2 3) 0; mkE 2 5 1 (PList 0 3) 0;
                                           mkE 4 4 1 (PCS 1 2) 0]
               (mkE 1 1 1 (PCS 0 2) 0) [] 0 2); reflexivity|].
    eapply reach_cons;
    [eapply (SGrainClear true true true _ [mkE 3 6 1 (PList 2 3) 0; mkE 2 5 1 (PList 0 3) 0;
                                            mkE 4 4 1 (PCS 1 2) 0]
               (mkE 1 1 1 (PHeld 0 2 (WObj 1 true None)) 0) [] 0 2 (WObj 1 true None));
     reflexivity|].
    apply R0.
  - lazy. repeat split.
Qed.

(** ** The floor restored before the commit (check.py's mutant route-early, solo, 13 steps).

    The route's steps, and two more.  [EEarly]: thread [t]'s floor goes back to the value
    its call read while the call is still in progress (its outputs not committed).
    [EFollow]: copySuspect's forwarded branch as the C has it (hhc.c:1202-1208), with no
    test but "the word under the entry is a forwarding pointer"; with the route in place it
    is [SGcMove] ([copySuspect_follows]), here it is not. *)
Definition early_st (s : state) (t : nat) (f : frame) : state :=
  set_thr s t (let h := thr s t in
               mkT (act h) (par h) (td h) (tb h) (fold f) (stk h) (gc h) (gp h) (gcn h)).

Inductive estep : state -> state -> Prop :=
| EStep s s' : step true true true s s' -> estep s s'
| EEarly s t f r : stk (thr s t) = f :: r -> gc (thr s t) = None -> estep s (early_st s t f)
| EFollow s t l1 e l2 m n L a' :
    gc (thr s t) = Some m -> ents s = l1 ++ e :: l2 -> ew e = PList t L -> m <= L ->
    wd s (ec e) (ea e) = WFwd n a' ->
    estep s (move_st s (l1 ++ mkE (eo e) n (gen s n) (ew e) a' :: l2) n (ec e)).

Inductive ereach (s0 : state) : state -> Prop :=
| ER0 : ereach s0 s0
| ERS s s' : ereach s0 s -> estep s s' -> ereach s0 s'.

Lemma ereach_cons s0 s1 s : estep s0 s1 -> ereach s1 s -> ereach s0 s.
Proof.
  intros H R. induction R as [|s s' R IH St].
  - eapply ERS; [apply ER0|exact H].
  - eapply ERS; [exact IH|exact St].
Qed.

(** T alone, at depth 2.  Chunk 1 is at depth 1 in T's chain (T has no concurrent thread,
    so its floor is 1 and it may collect depth 1).  Object 1, at its slot 0, is a suspect
    pinned with unpin depth 1; its entry is in T's list at depth 2, deeper than the object
    (the write barrier's entangled branch leaves such an entry, assign.c:217 at 8fc581924). *)
Definition the : nat -> thread :=
  fun t => if t =? 0 then mkT true None 2 1 1 [] None false 0
           else mkT false None 0 1 1 [] None false 0.

Definition s0e : state :=
  mkS (fun c => c =? 1) (fun c => if c =? 1 then 1 else 0) (fun c => if c =? 1 then 1 else 0)
      (fun c => if c =? 1 then 1 else 0) (fun _ => 0) (fun _ => false) [mkE 1 1 1 (PList 0 2) 0] the
      (fun c a => if (c =? 1) && (a =? 0) then WObj 1 true (Some 1) else WNone)
      (fun _ _ => (0, 0)).

Lemma s0e_inv : Inv true s0e /\ WInv s0e.
Proof.
  split.
  - apply inv_init.
    + intros e [<-|[]]. split; [split; reflexivity|reflexivity].
    + intros c Hc. lazy in Hc. destruct c as [|[|c]]; try discriminate. reflexivity.
    + intros t. destruct t as [|t]; repeat split.
    + intros c. reflexivity.
    + intros x p F Ha Hp. destruct x as [|x]; lazy in Ha, Hp; discriminate.
  - apply winv_init. intros e [<-|[]]. apply hdr_obj.
Qed.

(** Steps 1-10: the clear at depth 2 (T1 holds: the chunk is T's, at depth 1 <= 2), the
    grain finds the object not ready and puts its entry in the output for depth 1
    (es.c:282-285); the floor goes back to 1; T's collection claims depth 1, copies object 1
    to chunk 2 and ends (chunk 1 stays: retired to EBR, or kept); the commit puts the entry
    in T's list at depth 1 (es.c:344-361). *)
Ltac estep_ t := eapply ereach_cons; [apply EStep; t|].
Ltac run_early :=
  estep_ ltac:(apply (SPush true true true s0e 0 2); reflexivity);
  estep_ ltac:(eapply (STake true true true _ 0 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
               lazy; intros e [He|[]] _; subst e; split; [reflexivity|lia]);
  estep_ ltac:(eapply (SGrainRead true true true _ [] (mkE 1 1 1 (PCS 0 2) 0) [] 0 2); reflexivity);
  estep_ ltac:(eapply (SGrainOut true true true _ [] (mkE 1 1 1 (PHeld 0 2 (WObj 1 true (Some 1))) 0)
                         [] 0 2 1 (WObj 1 true (Some 1))); reflexivity);
  eapply ereach_cons; [eapply (EEarly _ 0 (mkF 2 1) []); reflexivity|];
  estep_ ltac:(eapply (SGcBegin true true true _ 0 1); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]);
  estep_ ltac:(eapply (SAlloc true true true _ 2 0 1 true); [reflexivity|reflexivity|];
               intros _; exists 1; split; [reflexivity|lia]);
  estep_ ltac:(eapply (SGcCopy true true true _ 0 1 1 0 1 true (Some 1) 2 0 true None);
               [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
               |reflexivity| |reflexivity|reflexivity| |intros _; reflexivity|reflexivity];
               intros e Hin _ _ k L Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate);
  estep_ ltac:(eapply (SGcPass true true true _ 0 1); reflexivity);
  estep_ ltac:(eapply (SGcEnd true true true _ 0 1); [reflexivity| |reflexivity];
               intros e L Hin Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate);
  estep_ ltac:(eapply (SCommit true true true _ 0 (mkF 2 1) []); reflexivity).

(** P2 fails with the route and PR 278 when the restore comes before the commit: with no
    collection in progress, an entry of T's list is valid (its chunk is live) and is at a
    forwarding pointer.  A serial clear's CAS on it would be a stray write. *)
Theorem early_restore_P2 :
  exists s, ereach s0e s /\ gc (thr s 0) = None /\
    exists e, In e (ents s) /\ ew e = PList 0 1 /\ valid s e /\
              wd s (ec e) (ea e) = WFwd 2 0 /\ ~ at_object s e.
Proof.
  eexists. split; [|split].
  - run_early. apply ER0.
  - reflexivity.
  - exists (mkE 1 1 1 (PList 0 1) 0). simpl. split; [left; reflexivity|]. split; [reflexivity|].
    split; [split; reflexivity|]. split; [reflexivity|].
    intros [b [p H]]. discriminate.
Qed.

Ltac run_early_second :=
  estep_ ltac:(eapply (SGcBegin true true true _ 0 1); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]);
  estep_ ltac:(eapply (SAlloc true true true _ 3 0 1 true); [reflexivity|reflexivity|];
               intros _; exists 1; split; [reflexivity|lia]);
  estep_ ltac:(eapply (SGcCopy true true true _ 0 1 2 0 1 true None 3 0 true None);
               [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
               |reflexivity| |reflexivity|reflexivity| |intros _; reflexivity|reflexivity];
               intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate).

(** F fails (check.py's F1): T's next collection of depth 1 copies object 1 again, from
    chunk 2 to chunk 3, and frees chunk 2 (no list entry points into it, count 0).  Its
    suspects pass then meets the entry: the forwarding pointer under it was written by the
    earlier collection and leads into the freed chunk.  copySuspect would count that chunk
    and store the pointer (hhc.c:1204-1206, :1218-1223): an entry of T's list into a freed
    chunk.  ([SGcMove] is not enabled there: its premises are what [F_copySuspect] proves
    of the route, and they are false here.) *)
Theorem early_restore_F1 :
  exists s, ereach s0e s /\ gc (thr s 0) = Some 1 /\
    exists e L, In e (ents s) /\ ew e = PList 0 L /\ 1 <= L /\
      wd s (ec e) (ea e) = WFwd 2 0 /\ live s 2 = false /\ tosp s 2 = false /\
      wd s 2 0 = WFwd 3 0.
Proof.
  eexists. split; [|split].
  - run_early. run_early_second.
    estep_ ltac:(eapply (SGcFree true true true _ 0 2 1);
                 [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
                 intros e Hin Hc; lazy in Hin; destruct Hin as [<-|[]]; discriminate).
    apply ER0.
  - reflexivity.
  - exists (mkE 1 1 1 (PList 0 1) 0), 1. simpl. split; [left; reflexivity|].
    repeat split. lia.
Qed.

(** F1 with the collections' numbers (ghosts [gcn], [fw]): in the same run, the pointer
    under the entry was written by T's first collection, while the second is running.  With
    the route that never happens: [F_current] (Suspects.v). *)
Theorem early_restore_F1_stale :
  exists s, ereach s0e s /\ gc (thr s 0) = Some 1 /\ gcn (thr s 0) = 2 /\
    exists e L, In e (ents s) /\ ew e = PList 0 L /\ 1 <= L /\
      wd s (ec e) (ea e) = WFwd 2 0 /\ fw s (ec e) (ea e) = (0, 1) /\ live s 2 = false.
Proof.
  eexists. split; [|split; [|split]].
  - run_early. run_early_second.
    estep_ ltac:(eapply (SGcFree true true true _ 0 2 1);
                 [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|];
                 intros e Hin Hc; lazy in Hin; destruct Hin as [<-|[]]; discriminate).
    apply ER0.
  - reflexivity.
  - reflexivity.
  - exists (mkE 1 1 1 (PList 0 1) 0), 1. simpl. split; [left; reflexivity|].
    repeat split. lia.
Qed.

(** The same in the C's order (copies, then the suspects pass, then the frees): the second
    collection copies object 1 from chunk 2 to chunk 3, and copySuspect follows the stale
    pointer.  The entry now points into chunk 2: a from-space chunk in the collection's
    scope, with count 1, where the word is a forwarding pointer.  The collection frees that
    chunk next (hhc.c:735-747; nothing in it is pinned): with a nonzero count (chunk.c:189),
    under an entry of T's list.  (The model's [SGcFree] has "no list entry points into it" as
    its premise, so the run ends here.) *)
Theorem early_restore_follow :
  exists s, ereach s0e s /\ gc (thr s 0) = Some 1 /\
    ents s = [mkE 1 2 1 (PList 0 1) 0] /\ live s 2 = true /\ tosp s 2 = false /\
    1 <= cd s 2 /\ cnt s 2 = 1 /\ wd s 2 0 = WFwd 3 0.
Proof.
  eexists. split; [|split].
  - run_early. run_early_second.
    estep_ ltac:(eapply (SGcPass true true true _ 0 1); reflexivity).
    eapply ereach_cons;
    [eapply (EFollow _ 0 [] (mkE 1 1 1 (PList 0 1) 0) [] 1 2 1 0);
     [reflexivity|reflexivity|reflexivity|lia|reflexivity]|].
    apply ER0.
  - reflexivity.
  - lazy. repeat split. lia.
Qed.

(** Without the early restore the same start is safe: every state the route reaches from
    [s0e] has each entry at its object or pending on the running collection's pointer. *)
Theorem early_start_route_P2 s e :
  reach true true true s0e s -> In e (ents s) -> at_object s e \/ pend s e.
Proof.
  intros R. exact (P2_reach s0e s e (proj1 s0e_inv) (proj2 s0e_inv) R).
Qed.
