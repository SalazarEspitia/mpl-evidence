(** * Runs of this extension: where T1 breaks.

    Paths.v derives T1 (STake's former premise) for the barriers as [add_ok] states them:
    the write barrier's down-pointer branch and the entangled read's own entry, both capped
    (SalazarEspitia/mpl PR 50, upstream PR 293; decheck.c:484-492 at 358949955).  Two
    adds the model's [step] leaves out break it:

    - without the cap (main before PR 293; upstream issue 270's write): an entangled read
      lists an object at the depth of the label's lca, which can be deeper than the
      object's heap once its chunk has been promoted (a joined task's label lives on,
      decheck.c:485-488).  Labels are not modelled: the add below takes any depth up to the
      reader's own (HM_HH_getHeapAtDepth needs that, hierarchical-heap.c:572).  The run
      ends with a take enabled and an entry in the taking thread's list at the take's
      depth that points into another thread's chain: T1's first clause fails.

    - with the cap, make_entangled's walk (decheck.c:384-457): from the entangled root it
      follows immutable objects and lists every mutable object it reaches in the reader's
      heap at the root's unpin depth (decheck.c:449-450), whatever the reached object's
      own heap.  A reached object is ordered for the root's thread (pointers from a chain
      go into the chain or its ancestor heaps), not necessarily in the reader's chain.  The
      run ends the same way: T1's first clause fails; its second (depth <= the take's)
      holds there.

    Both runs start from a state where the invariant holds. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Paths Theorems.

(** Steps of the model, or the add without the cap. *)
Inductive nstep : state -> state -> Prop :=
| NStep s s' : step true true true s s' -> nstep s s'
| NAddNoCap s o c k L :
    live s c = true -> act (thr s k) = true -> ordered s k c -> L <= td (thr s k) ->
    nstep s (add_st s o c k L).

