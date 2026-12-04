(** * Suspect entries, per-chunk counts (upstream PR 278) and the parallel join clear's
    window, with the route of branch try-parclear-no-lgc (a4e8dce65).

    Code at upstream main 8fc581924 (es.c = runtime/gc/entanglement-suspects.c, es.h its
    header, hhc.c = hierarchical-heap-collection.c, cc.c = concurrent-collection.c, chunk.c),
    and basis-library/schedulers/spork/Scheduler.sml at a4e8dce65 (S.sml).

    Sequentially consistent, one atomic step at a time.  Identities are natural numbers and
    every table is a total function, so a state has any number of chunks, entries, threads
    and nested clears.  Objects
    are one word each, at an address (a chunk and a slot in it): a header (the object, a
    ghost; its suspect bit; its pin) or the forwarding pointer a local collection left
    there ([word], [wd]).  An entry is valid (P1) when its chunk is live with the generation
    the entry was made in ([ec], [eg]); it is at its object (P2) when the word at its
    address ([ec], [ea]) is the header of the object it was made for ([eo]).  P1, the counts
    and the floor are in Invariant.v and Theorems.v, which do not look at the words; P2 is
    in Words.v.

    The two parameters of the step relation: [route] (the floor of a4e8dce65:
    S.sml:997-998, :1029) and [keep] (PR 278's keep rule in the CC, cc.c:1027-1033). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.

(** The word at an object's address: nothing there (not allocated yet); the object's
    header, with the object it is (a ghost), its suspect bit (bit 30, SUSPECT_MASK) and its
    pin ([None] not pinned, [Some u] pinned with unpin depth [u]); or a forwarding pointer
    to the copy's address (chunk, slot), written over the header by a local collection
    (relocateObject, hhc.c:1048-1140, the store at :1134/:1138). *)
Inductive word :=
| WNone
| WObj (o : nat) (b : bool) (p : option nat)
| WFwd (n a : nat).

(** Where an entry is.
    - [PList k L]: in the suspect list at depth [L] of thread [k]'s chain; thread 0 is T,
      the thread that joins at depth d and clears it.
    - [PCS d]: in the clear set taken at depth [d] (ES_takeClearSet, es.c:229-231).
    - [PHeld d w]: held by a grain of that clear set between its header read (es.c:278) and
      its CAS (es.c:289), on T or on a thief; [w] is the word the grain read, the value its
      "not ready" test (es.c:279-282) and its CAS (es.c:288-289) use.
    - [POut d u]: in a grain's output for unpin depth [u] (es.c:282-285), not yet
      committed (es.c:344-361).
    - [PTo k L]: in the to-space suspect list at depth [L] of thread [k]'s running local
      collection: copySuspect has visited it and stored it there (hhc.c:1218-1224); when
      the collection ends its to-space becomes the heap and the entry is in [PList k L]
      again. *)
Inductive place :=
| PList (k L : nat)
| PCS (d : nat)
| PHeld (d : nat) (w : word)
| POut (d u : nat)
| PTo (k L : nat).

(** The depth of the clear an entry is out of a list for, if it is. *)
Definition fdepth (p : place) : option nat :=
  match p with
  | PList _ _ | PTo _ _ => None
  | PCS d | PHeld d _ | POut d _ => Some d
  end.

(** An entry is the address of an object (an objptr): chunk [ec], slot [ea].  Ghosts: the
    object it was made for ([eo]) and the chunk's generation then ([eg]). *)
Record entry := mkE { eo : nat; ec : nat; eg : nat; ew : place; ea : nat }.

Definition with_place (e : entry) (p : place) : entry := mkE (eo e) (ec e) (eg e) p (ea e).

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
    - [gc]: T's local collection in progress, with its minimum depth.
    - [wd c a]: the word at slot [a] of chunk (block) [c].
    - [gp]: the phase of T's collection in progress: [false] while it copies (roots,
      remembered sets, the to-space scan: hhc.c:465-665), [true] once its suspects pass
      has begun (the loop at hhc.c:677-693).  [false] with no collection.
    - [gcn] (ghost): how many local collections T has begun; the running one, if any, is
      number [gcn].
    - [fw c a] (ghost): the number of the collection that wrote the forwarding pointer at
      slot [a] of chunk [c] (meaningful where the word is one). *)
Record state := mkS {
  live : nat -> bool;
  gen : nat -> nat;
  cnt : nat -> nat;
  cd : nat -> nat;
  tosp : nat -> bool;
  ents : list entry;
  stk : list frame;
  floor : nat;
  gc : option nat;
  wd : nat -> nat -> word;
  gp : bool;
  gcn : nat;
  fw : nat -> nat -> nat }.

Definition updn (f : nat -> nat) (x v : nat) : nat -> nat :=
  fun y => if y =? x then v else f y.
Definition updb (f : nat -> bool) (x : nat) (v : bool) : nat -> bool :=
  fun y => if y =? x then v else f y.

Definition updw (f : nat -> nat -> word) (c a : nat) (w : word) : nat -> nat -> word :=
  fun c' a' => if (c' =? c) && (a' =? a) then w else f c' a'.
Definition updf (f : nat -> nat -> nat) (c a v : nat) : nat -> nat -> nat :=
  fun c' a' => if (c' =? c) && (a' =? a) then v else f c' a'.

Definition set_ents (s : state) (l : list entry) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) l (stk s) (floor s) (gc s) (wd s) (gp s) (gcn s) (fw s).
Definition set_cnt (s : state) (f : nat -> nat) : state :=
  mkS (live s) (gen s) f (cd s) (tosp s) (ents s) (stk s) (floor s) (gc s) (wd s) (gp s) (gcn s) (fw s).
