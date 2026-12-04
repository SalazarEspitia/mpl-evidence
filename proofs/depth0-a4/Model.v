(** * Design E of MPL's depth-0 change (MPLLang/mpl issue 115): the state model.

    Level 1: an abstract model of the runtime state before the scheduler's boot and of the
    operations that change it, written to mechanize the written proof of design E
    (depth0-optE-proof.md, sections 1-5, 9).  It models the design at MPL commit 7ecbbee07
    (SalazarEspitia/mpl PR 34); the link to the C code is the file:line table in README.md.

    Identities are natural numbers and every table is a total function, so a state can hold
    any number of processors, threads, objects, chunks and heaps. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.

Definition Oid := nat.   (** an object (a thread object, a stack, any other object) *)
Definition Cid := nat.   (** a chunk *)
Definition Hid := nat.   (** a heap record *)
Definition Proc := nat.  (** a processor *)

(** A thread object's runtime fields ([struct GC_thread], [gc/thread.h]). *)
Record Thr := mkThr {
  th_heap  : option Hid;   (** hierarchicalHeap (None = NULL) *)
  th_chunk : option Cid;   (** currentChunk *)
  th_depth : option nat;   (** currentDepth (None = HM_HH_INVALID_DEPTH) *)
  th_stack : Oid;          (** stack *)
  th_alloc : nat;          (** bytesAllocatedSinceLastCollection *)
  th_surv  : nat;          (** bytesSurvivedLastCollection *)
  th_dck   : bool;         (** decheckState: true = a checker state, false = DECHECK_BOGUS_TID *)
  th_proto : bool;         (** a prototype of copyCurrent (newThread: stack in the shared chunk) *)
  th_pre   : bool          (** made before the boot (ghost) *)
}.

Inductive Kind := KNormal | KStack | KThread (t : Thr).
Record Obj := mkObj { o_chunk : Cid; o_kind : Kind }.

(** The objptr slots of a processor's [GC_state] other than currentThread. *)
Inductive Slot :=
| slSaved        (** savedThread *)
| slCallFromC    (** callFromCHandlerThread *)
| slSigHandler   (** signalHandlerThread *)
| slSavedSig     (** savedThreadDuringSignalHandler *)
| slOther (n : nat).  (** savedAdditionalRoot, roots[], ... *)

Definition slot_eqb (a b : Slot) : bool :=
  match a, b with
  | slSaved, slSaved | slCallFromC, slCallFromC | slSigHandler, slSigHandler
  | slSavedSig, slSavedSig => true
  | slOther n, slOther m => Nat.eqb n m
  | _, _ => false
  end.

Lemma slot_eqb_spec : forall a b, reflect (a = b) (slot_eqb a b).
Proof.
  destruct a, b; simpl; try (constructor; congruence).
  destruct (Nat.eqb_spec n n0); constructor; congruence.
Qed.

(** The state.  [edge a b]: a pointer field of [a] holds [b] (weak pointers count as strong:
    limit L1).  [chk c]: the heap of chunk [c]'s level head (None: no such chunk).
    [single c]: [!mightContainMultipleObjects].  [cur p]: [procStates[p].currentThread].
    [running p]: processor [p] has left [Proc_waitForInitialization] (processor 0 always runs).
    [inSig p]: amInSignalHandler.  [abandoned p]: the value the signal handler's enter returned
    and its leave is given (None: no enter pending; Some None: NULL).  [gAlloc], [gSurv]: ghost
    counters, the bytes allocated since the last collection of the root heap, and its survivors. *)
Record St := mkSt {
  objs : Oid -> option Obj;
  edge : Oid -> Oid -> Prop;
  chk : Cid -> option Hid;
  single : Cid -> bool;
  hlive : Hid -> bool;
  hdepth : Hid -> nat;
  rem : Hid -> Oid -> Prop;
  pinned : Oid -> Prop;
  globals : Oid -> Prop;
  cur : Proc -> Oid;
  slot : Proc -> Slot -> option Oid;
  running : Proc -> bool;
  deque : Proc -> bool;
  inSig : Proc -> bool;
  abandoned : Proc -> option (option Hid);
  bootStarted : bool;
  procInit : bool;
  gAlloc : nat;
  gSurv : nat
}.

Definition set_objs (s : St) (v : Oid -> option Obj) : St := mkSt v (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_edge (s : St) (v : Oid -> Oid -> Prop) : St := mkSt (objs s) v (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_chk (s : St) (v : Cid -> option Hid) : St := mkSt (objs s) (edge s) v (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_single (s : St) (v : Cid -> bool) : St := mkSt (objs s) (edge s) (chk s) v (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_hlive (s : St) (v : Hid -> bool) : St := mkSt (objs s) (edge s) (chk s) (single s) v (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_hdepth (s : St) (v : Hid -> nat) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) v (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_rem (s : St) (v : Hid -> Oid -> Prop) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) v (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_pinned (s : St) (v : Oid -> Prop) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) v (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_globals (s : St) (v : Oid -> Prop) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) v (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_cur (s : St) (v : Proc -> Oid) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) v (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_slot (s : St) (v : Proc -> Slot -> option Oid) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) v (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_running (s : St) (v : Proc -> bool) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) v (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_deque (s : St) (v : Proc -> bool) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) v (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_inSig (s : St) (v : Proc -> bool) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) v (abandoned s) (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_abandoned (s : St) (v : Proc -> option (option Hid)) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) v (bootStarted s) (procInit s) (gAlloc s) (gSurv s).
Definition set_bootStarted (s : St) (v : bool) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) v (procInit s) (gAlloc s) (gSurv s).
Definition set_procInit (s : St) (v : bool) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) v (gAlloc s) (gSurv s).
Definition set_gAlloc (s : St) (v : nat) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) v (gSurv s).
Definition set_gSurv (s : St) (v : nat) : St := mkSt (objs s) (edge s) (chk s) (single s) (hlive s) (hdepth s) (rem s) (pinned s) (globals s) (cur s) (slot s) (running s) (deque s) (inSig s) (abandoned s) (bootStarted s) (procInit s) (gAlloc s) v.

Ltac unfold_sets := unfold set_objs, set_edge, set_chk, set_single, set_hlive, set_hdepth, set_rem, set_pinned, set_globals, set_cur, set_slot, set_running, set_deque, set_inSig, set_abandoned, set_bootStarted, set_procInit, set_gAlloc, set_gSurv in *.

(** ** Helpers *)

Definition upd {A} (f : nat -> A) (x : nat) (v : A) : nat -> A :=
  fun y => if Nat.eqb y x then v else f y.

Definition upd_slot (f : Proc -> Slot -> option Oid) (p : Proc) (n : Slot) (v : option Oid)
  : Proc -> Slot -> option Oid :=
  fun q m => if Nat.eqb q p && slot_eqb m n then v else f q m.

Definition live (s : St) (o : Oid) : Prop := objs s o <> None.

Definition thr (s : St) (o : Oid) : option Thr :=
  match objs s o with Some (mkObj _ (KThread t)) => Some t | _ => None end.

(** The heap an object lives in: its chunk's level head. *)
Definition hof (s : St) (o : Oid) : option Hid :=
  match objs s o with Some ob => chk s (o_chunk ob) | None => None end.

Definition set_thr_obj (s : St) (t : Oid) (f : Thr -> Thr) : Oid -> option Obj :=
  fun o => if Nat.eqb o t then
             match objs s o with
             | Some (mkObj c (KThread tr)) => Some (mkObj c (KThread (f tr)))
             | x => x
             end
           else objs s o.

Definition map_thr (s : St) (t : Oid) (f : Thr -> Thr) : St := set_objs s (set_thr_obj s t f).

(** [a]'s pointer fields are replaced: they now hold exactly the objects of [E]. *)
Definition set_out (s : St) (a : Oid) (E : Oid -> Prop) : St :=
  set_edge s (fun x y => if Nat.eqb x a then E y else edge s x y).

(** One more pointer from [a] to [b] (the mutator keeps a result in its frame). *)
Definition add_edge (s : St) (a b : Oid) : St :=
  set_edge s (fun x y => edge s x y \/ (x = a /\ y = b)).

Definition add_alloc (n : nat) (t : Thr) : Thr :=
  mkThr (th_heap t) (th_chunk t) (th_depth t) (th_stack t) (th_alloc t + n) (th_surv t)
        (th_dck t) (th_proto t) (th_pre t).

(** The primitive changes the steps are made of. *)

(** A new chunk [c] of heap [h] ([b]: a single-object chunk). *)
Definition new_chunk (s : St) (c : Cid) (h : Hid) (b : bool) : St :=
  set_single (set_chk s (upd (chk s) c (Some h))) (upd (single s) c b).

(** A new object [o] of kind [k] in chunk [c], its fields holding the objects of [E]. *)
Definition new_obj (s : St) (o : Oid) (c : Cid) (k : Kind) (E : Oid -> Prop) : St :=
  set_out (set_objs s (upd (objs s) o (Some (mkObj c k)))) o E.

(** A new heap record [h] at depth [d] (HM_HH_new). *)
Definition new_heap (s : St) (h : Hid) (d : nat) : St :=
  set_hdepth (set_hlive s (upd (hlive s) h true)) (upd (hdepth s) h d).

(** [n] bytes counted as allocated by the running thread of [p] (HM_HH_addRecentBytesAllocated),
    and in the ghost counter. *)
Definition count (s : St) (p : Proc) (n : nat) : St :=
  set_gAlloc (map_thr s (cur s p) (add_alloc n)) (gAlloc s + n).

Definition with_chunk (c : Cid) (t : Thr) : Thr :=
  mkThr (th_heap t) (Some c) (th_depth t) (th_stack t) (th_alloc t) (th_surv t) (th_dck t)
        (th_proto t) (th_pre t).
Definition with_heap_chunk (h : Hid) (c : Cid) (t : Thr) : Thr :=
  mkThr (Some h) (Some c) (th_depth t) (th_stack t) (th_alloc t) (th_surv t) (th_dck t)
        (th_proto t) (th_pre t).
Definition with_stack (so : Oid) (t : Thr) : Thr :=
  mkThr (th_heap t) (th_chunk t) (th_depth t) so (th_alloc t) (th_surv t) (th_dck t)
        (th_proto t) (th_pre t).
Definition with_depth (d : nat) (t : Thr) : Thr :=
  mkThr (th_heap t) (th_chunk t) (Some d) (th_stack t) (th_alloc t) (th_surv t) (th_dck t)
        (th_proto t) (th_pre t).
Definition with_surv0 (t : Thr) : Thr :=
  mkThr (th_heap t) (th_chunk t) (th_depth t) (th_stack t) (th_alloc t) 0 (th_dck t)
        (th_proto t) (th_pre t).

(** A thread [t] gets a new stack [so]: its stack field now holds [so] only. *)
Definition restack (s : St) (t : Oid) (so : Oid) : St :=
  map_thr (set_out s t (fun b => b = so)) t (with_stack so).

(** ** The boot *)

(** [HM_HH_beforeBoot(s)] = [!bootStarted && !Proc_isInitialized(s)]
    (hierarchical-heap.c:1335-1337), as the global truth. *)
Definition beforeBoot (s : St) : Prop := bootStarted s = false /\ procInit s = false.

(** The same test evaluated by a processor whose load of [bootStarted] returned [vb].
    [Proc_isInitialized] is read through [Proc_initializedCount], which every processor that runs
    has seen equal to the processor count (processor.c:36-38), so its value is exact. *)
Definition bb_view (s : St) (vb : bool) : bool := negb vb && negb (procInit s).

(** Which loads of [bootStarted] are possible: a plain flag, written once (to true) by processor
    0 (hierarchical-heap.c:1325).  Processor 0 reads its own write; another processor may read a
    stale false, but never true before it was written. *)
Definition view_ok (s : St) (p : Proc) (vb : bool) : Prop :=
  (p = 0 -> vb = bootStarted s) /\ (vb = true -> bootStarted s = true).

(** ** The hand-over (switch-thread.c:10-27, handOverHeapExceptSyncDepths) *)

(** What the receiver [tb] gets from the giver [ta]: the heap, the current chunk, the depth, the
    two counters and the checker's state. *)
Definition take (ta tb : Thr) : Thr :=
  mkThr (th_heap ta) (th_chunk ta) (th_depth ta) (th_stack tb) (th_alloc ta) (th_surv ta)
        (th_dck ta) (th_proto tb) (th_pre tb).

(** What the giver is left with: no heap, no chunk, zero counters, no checker state; its
    [currentDepth] is not cleared (as in the code). *)
Definition giveup (ta : Thr) : Thr :=
  mkThr None None (th_depth ta) (th_stack ta) 0 0 false (th_proto ta) (th_pre ta).

(** [handOverHeapBeforeBoot(s, from, to)] (switch-thread.c:58-83): nothing if [from == to]. *)
Definition handover (s : St) (a b : Oid) : St :=
  if Nat.eqb a b then s else
  match thr s a with
  | Some ta => map_thr (map_thr s b (take ta)) a giveup
  | None => s
  end.

(** ** The lazy heap (switch-thread.c:95-119, giveHeapToThreadMadeBeforeBoot) *)

(** Fresh identities that the lazy heap (or another step) may use. *)
Record Fresh := mkFresh { f_heap : Hid; f_stack : Oid; f_cs : Cid; f_ca : Cid }.

Definition fresh_ok (s : St) (fr : Fresh) : Prop :=
  hlive s (f_heap fr) = false /\ objs s (f_stack fr) = None /\
  chk s (f_cs fr) = None /\ chk s (f_ca fr) = None /\ f_cs fr <> f_ca fr.

(** A new depth-0 heap [HM_HH_new(s, 0)]; zero counters; a copy of the stack in a chunk of its
    own there (newStackInOwnChunk, copyStack: the copy holds what the old stack held); an
    allocation chunk (HM_HH_extend).  The thread object stays where it is. *)
Definition lazy_heap (s : St) (t : Oid) (fr : Fresh) : St :=
  match thr s t with
  | Some tr =>
    let h' := f_heap fr in let so := f_stack fr in let cs := f_cs fr in let ca := f_ca fr in
    let s1 := new_chunk (new_chunk (new_heap s h' 0) cs h' true) ca h' false in
    let s2 := new_obj s1 so cs KStack (edge s1 (th_stack tr)) in
    let s3 := restack s2 t so in
    map_thr s3 t (fun tr0 => mkThr (Some h') (Some ca) (th_depth tr0) (th_stack tr0) 0 0
                                   (th_dck tr0) (th_proto tr0) (th_pre tr0))
  | None => s
  end.

(** [switchToThread(s, t)] (switch-thread.c:121-158): the claim of [currentProcNum] is not
    modelled (the steps are atomic); a thread with no heap gets the lazy heap; [t] becomes
    current. *)
Definition switch_to (s : St) (p : Proc) (t : Oid) (fr : Fresh) : St :=
  let s1 := match thr s t with
            | Some tr => match th_heap tr with None => lazy_heap s t fr | Some _ => s end
            | None => s
            end in
  set_cur s1 (upd (cur s1) p t).

(** [GC_switchToThread] (switch-thread.c:160-228): the hand-over when before the boot
    (:204-206), then switchToThread (:208).  The signal check that follows (:211) is the
    separate step [SigSwitch]. *)
Definition gc_switch (s : St) (p : Proc) (vb : bool) (t : Oid) (fr : Fresh) : St :=
  switch_to (if bb_view s vb then handover s (cur s p) t else s) p t fr.

(** [switchToSignalHandlerThreadIfNonAtomicAndSignalPending] (handler.c:52-86), after
    GC_startSignalHandler (handler.c:25-37): the same two halves, at handler.c:63-65 and :71. *)
Definition sig_switch (s : St) (p : Proc) (vb : bool) (h : Oid) (fr : Fresh) : St :=
  switch_to (if bb_view s vb then handover s (cur s p) h else s) p h fr.

(** ** Reachability *)

(** What the mutator of processor [p] can hold: the globals, its current thread, and whatever
    is reachable from them (the registers are saved in the current stack at a GC point, A3). *)
Inductive mreach (s : St) (p : Proc) : Oid -> Prop :=
| mr_glob g : globals s g -> mreach s p g
| mr_cur : mreach s p (cur s p)
| mr_edge a b : mreach s p a -> edge s a b -> mreach s p b.

Section WithP.

(** [P]: the number of processors, any number >= 1. *)
Variable P : nat.

(** The other processors' initial threads and stacks (init-world.c:187-194), and their heaps
    Q_p.  Heap 0 is H, the heap of processor 0's original thread (init-world.c:158);
    object 0 is that thread, object 1 its stack. *)
Definition H : Hid := 0.
Definition Q (p : Proc) : Hid := p.
Definition T0 : Oid := 0.
Definition S0 : Oid := 1.
Definition qthread (p : Proc) : Oid := 2 * p.
Definition qstack (p : Proc) : Oid := 2 * p + 1.
Definition isQ (o : Oid) : Prop := exists p, 1 <= p < P /\ (o = qthread p \/ o = qstack p).

(** The collector's roots (section 4.1 of the written proof): the globals (and the empty root
    static heap, A2), every processor's [GC_state] objptr slots and current thread. *)
Definition root (s : St) (o : Oid) : Prop :=
  globals s o \/ (exists p n, p < P /\ slot s p n = Some o) \/ (exists p, p < P /\ cur s p = o).

(** What a collection of heap [h] traces (hierarchical-heap-collection.c:499-702,
    forwardHHObjptr :1723-1926): roots in [h], then the pointers of the objects it copies.  An
    object outside [h] is returned untouched and not scanned (:1799-1811). *)
Inductive creach (s : St) (h : Hid) : Oid -> Prop :=
| cr_root r : root s r -> hof s r = Some h -> creach s h r
| cr_edge a b : creach s h a -> edge s a b -> hof s b = Some h -> creach s h b.

(** Everything reachable from a set of roots, through every pointer. *)
Inductive reachFrom (s : St) (R : Oid -> Prop) : Oid -> Prop :=
| rf_root r : R r -> reachFrom s R r
| rf_edge a b : reachFrom s R a -> edge s a b -> reachFrom s R b.

End WithP.

(** ** The collection of the root heap ([HM_HHC_collectLocal] with [rootHeap]) *)

Definition inHb (s : St) (h : Hid) (c : Cid) : bool :=
  match chk s c with Some h' => Nat.eqb h' h | None => false end.

(** [Lv]: which objects survive (the step requires it to be [creach]); [Kc]: which
    single-object chunks are kept (those whose object survives); [ts]: the to-space chunks
    (fresh); [mv]: the to-space chunk each copied object goes to; [tc]: the current thread's new
    current chunk; [n]: the survivors' bytes.  A survivor in a single-object chunk is relinked
    (:1136-1152), any other is copied; every other chunk of the heap is freed (:779-791). *)
Definition collect (s : St) (p : Proc) (h : Hid) (Lv : Oid -> bool) (Kc ts : Cid -> bool)
    (mv : Oid -> Cid) (tc : Cid) (n : nat) : St :=
  let objs' := fun o =>
    match objs s o with
    | Some ob =>
      if inHb s h (o_chunk ob) then
        if Lv o then
          Some (mkObj (if single s (o_chunk ob) then o_chunk ob else mv o)
                      (if Nat.eqb o (cur s p) then
                         match o_kind ob with
                         | KThread tr => KThread (mkThr (th_heap tr) (Some tc) (th_depth tr)
                                                   (th_stack tr) 0 n (th_dck tr) (th_proto tr)
                                                   (th_pre tr))
                         | k => k
                         end
                       else o_kind ob))
        else None
      else Some ob
    | None => None
    end in
  let chk' := fun c => if ts c then Some h
                       else if inHb s h c then (if single s c && Kc c then Some h else None)
                       else chk s c in
  let single' := fun c => if ts c then false else single s c in
  let edge' := fun a b => edge s a b /\ objs' a <> None in
  set_gAlloc (set_gSurv (set_objs (set_chk (set_single (set_edge s edge') single') chk') objs') n) 0.

(** ** The steps *)

Definition ok_target (s : St) (t : Oid) : Prop :=
  exists tt, thr s t = Some tt /\ th_proto tt = false.

Section Steps.
Variable P : nat.

Inductive Label :=
| LAlloc | LExtend | LAllocLarge | LWrite | LSetGlobal | LSetSlot | LReadSlot
| LCopyBegin | LCopyEnd | LCopyCurrent | LGrowStack
| LSwitch | LCallFromC | LReturnToC | LSigSwitch | LSwitchToSigSML | LSigReturn
| LHandlerEnter | LHandlerLeave
| LSetDepth | LParallelInit | LProcStart | LRegisterDeque | LCollect | LAfterBoot.

(** Every step but [ProcStart] and [AfterBoot] is taken by a processor [p] that runs ([A1]:
    before [Parallel_init] the others wait).  Restrictions that come from assumption A5 are
    marked [A5]. *)
Inductive step : Label -> St -> St -> Prop :=

(** newObject and the small sequences: an object in the current chunk; its fields hold objects
    the mutator holds; the mutator keeps it (new-object.c:132). *)
| SAlloc s p o n (E : Oid -> Prop) tr c :
    p < P -> running s p = true ->
    thr s (cur s p) = Some tr -> th_chunk tr = Some c -> single s c = false ->
    objs s o = None -> (forall b, E b -> mreach s p b) ->
    step LAlloc s (count (add_edge (new_obj s o c KNormal E) (th_stack tr) o) p n)

(** HM_HH_extend (hierarchical-heap.c:615-665): a new chunk in the thread's heap, or, when the
    heap is shallower than currentDepth (:630), a new heap at that depth. *)
| SExtend s p c' n h'' tr h d :
    p < P -> running s p = true ->
    thr s (cur s p) = Some tr -> th_heap tr = Some h -> th_depth tr = Some d ->
    chk s c' = None -> hlive s h'' = false ->
    step LExtend s
      (if Nat.ltb (hdepth s h) d then
         count (map_thr (new_chunk (new_heap s h'' d) c' h'' false) (cur s p) (with_heap_chunk h'' c')) p n
       else
         count (map_thr (new_chunk s c' h false) (cur s p) (with_chunk c')) p n)

(** A large sequence: a chunk of its own in the current thread's heap
    (sequence-allocate.c:100). *)
| SAllocLarge s p o c' n (E : Oid -> Prop) tr h :
    p < P -> running s p = true ->
    thr s (cur s p) = Some tr -> th_heap tr = Some h ->
    chk s c' = None -> objs s o = None -> (forall b, E b -> mreach s p b) ->
    step LAllocLarge s
      (count (add_edge (new_obj (new_chunk s c' h true) o c' KNormal E) (th_stack tr) o) p n)

(** A store of [dst] into a field of [src] (a record, a sequence or a stack frame; not a thread
    object), with main's write barrier: nothing when the two have the same level head
    (assign.c:167-171); otherwise, abstractly, [dst] is pinned and remembered. *)
| SWrite s p src dst (keep : Oid -> Prop) :
    p < P -> running s p = true ->
    mreach s p src -> thr s src = None -> mreach s p dst ->
    (forall b, keep b -> edge s src b) ->
    step LWrite s
      (let s1 := set_out s src (fun b => keep b \/ b = dst) in
       match hof s src, hof s dst with
       | Some hs, Some hd =>
         if Nat.eqb hs hd then s1
         else set_pinned (set_rem s1 (fun h o => rem s h o \/ (h = hd /\ o = dst)))
                         (fun o => pinned s o \/ o = dst)
       | _, _ => s1
       end)

(** A store into a global slot. *)
| SSetGlobal s p o (keep : Oid -> Prop) :
    p < P -> running s p = true -> mreach s p o -> (forall g, keep g -> globals s g) ->
    step LSetGlobal s (set_globals s (fun g => keep g \/ g = o))

(** An SML write of a [GC_state] slot (Prim.setSaved, setCallFromCHandlers, which writes every
    processor's slot, setSignalHandlers, ...). *)
| SSetSlot s p q n o :
    p < P -> running s p = true -> q < P -> mreach s p o ->
    step LSetSlot s (set_slot s (upd_slot (slot s) q n (Some o)))

(** An SML read of a slot (Prim.saved, which clears savedThread). *)
| SReadSlot s p n o tr :
    p < P -> running s p = true -> slot s p n = Some o -> thr s (cur s p) = Some tr ->
    step LReadSlot s
      (let s1 := add_edge s (th_stack tr) o in
       if slot_eqb n slSaved then set_slot s1 (upd_slot (slot s1) p slSaved None) else s1)

(** GC_copyThread, first half (copy-thread.c:50-51): the source is parked in savedThread, where
    a collection inside newThreadWithStack (new-object.c:104) finds it. *)
| SCopyBegin s p src :
    p < P -> running s p = true -> mreach s p src -> thr s src <> None ->
    slot s p slSaved = None ->
    step LCopyBegin s (set_slot s (upd_slot (slot s) p slSaved (Some src)))

(** GC_copyThread, second half (copy-thread.c:55-67): before the boot newThreadInCurrentHeap
    (new-object.c:178-184: no heap, depth 0, stack in a chunk of its own in the current heap,
    counted as allocation, :124-125), else newThreadWithHeap (a heap of its own).  The new stack
    holds what the source's stack holds (copyStack); the slot is cleared (:60). *)
| SCopyEnd s p vb o so cs ct h' n src trs tr h c :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = Some src -> thr s src = Some trs ->
    thr s (cur s p) = Some tr -> th_heap tr = Some h -> th_chunk tr = Some c -> single s c = false ->
    objs s o = None -> objs s so = None -> o <> so ->
    chk s cs = None -> chk s ct = None -> cs <> ct -> hlive s h' = false ->
    step LCopyEnd s
      (let s0 := set_slot s (upd_slot (slot s) p slSaved None) in
       if bb_view s vb then
         let s1 := new_chunk s0 cs h true in
         let s2 := new_obj s1 so cs KStack (edge s1 (th_stack trs)) in
         let s3 := new_obj s2 o c (KThread (mkThr None None (Some 0) so 0 0 false false true))
                           (fun b => b = so) in
         count (add_edge s3 (th_stack tr) o) p n
       else
         let s1 := new_chunk (new_chunk (new_heap s0 h' 0) cs h' true) ct h' false in
         let s2 := new_obj s1 so cs KStack (edge s1 (th_stack trs)) in
         let s3 := new_obj s2 o ct (KThread (mkThr (Some h') (Some ct) (Some 0) so 0 0 false false false))
                           (fun b => b = so) in
         add_edge s3 (th_stack tr) o)

(** GC_copyCurrentThread (copy-thread.c:87-114): a prototype made by newThread, thread and stack
    in the current chunk (new-object.c:127), left in savedThread (:113). *)
| SCopyCurrent s p vb o so n tr c :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = None -> thr s (cur s p) = Some tr -> th_chunk tr = Some c -> single s c = false ->
    objs s o = None -> objs s so = None -> o <> so ->
    step LCopyCurrent s
      (let s1 := new_obj s so c KStack (edge s (th_stack tr)) in
       let s2 := new_obj s1 o c (KThread (mkThr None None None so 0 0 false true (bb_view s vb)))
                         (fun b => b = so) in
       count (set_slot s2 (upd_slot (slot s2) p slSaved (Some o))) p n)

(** growStackCurrent (garbage-collection.c:73-94): a new stack in a chunk of its own in the
    heap of the old stack, holding what the old one held. *)
| SGrowStack s p so cs tr hs :
    p < P -> running s p = true ->
    thr s (cur s p) = Some tr -> hof s (th_stack tr) = Some hs ->
    objs s so = None -> chk s cs = None ->
    step LGrowStack s
      (let s1 := new_chunk s cs hs true in
       restack (new_obj s1 so cs KStack (edge s1 (th_stack tr))) (cur s p) so)

(** --- The switches: the callers of switchToThread (section 2.1) --- *)

(** Prim.switchTo = GC_switchToThread (MLton.Thread.Basic.switchTo, the C-call handler thread
    to its worker, a handler's switch to the thread it returned ...).  [A5]: never to a
    prototype of copyCurrent. *)
| SSwitch s p vb t fr :
    p < P -> running s p = true -> view_ok s p vb ->
    mreach s p t -> ok_target s t -> fresh_ok s fr ->
    step LSwitch s (gc_switch s p vb t fr)

(** MLton_callFromC, on the way in (include/c-main.h:56-61): the caller is parked in
    savedThread (GC_setSavedThread asserts the slot is empty, gc_state.c:396), then
    GC_switchToThread to callFromCHandlerThread. *)
| SCallFromC s p vb hT fr :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = None -> slot s p slCallFromC = Some hT -> ok_target s hT -> fresh_ok s fr ->
    step LCallFromC s
      (gc_switch (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p)))) p vb hT fr)

(** MLton_callFromC, on the way out (c-main.h:64-65): GC_switchToThread(GC_getSavedThread(s)),
    which clears the slot (gc_state.c:379-391). *)
| SReturnToC s p vb t fr :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = Some t -> ok_target s t -> fresh_ok s fr ->
    step LReturnToC s (gc_switch (set_slot s (upd_slot (slot s) p slSaved None)) p vb t fr)

(** A signal taken at a safe point: GC_startSignalHandler (savedThread := current,
    handler.c:25-37) and switchToSignalHandlerThreadIfNonAtomicAndSignalPending
    (handler.c:52-86).  Not while a handler runs (the handler is atomic). *)
| SSigSwitch s p vb hT fr :
    p < P -> running s p = true -> view_ok s p vb ->
    inSig s p = false -> slot s p slSaved = None -> slot s p slSigHandler = Some hT ->
    ok_target s hT -> fresh_ok s fr ->
    step LSigSwitch s
      (sig_switch (set_inSig (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p))))
                             (upd (inSig s) p true)) p vb hT fr)

(** MLton.Thread.switchToSignalHandler (thread.sml:417-428): Prim.startSignalHandler, then
    Prim.switchTo the handler thread (GC_switchToThread). *)
| SSwitchToSigSML s p vb hT fr :
    p < P -> running s p = true -> view_ok s p vb ->
    inSig s p = false -> slot s p slSaved = None -> slot s p slSigHandler = Some hT ->
    ok_target s hT -> fresh_ok s fr ->
    step LSwitchToSigSML s
      (gc_switch (set_inSig (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p))))
                            (upd (inSig s) p true)) p vb hT fr)

(** The handler's end (thread.sml:385-387): GC_finishSignalHandler, then Prim.switchTo t',
    whatever thread t' the handler returned. *)
| SSigReturn s p vb t fr :
    p < P -> running s p = true -> view_ok s p vb ->
    inSig s p = true -> mreach s p t -> ok_target s t -> fresh_ok s fr ->
    step LSigReturn s (gc_switch (set_inSig s (upd (inSig s) p false)) p vb t fr)

(** GC_handlerEnterHeapOfThread (handler.c:287-326) on the interrupted thread [t].  [A5]: [t]
    is not the running thread (the handler thread runs; thread.sml:376-379). *)
| SHandlerEnter s p t tt tc :
    p < P -> running s p = true -> mreach s p t -> thr s t = Some tt -> t <> cur s p ->
    abandoned s p = None -> thr s (cur s p) = Some tc ->
    step LHandlerEnter s
      (match th_heap tt with
       | None => set_abandoned (set_slot s (upd_slot (slot s) p slSavedSig (Some t)))
                               (upd (abandoned s) p (Some None))
       | Some _ =>
         set_abandoned
           (set_slot (map_thr (map_thr s (cur s p) (take tt)) t giveup)
                     (upd_slot (slot s) p slSavedSig (Some t)))
           (upd (abandoned s) p (Some (th_heap tc)))
       end)

(** GC_handlerLeaveHeapOfThread (handler.c:329-395); [hc] abstracts the chunk the thread gets
    back to (:366-375). *)
| SHandlerLeave s p t a hc :
    p < P -> running s p = true -> slot s p slSavedSig = Some t -> abandoned s p = Some a ->
    (forall hh, a = Some hh -> chk s hc = Some hh /\ single s hc = false) ->
    step LHandlerLeave s
      (let s0 := set_abandoned (set_slot s (upd_slot (slot s) p slSavedSig None))
                               (upd (abandoned s) p None) in
       match a, thr s (cur s p) with
       | Some hh, Some tc =>
         map_thr (map_thr s0 t (take tc)) (cur s p)
           (fun tr => mkThr (Some hh) (Some hc) (Some 0) (th_stack tr) 0 0 false (th_proto tr) (th_pre tr))
       | _, _ => s0
       end)

(** --- The boot (section 5) --- *)

(** GC_HH_setDepth (thread.c:61-80): sets bootStarted when it moves a thread whose heap is at
    depth 0 deeper (the boot, Scheduler.sml:1410).  No A5 restriction: any thread the mutator
    holds. *)
| SSetDepth s p vb t d tt :
    p < P -> running s p = true -> view_ok s p vb -> mreach s p t -> thr s t = Some tt ->
    step LSetDepth s
      (let boot := bb_view s vb && Nat.ltb 0 d &&
                   match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end in
       map_thr (if boot then set_bootStarted s true else s) t (with_depth d))

(** Parallel_init (parallel.c:5-15, processor.c:47-56): the count reaches the processor count;
    the booting thread's survivor count is zeroed. *)
| SParallelInit s p :
    p < P -> running s p = true ->
    step LParallelInit s
      (if procInit s then s else set_procInit (map_thr s (cur s p) with_surv0) true)

(** A processor p >= 1 leaves Proc_waitForInitialization once Proc_isInitialized (A1). *)
| SProcStart s p :
    1 <= p -> p < P -> running s p = false -> procInit s = true ->
    step LProcStart s (set_running s (upd (running s) p true))

(** A deque is registered.  [A5]: the scheduler does it after the boot (Scheduler.sml:1225). *)
| SRegisterDeque s p vb :
    p < P -> running s p = true -> view_ok s p vb -> bb_view s vb = false ->
    step LRegisterDeque s (set_deque s (upd (deque s) p true))

(** --- The collection of the root heap (section 4) --- *)

(** It starts inside HM_ensureHierarchicalHeapAssurances (local-heap.c:103) when
    HM_HH_canCollectRootHeap (hierarchical-heap.c:1365-1370) holds: no deque, before the boot,
    the thread at depth 0 with a heap at depth 0.  Forced or by the policy: the policy's
    thresholds (4.5) are left out, any collection is allowed. *)
| SCollect s p vb h tr Lv Kc ts mv tc n :
    p < P -> running s p = true -> view_ok s p vb ->
    deque s p = false -> bb_view s vb = true ->
    thr s (cur s p) = Some tr -> th_depth tr = Some 0 -> th_heap tr = Some h -> hdepth s h = 0 ->
    (forall o, Lv o = true <-> creach P s h o) ->
    (forall c, Kc c = true <-> exists o ob, objs s o = Some ob /\ o_chunk ob = c /\ creach P s h o) ->
    (forall c, ts c = true -> chk s c = None) -> (forall o, ts (mv o) = true) -> ts tc = true ->
    step LCollect s (collect s p h Lv Kc ts mv tc n)

(** --- After the boot --- *)

(** Everything the runtime does after the boot that the steps above don't describe (the
    scheduler, forks, joins, collections at depth 1 and deeper, ...): any change at all, except
    that the boot flags and the processors that run stay as they are. *)
| SAfterBoot s s' :
    (bootStarted s = true \/ procInit s = true) ->
    (bootStarted s = true -> bootStarted s' = true) ->
    (procInit s = true -> procInit s' = true) ->
    (forall p, running s p = true -> running s' p = true) ->
    running s' 0 = true ->
    (forall p, p <> 0 -> running s' p = true -> procInit s' = true) ->
    step LAfterBoot s s'.

(** ** The start (init-world.c:131-194, initWorld and duplicateWorld) *)

Definition init (s : St) : Prop :=
  (exists c0 c1,
      objs s T0 = Some (mkObj c0 (KThread (mkThr (Some H) (Some c0) (Some 0) S0 0 0 true false true))) /\
      objs s S0 = Some (mkObj c1 KStack) /\
      chk s c0 = Some H /\ single s c0 = false /\ chk s c1 = Some H /\ single s c1 = true) /\
  (forall p, 1 <= p < P ->
     exists cq cqs,
       objs s (qthread p) = Some (mkObj cq (KThread (mkThr (Some (Q p)) (Some cq) (Some 0) (qstack p) 0 0 false false true))) /\
       objs s (qstack p) = Some (mkObj cqs KStack) /\
       chk s cq = Some (Q p) /\ single s cq = false /\ chk s cqs = Some (Q p) /\ single s cqs = true /\
       cur s p = qthread p /\ hlive s (Q p) = true /\ hdepth s (Q p) = 0 /\
       (forall b, edge s (qthread p) b <-> b = qstack p) /\ (forall b, ~ edge s (qstack p) b)) /\
  (** the initial dynamic heap, copied into H (initDynHeap, init-world.c:165): ordinary objects *)
  (forall o ob, objs s o = Some ob -> o <> T0 -> o <> S0 -> ~ isQ P o ->
     o_kind ob = KNormal /\ chk s (o_chunk ob) = Some H /\ single s (o_chunk ob) = false) /\
  (forall b, edge s T0 b <-> b = S0) /\
  (forall a b, edge s a b -> live s a -> ~ isQ P a -> live s b /\ ~ isQ P b) /\
  (forall g, globals s g -> live s g /\ ~ isQ P g) /\
  cur s 0 = T0 /\ (forall p n, slot s p n = None) /\ (forall p, running s p = Nat.eqb p 0) /\
  (forall p, deque s p = false) /\ (forall p, inSig s p = false) /\ (forall p, abandoned s p = None) /\
  bootStarted s = false /\ procInit s = false /\
  (forall h o, ~ rem s h o) /\ (forall o, ~ pinned s o) /\
  hlive s H = true /\ hdepth s H = 0 /\ gAlloc s = 0 /\ gSurv s = 0.

Inductive reachable : St -> Prop :=
| reach_init s : init s -> reachable s
| reach_step s l s' : reachable s -> step l s s' -> reachable s'.

End Steps.
