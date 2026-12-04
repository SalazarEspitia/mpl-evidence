(** * Design E (MPLLang/mpl issue 115): the entanglement checker's state, the read barrier and
    the suspects, on top of level 1.

    Level 1 ([Model.v], unchanged) keeps one boolean per thread ([th_dck]) for the checker and
    leaves the read barrier, the chunks' checker state and the entanglement suspects out: that was
    assumption A4.  This file adds them.  A state of this layer is a level-1 state with
    - [tid]: each thread object's [decheckState] (thread.h:59), its task label;
    - [lbl]: each chunk's [decheckState] (chunk.h:80), the label of the task that allocated in it;
    - [susp]: each object's suspect bit (the header's SUSPECT_MASK, entanglement-suspects.h:6),
      which [ES_contains] tests (entanglement-suspects.c:83-86, :36-44).
    Every level-1 step is a step of this layer, with the checker state changed as the C changes
    it (file:line at MPL 561d10e69, SalazarEspitia/mpl PR 34's tip).  Three steps are new: the
    read barrier, [GC_HH_decheckSetTid] / [GC_HH_decheckJoin], and nothing else (the rest of the
    checker's runtime calls run only after the boot, and [SAfterBoot] covers them).

    Assumption A4 is not used: the read barrier's entangled branch (pins, remembered entries,
    suspects) is a possible outcome of the read step.  [A4.v] proves that before the boot it is
    never taken, and that no suspect exists. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems.

(** ** The checker's labels (decheck.h:15-32, decheck.c:64-75, :273-318, :577-601) *)

(** [decheck_tid_t]: a 32-bit path and a 32-bit depth (the tree depth in the low 5 bits, the
    dag depth above them). *)
Record Tid := mkTid { t_path : nat; t_depth : nat }.

(** [DECHECK_BOGUS_TID]: bits = 0 (decheck.h:31-32). *)
Definition bogus : Tid := mkTid 0 0.

(** The root task's label, which [decheckInit] gives the original thread (decheck.c:49-50). *)
Definition root_tid : Tid := mkTid 1 0.

Definition is_bogus (t : Tid) : bool := Nat.eqb (t_path t) 0 && Nat.eqb (t_depth t) 0.

(** [tree_depth]: [depth & 0x1f]; [dag_depth]: [depth >> 5]; [norm_path]:
    [path & ((1 << (td+1)) - 1)] (decheck.c:64-75).  Natural-number arithmetic: it equals the
    C's 32-bit arithmetic while paths stay below 2^32 (the C asserts tree depth < 31 at a fork,
    decheck.c:103). *)
Definition tree_depth (t : Tid) : nat := t_depth t mod 32.
Definition dag_depth (t : Tid) : nat := t_depth t / 32.
Definition norm_path (t : Tid) : nat := t_path t mod 2 ^ S (tree_depth t).

(** [__builtin_ctz] of a nonzero 32-bit word (decheck.c:266-268). *)
Fixpoint ctz_fuel (n x : nat) : nat :=
  match n with
  | 0 => 0
  | S n' => if Nat.odd x then 0 else S (ctz_fuel n' (Nat.div2 x))
  end.
Definition ctz (x : nat) : nat := ctz_fuel 32 x.

(** [decheckIsOrdered(thread, t1)] (decheck.c:295-318): is the allocator [t1] ordered before
    the reader?  [sd]: the reader's [decheckSyncDepths] (any table: the read step takes it as a
    parameter).  [x & -x] is the lowest set bit of x, so its index is [ctz x]. *)
Definition is_ordered (sd : nat -> nat) (reader t1 : Tid) : bool :=
  let p1 := norm_path t1 in
  let p1mask := 2 ^ tree_depth t1 - 1 in
  let p2 := norm_path reader in
  let p2mask := 2 ^ tree_depth reader - 1 in
  if Nat.eqb p1 p2 then true else
  let shared_mask := Nat.land p1mask p2mask in
  let x := Nat.lor (Nat.land (Nat.lxor p1 p2) shared_mask) (shared_mask + 1) in
  let llen := ctz x in
  let lca_mask := 2 ^ llen - 1 in
  let lca_path := Nat.lor (Nat.land p1 lca_mask) (lca_mask + 1) in
  Nat.eqb p1 lca_path || Nat.leb (dag_depth t1) (sd llen).