Definition set_wd (s : state) (f : nat -> nat -> word) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) (stk s) (floor s) (gc s) f (gp s) (gcn s) (fw s).

(** What a clear's CAS writes (es.c:67-68, :288-289): the word it read with bit 30 off.  On
    a header that clears the suspect bit.  On any other word it is a stray write; the model
    leaves such a word as it is, and Words.v shows that with the route it never happens. *)
Definition clr (w : word) : word :=
  match w with
  | WObj o _ p => WObj o false p
  | _ => w
  end.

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
  match p with PList _ _ | PTo _ _ => true | _ => false end.

(** The grain's test on the word it read (es.c:279-282): not ready when the header is
    pinned (PIN_ANY) with an unpin depth [u] below the clear's depth [d], and then the
    entry goes to output [u]; ready otherwise.  [Some u] is PIN_ANY with unpin depth [u];
    [None] is not pinned (PIN_DOWN, which the test also treats as ready, is not modelled).
    A word that is not a header (a forwarding pointer, or nothing: on main only) is decoded
    by the C as some header: the model lets it go either way, to any output below [d]. *)
Definition not_ready (d : nat) (w : word) (u : nat) : bool :=
  match w with
  | WObj _ _ (Some u') => (u' =? u) && (u <? d)
  | WObj _ _ None => false
  | _ => u <? d
  end.
Definition ready (d : nat) (w : word) : bool :=
  match w with
  | WObj _ _ (Some u) => d <=? u
  | _ => true
  end.

Definition opt_eqb (x y : option nat) : bool :=
  match x, y with
  | None, None => true
  | Some a, Some b => a =? b
  | _, _ => false
  end.

(** The grain's CAS (es.c:289) compares the word now at the address with the word it read.
    The model's headers carry a ghost (the object); the C's do not, and two headers of
    different objects with the same bits may be equal words.  So the model's CAS may
    succeed when the bits agree ([same_bits]) and may fail when the words differ; on the
    word it read it succeeds. *)
Definition same_bits (w w' : word) : bool :=
  match w, w' with
  | WNone, WNone => true
  | WObj _ b p, WObj _ b' p' => Bool.eqb b b' && opt_eqb p p'
  | WFwd n a, WFwd n' a' => (n =? n') && (a =? a')
  | _, _ => false
  end.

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
      (updn (cd s) n k) (updb (tosp s) n b) (ents s) (stk s) (floor s) (gc s)
      (fun c a => if c =? n then WNone else wd s c a) (gp s) (gcn s) (fw s).
Definition add_st (s : state) (o c k L a : nat) (p : option nat) : state :=
  mkS (live s) (gen s) (updn (cnt s) c (S (cnt s c))) (cd s) (tosp s)
      (mkE o c (gen s c) (PList k L) a :: ents s) (stk s) (floor s) (gc s)
      (updw (wd s) c a (WObj o true p)) (gp s) (gcn s) (fw s).
Definition promote_st (s : state) (c k : nat) : state :=
  mkS (live s) (gen s) (cnt s) (updn (cd s) c k) (tosp s) (ents s) (stk s) (floor s) (gc s) (wd s)
      (gp s) (gcn s) (fw s).
Definition drop_st (s : state) (l : list entry) (c : nat) : state :=
  set_cnt (set_ents s l) (uncount s c).
(** A clear's successful CAS through entry [e]: the write, then the uncount. *)
Definition clear_st (s : state) (l : list entry) (e : entry) : state :=
  set_wd (drop_st s l (ec e)) (updw (wd s) (ec e) (ea e) (clr (wd s (ec e) (ea e)))).
Definition push_st (route : bool) (s : state) (d : nat) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) (mkF d (floor s) :: stk s)
      (if route then Nat.max (floor s) (S d) else floor s) (gc s) (wd s) (gp s) (gcn s) (fw s).
Definition take_st (s : state) (d : nat) : state := set_ents s (map (take_place d) (ents s)).
Definition commit_st (s : state) (d : nat) : state := set_ents s (map (commit_place d) (ents s)).
Definition pop_st (route : bool) (s : state) (f : frame) (r : list frame) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) r
      (if route then fold f else floor s) (gc s) (wd s) (gp s) (gcn s) (fw s).
