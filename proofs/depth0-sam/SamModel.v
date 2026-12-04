(** * Design S for MPLLang/mpl issue 115: the smallest design that meets the maintainer's words
      literally ("reuse the local collector at depth 0 ... only while no scheduler is running").

    S = collect the one depth-0 heap H with the local collector while H is the only heap that
    SML code has, and stop for good at the first of: the scheduler's boot ([GC_HH_setDepth]
    moving the thread off depth 0, or [Parallel_init]), or the first thread made with a heap of
    its own ([GC_copyThread], which is how the C-call handler threads, their workers, the signal
    handler threads and [MLton.Thread.Basic.copy] are made).  Thread switching, thread creation,
    the signal handler's enter and leave, the write barrier and the basis are [main]'s, unchanged.

    The model is design E's level-1 model ([e/Model.v], copied unchanged from
    SalazarEspitia/mpl-evidence proofs/depth0-optE-rocq at 81e819316) with other steps:
    - the steps that are [main]'s code in E too, and the collection of the root heap, are E's
      steps ([shared]);
    - the thread switches are [main]'s: [s->currentThread = op], no hand-over, no lazy heap;
    - [GC_copyThread] is [main]'s (a heap of its own for the new thread, always), plus S's one
      new line: it sets the flag that ends root-heap collections;
    - the signal handler's enter and leave are [main]'s (the target has a heap).

    In this model E's [bootStarted] is S's one flag [rootHeapCollectionsEnded] (the name in fork
    PR 23's code), and E's [beforeBoot] reads "the collecting phase": the flag is clear and
    [Proc_isInitialized] is false. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model.

(** The labels whose E step is S's step as it stands: [main]'s code, the boot's two flag
    writes, and the collection of the root heap. *)
Definition shared (l : Label) : bool :=
  match l with
  | LAlloc | LExtend | LAllocLarge | LWrite | LSetGlobal | LSetSlot | LReadSlot
  | LCopyBegin | LCopyCurrent | LGrowStack | LSetDepth | LParallelInit | LProcStart
  | LRegisterDeque | LCollect | LAfterBoot => true
  | _ => false
  end.

(** [main]'s [switchToThread] (switch-thread.c:9-44 at ad125186b): the thread becomes current.
    Nothing else changes. *)
Definition msw (s : St) (p : Proc) (t : Oid) : St := set_cur s (upd (cur s) p t).

Section SamSteps.
Variable P : nat.

Inductive sstep : Label -> St -> St -> Prop :=

(** The steps S shares with E. *)
| MShared l s s' : shared l = true -> step P l s s' -> sstep l s s'

(** [GC_copyThread], second half: [main]'s [copyThreadWithHeap] (copy-thread.c:40-79), which
    always calls [newThreadWithHeap] (new-object.c:147-): a new depth-0 heap, the thread object
    and its stack in two chunks of it.  S's one addition: when the phase is on, the flag is set
    (a second heap that SML code can run in now exists).  The new thread's ghost [th_pre] says
    whether it was made in the phase. *)
| MCopyEnd s p vb o so cs ct h' src trs tr :
    p < P -> running s p = true -> view_ok s p vb ->
    slot s p slSaved = Some src -> thr s src = Some trs ->
    thr s (cur s p) = Some tr ->
    objs s o = None -> objs s so = None -> o <> so ->
    chk s cs = None -> chk s ct = None -> cs <> ct -> hlive s h' = false ->
    sstep LCopyEnd s
      (let s0 := set_slot s (upd_slot (slot s) p slSaved None) in
       let s0' := if bb_view s vb then set_bootStarted s0 true else s0 in
       let s1 := new_chunk (new_chunk (new_heap s0' h' 0) cs h' true) ct h' false in
       let s2 := new_obj s1 so cs KStack (edge s1 (th_stack trs)) in
       let s3 := new_obj s2 o ct
                   (KThread (mkThr (Some h') (Some ct) (Some 0) so 0 0 false false (bb_view s vb)))
                   (fun b => b = so) in
       add_edge s3 (th_stack tr) o)

(** --- [main]'s switches: the callers of [switchToThread].  The premises are E's (A5: never
    to a copyCurrent prototype); the result is [main]'s. --- *)

(** Prim.switchTo = GC_switchToThread (switch-thread.c:46-). *)
| MSwitch s p t :
    p < P -> running s p = true -> mreach s p t -> ok_target s t ->
    sstep LSwitch s (msw s p t)

(** MLton_callFromC, on the way in (include/c-main.h): the caller is parked in savedThread. *)
| MCallFromC s p hT :
    p < P -> running s p = true ->
    slot s p slSaved = None -> slot s p slCallFromC = Some hT -> ok_target s hT ->
    sstep LCallFromC s (msw (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p)))) p hT)

(** MLton_callFromC, on the way out. *)
| MReturnToC s p t :
    p < P -> running s p = true ->
    slot s p slSaved = Some t -> ok_target s t ->
    sstep LReturnToC s (msw (set_slot s (upd_slot (slot s) p slSaved None)) p t)

(** A signal taken at a safe point (GC_startSignalHandler, then the switch to the handler
    thread; handler.c). *)
| MSigSwitch s p hT :
    p < P -> running s p = true ->
    inSig s p = false -> slot s p slSaved = None -> slot s p slSigHandler = Some hT ->
    ok_target s hT ->
    sstep LSigSwitch s
      (msw (set_inSig (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p))))
                      (upd (inSig s) p true)) p hT)