(** Steps of the model, or a capped walk: thread [k] reads a root object in thread [v]'s
    chain (a chunk [b] of [v]'s), its unpin depth [L] is at most the lca of the two
    ([sepd]) and the root's own depth (the cap), and the walk lists an object of chunk [c],
    ordered for [v], in [k]'s list at depth [L]. *)
Inductive wstep : state -> state -> Prop :=
| WStep s s' : step true true true s s' -> wstep s s'
| WWalk s o c b k v L :
    k <> v -> act (thr s k) = true -> act (thr s v) = true ->
    live s b = true -> co s b = v -> L <= cd s b -> L <= sepd s k v -> L <= td (thr s k) ->
    live s c = true -> ordered s v c ->
    wstep s (add_st s o c k L).

Inductive rreach (R : state -> state -> Prop) (s0 : state) : state -> Prop :=
| RR0 : rreach R s0 s0
| RRS s s' : rreach R s0 s -> R s s' -> rreach R s0 s'.

Lemma rreach_cons R s0 s1 s : R s0 s1 -> rreach R s1 s -> rreach R s0 s.
Proof.
  intros H Rr. induction Rr as [|s s' Rr IH St].
  - eapply RRS; [apply RR0|exact H].
  - eapply RRS; [exact IH|exact St].
Qed.

(** The start: thread 0, the root, at depth 1; nothing else. *)
Definition thI : nat -> thread :=
  fun t => if t =? 0 then mkT true None 1 1 1 [] None [] else mkT false None 0 1 1 [] None [].

Definition sI : state :=
  mkS (fun _ => false) (fun _ => 0) (fun _ => 0) (fun _ => 0) (fun _ => 0) (fun _ => false) [] thI.

Lemma sI_inv : Inv true sI.
Proof.
  apply inv_init.
  - intros e [].
  - intros c Hc. discriminate Hc.
  - intros t. destruct t as [|t]; repeat split.
  - intros c. reflexivity.
  - intros x p F Ha Hp. destruct x as [|x]; lazy in Ha, Hp; discriminate.
  - split.
    + intros t Ha. destruct t as [|t]; lazy in Ha |- *; first [reflexivity|discriminate Ha].
    + intros t y Hne Ha Hb. destruct t as [|t]; destruct y as [|y]; lazy in Ha, Hb;
        first [discriminate Ha | discriminate Hb | (exfalso; apply Hne; reflexivity)].
    + intros t p F Ha Hp. destruct t as [|t]; lazy in Ha, Hp; discriminate.
    + intros t i Ha _ Hi. destruct t as [|t]; lazy in Ha, Hi; [lia|discriminate Ha].
    + intros t y i _ Ha _ _ Hi. destruct t as [|t]; lazy in Ha, Hi; [lia|discriminate Ha].
    + intros c Hc. discriminate Hc.
    + intros e k L [].
    + intros e k L [].
Qed.

(** Proof steps shared by the runs. *)
Ltac no_par := intros y Ha; destruct y as [|[|[|[|[|y]]]]]; lazy in Ha |- *;
  first [discriminate Ha | (intros E; discriminate E)].
Ltac no_par2 := intros y G Ha; destruct y as [|[|[|[|[|y]]]]]; lazy in Ha |- *;
  first [discriminate Ha | (intros E; discriminate E)].
Ltac par_below := intros q G Hp; lazy in Hp; first [discriminate Hp | (injection Hp as <- <-; lia)].
Ltac fork_ R t := eapply rreach_cons; [apply R; eapply (SFork true true true _ t); reflexivity|].
Ltac steal_ R p x F := eapply rreach_cons;
  [apply R; eapply (SSteal true true true _ p x F 1);
   [reflexivity|reflexivity|lazy; lia|intros m Hm; lazy in Hm; discriminate Hm|no_par|lia|par_below]|].
Ltac alloc_ R n t k := eapply rreach_cons;
  [apply R; eapply (SAlloc true true true _ n t k false); [reflexivity|reflexivity|discriminate|lazy; lia]|].
Ltac join_ R p x F := eapply rreach_cons;
  [apply R; eapply (SJoin true true true _ p x F);
   [discriminate|reflexivity|reflexivity|reflexivity|reflexivity|reflexivity|reflexivity
   |reflexivity|reflexivity|no_par2|par_below|];
   intros c Hl Ho; destruct c as [|[|[|c]]]; lazy in Hl, Ho |- *;
   first [discriminate Hl | lia | (destruct Ho as [Ho|Ho]; discriminate Ho)]|].
Ltac push_ R t d := eapply rreach_cons; [apply R; eapply (SPush true true true _ t d); reflexivity|].

(** Without the cap.  Thread 0 allocates chunk 1 at depth 1 and forks at 1; thread 1
    steals the fork (path [true]), forks at 2; thread 2 steals that fork.  Thread 1 reads an
    object of chunk 1 (ordered for it: depth 1, an ancestor heap) and, with a label whose
    lca is at depth 2, lists it at depth 2.  Thread 2 ends and joins (thread 1 back at
    depth 2); thread 1 goes parallel at depth 2: its take is enabled, and its list at 2
    has an entry into thread 0's chunk. *)
Theorem nocap_T1_fails :
  Inv true sI /\
  exists s, rreach nstep sI s /\ step true true true s (take_st s 1 2) /\
    stk (thr s 1) = [mkF 2 1] /\ td (thr s 1) = 2 /\
    In (mkE 1 1 1 (PList 1 2)) (ents s) /\ co s 1 = 0 /\ cd s 1 = 1 /\ ~ T1fact s.
Proof.
  split; [exact sI_inv|].
  eexists. split.
  - alloc_ NStep 1 0 1. fork_ NStep 0. steal_ NStep 0 1 1. fork_ NStep 1. steal_ NStep 1 2 2.
    eapply rreach_cons;
    [eapply (NAddNoCap _ 1 1 1 2); [reflexivity|reflexivity|right; lazy; lia|lazy; lia]|].
    join_ NStep 1 2 2. push_ NStep 1 2. apply RR0.
  - split; [eapply (STake true true true _ 1 2 (mkF 2 1) []); reflexivity|].
    split; [reflexivity|]. split; [reflexivity|]. split; [lazy; left; reflexivity|].
    split; [reflexivity|]. split; [reflexivity|].
    intros H.
    destruct (H 1 (mkF 2 1) [] (mkE 1 1 1 (PList 1 2)) eq_refl eq_refl ltac:(lazy; left; reflexivity) eq_refl) as [Hc _].
    discriminate Hc.
Qed.

(** With the cap, the walk.  Thread 0 (r) forks at 1; thread 1 (y) steals it (path
    [true]), allocates chunk 1 at depth 2 and forks at 2; thread 2 (w) steals that fork
    (path [true; true]) and forks at 3; thread 3 (v) steals w's fork (path [true; true;
    true]) and allocates chunk 2 at depth 4.  w reads an object of chunk 2 (lca with v: 3,
    the cap leaves 3) and the walk reaches a mutable object of chunk 1, y's, at depth 2:
    ordered for v (depth 2 <= the fork at 2 that separates v from y), and listed in w's
    heap at depth 3.  Chunk 2 is promoted to 3, v ends and joins w (back at depth 3), w goes
    parallel at depth 3: its take is enabled, and its list at 3 has an entry into y's
    chunk, of depth 2 (the depth clause of T1 holds; the ownership clause fails). *)
Theorem walk_T1_owner_fails :
  Inv true sI /\
  exists s, rreach wstep sI s /\ step true true true s (take_st s 2 3) /\
    stk (thr s 2) = [mkF 3 1] /\ td (thr s 2) = 3 /\
    In (mkE 5 1 1 (PList 2 3)) (ents s) /\ co s 1 = 1 /\ cd s 1 = 2 /\
    act (thr s 1) = true /\ ~ T1fact s.
Proof.
  split; [exact sI_inv|].
  eexists. split.
  - fork_ WStep 0. steal_ WStep 0 1 1. alloc_ WStep 1 1 2. fork_ WStep 1. steal_ WStep 1 2 2.
    fork_ WStep 2. steal_ WStep 2 3 3. alloc_ WStep 2 3 4.
    eapply rreach_cons;
    [eapply (WWalk _ 5 1 2 2 3 3);
     [discriminate|reflexivity|reflexivity|reflexivity|reflexivity|lazy; lia|lazy; lia|lazy; lia
     |reflexivity|right; lazy; lia]|].
    eapply rreach_cons;
    [apply WStep; eapply (SPromote true true true _ 2 3); [reflexivity|lazy; lia]|].
    join_ WStep 2 3 3. push_ WStep 2 3. apply RR0.
  - split; [eapply (STake true true true _ 2 3 (mkF 3 1) []); reflexivity|].
    split; [reflexivity|]. split; [reflexivity|]. split; [lazy; left; reflexivity|].
    split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
    intros H.
    destruct (H 2 (mkF 3 1) [] (mkE 5 1 1 (PList 2 3)) eq_refl eq_refl ltac:(lazy; left; reflexivity) eq_refl) as [Hc _].
    discriminate Hc.
Qed.