Definition gcbegin_st (s : state) (m : nat) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) (stk s) (floor s) (Some m) (wd s)
      false (S (gcn s)) (fw s).
Definition move_st (s : state) (l : list entry) (n c : nat) : state :=
  set_cnt (set_ents s l) (updn (updn (cnt s) n (S (cnt s n))) c (pred (cnt s c))).
Definition free_st (s : state) (c : nat) : state :=
  mkS (updb (live s) c false) (gen s) (cnt s) (cd s) (tosp s) (ents s) (stk s) (floor s) (gc s) (wd s)
      (gp s) (gcn s) (fw s).
(** The collection ends: its to-space is part of the heap, so the to-space lists are the
    thread's lists again (hhc.c:810-835: the to-space heaps are zipped into the chain). *)
Definition end_place (e : entry) : entry :=
  match ew e with
  | PTo k L => with_place e (PList k L)
  | _ => e
  end.
Definition gcend_st (s : state) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (fun _ => false) (map end_place (ents s)) (stk s)
      (floor s) None (wd s) false (gcn s) (fw s).
(** The copy phase is over; the suspects pass begins (hhc.c:677). *)
Definition pass_st (s : state) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) (stk s) (floor s) (gc s) (wd s) true (gcn s)
      (fw s).
(** A new object [o] at a free slot. *)
Definition allocobj_st (s : state) (c a o : nat) : state :=
  set_wd s (updw (wd s) c a (WObj o false None)).
(** The header at (c, a) gets other bits. *)
Definition hdr_st (s : state) (c a o : nat) (b : bool) (p : option nat) : state :=
  set_wd s (updw (wd s) c a (WObj o b p)).
