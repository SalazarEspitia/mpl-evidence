(** * Runs with words: P2 fails on main (a grain reads and CASes a forwarding pointer, in a
    chunk that is never freed); with the route a collection runs inside the window, copies
    an object, and the grain still finds its header; with the floor restored before the
    commit (the mutant route-early of check.py) an entry ends at a stale forwarding
    pointer, and the next collection finds that pointer leading into a chunk it freed. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Theorems Words Runs Suspects.

(** ** Main (no route): check.py's pinned.main, 4 and 5 steps.

    From Runs.v's [s0] (object 1 at slot 0 of chunk 1, depth 2, its entry in T's list at
    depth 2): the parallel clear takes the list; T's collection claims depth 2 (its floor
    is 1), copies object 1 to chunk 2 and keeps chunk 1 (another object pinned in it would
    do that; the model's collection frees only what a step frees); the grain then reads the
    forwarding pointer (es.c:278).  The entry is valid: P1 holds, P2 does not. *)
Ltac run_main_copy :=
  eapply reach_cons; [apply (SPush false true s0 2); reflexivity|];
  eapply reach_cons;
  [eapply (STake false true _ 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
   lazy; intros e [He|[]] _; subst e; lia|];
  eapply reach_cons; [eapply (SGcBegin false true _ 2); [reflexivity|lazy; lia]|];
  eapply reach_cons;
  [eapply (SAlloc false true _ 2 2 true); [reflexivity|];
   intros _; exists 2; split; [reflexivity|lia]|];
  eapply reach_cons;
  [eapply (SGcCopy false true _ 2 1 0 1 true None 2 0 true None);
   [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
   |reflexivity| |reflexivity|reflexivity| ];
   intros e Hin _ _ k L Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate|];
  eapply reach_cons; [eapply (SGcPass false true _ 2); reflexivity|];
  eapply reach_cons;
  [eapply (SGcEnd false true _ 2); [reflexivity| |reflexivity];
   intros e L Hin Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate|];
  eapply reach_cons; [eapply (SGrainRead false true _ [] (mkE 1 1 1 (PCS 2) 0) [] 2); reflexivity|].

Theorem main_window_P2 :
  exists s, reach false true s0 s /\
    exists e, In e (ents s) /\ ew e = PHeld 2 (WFwd 2 0) /\ valid s e /\ gc s = None /\
              wd s (ec e) (ea e) = WFwd 2 0 /\ ~ at_object s e.
Proof.
  eexists. split.
  - run_main_copy. apply R0.
  - exists (mkE 1 1 1 (PHeld 2 (WFwd 2 0)) 0). simpl. split; [left; reflexivity|].
    split; [reflexivity|]. split; [split; reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
    intros [b [p H]]. discriminate.
Qed.

(** The stray write: the grain's CAS (es.c:289) is enabled on that word, a forwarding
    pointer, and its uncount (es.c:291) takes the count of chunk 1 to 0 while the object's
    copy, still marked a suspect, is in chunk 2 with no entry and count 0. *)
Theorem main_stray_cas :
  exists s s', reach false true s0 s /\ step false true s s' /\
    wd s 1 0 = WFwd 2 0 /\ ents s' = [] /\ wd s' 2 0 = WObj 1 true None /\ cnt s' 2 = 0.
Proof.
  eexists. eexists. split; [|split].
  - run_main_copy. apply R0.
  - eapply (SGrainClear false true _ [] (mkE 1 1 1 (PHeld 2 (WFwd 2 0)) 0) [] 2); reflexivity.
  - lazy. repeat split.
Qed.

(** The suspect bit on main: in the run of [main_drift_cc] (Runs.v), the grain's CAS
    succeeds on object 2's header, which has the same bits as the header it read of object
    1 (the C's CAS compares bits, not objects), and clears object 2's suspect bit while
    object 2's entry stays in thread 1's list.  With the route, [suspect_bit] (Suspects.v)
    rules this out. *)
Theorem main_bit_lost :
  exists s, reach false true s0 s /\
    exists e, In e (ents s) /\ ew e = PList 1 1 /\ valid s e /\
              wd s (ec e) (ea e) = WObj (eo e) false None.
Proof.
  eexists. split.
  - eapply reach_cons; [apply (SPush false true s0 2); reflexivity|].
    eapply reach_cons;
    [eapply (STake false true _ 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
     lazy; intros e [He|[]] _; subst e; lia|].
    eapply reach_cons; [eapply (SGrainRead false true _ [] (mkE 1 1 1 (PCS 2) 0) [] 2); reflexivity|].
    eapply reach_cons; [eapply (SGcBegin false true _ 2); [reflexivity|lazy; lia]|].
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
    apply R0.
  - exists (mkE 2 1 2 (PList 1 1) 0). simpl. split; [left; reflexivity|].
    split; [reflexivity|]. split; [split; reflexivity|]. reflexivity.
Qed.

(** ** The route: a collection inside the window (non-vacuity of [P2_window] and
    [F_copySuspect]).

    Chunk 1 at depth 2 holds object 1, chunk 2 at depth 3 holds object 2 (T is at depth 3:
    it forked inside processLoop, S.sml:1003-1018, or a heartbeat promoted a frame); each
    has an entry in T's list at its depth.  T's floor is 1. *)
Definition s0w : state :=
  mkS (fun c => (c =? 1) || (c =? 2)) (fun c => if (c =? 1) || (c =? 2) then 1 else 0)
      (fun c => if (c =? 1) || (c =? 2) then 1 else 0)
      (fun c => if c =? 1 then 2 else if c =? 2 then 3 else 0) (fun _ => false)
      [mkE 1 1 1 (PList 0 2) 0; mkE 2 2 1 (PList 0 3) 0] [] 1 None
      (fun c a => if (c =? 1) && (a =? 0) then WObj 1 true None
                  else if (c =? 2) && (a =? 0) then WObj 2 true None else WNone) false 0
      (fun _ _ => 0).

Lemma s0w_inv : Inv true 1 s0w /\ WInv s0w.
Proof.
  split.
  - apply inv_init; try reflexivity.
    + intros e [<-|[<-|[]]]; (split; [split; reflexivity|reflexivity]).
    + intros c Hc. lazy in Hc. destruct c as [|[|[|c]]]; try discriminate; reflexivity.
  - apply winv_init. intros e [<-|[<-|[]]]; apply hdr_obj.
Qed.

(** The clear at depth 2 raises the floor to 3 and takes the list; a grain reads object
    1's header; T's collection claims depth 3 (not 2: the floor), copies object 2 into the
    to-space chunk 3, copySuspect follows the forwarding pointer and retargets the entry,
    chunk 2 is freed with count 0, the collection ends; the grain's CAS then clears the
    suspect bit of object 1's header. *)
Theorem route_window_gc :
  exists s, reach true true s0w s /\
    stk s = [mkF 2 1] /\ floor s = 3 /\ gc s = None /\
    ents s = [mkE 2 3 1 (PList 0 3) 0] /\ live s 2 = false /\ cnt s 3 = 1 /\
    wd s 1 0 = WObj 1 false None /\ wd s 2 0 = WFwd 3 0 /\ wd s 3 0 = WObj 2 true None.
Proof.
  eexists. split.
  - eapply reach_cons; [apply (SPush true true s0w 2); reflexivity|].
    eapply reach_cons;
    [eapply (STake true true _ 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
     intros e Hin Hw; lazy in Hin; destruct Hin as [<-|[<-|[]]]; lazy in Hw |- *;
     first [discriminate|lia]|].
    eapply reach_cons;
    [eapply (SGrainRead true true _ [] (mkE 1 1 1 (PCS 2) 0) [mkE 2 2 1 (PList 0 3) 0] 2);
     reflexivity|].
    eapply reach_cons; [eapply (SGcBegin true true _ 3); [reflexivity|lazy; lia]|].
    eapply reach_cons;
    [eapply (SAlloc true true _ 3 3 true); [reflexivity|];
     intros _; exists 3; split; [reflexivity|lia]|].
    eapply reach_cons;
    [eapply (SGcCopy true true _ 3 2 0 2 true None 3 0 true None);
     [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
     |reflexivity| |reflexivity|reflexivity| ];
     [intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[<-|[]]];
      [discriminate|injection Hw as <- <-; split; [reflexivity|lia]]
     |intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[<-|[]]]; discriminate]|].
    eapply reach_cons; [eapply (SGcPass true true _ 3); reflexivity|].
    eapply reach_cons;
    [eapply (SGcMove true true _ [mkE 1 1 1 (PHeld 2 (WObj 1 true None)) 0]
               (mkE 2 2 1 (PList 0 3) 0) [] 3 3 3 0);
     [reflexivity|reflexivity|reflexivity|lia|reflexivity|lazy; lia|reflexivity|reflexivity
     |reflexivity|reflexivity]|].
    eapply reach_cons;
    [eapply (SGcFree true true _ 2 3); [reflexivity|reflexivity|reflexivity|lazy; lia|];
     intros e Hin Hc; lazy in Hin; destruct Hin as [<-|[<-|[]]]; discriminate|].
    eapply reach_cons;
    [eapply (SGcEnd true true _ 3); [reflexivity| |reflexivity];
     intros e L Hin Hw; lazy in Hin; destruct Hin as [<-|[<-|[]]]; discriminate|].
    eapply reach_cons;
    [eapply (SGrainClear true true _ [] (mkE 1 1 1 (PHeld 2 (WObj 1 true None)) 0)
               [mkE 2 3 1 (PList 0 3) 0] 2); reflexivity|].
    apply R0.
  - lazy. repeat split.
Qed.

(** ** The floor restored before the commit (check.py's mutant route-early, solo, 13 steps).

    The route's steps, and two more.  [EEarly]: the floor goes back to the value the call
    read while the call is still in progress (its outputs not committed).  [EFollow]:
    copySuspect's forwarded branch as the C has it (hhc.c:1202-1208), with no test but "the
    word under the entry is a forwarding pointer"; with the route in place it is [SGcMove]
    ([copySuspect_follows]), here it is not. *)
Definition early_st (s : state) (f : frame) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) (stk s) (fold f) (gc s) (wd s) (gp s)
      (gcn s) (fw s).

Inductive estep : state -> state -> Prop :=
| EStep s s' : step true true s s' -> estep s s'
| EEarly s f r : stk s = f :: r -> gc s = None -> estep s (early_st s f)
| EFollow s l1 e l2 m n L a' :
    gc s = Some m -> ents s = l1 ++ e :: l2 -> ew e = PList 0 L -> m <= L ->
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

(** Chunk 1 is at depth 1 (T's chain; T has no concurrent thread, so its floor is 1 and it
    may collect depth 1).  Object 1, at its slot 0, is a suspect pinned with unpin depth 1;
    its entry is in T's list at depth 2, deeper than the object (the write barrier's
    entangled branch leaves such an entry, assign.c:217 at 8fc581924). *)
Definition s0e : state :=
  mkS (fun c => c =? 1) (fun c => if c =? 1 then 1 else 0) (fun c => if c =? 1 then 1 else 0)
      (fun c => if c =? 1 then 1 else 0) (fun _ => false) [mkE 1 1 1 (PList 0 2) 0] [] 1 None
      (fun c a => if (c =? 1) && (a =? 0) then WObj 1 true (Some 1) else WNone) false 0
      (fun _ _ => 0).

Lemma s0e_inv : Inv true 1 s0e /\ WInv s0e.
Proof.
  split.
  - apply inv_init; try reflexivity.
    + intros e [<-|[]]. split; [split; reflexivity|reflexivity].
    + intros c Hc. lazy in Hc. destruct c as [|[|c]]; try discriminate. reflexivity.
  - apply winv_init. intros e [<-|[]]. apply hdr_obj.
Qed.

(** Steps 1-10: the clear at depth 2 (T1 holds: the chunk is at depth 1 <= 2), the grain
    finds the object not ready and puts its entry in the output for depth 1 (es.c:282-285);
    the floor goes back to 1; T's collection claims depth 1, copies object 1 to chunk 2 and
    ends (chunk 1 stays: retired to EBR, or kept); the commit puts the entry in T's list at
    depth 1 (es.c:344-361). *)
Ltac estep_ t := eapply ereach_cons; [apply EStep; t|].
Ltac run_early :=
  estep_ ltac:(apply (SPush true true s0e 2); reflexivity);
  estep_ ltac:(eapply (STake true true _ 2 (mkF 2 1) []); [reflexivity|reflexivity|reflexivity|];
               lazy; intros e [He|[]] _; subst e; lia);
  estep_ ltac:(eapply (SGrainRead true true _ [] (mkE 1 1 1 (PCS 2) 0) [] 2); reflexivity);
  estep_ ltac:(eapply (SGrainOut true true _ [] (mkE 1 1 1 (PHeld 2 (WObj 1 true (Some 1))) 0) [] 2 1);
               reflexivity);
  eapply ereach_cons; [eapply (EEarly _ (mkF 2 1) []); reflexivity|];
  estep_ ltac:(eapply (SGcBegin true true _ 1); [reflexivity|lazy; lia]);
  estep_ ltac:(eapply (SAlloc true true _ 2 1 true); [reflexivity|];
               intros _; exists 1; split; [reflexivity|lia]);
  estep_ ltac:(eapply (SGcCopy true true _ 1 1 0 1 true (Some 1) 2 0 true None);
               [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
               |reflexivity| |reflexivity|reflexivity| ];
               intros e Hin _ _ k L Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate);
  estep_ ltac:(eapply (SGcPass true true _ 1); reflexivity);
  estep_ ltac:(eapply (SGcEnd true true _ 1); [reflexivity| |reflexivity];
               intros e L Hin Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate);
  estep_ ltac:(eapply (SCommit true true _ (mkF 2 1) []); reflexivity).

(** P2 fails with the route and PR 278 when the restore comes before the commit: with no
    collection in progress, an entry of T's list is valid (its chunk is live) and is at a
    forwarding pointer.  A serial clear's CAS on it would be a stray write. *)
Theorem early_restore_P2 :
  exists s, ereach s0e s /\ gc s = None /\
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

(** F fails (check.py's F1): T's next collection of depth 1 copies object 1 again, from
    chunk 2 to chunk 3, and frees chunk 2 (no list entry points into it, count 0).  Its
    suspects pass then meets the entry: the forwarding pointer under it was written by the
    earlier collection and leads into the freed chunk.  copySuspect would count that chunk
    and store the pointer (hhc.c:1204-1206, :1218-1223): an entry of T's list into a freed
    chunk.  ([SGcMove] is not enabled there: its premises are what [F_copySuspect] proves
    of the route, and they are false here.) *)
Theorem early_restore_F1 :
  exists s, ereach s0e s /\ gc s = Some 1 /\
    exists e L, In e (ents s) /\ ew e = PList 0 L /\ 1 <= L /\
      wd s (ec e) (ea e) = WFwd 2 0 /\ live s 2 = false /\ tosp s 2 = false /\
      wd s 2 0 = WFwd 3 0.
Proof.
  eexists. split; [|split].
  - run_early.
    estep_ ltac:(eapply (SGcBegin true true _ 1); [reflexivity|lazy; lia]).
    estep_ ltac:(eapply (SAlloc true true _ 3 1 true); [reflexivity|];
                 intros _; exists 1; split; [reflexivity|lia]).
    estep_ ltac:(eapply (SGcCopy true true _ 1 2 0 1 true None 3 0 true None);
                 [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
                 |reflexivity| |reflexivity|reflexivity| ];
                 intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate).
    estep_ ltac:(eapply (SGcFree true true _ 2 1); [reflexivity|reflexivity|reflexivity|lazy; lia|];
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
  exists s, ereach s0e s /\ gc s = Some 1 /\ gcn s = 2 /\
    exists e L, In e (ents s) /\ ew e = PList 0 L /\ 1 <= L /\
      wd s (ec e) (ea e) = WFwd 2 0 /\ fw s (ec e) (ea e) = 1 /\ live s 2 = false.
Proof.
  eexists. split; [|split; [|split]].
  - run_early.
    estep_ ltac:(eapply (SGcBegin true true _ 1); [reflexivity|lazy; lia]).
    estep_ ltac:(eapply (SAlloc true true _ 3 1 true); [reflexivity|];
                 intros _; exists 1; split; [reflexivity|lia]).
    estep_ ltac:(eapply (SGcCopy true true _ 1 2 0 1 true None 3 0 true None);
                 [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
                 |reflexivity| |reflexivity|reflexivity| ];
                 intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate).
    estep_ ltac:(eapply (SGcFree true true _ 2 1); [reflexivity|reflexivity|reflexivity|lazy; lia|];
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
  exists s, ereach s0e s /\ gc s = Some 1 /\
    ents s = [mkE 1 2 1 (PList 0 1) 0] /\ live s 2 = true /\ tosp s 2 = false /\
    1 <= cd s 2 /\ cnt s 2 = 1 /\ wd s 2 0 = WFwd 3 0.
Proof.
  eexists. split; [|split].
  - run_early.
    estep_ ltac:(eapply (SGcBegin true true _ 1); [reflexivity|lazy; lia]).
    estep_ ltac:(eapply (SAlloc true true _ 3 1 true); [reflexivity|];
                 intros _; exists 1; split; [reflexivity|lia]).
    estep_ ltac:(eapply (SGcCopy true true _ 1 2 0 1 true None 3 0 true None);
                 [reflexivity|reflexivity|reflexivity|lazy; lia|reflexivity|reflexivity|reflexivity
                 |reflexivity| |reflexivity|reflexivity| ];
                 intros e Hin Hc _ k L Hw; lazy in Hin; destruct Hin as [<-|[]]; discriminate).
    estep_ ltac:(eapply (SGcPass true true _ 1); reflexivity).
    eapply ereach_cons;
    [eapply (EFollow _ [] (mkE 1 1 1 (PList 0 1) 0) [] 1 2 1 0); [reflexivity|reflexivity|reflexivity|lia|reflexivity]|].
    apply ER0.
  - reflexivity.
  - lazy. repeat split. lia.
Qed.

(** Without the early restore the same start is safe: every state the route reaches from
    [s0e] has each entry at its object or pending on the running collection's pointer. *)
Theorem early_start_route_P2 s e :
  reach true true s0e s -> In e (ents s) -> at_object s e \/ pend s e.
Proof.
  intros R. exact (P2_reach 1 s0e s e (proj1 s0e_inv) (proj2 s0e_inv) R).
Qed.
