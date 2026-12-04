(** * Suspect entries, per-chunk counts (upstream PR 278) and the parallel join clear's
    window, with the route of branch try-parclear-no-lgc (a4e8dce65): any number of
    threads, each of which clears and collects.

    Code at upstream main 8fc581924 (es.c = runtime/gc/entanglement-suspects.c, es.h its
    header, hhc.c = hierarchical-heap-collection.c, cc.c = concurrent-collection.c, chunk.c,
    thread.c, new-object.c, local-scope.c, abp-deque.c), and
    basis-library/schedulers/spork/Scheduler.sml at a4e8dce65 (S.sml).

    Sequentially consistent, one atomic step at a time.  Identities are natural numbers and
    every table is a total function, so a state has any number of chunks, entries, threads
    and nested clears.  What is modelled at the level of entries and chunks only: objects
    and their words are not (an entry is valid when its chunk is live with the generation
    the entry was made in; [ec], [eg]); this is the level at which P1 and the counts live.

    What this version adds to the one-thread model (proofs/parclear-route/rocq): every
    thread has its own record (depth, floor, stack of parallel clears, collection in
    progress), every chunk has an owner (the thread whose chain holds its heap), threads
    fork, are stolen and join, and every thread collects its own chain, in the scope the
    code gives it.  The one-thread model is this one with a single thread that takes those
    steps.

    The three parameters of the step relation: [route] (the floor of a4e8dce65:
    S.sml:997-998, :1029), [keep] (PR 278's keep rule in the CC, cc.c:1027-1033) and [own]
    (a local collection frees only chunks of its own thread's chain; [own] = false is a
    runtime in which assumption C4 fails, for the run in Runs.v). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.

(** Where an entry is.
    - [PList k L]: in the suspect list at depth [L] of thread [k]'s chain.
    - [PCS k d]: in the clear set thread [k] took at depth [d] (ES_takeClearSet,
      es.c:229-231).
    - [PHeld k d]: held by a grain of that clear set between its header read (es.c:278) and
      its CAS (es.c:289), on [k] or on a thief.
    - [POut k d u]: in a grain's output for unpin depth [u] (es.c:282-285), not yet
      committed (es.c:344-361). *)
Inductive place :=
| PList (k L : nat)
| PCS (k d : nat)
| PHeld (k d : nat)
| POut (k d u : nat).

(** The thread and the depth of the clear an entry is out of a list for, if it is. *)
Definition fwin (p : place) : option (nat * nat) :=
  match p with
  | PList _ _ => None
  | PCS k d | PHeld k d | POut k d _ => Some (k, d)
  end.

Record entry := mkE { eo : nat; ec : nat; eg : nat; ew : place }.

Definition with_place (e : entry) (p : place) : entry := mkE (eo e) (ec e) (eg e) p.

(** One call of maybeParClearSuspectsAtDepth that went parallel: its depth and the floor it
    read before raising it (S.sml:997, [oldMinDepth]). *)
Record frame := mkF { fd : nat; fold : nat }.

(** A thread (GC_thread, thread.h).
    - [act]: it exists and has not ended (a stolen task's thread ends at its join with the
      parent, S.sml:833, GC_HH_joinIntoParent, thread.c:279-345).
    - [par]: for a stolen task, the thread it was stolen from and the depth of that fork
      (a ghost; NormalTask/NewThread (_, tidParent, depth), S.sml:1340-1374).
    - [td]: currentDepth (thread.h; HH.setDepth, S.sml:637, :737, the joins).
    - [tb]: (ghost) the floor outside any parallel clear: minLocalDepth at creation
      (new-object.c:119, :216), 1 for a scheduler thread (S.sml:1223).
    - [floor]: minLocalCollectionDepth (thread.h:56).
    - [stk]: its nested parallel clears, innermost first.
    - [gc]: its local collection in progress, with its minimum depth. *)
Record thread := mkT {
  act : bool;
  par : option (nat * nat);
  td : nat;
  tb : nat;
  floor : nat;
  stk : list frame;
  gc : option nat }.

(** - [live c]: chunk (block) [c] is a chunk, not freed.  [gen c] (ghost) goes up each
      time the block is made a chunk again (HM_initializeChunk).
    - [cnt c]: chunk->numSuspects (chunk.h:88), set to 0 by HM_initializeChunk (chunk.c:112).
    - [cd c]: the depth of the heap the chunk is in.
    - [co c]: the thread whose chain holds that heap (the chunk's level head resolves to a
      heap record of exactly one thread's chain; chains meet only at a join).
    - [tosp c]: the chunk is to-space of its owner's local collection in progress.
    - [thr t]: thread [t]. *)
Record state := mkS {
  live : nat -> bool;
  gen : nat -> nat;
  cnt : nat -> nat;
  cd : nat -> nat;
  co : nat -> nat;
  tosp : nat -> bool;
  ents : list entry;
  thr : nat -> thread }.

Definition updn (f : nat -> nat) (x v : nat) : nat -> nat :=
  fun y => if y =? x then v else f y.
Definition updb (f : nat -> bool) (x : nat) (v : bool) : nat -> bool :=
  fun y => if y =? x then v else f y.
Definition updt (f : nat -> thread) (x : nat) (v : thread) : nat -> thread :=
  fun y => if y =? x then v else f y.

Definition set_ents (s : state) (l : list entry) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (co s) (tosp s) l (thr s).
Definition set_cnt (s : state) (f : nat -> nat) : state :=
  mkS (live s) (gen s) f (cd s) (co s) (tosp s) (ents s) (thr s).
Definition set_thr (s : state) (t : nat) (v : thread) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (co s) (tosp s) (ents s) (updt (thr s) t v).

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

(** Take: thread [t]'s list at depth [d] becomes its clear set. *)
Definition take_place (t d : nat) (e : entry) : entry :=
  match ew e with
  | PList k L => if (k =? t) && (L =? d) then with_place e (PCS t d) else e
  | _ => e
  end.

(** Commit: the outputs of [t]'s clear at depth [d] go to [t]'s lists at their unpin depths. *)
Definition commit_place (t d : nat) (e : entry) : entry :=
  match ew e with
  | POut k d' u => if (k =? t) && (d' =? d) then with_place e (PList t u) else e
  | _ => e
  end.

(** Join: the lists of the child [x] become lists of the parent [p] (the heaps and their
    suspect lists move together: HM_HH_zip, hierarchical-heap.c; ES_move). *)
Definition join_place (x p : nat) (e : entry) : entry :=
  match ew e with
  | PList k L => if k =? x then with_place e (PList p L) else e
  | _ => e
  end.

(** The collection's scope from the deque (hhc.c:229-263, local-scope.c:7-16): the thread
    claims one level per successful pop of its own deque's bottom.  A pop fails at a fork
    whose other side was stolen and has not joined, and a stolen task's deque starts one
    below the fork it was stolen at (Queue.setDepth myQueue (depth+1), S.sml:1346, :1372).
    So the minimum depth [m] is deeper than the fork the thread was stolen at, and deeper
    than every fork of its own whose stolen side is still active. *)
Definition scope_ok (s : state) (t m : nat) : Prop :=
  (forall p F, par (thr s t) = Some (p, F) -> F < m) /\
  (forall x F, act (thr s x) = true -> par (thr s x) = Some (t, F) -> F < m).

(** Thread records after each kind of step. *)
Definition th_push (route : bool) (h : thread) (d : nat) : thread :=
  mkT (act h) (par h) (td h) (tb h) (if route then Nat.max (floor h) (S d) else floor h)
      (mkF d (floor h) :: stk h) (gc h).
Definition th_pop (route : bool) (h : thread) (f : frame) (r : list frame) : thread :=
  mkT (act h) (par h) (td h) (tb h) (if route then fold f else floor h) r (gc h).
Definition th_gc (h : thread) (g : option nat) : thread :=
  mkT (act h) (par h) (td h) (tb h) (floor h) (stk h) g.
Definition th_td (h : thread) (k : nat) : thread :=
  mkT (act h) (par h) k (tb h) (floor h) (stk h) (gc h).
Definition th_off (h : thread) : thread :=
  mkT false (par h) (td h) (tb h) (floor h) (stk h) (gc h).
Definition th_new (p F b : nat) : thread := mkT true (Some (p, F)) (S F) b b [] None.

(** The state after each kind of step (named, so that a run's states stay small terms). *)
Definition alloc_st (s : state) (n t k : nat) (b : bool) : state :=
  mkS (updb (live s) n true) (updn (gen s) n (S (gen s n))) (updn (cnt s) n 0)
      (updn (cd s) n k) (updn (co s) n t) (updb (tosp s) n b) (ents s) (thr s).
Definition add_st (s : state) (o c k L : nat) : state :=
  mkS (live s) (gen s) (updn (cnt s) c (S (cnt s c))) (cd s) (co s) (tosp s)
      (mkE o c (gen s c) (PList k L) :: ents s) (thr s).
Definition promote_st (s : state) (c k : nat) : state :=
  mkS (live s) (gen s) (cnt s) (updn (cd s) c k) (co s) (tosp s) (ents s) (thr s).
Definition drop_st (s : state) (l : list entry) (c : nat) : state :=
  set_cnt (set_ents s l) (uncount s c).
Definition push_st (route : bool) (s : state) (t d : nat) : state :=
  set_thr s t (th_push route (thr s t) d).
Definition take_st (s : state) (t d : nat) : state :=
  set_ents s (map (take_place t d) (ents s)).
Definition commit_st (s : state) (t d : nat) : state :=
  set_ents s (map (commit_place t d) (ents s)).
Definition pop_st (route : bool) (s : state) (t : nat) (f : frame) (r : list frame) : state :=
  set_thr s t (th_pop route (thr s t) f r).
Definition gcbegin_st (s : state) (t m : nat) : state := set_thr s t (th_gc (thr s t) (Some m)).
Definition move_st (s : state) (l : list entry) (n c : nat) : state :=
  set_cnt (set_ents s l) (updn (updn (cnt s) n (S (cnt s n))) c (pred (cnt s c))).
Definition free_st (s : state) (c : nat) : state :=
  mkS (updb (live s) c false) (gen s) (cnt s) (cd s) (co s) (tosp s) (ents s) (thr s).
Definition gcend_st (s : state) (t : nat) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (co s) (fun c => if co s c =? t then false else tosp s c)
      (ents s) (updt (thr s) t (th_gc (thr s t) None)).
Definition depth_st (s : state) (t k : nat) : state := set_thr s t (th_td (thr s t) k).
Definition steal_st (s : state) (p x F b : nat) : state := set_thr s x (th_new p F b).
Definition join_st (s : state) (p x F : nat) : state :=
  mkS (live s) (gen s) (cnt s) (cd s) (fun c => if co s c =? x then p else co s c) (tosp s)
      (map (join_place x p) (ents s))
      (updt (updt (thr s) x (th_off (thr s x))) p (th_td (thr s p) F)).

Inductive step (route keep own : bool) : state -> state -> Prop :=
(** A chunk is made from a free block: HM_initializeChunk (chunk.c:95-115), by thread [t]'s
    allocation into its own chain, or ([b] = true) as to-space of [t]'s collection, at a
    depth in its scope. *)
| SAlloc s n t k b :
    live s n = false -> act (thr s t) = true ->
    (b = true -> exists m, gc (thr s t) = Some m /\ m <= k) ->
    step route keep own s (alloc_st s n t k b)
(** ES_add (es.c:97-108) by any thread [k] into its list at depth [L], for an object of a
    live chunk of any thread (the base assumption A1: an add is on a reachable object,
    whose chunk no collector frees during the add): count, then store. *)
| SAdd s o c k L :
    live s c = true ->
    step route keep own s (add_st s o c k L)
(** A join promotes a chunk of the joining thread to a shallower heap
    (hierarchical-heap.c merges, relinks); not during that thread's collection. *)
| SPromote s c k :
    gc (thr s (co s c)) = None -> k <= cd s c ->
    step route keep own s (promote_st s c k)
(** An entry moves from list to list of one thread: the serial clear's "not ready"
    (es.c:59-64), its failed CAS (es.c:76), ES_move at joins and CC splits. *)
| SMoveList s l1 e l2 k L L' :
    ents s = l1 ++ e :: l2 -> ew e = PList k L ->
    step route keep own s (set_ents s (l1 ++ with_place e (PList k L') :: l2))
(** The serial clear's successful CAS + uncount (es.c:68-70), by any thread on its own
    list. *)
| SClearList s l1 e l2 k L :
    ents s = l1 ++ e :: l2 -> ew e = PList k L ->
    step route keep own s (drop_st s (l1 ++ l2) (ec e))
(** maybeParClearSuspectsAtDepth of thread [t] goes parallel at depth d (S.sml:988-992):
    with the route, read the floor and raise it to at least d+1 (S.sml:997-998). *)
| SPush s t d :
    act (thr s t) = true -> gc (thr s t) = None ->
    step route keep own s (push_st route s t d)
(** ES_takeClearSet (es.c:219-258, S.sml:999).  Assumption T1 (premise): [t]'s list at
    depth d, when [t] takes it, holds entries into chunks of [t]'s own chain at depth at
    most d ([t]'s chain has no heap below [t]'s depth; the entries for other threads'
    objects are at depths at most the fork that separates them from [t], which is above d:
    proofs/weakcells-forward, the invariant). *)
| STake s t d f r :
    stk (thr s t) = f :: r -> fd f = d -> gc (thr s t) = None ->
    (forall e, In e (ents s) -> ew e = PList t d -> co s (ec e) = t /\ cd s (ec e) <= d) ->
    step route keep own s (take_st s t d)
(** A grain reads an entry's header (es.c:278), on any processor. *)
| SGrainRead s l1 e l2 k d :
    ents s = l1 ++ e :: l2 -> ew e = PCS k d ->
    step route keep own s (set_ents s (l1 ++ with_place e (PHeld k d) :: l2))
(** The grain's CAS succeeds, then uncount (es.c:289-291). *)
| SGrainClear s l1 e l2 k d :
    ents s = l1 ++ e :: l2 -> ew e = PHeld k d ->
    step route keep own s (drop_st s (l1 ++ l2) (ec e))
(** Not ready: into the grain's output (es.c:282-285). *)
| SGrainOut s l1 e l2 k d u :
    ents s = l1 ++ e :: l2 -> ew e = PHeld k d ->
    step route keep own s (set_ents s (l1 ++ with_place e (POut k d u) :: l2))
(** commitLoop (es.c:344-361, S.sml:1020-1027), by the thread that took the set. *)
| SCommit s t f r :
    stk (thr s t) = f :: r -> gc (thr s t) = None ->
    step route keep own s (commit_st s t (fd f))
(** ES_deleteClearSet, then (route) the floor back to the value read (S.sml:1028-1029).
    The call returns only after its grains are done and committed: no entry is out for its
    depth, unless an enclosing call of the same thread at the same depth still has its own
    out. *)
| SPop s t f r :
    stk (thr s t) = f :: r -> gc (thr s t) = None ->
    ((exists f', In f' r /\ fd f' = fd f) \/
     (forall e, In e (ents s) -> fwin (ew e) <> Some (t, fd f))) ->
    step route keep own s (pop_st route s t f r)
(** Thread [t]'s local collection begins: it claims depths m .. its depth (hhc.c:254-264),
    never below its floor (hhc.c:256) and only as far as its deque lets it ([scope_ok]). *)
| SGcBegin s t m :
    act (thr s t) = true -> gc (thr s t) = None ->
    floor (thr s t) <= m -> m <= td (thr s t) -> scope_ok s t m ->
    step route keep own s (gcbegin_st s t m)
(** copySuspect, forwarded (hhc.c:1202-1208): an entry of a list the collection walks
    ([t]'s lists at depths >= m, hhc.c:677-680) into a from-space chunk is retargeted to
    the copy's to-space chunk n: count(new), uncount(old). *)
| SGcMove s t l1 e l2 m n L :
    gc (thr s t) = Some m -> ents s = l1 ++ e :: l2 -> ew e = PList t L -> m <= L ->
    tosp s (ec e) = false -> m <= cd s (ec e) -> live s n = true -> tosp s n = true ->
    step route keep own s (move_st s (l1 ++ mkE (eo e) n (gen s n) (ew e) :: l2) n (ec e))
(** copySuspect, dropped (hhc.c:1209-1216): an entry of a walked list, uncounted. *)
| SGcDrop s t l1 e l2 m L :
    gc (thr s t) = Some m -> ents s = l1 ++ e :: l2 -> ew e = PList t L -> m <= L ->
    step route keep own s (drop_st s (l1 ++ l2) (ec e))
(** [t]'s collection frees a from-space chunk (hhc.c:735-747, chunk.c:180-215, or later by
    EBR): a chunk of [t]'s own chain ([own]; the from-space is built from the current
    thread's heaps, hhc.c:375-380, :413-415) at a depth in its scope.  Premise, two facts
    from outside this model, stated together: no entry in any list of any thread points
    into it.  For the lists the collection walks, copySuspect has dropped or moved every
    entry into a chunk it frees ([isPinnedInFreedChunk], hhc.c:1170-1190, the fix of
    upstream issue 260).  For the lists it does not walk ([t]'s shallower ones and every
    other thread's), assumption S: an object the collection copies or frees has no entry
    there (lemma S of proofs/weakcells-forward, and the GC's own rule that it keeps every
    object pinned below its depth, G).  Entries out of the lists, in a clear set, a grain
    or an output of any thread, are not covered by the premise: that is the window. *)
| SGcFree s t c m :
    gc (thr s t) = Some m -> live s c = true -> tosp s c = false -> m <= cd s c ->
    (own = true -> co s c = t) ->
    (forall e, In e (ents s) -> ec e = c -> is_list (ew e) = false) ->
    step route keep own s (free_st s c)
(** The collection ends: its to-space is part of the heap. *)
| SGcEnd s t m :
    gc (thr s t) = Some m ->
    step route keep own s (gcend_st s t)
(** A concurrent collection frees a chunk with no marked object; with PR 278 ([keep]) only
    if its count is zero (cc.c:1027-1033, :1071). *)
| SCcFree s c :
    live s c = true -> tosp s c = false -> (keep = true -> cnt s c = 0) ->
    step route keep own s (free_st s c)
(** Thread [t] forks, or a heartbeat promotes an older frame of it (maybeSpawn, S.sml:637;
    doSpawnFunc, S.sml:737): the right side goes on [t]'s deque at its depth and [t] goes
    one deeper.  This can happen anywhere outside a runtime call, also between a clear's
    set and its restore. *)
| SFork s t :
    act (thr s t) = true -> gc (thr s t) = None ->
    step route keep own s (depth_st s t (S (td (thr s t))))
(** [t] joins a fork whose right side was not stolen (popDiscard, S.sml:793-803): back one
    level, not past the fork it was stolen at nor past a fork whose stolen side is active. *)
| SUnfork s t k :
    act (thr s t) = true -> gc (thr s t) = None -> td (thr s t) = S k ->
    (forall p F, par (thr s t) = Some (p, F) -> F < k) ->
    (forall x F, act (thr s x) = true -> par (thr s x) = Some (t, F) -> F < k) ->
    step route keep own s (depth_st s t k)
(** A processor steals the right side of [p]'s fork at depth [F] (the top of [p]'s deque,
    abp-deque.c:110-142): a fresh thread [x] at depth F+1 (S.sml:1340-1374), with a chain of
    its own that holds only its thread object and stack (GC_HH_moveNewThreadToDepth,
    thread.c:224-253) and the floor minLocalDepth [b] (new-object.c:119, :216).  [p]'s collection in progress has claimed the levels of its scope,
    so the fork is above them. *)
| SSteal s p x F b :
    act (thr s p) = true -> act (thr s x) = false -> F < td (thr s p) ->
    (forall m, gc (thr s p) = Some m -> F < m) ->
    (forall y, act (thr s y) = true -> par (thr s y) <> Some (p, F)) ->
    step route keep own s (steal_st s p x F b)
(** The stolen task [x] has ended and [p] joins it at the fork's depth [F]
    (syncEndAtomic's slow path, S.sml:806-861; GC_HH_joinIntoParent, thread.c:279-345, which
    waits until no processor runs [x] and then merges, HM_HH_merge): [x]'s
    chain and its suspect lists become [p]'s, [p] goes back to depth [F], [x] is gone.
    [x] ends only after every call of its own has returned (no clear of its own in
    progress), at the depth it started, with its own stolen tasks joined; neither thread is
    collecting; [p] was not itself stolen below [F]. *)
| SJoin s p x F :
    x <> p -> act (thr s p) = true -> act (thr s x) = true -> par (thr s x) = Some (p, F) ->
    td (thr s p) = S F -> td (thr s x) = S F ->
    stk (thr s x) = [] -> gc (thr s x) = None -> gc (thr s p) = None ->
    (forall y G, act (thr s y) = true -> par (thr s y) <> Some (x, G)) ->
    (forall q G, par (thr s p) = Some (q, G) -> G < F) ->
    step route keep own s (join_st s p x F).

Inductive reach (route keep own : bool) (s0 : state) : state -> Prop :=
| R0 : reach route keep own s0 s0
| RS s s' : reach route keep own s0 s -> step route keep own s s' -> reach route keep own s0 s'.

(** ** The properties *)

Definition into (c g : nat) (e : entry) : bool := (ec e =? c) && (eg e =? g).
Definition cntin (c g : nat) (l : list entry) : nat := length (filter (into c g) l).

(** P1: an entry's chunk is live, in the generation the entry was made in. *)
Definition valid (s : state) (e : entry) : Prop := live s (ec e) = true /\ gen s (ec e) = eg e.
