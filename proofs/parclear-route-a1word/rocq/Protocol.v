(** * The entangled read against the owner's local collection, at the grain of the C.

    Turns P2's assumption A1 at word level (P2Model.v, [SAdd]'s second premise: the word at
    the entry's address is the object's header) into a property of a protocol: the reader's
    read barrier and the owner's local collection, interleaved one atomic step at a time
    (sequentially consistent).

    Code: upstream main ad125186b, and fork PR 52 (branch fix-src-acq-window, 26ac51fac) for
    the window.  assign.c = runtime/gc/assign.c, decheck.c, pin.c, es.c =
    entanglement-suspects.c, object.c, hhc.c = hierarchical-heap-collection.c.  Line numbers
    are main's, except assign.c's window (PR 52's file).

    What is modelled.  One object [o] that the owner allocated in its own heap and stored in
    a field of an entangled object [r] (a suspect, pinned and remembered: the reader reached
    it through an earlier entangled read; issue 287's setup).  [o] has no fields.  Its words
    are at addresses; an address is a chunk with one object in it, so freeing a chunk frees
    that address ([live]).  Threads:
    - the reader: Assignable_readBarrier on r's field, again and again;
    - the owner: between collections it may overwrite r's field with the dummy (or store o
      back) and drop its root to o; a local collection runs on the owner's processor, so the
      owner's ML code does not run during it.
    The parameter [fx] is PR 52: the reader's counter and the collection's wait. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From A1W Require P2Model.

(** P2's words: [WNone] (nothing, or freed memory), [WObj o b p] (object o's header with its
    suspect bit and pin), [WFwd n a] (a forwarding pointer to chunk n, slot a).  Here every
    object is at slot 0 of its chunk. *)
Abbreviation word := P2Model.word.
Abbreviation WNone := P2Model.WNone.
Abbreviation WObj := P2Model.WObj.
Abbreviation WFwd := P2Model.WFwd.

Definition addr := nat.