(** MLton.Thread.switchToSignalHandler (thread.sml:417-428). *)
| MSwitchToSigSML s p hT :
    p < P -> running s p = true ->
    inSig s p = false -> slot s p slSaved = None -> slot s p slSigHandler = Some hT ->
    ok_target s hT ->
    sstep LSwitchToSigSML s
      (msw (set_inSig (set_slot s (upd_slot (slot s) p slSaved (Some (cur s p))))
                      (upd (inSig s) p true)) p hT)

(** The handler's end (thread.sml:384-387). *)
| MSigReturn s p t :
    p < P -> running s p = true ->
    inSig s p = true -> mreach s p t -> ok_target s t ->
    sstep LSigReturn s (msw (set_inSig s (upd (inSig s) p false)) p t)

(** [main]'s GC_handlerEnterHeapOfThread (handler.c:283-): the handler thread takes the heap
    fields of the interrupted thread [t], which has a heap (the code reads its frontier,
    :326), and [t] is left without them. *)
| MHandlerEnter s p t tt tc hh :
    p < P -> running s p = true -> mreach s p t -> thr s t = Some tt -> t <> cur s p ->
    th_heap tt = Some hh -> abandoned s p = None -> thr s (cur s p) = Some tc ->
    sstep LHandlerEnter s
      (set_abandoned
         (set_slot (map_thr (map_thr s (cur s p) (take tt)) t giveup)
                   (upd_slot (slot s) p slSavedSig (Some t)))
         (upd (abandoned s) p (Some (th_heap tc))))

(** [main]'s GC_handlerLeaveHeapOfThread: the fields go back; the handler thread returns to the
    heap it abandoned. *)
| MHandlerLeave s p t hh hc tc :
    p < P -> running s p = true -> slot s p slSavedSig = Some t ->
    abandoned s p = Some (Some hh) -> chk s hc = Some hh -> single s hc = false ->
    thr s (cur s p) = Some tc ->
    sstep LHandlerLeave s
      (let s0 := set_abandoned (set_slot s (upd_slot (slot s) p slSavedSig None))
                               (upd (abandoned s) p None) in
       map_thr (map_thr s0 t (take tc)) (cur s p)
         (fun tr => mkThr (Some hh) (Some hc) (Some 0) (th_stack tr) 0 0 false (th_proto tr) (th_pre tr))).

Inductive sreachable : St -> Prop :=
| sreach_init s : init P s -> sreachable s
| sreach_step s l s' : sreachable s -> sstep l s s' -> sreachable s'.

End SamSteps.
