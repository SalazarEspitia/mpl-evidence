(** * Suspect entries, per-chunk counts (upstream PR 278) and the parallel join clear's
    window, with the route of branch try-parclear-no-lgc (a4e8dce65).

    Code at upstream main 8fc581924 (es.c = runtime/gc/entanglement-suspects.c, es.h its
    header, hhc.c = hierarchical-heap-collection.c, cc.c = concurrent-collection.c, chunk.c),
    and basis-library/schedulers/spork/Scheduler.sml at a4e8dce65 (S.sml).

    Sequentially consistent, one atomic step at a time.  Identities are natural numbers and
    every table is a total function, so a state has any number of chunks, entries, threads
    and nested clears.  What is modelled at the level of entries and chunks only: objects
    and their words are not (an entry is valid when its chunk is live with the generation
    the entry was made in; [ec], [eg]); this is the level at which P1 and the counts live.

    The two parameters of the step relation: [route] (the floor of a4e8dce65:
    S.sml:997-998, :1029) and [keep] (PR 278's keep rule in the CC, cc.c:1027-1033). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.

(** Where an entry is.
    - [PList k L]: in the suspect list at depth [L] of thread [k]'s chain; thread 0 is T,
      the thread that joins at depth d and clears it.
    - [PCS d]: in the clear set taken at depth [d] (ES_takeClearSet, es.c:229-231).
    - [PHeld d]: held by a grain of that clear set between its header read (es.c:278) and
      its CAS (es.c:289), on T or on a thief.
    - [POut d u]: in a grain's output for unpin depth [u] (es.c:282-285), not yet
      committed (es.c:344-361). *)
Inductive place :=
| PList (k L : nat)
| PCS (d : nat)
| PHeld (d : nat)
| POut (d u : nat).

(** The depth of the clear an entry is out of a list for, if it is. *)
Definition fdepth (p : place) : option nat :=
  match p with
  | PList _ _ => None
  | PCS d | PHeld d | POut d _ => Some d
  end.

Record entry := mkE { eo : nat; ec : nat; eg : nat; ew : place }.

Definition with_place (e : entry) (p : place) : entry := mkE (eo e) (ec e) (eg e) p.

(** One call of maybeParClearSuspectsAtDepth that went parallel: its depth and the floor it
    read before raising it (S.sml:997, [oldMinDepth]). *)
Record frame := mkF { fd : nat; fold : nat }.

(** - [live c]: chunk (block) [c] is a chunk, not freed.  [gen c] (ghost) goes up each
      time the block is made a chunk again (HM_initializeChunk).
    - [cnt c]: chunk->numSuspects (chunk.h:88), set to 0 by HM_initializeChunk (chunk.c:112).
    - [cd c]: the depth of the heap the chunk is in.
    - [tosp c]: the chunk is to-space of T's local collection in progress.
    - [stk]: the nested parallel clears, innermost first.
    - [floor]: T's minLocalCollectionDepth (thread.h:56).
    - [gc]: T's local collection in progress, with its minimum depth. *)
Record state := mkS {
  live : nat -> bool;
  gen : nat -> nat;
  cnt : nat -> nat;
  cd : nat -> nat;
  tosp : nat -> bool;
  ents : list entry;
  stk : list frame;
  floor : nat;
  gc : option nat }.

Definition updn (f : nat -> nat) (x v : nat) : nat -> nat :=
  fun y => if y =? x then v else f y.
Definition updb (f : nat -> bool) (x : nat) (v : bool) : nat -> bool :=
  fun y => if y =? x then v else f y.

Definition set_ents (s : state) (l : list entry) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) l (stk s) (floor s) (gc s).
Definition set_cnt (s : state) (f : nat -> nat) : state :=
  mkS (live s) (gen s) f (cd s) (tosp s) (ents s) (stk s) (floor s) (gc s).

(** [uncount c] is ES_uncountSuspect on blockOf(op) (es.h:20-26): it lands on whatever
    chunk the block now is, whatever the entry's generation. *)
Definition uncount (s : state) (c : nat) : nat -> nat := updn (cnt s) c (pred (cnt s c)).

(** The value of the floor a stack of frames leaves (each frame raises it to at least
    its depth + 1 on top of the value it read). *)
Definition tv (base : nat) (st : list frame) : nat :=
  match st with
  | [] => base
  | f :: _ => Nat.max (fold f) (S (fd f))
  end.

Fixpoint stack_ok (base : nat) (st : list frame) : Prop :=
  match st with
  | [] => True
  | f :: r => fold f = tv base r /\ stack_ok base r
  end.

Definition is_list (p : place) : bool :=
  match p with PList _ _ => true | _ => false end.

(** Take: T's list at depth d becomes the clear set. *)
Definition take_place (d : nat) (e : entry) : entry :=
  match ew e with
  | PList 0 L => if L =? d then with_place e (PCS d) else e
  | _ => e
  end.

(** Commit: the outputs of the clear at depth d go to T's lists at their unpin depths. *)
Definition commit_place (d : nat) (e : entry) : entry :=
  match ew e with
  | POut d' u => if d' =? d then with_place e (PList 0 u) else e
  | _ => e
  end.

(** The state after each kind of step (named, so that a run's states stay small terms). *)
Definition alloc_st (s : state) (n k : nat) (b : bool) : state :=
  mkS (updb (live s) n true) (updn (gen s) n (S (gen s n))) (updn (cnt s) n 0)
      (updn (cd s) n k) (updb (tosp s) n b) (ents s) (stk s) (floor s) (gc s).
Definition add_st (s : state) (o c k L : nat) : state :=
  mkS (live s) (gen s) (updn (cnt s) c (S (cnt s c))) (cd s) (tosp s)
      (mkE o c (gen s c) (PList k L) :: ents s) (stk s) (floor s) (gc s).
Definition promote_st (s : state) (c k : nat) : state :=
  mkS (live s) (gen s) (cnt s) (updn (cd s) c k) (tosp s) (ents s) (stk s) (floor s) (gc s).
Definition drop_st (s : state) (l : list entry) (c : nat) : state :=
  set_cnt (set_ents s l) (uncount s c).
Definition push_st (route : bool) (s : state) (d : nat) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) (mkF d (floor s) :: stk s)
      (if route then Nat.max (floor s) (S d) else floor s) (gc s).
Definition take_st (s : state) (d : nat) : state := set_ents s (map (take_place d) (ents s)).
Definition commit_st (s : state) (d : nat) : state := set_ents s (map (commit_place d) (ents s)).
Definition pop_st (route : bool) (s : state) (f : frame) (r : list frame) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) r
      (if route then fold f else floor s) (gc s).
Definition gcbegin_st (s : state) (m : nat) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) (stk s) (floor s) (Some m).
Definition move_st (s : state) (l : list entry) (n c : nat) : state :=
  set_cnt (set_ents s l) (updn (updn (cnt s) n (S (cnt s n))) c (pred (cnt s c))).
Definition free_st (s : state) (c : nat) : state :=
  mkS (updb (live s) c false) (gen s) (cnt s) (cd s) (tosp s) (ents s) (stk s) (floor s) (gc s).
Definition gcend_st (s : state) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (fun _ => false) (ents s) (stk s) (floor s) None.

Inductive step (route keep : bool) : state -> state -> Prop :=
(** A chunk is made from a free block: HM_initializeChunk (chunk.c:95-115), by any thread's
    allocation, or ([b] = true) as to-space of T's collection, at a depth in its scope. *)
| SAlloc s n k b :
    live s n = false ->
    (b = true -> exists m, gc s = Some m /\ m <= k) ->
    step route keep s (alloc_st s n k b)
(** ES_add (es.c:97-108) by any thread [k] into its list at depth [L], for an object of a
    live chunk (the base assumption A1: an add is on a reachable object, whose chunk no
    collector frees during the add): count, then store. *)
| SAdd s o c k L :
    live s c = true ->
    step route keep s (add_st s o c k L)
(** A join promotes a chunk to a shallower heap (hierarchical-heap.c merges, relinks). *)
| SPromote s c k :
    gc s = None -> k <= cd s c ->
    step route keep s (promote_st s c k)
(** An entry moves from list to list: the serial clear's "not ready" (es.c:59-64), its
    failed CAS (es.c:76), ES_move at joins and CC splits.  Not by T during its own
    collection. *)
| SMoveList s l1 e l2 k L L' :
    ents s = l1 ++ e :: l2 -> ew e = PList k L -> (k <> 0 \/ gc s = None) ->
    step route keep s (set_ents s (l1 ++ with_place e (PList k L') :: l2))
(** The serial clear's successful CAS + uncount (es.c:68-70), by any thread on its own
    list; T's ES_clear is one runtime call, so not during T's collection. *)
| SClearList s l1 e l2 k L :
    ents s = l1 ++ e :: l2 -> ew e = PList k L -> (k <> 0 \/ gc s = None) ->
    step route keep s (drop_st s (l1 ++ l2) (ec e))
(** maybeParClearSuspectsAtDepth goes parallel at depth d (S.sml:988-992): with the route,
    read the floor and raise it to at least d+1 (S.sml:997-998). *)
| SPush s d :
    gc s = None ->
    step route keep s (push_st route s d)
(** ES_takeClearSet (es.c:219-258, S.sml:999).  Assumption T1 (premise): T's list at its
    own depth d holds entries into chunks of depth at most d (T's chain has no heap below
    T's depth; the entries for other threads' objects are at depths at most the fork that
    separates them from T, which is above d: proofs/weakcells-forward, the invariant). *)
| STake s d f r :
    stk s = f :: r -> fd f = d -> gc s = None ->
    (forall e, In e (ents s) -> ew e = PList 0 d -> cd s (ec e) <= d) ->
    step route keep s (take_st s d)
(** A grain reads an entry's header (es.c:278). *)
| SGrainRead s l1 e l2 d :
    ents s = l1 ++ e :: l2 -> ew e = PCS d ->
    step route keep s (set_ents s (l1 ++ with_place e (PHeld d) :: l2))
(** The grain's CAS succeeds, then uncount (es.c:289-291). *)
| SGrainClear s l1 e l2 d :
    ents s = l1 ++ e :: l2 -> ew e = PHeld d ->
    step route keep s (drop_st s (l1 ++ l2) (ec e))
(** Not ready: into the grain's output (es.c:282-285). *)
| SGrainOut s l1 e l2 d u :
    ents s = l1 ++ e :: l2 -> ew e = PHeld d ->
    step route keep s (set_ents s (l1 ++ with_place e (POut d u) :: l2))
(** commitLoop (es.c:344-361, S.sml:1020-1027). *)
| SCommit s f r :
    stk s = f :: r -> gc s = None ->
    step route keep s (commit_st s (fd f))
(** ES_deleteClearSet, then (route) the floor back to the value read (S.sml:1028-1029).
    The call returns only after its grains are done and committed: no entry is out for its
    depth, unless an enclosing call at the same depth still has its own out. *)
| SPop s f r :
    stk s = f :: r -> gc s = None ->
    ((exists f', In f' r /\ fd f' = fd f) \/
     (forall e, In e (ents s) -> fdepth (ew e) <> Some (fd f))) ->
    step route keep s (pop_st route s f r)
(** T's local collection begins: it claims depths m.. (hhc.c:254-264), never below its
    floor (hhc.c:256). *)
| SGcBegin s m :
    gc s = None -> floor s <= m ->
    step route keep s (gcbegin_st s m)
(** copySuspect, forwarded (hhc.c:1202-1208): an entry of a list the collection walks
    (T's lists at depths >= m, hhc.c:677-680) into a from-space chunk is retargeted to the
    copy's to-space chunk n: count(new), uncount(old). *)
| SGcMove s l1 e l2 m n L :
    gc s = Some m -> ents s = l1 ++ e :: l2 -> ew e = PList 0 L -> m <= L ->
    tosp s (ec e) = false -> m <= cd s (ec e) -> live s n = true -> tosp s n = true ->
    step route keep s (move_st s (l1 ++ mkE (eo e) n (gen s n) (ew e) :: l2) n (ec e))
(** copySuspect, dropped (hhc.c:1209-1216): an entry of a walked list, uncounted. *)
| SGcDrop s l1 e l2 m L :
    gc s = Some m -> ents s = l1 ++ e :: l2 -> ew e = PList 0 L -> m <= L ->
    step route keep s (drop_st s (l1 ++ l2) (ec e))
(** The collection frees a from-space chunk (hhc.c:735-747, chunk.c:180-215, or later by
    EBR).  Premise, two facts from outside this model, stated together: no entry in any list
    points into it.  For the lists the collection walks, copySuspect has dropped or moved
    every entry into a chunk it frees ([isPinnedInFreedChunk], hhc.c:1170-1190, the fix of
    upstream issue 260).  For the lists it does not walk, assumption S: an object the
    collection copies or frees has no entry there (lemma S of proofs/weakcells-forward,
    which rests on C4 and D1, and the GC's own rule that it keeps every object pinned below
    its depth, G).  Entries out of the lists, in a clear set, a grain or an output, are not
    covered by the premise: that is the window. *)
| SGcFree s c m :
    gc s = Some m -> live s c = true -> tosp s c = false -> m <= cd s c ->
    (forall e, In e (ents s) -> ec e = c -> is_list (ew e) = false) ->
    step route keep s (free_st s c)
(** The collection ends: its to-space is part of the heap. *)
| SGcEnd s m :
    gc s = Some m ->
    step route keep s (gcend_st s)
(** A concurrent collection frees a chunk with no marked object; with PR 278 ([keep]) only
    if its count is zero (cc.c:1027-1033, :1071). *)
| SCcFree s c :
    live s c = true -> tosp s c = false -> (keep = true -> cnt s c = 0) ->
    step route keep s (free_st s c).

Inductive reach (route keep : bool) (s0 : state) : state -> Prop :=
| R0 : reach route keep s0 s0
| RS s s' : reach route keep s0 s -> step route keep s s' -> reach route keep s0 s'.

(** ** The properties *)

Definition into (c g : nat) (e : entry) : bool := (ec e =? c) && (eg e =? g).
Definition cntin (c g : nat) (l : list entry) : nat := length (filter (into c g) l).

(** P1: an entry's chunk is live, in the generation the entry was made in. *)
Definition valid (s : state) (e : entry) : Prop := live s (ec e) = true /\ gen s (ec e) = eg e.