Definition ispin (w : word) : bool := match w with WObj _ _ (Some _) => true | _ => false end.
Definition isunp (w : word) : bool := match w with WObj _ _ None => true | _ => false end.
Definition ishdr (w : word) : bool := match w with WObj _ _ _ => true | _ => false end.
Definition isfwd (w : word) : bool := match w with WFwd _ _ => true | _ => false end.
Definition issusp (w : word) : bool := match w with WObj _ b _ => b | _ => false end.
(** mark_suspect's fetch_or (es.c:8): bit 30 on.  On a word that is not a header the model
    leaves it as it is (as P2's [clr] does); the theorems say when that cannot happen. *)
Definition mark (w : word) : word := match w with WObj o _ p => WObj o true p | w => w end.
(** The pin's new header (pin.c:104-109): pinned with unpin depth [u]. *)
Definition pinw (u : nat) (w : word) : word := match w with WObj o b _ => WObj o b (Some u) | w => w end.

(** The reader's program counter, with its registers. *)
Inductive rpc :=
| RIdle                          (* between barrier calls: no pointer held; a quiescent point *)
| REnter                         (* PR 52: counter odd, fence done (assign.c:226, :102-114); main: nothing *)
| RLoaded (p : addr)             (* ptr loaded from r's field (assign.c:227; main :44); decheck next *)
| RHdr (p : addr)                (* decheck done (reads p's chunk); manage_entangled's header read (decheck.c:485) *)
| RRacy (p0 p : addr)            (* make_entangled's getRacyHeader walking the forwarding chain from p0 (decheck.c:400, object.c:43-49) *)
| RFwd (p : addr)                (* getRacyFwdPtr (decheck.c:433, :377-382) *)
| RPin (p : addr)                (* pinObjectInfo's loop, header read (pin.c:84-92) *)
| RCas (p : addr) (h : word)     (* its CAS, expecting h (pin.c:116) *)
| RRem (p : addr)                (* HM_HH_rememberAtLevel (decheck.c:425-430) *)
| RTest (p : addr)               (* ES_contains: is_suspect (decheck.c:448, :515; es.c:36-44) *)
| RAdd (p : addr)                (* ES_add's mark_suspect, the fetch_or (es.c:100, :8) *)
| RLeave.                        (* PR 52: leaveEntangledRead (assign.c:251, :116-122); main: return *)

(** The owner's local collection (HM_HHC_collectLocal), its steps for [o] and r's field. *)
Inductive gpc :=
| GIdle                          (* no collection: the owner runs ML code *)
| GWait (seen : nat)             (* PR 52: the counter read odd; spin until it moves on (assign.c:89-96) *)
| GWalk                          (* the remembered-set walk (hhc.c:410-423, tryUnpinOrKeepPinned) *)
| GTrace                         (* markAndAdd on r's field (hhc.c:1232-1331): r is pinned and remembered *)
| GCCopy (p : addr) (h : word)   (* relocateObject, concurrent: header h read (hhc.c:1059); copy next *)
| GCCas (p : addr) (h : word) (q : addr)  (* copied to q; the forwarding pointer's CAS (hhc.c:1138) *)
| GStoreFld (q : addr)           (* *opp = op_new into r's field (hhc.c:1302; :1263 for a forwarded one) *)
| GRoots                         (* forwardHHObjptr on the owner's root (hhc.c:1712-1888) *)
| GRRel (p : addr)               (* relocateObject, not concurrent: header read (hhc.c:1059) *)
| GRCopy (p : addr) (h : word)   (* copy (hhc.c:1108-1126) *)
| GRStore (p q : addr)           (* the forwarding pointer's plain store (hhc.c:1134) *)
| GFree.                         (* the from-space chunks: retired or freed (hhc.c:735-747) *)

(** - [live c]: chunk c is allocated (a freed chunk may be reused for a copy).
    - [wd c]: the word at the object's address in chunk c.
    - [fs], [kept], [rch]: the running collection's from-space, its pinned chunks
      (pinnedDuringCollection), and retireChunk (set when an object is relocated out, hhc.c:1301).
    - [ret c]: 0 not retired; 1 retired to EBR, the reader has not been at a quiescent point
      since; 2 it has (EBR may free it).
    - [fld]: r's field: [Some p] is o's address p, [None] the dummy (an object the barrier
      does not manage: T's, so decheck succeeds) or a non-pointer.
    - [root]: the owner's root to o (a stack slot), if any.
    - [rem]: the remembered set of o's heap (entries for o).
    - [cnt]: the reader's counter (PR 52).
    - [cur] (ghost): o's current copy.  [rpost] (ghost): the reader's current window began
      after the running collection's read of the counter. *)
Record st := mkSt {
  live : addr -> bool;
  wd : addr -> word;
  fs : addr -> bool;
  kept : addr -> bool;
  rch : addr -> bool;
  ret : addr -> nat;
  fld : option addr;
  root : option addr;
  rem : list addr;
  cnt : nat;
  rp : rpc;
  gp : gpc;
  cur : addr;
  rpost : bool }.

Definition upd {A} (f : addr -> A) (x : addr) (v : A) : addr -> A :=
  fun y => if y =? x then v else f y.

Definition set_live s f := mkSt f (wd s) (fs s) (kept s) (rch s) (ret s) (fld s) (root s) (rem s) (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_wd s f := mkSt (live s) f (fs s) (kept s) (rch s) (ret s) (fld s) (root s) (rem s) (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_fs s f := mkSt (live s) (wd s) f (kept s) (rch s) (ret s) (fld s) (root s) (rem s) (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_kept s f := mkSt (live s) (wd s) (fs s) f (rch s) (ret s) (fld s) (root s) (rem s) (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_rch s f := mkSt (live s) (wd s) (fs s) (kept s) f (ret s) (fld s) (root s) (rem s) (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_ret s f := mkSt (live s) (wd s) (fs s) (kept s) (rch s) f (fld s) (root s) (rem s) (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_fld s v := mkSt (live s) (wd s) (fs s) (kept s) (rch s) (ret s) v (root s) (rem s) (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_root s v := mkSt (live s) (wd s) (fs s) (kept s) (rch s) (ret s) (fld s) v (rem s) (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_rem s v := mkSt (live s) (wd s) (fs s) (kept s) (rch s) (ret s) (fld s) (root s) v (cnt s) (rp s) (gp s) (cur s) (rpost s).
Definition set_cnt s v := mkSt (live s) (wd s) (fs s) (kept s) (rch s) (ret s) (fld s) (root s) (rem s) v (rp s) (gp s) (cur s) (rpost s).
Definition set_rp s v := mkSt (live s) (wd s) (fs s) (kept s) (rch s) (ret s) (fld s) (root s) (rem s) (cnt s) v (gp s) (cur s) (rpost s).
Definition set_gp s v := mkSt (live s) (wd s) (fs s) (kept s) (rch s) (ret s) (fld s) (root s) (rem s) (cnt s) (rp s) v (cur s) (rpost s).
Definition set_cur s v := mkSt (live s) (wd s) (fs s) (kept s) (rch s) (ret s) (fld s) (root s) (rem s) (cnt s) (rp s) (gp s) v (rpost s).
Definition set_rpost s v := mkSt (live s) (wd s) (fs s) (kept s) (rch s) (ret s) (fld s) (root s) (rem s) (cnt s) (rp s) (gp s) (cur s) v.

Definition is_idle (r : rpc) : bool := match r with RIdle => true | _ => false end.
Definition scanned (g : gpc) : bool := match g with GIdle => false | _ => true end.

(** The copy's chunk: a free block made a to-space chunk, holding the copy [h]. *)
Definition alloc_st (s : st) (q : addr) (h : word) : st :=
  set_ret (set_rch (set_kept (set_fs (set_wd (set_live s (upd (live s) q true)) (upd (wd s) q h))
     (upd (fs s) q false)) (upd (kept s) q false)) (upd (rch s) q false)) (upd (ret s) q 0).

(** A chunk the collection frees ([dies]) or retires ([retires]) at its end. *)
Definition dies (s : st) (c : addr) : bool := fs s c && negb (kept s c) && negb (rch s c).
Definition retires (s : st) (c : addr) : bool := fs s c && negb (kept s c) && rch s c.

Definition free_st (s : st) : st :=
  mkSt (fun c => live s c && negb (dies s c))
       (fun c => if dies s c then WNone else wd s c)
       (fun _ => false) (fun _ => false) (fun _ => false)
       (fun c => if retires s c then (if is_idle (rp s) then 2 else 1) else ret s c)
       (fld s) (root s) (rem s) (cnt s) (rp s) GIdle (cur s) false.

(** The reader passes a quiescent point: EBR's retired chunks become freeable. *)
Definition age (r : addr -> nat) : addr -> nat := fun c => if r c =? 1 then 2 else r c.

Definition walk_keep (s : st) : addr -> bool :=
  fun c => kept s c || (fs s c && existsb (fun y => (y =? c) && ispin (wd s y)) (rem s)).

Inductive step (fx : bool) : st -> st -> Prop :=
(* ---- the reader: Assignable_readBarrier, the container r a suspect at depth > 0 (assign.c:220) *)
| R_enter s :
    rp s = RIdle ->
    step fx s (set_rpost (set_rp (set_cnt s (if fx then S (cnt s) else cnt s)) REnter) (scanned (gp s)))
| R_load_none s :
    rp s = REnter -> fld s = None ->
    step fx s (set_rp s RLeave)
| R_load s p :
    rp s = REnter -> fld s = Some p ->
    step fx s (set_rp s (RLoaded p))
(** decheck (decheck.c, reads p's chunk's decheckState): fails, p is the owner's object. *)
| R_decheck s p :
    rp s = RLoaded p ->
    step fx s (set_rp s (RHdr p))
(** manage_entangled: pinned PIN_ANY at an unpin depth <= the reader's: ES_add(ptr) directly
    (decheck.c:514-519); otherwise make_entangled (:499-509). *)
| R_hdr_pinned s p :
    rp s = RHdr p -> ispin (wd s p) = true ->
    step fx s (set_rp s (RTest p))
| R_hdr_manage s p :
    rp s = RHdr p -> ispin (wd s p) = false ->
    step fx s (set_rp s (RRacy p p))
| R_racy_fwd s p0 p n a :
    rp s = RRacy p0 p -> wd s p = WFwd n a ->
    step fx s (set_rp s (RRacy p0 n))
| R_racy_pinned s p0 p :
    rp s = RRacy p0 p -> ispin (wd s p) = true ->
    step fx s (set_rp s (RFwd p0))
| R_racy_pin s p0 p :
    rp s = RRacy p0 p -> isfwd (wd s p) = false -> ispin (wd s p) = false ->
    step fx s (set_rp s (RPin p0))
| R_fwd_fwd s p n a :
    rp s = RFwd p -> wd s p = WFwd n a ->
    step fx s (set_rp s (RFwd n))
| R_fwd_end s p :
    rp s = RFwd p -> isfwd (wd s p) = false ->
    step fx s (set_rp s (RTest p))
| R_pin_fwd s p n a :
    rp s = RPin p -> wd s p = WFwd n a ->
    step fx s (set_rp s (RPin n))
(** Already pinned: pinObjectInfo returns op (pin.c:111-114; the model ignores a lower unpin
    depth's CAS, which writes the same address). *)
| R_pin_already s p :
    rp s = RPin p -> ispin (wd s p) = true ->
    step fx s (set_rp s (RTest p))
| R_pin_read s p :
    rp s = RPin p -> isfwd (wd s p) = false -> ispin (wd s p) = false ->
    step fx s (set_rp s (RCas p (wd s p)))
| R_cas_ok s p h u :
    rp s = RCas p h -> wd s p = h ->
    step fx s (set_rp (set_wd s (upd (wd s) p (pinw u h))) (RRem p))
| R_cas_fail s p h :
    rp s = RCas p h -> wd s p <> h ->
    step fx s (set_rp s (RPin p))
| R_rem s p :
    rp s = RRem p ->
    step fx s (set_rp (set_rem s (p :: rem s)) (RTest p))
| R_test_susp s p :
    rp s = RTest p -> issusp (wd s p) = true ->
    step fx s (set_rp s RLeave)
| R_test s p :
    rp s = RTest p -> issusp (wd s p) = false ->
    step fx s (set_rp s (RAdd p))
(** The add: mark_suspect's fetch_or on the word at p (es.c:8); the count and the list store
    (es.c:106-107) touch no header. *)
| R_add s p :
    rp s = RAdd p ->
    step fx s (set_rp (set_wd s (upd (wd s) p (mark (wd s p)))) RLeave)
| R_leave s :
    rp s = RLeave ->
    step fx s (set_rpost (set_ret (set_rp (set_cnt s (if fx then S (cnt s) else cnt s)) RIdle) (age (ret s))) false)
(* ---- the owner, between collections *)
| O_clear s :
    gp s = GIdle ->
    step fx s (set_fld s None)
| O_store s :
    gp s = GIdle ->
    step fx s (set_fld s (root s))
| O_drop s :
    gp s = GIdle ->
    step fx s (set_root s None)
(* ---- the owner's local collection *)
(** Begins: the from-space is the heap's chunks (retired ones belong to EBR).  PR 52: a full
    fence and the counter's read (assign.c:75-82, called before the walk); odd: wait. *)
| G_begin s :
    gp s = GIdle ->
    step fx s (set_gp (set_rch (set_kept (set_fs s (fun c => live s c && (ret s c =? 0)))
                                   (fun _ => false)) (fun _ => false))
                  (if fx && Nat.odd (cnt s) then GWait (cnt s) else GWalk))
| G_wait s seen :
    gp s = GWait seen -> cnt s <> seen ->
    step fx s (set_gp s GWalk)
(** The walk: each remembered entry whose object is pinned keeps its chunk (hhc.c:1558-1600,
    LGC_markAndScan :1431-1460). *)
| G_walk s :
    gp s = GWalk ->
    step fx s (set_gp (set_kept s (walk_keep s)) GTrace)
| G_trace_fwd s p n a :
    gp s = GTrace -> fld s = Some p -> fs s p = true -> wd s p = WFwd n a ->
    step fx s (set_gp s (GStoreFld n))
| G_trace_pinned s p :
    gp s = GTrace -> fld s = Some p -> fs s p = true -> ispin (wd s p) = true ->
    step fx s (set_gp (set_kept s (upd (kept s) p true)) GRoots)
| G_trace_read s p :
    gp s = GTrace -> fld s = Some p -> fs s p = true -> isunp (wd s p) = true ->
    step fx s (set_gp s (GCCopy p (wd s p)))
| G_trace_skip s :
    gp s = GTrace ->
    match fld s with Some p => fs s p = false \/ wd s p = WNone | None => True end ->
    step fx s (set_gp s GRoots)
| G_ccopy s p h q :
    gp s = GCCopy p h -> live s q = false ->
    step fx s (set_gp (alloc_st s q h) (GCCas p h q))
| G_ccas_ok s p h q :
    gp s = GCCas p h q -> wd s p = h ->
    step fx s (set_gp (set_cur (set_rch (set_wd s (upd (wd s) p (WFwd q 0))) (upd (rch s) p true)) q)
                  (GStoreFld q))
(** The CAS failed: a reader pinned o; delLastObj, keep the chunk (hhc.c:1139-1145, :1305-1325). *)
| G_ccas_fail s p h q :
    gp s = GCCas p h q -> wd s p <> h ->
    step fx s (set_gp (set_kept (set_wd s (upd (wd s) q WNone)) (upd (kept s) p true)) GRoots)
| G_storefld s q :
    gp s = GStoreFld q ->
    step fx s (set_gp (set_fld s (Some q)) GRoots)
| G_root_fwd s p n a :
    gp s = GRoots -> root s = Some p -> fs s p = true -> wd s p = WFwd n a ->
    step fx s (set_gp (set_root s (Some n)) GFree)
| G_root_read s p :
    gp s = GRoots -> root s = Some p -> fs s p = true -> isunp (wd s p) = true ->
    step fx s (set_gp s (GRRel p))
(** Not in from-space, or pinned ("a truly pinned object", hhc.c:1808-1815). *)
| G_root_skip s :
    gp s = GRoots ->
    match root s with Some p => fs s p = false \/ wd s p = WNone \/ ispin (wd s p) = true | None => True end ->
    step fx s (set_gp s GFree)
| G_rrel_read s p :
    gp s = GRRel p -> isunp (wd s p) = true ->
    step fx s (set_gp s (GRCopy p (wd s p)))
(** Pinned at relocateObject's read: no relocation (hhc.c:1062-1069; the release runtime
    ignores forwardHHObjptr's assertion, :1876), and nothing keeps the chunk. *)
| G_rrel_no s p :
    gp s = GRRel p -> isunp (wd s p) = false ->
    step fx s (set_gp s GFree)
| G_rcopy s p h q :
    gp s = GRCopy p h -> live s q = false ->
    step fx s (set_gp (alloc_st s q h) (GRStore p q))
(** The plain store over the header (hhc.c:1134), whatever the header now is. *)
| G_rstore s p q :
    gp s = GRStore p q ->
    step fx s (set_gp (set_root (set_cur (set_wd s (upd (wd s) p (WFwd q 0))) q) (Some q)) GFree)
| G_free s :
    gp s = GFree ->
    step fx s (free_st s)
(* ---- EBR frees a retired chunk once every processor has passed a quiescent point *)
| E_free s c :
    ret s c = 2 ->
    step fx s (set_ret (set_wd (set_live s (upd (live s) c false)) (upd (wd s) c WNone)) (upd (ret s) c 0)).

Inductive reach (fx : bool) (s0 : st) : st -> Prop :=
| R0 : reach fx s0 s0
| RS s s' : reach fx s0 s -> step fx s s' -> reach fx s0 s'.

(** Where a run starts: o at [cur s], not pinned unless remembered; no other header; the
    reader idle; no collection; nothing retired. *)
Record Init (o : nat) (s : st) : Prop := {
  in_rp : rp s = RIdle;
  in_gp : gp s = GIdle;
  in_cnt : Nat.even (cnt s) = true;
  in_rpost : rpost s = false;
  in_live : live s (cur s) = true;
  in_hdr : exists b pn, wd s (cur s) = WObj o b pn /\ (pn <> None -> In (cur s) (rem s));
  in_other : forall y, y <> cur s -> ishdr (wd s y) = false;
  in_fld : fld s = None \/ fld s = Some (cur s);
  in_root : root s = None \/ root s = Some (cur s);
  in_ret : forall y, ret s y = 0;
  in_fs : forall y, fs s y = false /\ kept s y = false /\ rch s y = false }.