(** The collection copies the object at (c, a) to (n, a') and leaves a forwarding pointer. *)
Definition copy_st (s : state) (c a n a' o : nat) (b : bool) (p : option nat) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (tosp s) (ents s) (stk s) (floor s) (gc s)
      (updw (updw (wd s) n a' (WObj o b p)) c a (WFwd n a')) (gp s) (gcn s)
      (updf (fw s) c a (gcn s)).

Inductive step (route keep : bool) : state -> state -> Prop :=
(** A chunk is made from a free block: HM_initializeChunk (chunk.c:95-115), by any thread's
    allocation, or ([b] = true) as to-space of T's collection, at a depth in its scope.  It
    has no object yet. *)
| SAlloc s n k b :
    live s n = false ->
    (b = true -> exists m, gc s = Some m /\ m <= k) ->
    step route keep s (alloc_st s n k b)
(** ES_add (es.c:97-108) by any thread [k] into its list at depth [L], for an object of a
    live chunk (the base assumption A1: an add is on a reachable object, whose chunk no
    collector frees during the add): mark the header (mark_suspect, es.c:5-34), count, then
    store.  A1 at the level of words (second premise): the address is the object's current
    one, so the word there is its header, not a forwarding pointer (check.py has the same:
    adds and the entangled read are on the object's current copy).  The C stores an entry
    only if its mark set the bit (es.c:100-104): the last premise, the bit was off. *)
| SAdd s o c k L a b p :
    live s c = true ->
    wd s c a = WObj o b p ->
    b = false ->
    step route keep s (add_st s o c k L a p)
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
    list; T's ES_clear is one runtime call, so not during T's collection.  The CAS is on
    whatever word is at the entry's address ([clr]). *)
| SClearList s l1 e l2 k L :
    ents s = l1 ++ e :: l2 -> ew e = PList k L -> (k <> 0 \/ gc s = None) ->
    step route keep s (clear_st s (l1 ++ l2) e)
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
(** A grain reads an entry's header (es.c:278) and holds the word it read. *)
| SGrainRead s l1 e l2 d :
    ents s = l1 ++ e :: l2 -> ew e = PCS d ->
    step route keep s (set_ents s (l1 ++ with_place e (PHeld d (wd s (ec e) (ea e))) :: l2))
(** The word read is ready (es.c:279-282), and the grain's CAS from it succeeds (the word
    at the address has the same bits), then uncount (es.c:288-291).  It writes the word
    with bit 30 off ([clr]); on a header that is the word read with bit 30 off. *)
| SGrainClear s l1 e l2 d w :
    ents s = l1 ++ e :: l2 -> ew e = PHeld d w ->
    ready d w = true -> same_bits w (wd s (ec e) (ea e)) = true ->
    step route keep s (clear_st s (l1 ++ l2) e)
(** Not ready: into the grain's output for the unpin depth read (es.c:282-285). *)
| SGrainOut s l1 e l2 d u w :
    ents s = l1 ++ e :: l2 -> ew e = PHeld d w -> not_ready d w u = true ->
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
    floor (hhc.c:256).  It is in its copy phase. *)
| SGcBegin s m :
    gc s = None -> floor s <= m ->
    step route keep s (gcbegin_st s m)
(** copySuspect, forwarded (hhc.c:1202-1208), in the suspects pass: an entry of a list the
    collection walks (T's lists at depths >= m, hhc.c:677-680), not yet visited, into a
    from-space chunk, is retargeted to the copy's to-space chunk n: count(new), uncount(old),
    and stored in the to-space list of its depth (hhc.c:1218-1224).  The new address is the
    one the forwarding pointer under the entry gives (getFwdPtr, hhc.c:1204).  The C tests
    nothing else: the four premises on the two chunks are what Words.v proves of every
    forwarding pointer under a walked entry ([F_copySuspect]). *)
| SGcMove s l1 e l2 m n L a' :
    gc s = Some m -> ents s = l1 ++ e :: l2 -> ew e = PList 0 L -> m <= L ->
    tosp s (ec e) = false -> m <= cd s (ec e) -> live s n = true -> tosp s n = true ->
    wd s (ec e) (ea e) = WFwd n a' ->
    gp s = true ->
    step route keep s (move_st s (l1 ++ mkE (eo e) n (gen s n) (PTo 0 L) a' :: l2) n (ec e))
(** copySuspect, dropped (hhc.c:1209-1216), in the suspects pass: an entry of a walked
    list, not yet visited, uncounted. *)
| SGcDrop s l1 e l2 m L :
    gc s = Some m -> ents s = l1 ++ e :: l2 -> ew e = PList 0 L -> m <= L ->
    gp s = true ->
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
(** The collection ends: its to-space is part of the heap, and the to-space lists are T's
    lists ([gcend_st]).  It ends only after its suspects pass, once the pass has visited
    every entry of the lists it walks: none is left in them (the premises).  That is the
    loop of hhc.c:677-693, which runs copySuspect on each entry of each list at depth >= m
    and then frees the list (:691); the model asks it of the state instead of counting
    iterations.  That no visited entry is at a forwarding pointer is proved
    ([pass_over], Words.v). *)
| SGcEnd s m :
    gc s = Some m ->
    (forall e L, In e (ents s) -> ew e = PList 0 L -> L < m) ->
    gp s = true ->
    step route keep s (gcend_st s)
(** A concurrent collection frees a chunk with no marked object; with PR 278 ([keep]) only
    if its count is zero (cc.c:1027-1033, :1071). *)
| SCcFree s c :
    live s c = true -> tosp s c = false -> (keep = true -> cnt s c = 0) ->
    step route keep s (free_st s c)
(** An object is allocated in a live chunk, at a slot that holds nothing yet (the chunk's
    frontier), by any thread; not pinned, not a suspect.  [o] is a fresh name: no word
    anywhere is a header of [o] (objects are ghosts; the premise only names them apart). *)
| SAllocObj s c a o :
    live s c = true -> wd s c a = WNone ->
    (forall c' a' b p, wd s c' a' <> WObj o b p) ->
    step route keep s (allocobj_st s c a o)
(** A header's pin bits change, by any thread: a pin or a lower unpin depth
    (pinObjectInfo, pin.c:57-133, a CAS), an unpin (tryUnpinWithDepth, pin.c:169-181, a
    CAS; at a join or in a collection).  Each keeps the other bits.  It stays the header of
    the same object, and the suspect bit is never cleared here (last premise): only the
    clears' CAS clears it (es.c:67-68, :288-289); it may be set (more than the C does,
    whose only setter is ES_add's mark, es.c:8). *)
| SHdr s c a o b p b' p' :
    live s c = true -> wd s c a = WObj o b p ->
    (b = true -> b' = true) ->
    step route keep s (hdr_st s c a o b' p')
(** T's collection, in its copy phase, copies an object of a from-space chunk in its scope
    into a to-space chunk and writes the forwarding pointer over its header
    (forwardHHObjptr, hhc.c:1712-1888; relocateObject, hhc.c:1048-1140).  The copy's header
    may have other pin bits (the collection unpins, hhc.c:1830-1836); its suspect bit is
    the original's (the copy copies the header).
    Premise, the copy's half of the free premise (lemma S of proofs/weakcells-forward):
    every list entry at the object's address is in a list this collection walks (T's, at a
    depth >= m), so copySuspect will retarget it.  As for [SGcFree], entries out of the
    lists, in a clear set, a grain or an output, are not covered by the premise: that is
    the window.  The last premise, no entry at the address is in a to-space list, is
    proved of the copy phase ([copy_no_tospace_entry]): to-space lists are filled only
    by the pass. *)
| SGcCopy s m c a o b p n a' b' p' :
    gc s = Some m -> live s c = true -> tosp s c = false -> m <= cd s c ->
    wd s c a = WObj o b p ->
    live s n = true -> tosp s n = true -> wd s n a' = WNone ->
    (forall e, In e (ents s) -> ec e = c -> ea e = a ->
               forall k L, ew e = PList k L -> k = 0 /\ m <= L) ->
    gp s = false -> b' = b ->
    (forall e, In e (ents s) -> ec e = c -> ea e = a -> forall k L, ew e <> PTo k L) ->
    step route keep s (copy_st s c a n a' o b' p')
(** The copy phase is over and the suspects pass begins (hhc.c:665 -> :677). *)
| SGcPass s m :
    gc s = Some m -> gp s = false ->
    step route keep s (pass_st s)
(** copySuspect, kept (hhc.c:1209-1224): an entry of a walked list, not yet visited, whose
    object is not forwarded (and, in the C, pinned in a chunk the collection keeps) is
    stored as it is in the to-space list of its depth.  The model does not test the pin:
    any entry at a header may be kept or dropped. *)
| SGcKeep s l1 e l2 m L :
    gc s = Some m -> gp s = true -> ents s = l1 ++ e :: l2 -> ew e = PList 0 L -> m <= L ->
    (forall n a', wd s (ec e) (ea e) <> WFwd n a') ->
    step route keep s (set_ents s (l1 ++ with_place e (PTo 0 L) :: l2))
(** The word read is ready, the CAS fails (the word at the address is another one), and the
    grain reads the header again (es.c:294-303, back to :278). *)
| SGrainRetry s l1 e l2 d w :
    ents s = l1 ++ e :: l2 -> ew e = PHeld d w -> ready d w = true ->
    w <> wd s (ec e) (ea e) ->
    step route keep s (set_ents s (l1 ++ with_place e (PHeld d (wd s (ec e) (ea e))) :: l2)).

Inductive reach (route keep : bool) (s0 : state) : state -> Prop :=
| R0 : reach route keep s0 s0
| RS s s' : reach route keep s0 s -> step route keep s s' -> reach route keep s0 s'.

(** ** The properties *)

Definition into (c g : nat) (e : entry) : bool := (ec e =? c) && (eg e =? g).
Definition cntin (c g : nat) (l : list entry) : nat := length (filter (into c g) l).

(** P1: an entry's chunk is live, in the generation the entry was made in. *)
Definition valid (s : state) (e : entry) : Prop := live s (ec e) = true /\ gen s (ec e) = eg e.

(** P2: the word at an entry's address is the header of the object it was made for. *)
Definition hdr (w : word) (o : nat) : Prop := exists b p, w = WObj o b p.
Definition at_object (s : state) (e : entry) : Prop := hdr (wd s (ec e) (ea e)) (eo e).