(** [decheck(s, ptr)] (decheck.c:577-601): true when entanglement isn't managed
    ([manageEntanglement], :578), when the reader's state is bogus (:585), when the allocating
    chunk's state is bogus (:593), or when the allocator is ordered before the reader (:597).
    [reader]: the running thread's [decheckState]; [alloc]: the [decheckState] of the chunk of
    the object read.  (The cases "no current thread", "not an objptr", "no chunk" (:582, :587,
    :590) return true too and don't arise for a live object.)  Without [DETECT_ENTANGLEMENT]
    [decheck] is the constant true (:603-608). *)
Definition decheck (manage : bool) (sd : nat -> nat) (reader alloc : Tid) : bool :=
  negb manage || is_bogus reader || is_bogus alloc || is_ordered sd reader alloc.

(** ** The state *)

Record X := mkX {
  xs : St;                 (** the level-1 state *)
  tid : Oid -> Tid;        (** a thread object's decheckState *)
  lbl : Cid -> Tid;        (** a chunk's decheckState *)
  susp : Oid -> bool       (** the object's suspect bit *)
}.

(** ** The checker state's changes *)

(** The hand-over moves the checker state: [to->decheckState = from->decheckState;
    from->decheckState = DECHECK_BOGUS_TID] (switch-thread.c:19-20), as [handover] does with
    the rest (nothing if [a = b]). *)
Definition ho_tid (s : St) (tid : Oid -> Tid) (a b : Oid) : Oid -> Tid :=
  if Nat.eqb a b then tid else
  match thr s a with
  | Some _ => upd (upd tid b (tid a)) a bogus
  | None => tid
  end.

(** The lazy heap (after the boot, giveHeapToThreadMadeBeforeBoot, switch-thread.c:95-119):
    the stack's new chunk gets DECHECK_BOGUS_TID (:111, newStackInOwnChunk new-object.c:309),
    the allocation chunk the thread's state (HM_HH_extend, hierarchical-heap.c:647). *)
Definition lazy_lbl (s : St) (tid : Oid -> Tid) (lbl : Cid -> Tid) (t : Oid) (fr : Fresh)
    : Cid -> Tid :=
  match thr s t with
  | Some tr =>
    match th_heap tr with
    | None => upd (upd lbl (f_cs fr) bogus) (f_ca fr) (tid t)
    | Some _ => lbl
    end
  | None => lbl
  end.

(** [GC_switchToThread] with the checker state: the hand-over before the boot, then
    [switchToThread] (the lazy heap after it).  Its level-1 part is [gc_switch]. *)
Definition xgc_switch (x : X) (p : Proc) (vb : bool) (t : Oid) (fr : Fresh) : X :=
  let s := xs x in
  let s1 := if bb_view s vb then handover s (cur s p) t else s in
  let tid1 := if bb_view s vb then ho_tid s (tid x) (cur s p) t else tid x in
  mkX (switch_to s1 p t fr) tid1 (lazy_lbl s1 tid1 (lbl x) t fr) (susp x).

Lemma xs_xgc_switch x p vb t fr : xs (xgc_switch x p vb t fr) = gc_switch (xs x) p vb t fr.
Proof. reflexivity. Qed.

(** Whether a store's two objects have the same level head (assign.c:167-171). *)
Definition same_heap (s : St) (a b : Oid) : bool :=
  match hof s a, hof s b with
  | Some ha, Some hb => Nat.eqb ha hb
  | _, _ => false
  end.

(** The read barrier's entangled outcome ([manage_entangled], decheck.c:461-523, and
    [make_entangled], :384-458): objects pinned ([Pn]), entries remembered ([Rm]), objects made
    suspects by [ES_add] (:450, :517) ([Sp]).  All three are arbitrary: the outcome is an
    over-approximation. *)
Definition entangled (x : X) (Pn : Oid -> Prop) (Rm : Hid -> Oid -> Prop) (Sp : Oid -> bool) : X :=
  mkX (set_pinned (set_rem (xs x) (fun h o => rem (xs x) h o \/ Rm h o))
                  (fun o => pinned (xs x) o \/ Pn o))
      (tid x) (lbl x) (fun o => susp x o || Sp o).

Inductive XLabel := XL (l : Label) | XLRead | XLSetTid.

(** ** The steps *)

Section XSteps.
Variable P : nat.

(** [a5]: whether the clause of A5 for the checker's labels holds, "before the boot nothing calls
    [MLton.Thread.Disentanglement.decheckSetTid] or [decheckJoin]".  With [a5 = false] those calls
    may happen before the boot (A4Sanity.v shows what that breaks, and what it doesn't). *)
Variable a5 : bool.

Inductive xstep : XLabel -> X -> X -> Prop :=

(** newObject: an object in the current chunk; no chunk is made. *)
| XAlloc s ti lb su p o n (E : Oid -> Prop) tr c :
    p < P -> running s p = true ->
    thr s (cur s p) = Some tr -> th_chunk tr = Some c -> single s c = false ->
    objs s o = None -> (forall b, E b -> mreach s p b) ->
    xstep (XL LAlloc) (mkX s ti lb su)
      (mkX (count (add_edge (new_obj s o c KNormal E) (th_stack tr) o) p n) ti lb su)

(** HM_HH_extend: the new chunk gets the thread's state (hierarchical-heap.c:646-647). *)
| XExtend s ti lb su p c' n h'' tr h d :
    p < P -> running s p = true ->
    thr s (cur s p) = Some tr -> th_heap tr = Some h -> th_depth tr = Some d ->
    chk s c' = None -> hlive s h'' = false ->
    xstep (XL LExtend) (mkX s ti lb su)
      (mkX (if Nat.ltb (hdepth s h) d then
              count (map_thr (new_chunk (new_heap s h'' d) c' h'' false) (cur s p) (with_heap_chunk h'' c')) p n
            else
              count (map_thr (new_chunk s c' h false) (cur s p) (with_chunk c')) p n)
           ti (upd lb c' (ti (cur s p))) su)

(** A large sequence: its chunk comes from HM_HH_extend (sequence-allocate.c:100), so it gets
    the thread's state too. *)
| XAllocLarge s ti lb su p o c' n (E : Oid -> Prop) tr h :
    p < P -> running s p = true ->
    thr s (cur s p) = Some tr -> th_heap tr = Some h ->
    chk s c' = None -> objs s o = None -> (forall b, E b -> mreach s p b) ->
    xstep (XL LAllocLarge) (mkX s ti lb su)
      (mkX (count (add_edge (new_obj (new_chunk s c' h true) o c' KNormal E) (th_stack tr) o) p n)
           ti (upd lb c' (ti (cur s p))) su)

(** The write barrier.  Its only suspect add, [ES_add] at assign.c:210, and its call of
    [manage_entangled] (:217) come after the same-level-head return (:167-171).  In the other
    case any set [Sp] of objects may become suspects (an over-approximation; the C adds [dst]
    when its depth is above 0, :208-211). *)
| XWrite s ti lb su p src dst (keep : Oid -> Prop) (Sp : Oid -> bool) :
    p < P -> running s p = true ->
    mreach s p src -> thr s src = None -> mreach s p dst ->
    (forall b, keep b -> edge s src b) ->
    xstep (XL LWrite) (mkX s ti lb su)
      (mkX (let s1 := set_out s src (fun b => keep b \/ b = dst) in
            match hof s src, hof s dst with
            | Some hs, Some hd =>
              if Nat.eqb hs hd then s1
              else set_pinned (set_rem s1 (fun h o => rem s h o \/ (h = hd /\ o = dst)))
                              (fun o => pinned s o \/ o = dst)
            | _, _ => s1
            end)
           ti lb (if same_heap s src dst then su else fun o => su o || Sp o))

| XSetGlobal s ti lb su p o (keep : Oid -> Prop) :
    p < P -> running s p = true -> mreach s p o -> (forall g, keep g -> globals s g) ->
    xstep (XL LSetGlobal) (mkX s ti lb su)
      (mkX (set_globals s (fun g => keep g \/ g = o)) ti lb su)

| XSetSlot s ti lb su p q n o :
    p < P -> running s p = true -> q < P -> mreach s p o ->
    xstep (XL LSetSlot) (mkX s ti lb su)
      (mkX (set_slot s (upd_slot (slot s) q n (Some o))) ti lb su)

| XReadSlot s ti lb su p n o tr :
    p < P -> running s p = true -> slot s p n = Some o -> thr s (cur s p) = Some tr ->
    xstep (XL LReadSlot) (mkX s ti lb su)
      (mkX (let s1 := add_edge s (th_stack tr) o in
            if slot_eqb n slSaved then set_slot s1 (upd_slot (slot s1) p slSaved None) else s1)
           ti lb su)

| XCopyBegin s ti lb su p src :
    p < P -> running s p = true -> mreach s p src -> thr s src <> None ->
    slot s p slSaved = None ->
    xstep (XL LCopyBegin) (mkX s ti lb su)
      (mkX (set_slot s (upd_slot (slot s) p slSaved (Some src))) ti lb su)

(** GC_copyThread's second half.  The new thread's state is DECHECK_BOGUS_TID
    (new-object.c:148 before the boot, :263 after).  Before the boot its stack's chunk gets the
    current chunk's state (new-object.c:117-118, newStackInOwnChunk :309); after it both new
    chunks get DECHECK_BOGUS_TID (newThreadWithHeap, :226-229).  copyThreadWithHeap copies the
    sync depths, not the state (copy-thread.c:74-80). *)
| XCopyEnd s ti lb su p vb o so cs ct h' n src trs tr h c :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = Some src -> thr s src = Some trs ->
    thr s (cur s p) = Some tr -> th_heap tr = Some h -> th_chunk tr = Some c -> single s c = false ->
    objs s o = None -> objs s so = None -> o <> so ->
    chk s cs = None -> chk s ct = None -> cs <> ct -> hlive s h' = false ->
    xstep (XL LCopyEnd) (mkX s ti lb su)
      (mkX (let s0 := set_slot s (upd_slot (slot s) p slSaved None) in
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
           (upd ti o bogus)
           (if bb_view s vb then upd lb cs (lb c) else upd (upd lb cs bogus) ct bogus)
           su)

(** GC_copyCurrentThread: newThread (new-object.c:148), in the current chunk. *)
| XCopyCurrent s ti lb su p vb o so n tr c :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = None -> thr s (cur s p) = Some tr -> th_chunk tr = Some c -> single s c = false ->
    objs s o = None -> objs s so = None -> o <> so ->
    xstep (XL LCopyCurrent) (mkX s ti lb su)
      (mkX (let s1 := new_obj s so c KStack (edge s (th_stack tr)) in
            let s2 := new_obj s1 o c (KThread (mkThr None None None so 0 0 false true (bb_view s vb)))
                              (fun b => b = so) in
            count (set_slot s2 (upd_slot (slot s2) p slSaved (Some o))) p n)
           (upd ti o bogus) lb su)

(** growStackCurrent: the new stack's chunk gets the old stack chunk's state
    (garbage-collection.c:97). *)
| XGrowStack s ti lb su p so cs tr hs ob :
    p < P -> running s p = true ->
    thr s (cur s p) = Some tr -> hof s (th_stack tr) = Some hs ->
    objs s so = None -> chk s cs = None ->
    objs s (th_stack tr) = Some ob ->
    xstep (XL LGrowStack) (mkX s ti lb su)
      (mkX (let s1 := new_chunk s cs hs true in
            restack (new_obj s1 so cs KStack (edge s1 (th_stack tr))) (cur s p) so)
           ti (upd lb cs (lb (o_chunk ob))) su)

(** The switches: [xgc_switch] (the hand-over moves the checker state). *)
| XSwitch s ti lb su p vb t fr :
    p < P -> running s p = true -> view_ok s p vb ->
    mreach s p t -> ok_target s t -> fresh_ok s fr ->
    xstep (XL LSwitch) (mkX s ti lb su) (xgc_switch (mkX s ti lb su) p vb t fr)

| XCallFromC s ti lb su p vb hT fr :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = None -> slot s p slCallFromC = Some hT -> ok_target s hT -> fresh_ok s fr ->
    xstep (XL LCallFromC) (mkX s ti lb su)
      (xgc_switch (mkX (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p)))) ti lb su) p vb hT fr)

| XReturnToC s ti lb su p vb t fr :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = Some t -> ok_target s t -> fresh_ok s fr ->
    xstep (XL LReturnToC) (mkX s ti lb su)
      (xgc_switch (mkX (set_slot s (upd_slot (slot s) p slSaved None)) ti lb su) p vb t fr)

| XSigSwitch s ti lb su p vb hT fr :
    p < P -> running s p = true -> view_ok s p vb ->
    inSig s p = false -> slot s p slSaved = None -> slot s p slSigHandler = Some hT ->
    ok_target s hT -> fresh_ok s fr ->
    xstep (XL LSigSwitch) (mkX s ti lb su)
      (xgc_switch (mkX (set_inSig (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p))))
                                  (upd (inSig s) p true)) ti lb su) p vb hT fr)

| XSwitchToSigSML s ti lb su p vb hT fr :
    p < P -> running s p = true -> view_ok s p vb ->
    inSig s p = false -> slot s p slSaved = None -> slot s p slSigHandler = Some hT ->
    ok_target s hT -> fresh_ok s fr ->
    xstep (XL LSwitchToSigSML) (mkX s ti lb su)
      (xgc_switch (mkX (set_inSig (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p))))
                                  (upd (inSig s) p true)) ti lb su) p vb hT fr)

| XSigReturn s ti lb su p vb t fr :
    p < P -> running s p = true -> view_ok s p vb ->
    inSig s p = true -> mreach s p t -> ok_target s t -> fresh_ok s fr ->
    xstep (XL LSigReturn) (mkX s ti lb su)
      (xgc_switch (mkX (set_inSig s (upd (inSig s) p false)) ti lb su) p vb t fr)

(** GC_handlerEnterHeapOfThread: with a heap, handOverHeap(target, current) (handler.c:308,
    switch-thread.c:19-20). *)
| XHandlerEnter s ti lb su p t tt tc :
    p < P -> running s p = true -> mreach s p t -> thr s t = Some tt -> t <> cur s p ->
    abandoned s p = None -> thr s (cur s p) = Some tc ->
    xstep (XL LHandlerEnter) (mkX s ti lb su)
      (mkX (match th_heap tt with
            | None => set_abandoned (set_slot s (upd_slot (slot s) p slSavedSig (Some t)))
                                    (upd (abandoned s) p (Some None))
            | Some _ =>
              set_abandoned
                (set_slot (map_thr (map_thr s (cur s p) (take tt)) t giveup)
                          (upd_slot (slot s) p slSavedSig (Some t)))
                (upd (abandoned s) p (Some (th_heap tc)))
            end)
           (match th_heap tt with
            | None => ti
            | Some _ => upd (upd ti (cur s p) (ti t)) t bogus
            end) lb su)

(** GC_handlerLeaveHeapOfThread: with a heap, handOverHeap(current, target) (handler.c:352),
    then the current thread's state is DECHECK_BOGUS_TID (:363). *)
| XHandlerLeave s ti lb su p t a hc :
    p < P -> running s p = true -> slot s p slSavedSig = Some t -> abandoned s p = Some a ->
    (forall hh, a = Some hh -> chk s hc = Some hh /\ single s hc = false) ->
    xstep (XL LHandlerLeave) (mkX s ti lb su)
      (mkX (let s0 := set_abandoned (set_slot s (upd_slot (slot s) p slSavedSig None))
                                    (upd (abandoned s) p None) in
            match a, thr s (cur s p) with
            | Some hh, Some tc =>
              map_thr (map_thr s0 t (take tc)) (cur s p)
                (fun tr => mkThr (Some hh) (Some hc) (Some 0) (th_stack tr) 0 0 false (th_proto tr) (th_pre tr))
            | _, _ => s0
            end)
           (match a, thr s (cur s p) with
            | Some _, Some _ => upd (upd ti t (ti (cur s p))) (cur s p) bogus
            | _, _ => ti
            end) lb su)

| XSetDepth s ti lb su p vb t d tt :
    p < P -> running s p = true -> view_ok s p vb -> mreach s p t -> thr s t = Some tt ->
    xstep (XL LSetDepth) (mkX s ti lb su)
      (mkX (let boot := bb_view s vb && Nat.ltb 0 d &&
                        match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end in
            map_thr (if boot then set_bootStarted s true else s) t (with_depth d))
           ti lb su)

| XParallelInit s ti lb su p :
    p < P -> running s p = true ->
    xstep (XL LParallelInit) (mkX s ti lb su)
      (mkX (if procInit s then s else set_procInit (map_thr s (cur s p) with_surv0) true) ti lb su)

| XProcStart s ti lb su p :
    1 <= p -> p < P -> running s p = false -> procInit s = true ->
    xstep (XL LProcStart) (mkX s ti lb su)
      (mkX (set_running s (upd (running s) p true)) ti lb su)

| XRegisterDeque s ti lb su p vb :
    p < P -> running s p = true -> view_ok s p vb -> bb_view s vb = false ->
    xstep (XL LRegisterDeque) (mkX s ti lb su)
      (mkX (set_deque s (upd (deque s) p true)) ti lb su)

(** The collection of the root heap.  A to-space chunk [c] gets [tl c]: the state of the chunk
    an object copied into it came from (ensureSpaceInTargetHeap, hierarchical-heap-collection.c
    :1974, with :1996 and :2016), the thread's state (the HM_HH_extend at :903, hierarchical-heap.c
    :647), or DECHECK_BOGUS_TID (HM_initializeChunk, chunk.c:109).  A relinked chunk keeps its
    state (:1136-1152 move the chunk itself).  Suspect bits travel with the objects (the header is
    copied, :1999, :2020) and the collection only re-lists existing entries (copySuspect,
    :1206-1234). *)
| XCollect s ti lb su p vb h tr Lv Kc ts mv tc n (tl : Cid -> Tid) :
    p < P -> running s p = true -> view_ok s p vb ->
    deque s p = false -> bb_view s vb = true ->
    thr s (cur s p) = Some tr -> th_depth tr = Some 0 -> th_heap tr = Some h -> hdepth s h = 0 ->
    (forall o, Lv o = true <-> creach P s h o) ->
    (forall c, Kc c = true <-> exists o ob, objs s o = Some ob /\ o_chunk ob = c /\ creach P s h o) ->
    (forall c, ts c = true -> chk s c = None) -> (forall o, ts (mv o) = true) -> ts tc = true ->
    (forall c, ts c = true ->
       (exists c0, chk s c0 = Some h /\ tl c = lb c0) \/ tl c = ti (cur s p) \/ tl c = bogus) ->
    xstep (XL LCollect) (mkX s ti lb su)
      (mkX (collect s p h Lv Kc ts mv tc n) ti (fun c => if ts c then tl c else lb c) su)

(** After the boot: any change of the level-1 state that [SAfterBoot] allows, and any change of
    the checker state (the scheduler's forks and joins, GC_HH_moveNewThreadToDepth's labels
    (thread.c:254-255), the promotions and CC chunks (hierarchical-heap.c:431, :753, :1046), the
    collections at depth 1 and deeper, suspects and their clearing, ...). *)
| XAfterBoot s s' ti lb su ti' lb' su' :
    (bootStarted s = true \/ procInit s = true) ->
    (bootStarted s = true -> bootStarted s' = true) ->
    (procInit s = true -> procInit s' = true) ->
    (forall p, running s p = true -> running s' p = true) ->
    running s' 0 = true ->
    (forall p, p <> 0 -> running s' p = true -> procInit s' = true) ->
    xstep (XL LAfterBoot) (mkX s ti lb su) (mkX s' ti' lb' su')

(** --- New steps --- *)

(** A read with the read barrier: [Assignable_readBarrier(s, obj, field)] (assign.c:36-72), the
    mutator of [p] reading the value [v] of a field of [o]; also [Assignable_decheckObjptr(s,
    dst, src)] (assign.c:11-34, for a compare-and-swap, include/c-chunk.h:87-89, :104-106), the
    same tests with [dst] for [o] and the old value for [v].  It returns at once when [o]'s level head is
    at depth 0 or [o] isn't a suspect (:47, :18).  Otherwise it calls [decheck] (:52, :24) with
    the running thread's state and the state of [v]'s chunk; if that says "entangled", it calls
    [manage_entangled] (:66, :28).  [mg] ([manageEntanglement]) and [sd] (the reader's sync
    depths) are any values.  The value read stays in the mutator's registers, which level 1
    counts as reachable already (A3), so no edge is added. *)
| XRead s ti lb su p o v ho ob mg sd Pn Rm Sp :
    p < P -> running s p = true -> mreach s p o -> mreach s p v ->
    hof s o = Some ho -> objs s v = Some ob ->
    xstep XLRead (mkX s ti lb su)
      (if Nat.eqb (hdepth s ho) 0 || negb (su o) then mkX s ti lb su
       else if decheck mg sd (ti (cur s p)) (lb (o_chunk ob)) then mkX s ti lb su
       else entangled (mkX s ti lb su) Pn Rm Sp)

(** [GC_HH_decheckSetTid] (decheck.c:145-158) and [GC_HH_decheckJoin] (:182-209): the running
    thread's state becomes any value (the join computes it from its two arguments).  Clause [a5]:
    only after the boot (the scheduler calls them in its fork and join paths,
    Scheduler.sml:645, :701, :745, :1100). *)
| XSetTid s ti lb su p vb t' :
    p < P -> running s p = true -> view_ok s p vb -> thr s (cur s p) <> None ->
    (a5 = true -> bb_view s vb = false) ->
    xstep XLSetTid (mkX s ti lb su) (mkX s (upd ti (cur s p) t') lb su).

(** ** The start (init-world.c:157-194) *)

(** [decheckInit] gives the original thread the root's state (init-world.c:173,
    decheck.c:48-50); every other thread (the other processors' initial threads,
    duplicateWorld, :187-194) has DECHECK_BOGUS_TID (newThreadWithHeap, new-object.c:263).  The
    initial chunks have DECHECK_BOGUS_TID (new-object.c:226-229; initDynHeap's HM_HH_extend at
    init-world.c:105, :113 runs before decheckInit); the model allows the root's state too.  No
    object is a suspect. *)
Definition xinit (x : X) : Prop :=
  init P (xs x) /\
  (forall o, tid x o = if Nat.eqb o T0 then root_tid else bogus) /\
  (forall c, lbl x c = bogus \/ lbl x c = root_tid) /\
  (forall o, susp x o = false).

Inductive xreach : X -> Prop :=
| xr_init x : xinit x -> xreach x
| xr_step l x x' : xreach x -> xstep l x x' -> xreach x'.

End XSteps.
