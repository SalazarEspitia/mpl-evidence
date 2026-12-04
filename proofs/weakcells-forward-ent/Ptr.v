(** * A pointer layer over Lazy.v: who points to whom, and the premise ENT (2026-12-03).

    Lazy.v proves the walk's theorems for an object [a] of a third thread's heap under the
    premise [ent_pinned]: [a] is already pinned at or below the fork between the walk
    root's owner and [a]'s owner (ENT).  Lazy.v has no pointers, so it cannot say where
    that comes from.  This file adds the pointers.

    The layer ([pstate]): the pointer fields ([ed], holder and target addresses), each
    thread's roots ([rt], what its stack and registers hold), and three bits by object
    identity: mutable ([mu]), the suspect bit ([su], [entanglement-suspects.c:5-44]) and the
    pin type ([pk]: [true] for [PIN_ANY], [false] for [PIN_DOWN]; read only while the object
    is pinned, [pin.c:82-133]).  The steps ([pstep]) are the code's ways of getting and
    making pointers: allocation with fields, reads with and without the read barrier
    ([assign.c:36-72]), [manage_entangled] and its walk [make_entangled]
    ([decheck.c:384-534]), the write barrier's branches ([assign.c:98-226]), forks and
    joins that hand roots over, the suspect clear ([entanglement-suspects.c:47-82,
    :269-305]) and the local collection.  The base model's pins and entangled entries
    that come from no pointer ([SPin], [SEnt1], [SWBE], the walks of Walk.v and Lazy.v)
    are not steps of this layer: here every pin and entry comes from a barrier.

    Two places are parameters ([fixes]); [code] is the code as it is.
    - [fx_lb], the write barrier's last branch, for a source that is not ordered with the
      writer ([assign.c:222-224]): [false] is the code, which does nothing there in a
      release build ([traverseAndCheck] is an empty function without [ASSERT],
      [decheck.c:367-374]); [true] is a fix that treats it like the entangled branch
      ([assign.c:213-220]): [manage_entangled(src, label(dst))].
    - [fx_pk], the pin type under a [PIN_DOWN] pin: [false] is the code, where a
      [PIN_ANY] object whose unpin depth goes down becomes [PIN_DOWN] ([pin.c:103]);
      [true] is a fix where the type only goes up.

    Results.
    - Hole 1 (the last branch).  With the code, ENT is false: a run reaches a state where a
      walk reaches a third-thread object pinned deeper than the fork ([ent_false_code]);
      before that, a thread holds an object of a concurrent heap pinned deeper than its
      fork with that heap ([hole_root]), a collection then copies that object while the
      thread holds it ([hole_copy]), and the thread is left with the old address
      ([hole_dangling]).  The cause is one step: a write of an entangled object into an
      object that is ordered for the writer, shallower than the writer's fork with the
      entangled object's owner, and not a suspect ([P_wr_last_code]).  Other threads read
      that object with no barrier.  With [fx_lb] the same run keeps the object unmovable
      ([fix_blocks]).
    - Hole 2 (the pin type).  A [PIN_ANY] object held by a concurrent thread is pinned
      [PIN_DOWN] shallower by a down-pointer write, so the clear at the join drops its
      suspect bit ([entanglement-suspects.c:59-73]: only [PIN_ANY] objects pinned above
      the list's depth stay); the concurrent thread then reads its field with no barrier
      and holds an unpinned object of a heap concurrent for it ([hole2_root]), which a
      collection copies ([hole2_copy], [hole2_dangling]).  [fx_lb] does not help
      ([hole2_breaks_inv_R]); with [fx_pk] the clear cannot drop the bit in that run
      ([fix2_keeps_suspect]).
    - ENT follows from a pointer invariant ([ent_of_inv]), and so does the safety of the
      collection for every thread's roots ([no_copy_of_inv]).  The code's runs break that
      invariant ([code_breaks_inv_O], [code_breaks_inv_R], [hole2_breaks_inv_R]).  That
      the invariant holds in every run with both fixes is not proved here; ENT-NOTES.md
      says what it needs.

    Depths as in the rest of the model: 1 is the root heap, larger is deeper; this layer
    starts after the boot with no object of depth 0 (finding 1b of the candidate findings,
    the depth-0 hole, is separate and not modelled here). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve Theorems Runs Cap Walk Lazy.

(** ** The layer's state *)

Record pstate := mkp {
  lz : lstate;               (** the scheduler layer and the model's state *)
  ed : list (nat * nat);     (** pointer fields: (holder address, target address) *)
  rt : nat -> list nat;      (** each thread's roots *)
  mu : nat -> bool;          (** mutable, by object identity *)
  su : nat -> bool;          (** the suspect bit, by object identity *)
  pk : nat -> bool           (** [PIN_ANY] (true) or [PIN_DOWN] (false), by object identity *)
}.

Definition pst (ps : pstate) : state := bs (lz ps).

Definition set_lz (ps : pstate) (l : lstate) : pstate :=
  mkp l (ed ps) (rt ps) (mu ps) (su ps) (pk ps).
Definition set_s (ps : pstate) (s : state) : pstate := set_lz ps (setb (lz ps) s).
Definition add_root (ps : pstate) (V c : nat) : pstate :=
  mkp (lz ps) (ed ps) (upd (rt ps) V (c :: rt ps V)) (mu ps) (su ps) (pk ps).
(** A write adds a field value; the earlier values of the holder's fields are kept, which
    only adds pointers. *)
Definition add_edge (ps : pstate) (h c : nat) : pstate :=
  mkp (lz ps) ((h, c) :: ed ps) (rt ps) (mu ps) (su ps) (pk ps).

(** ** Pins, the suspect bit, the walk *)

Definition pin_word (s : state) (x o : nat) (p : option nat) (u : nat) : state :=
  set_wd s (upd (wd s) x (WObj o (Some (newpin p u)))).

(** [pinObjectInfo] ([pin.c:56-133]): the unpin depth becomes [min(old, u)] ([:91-99]);
    the type becomes the one asked for if the depth went down or the object was unpinned,
    and the larger of the two otherwise ([:103]; [PIN_ANY] is the larger, [:24-31]). *)
Definition pin_any (ps : pstate) (x o : nat) (p : option nat) (u : nat) : pstate :=
  mkp (setb (lz ps) (pin_word (pst ps) x o p u)) (ed ps) (rt ps) (mu ps) (su ps)
      (upd (pk ps) o true).

(** [PIN_DOWN] ([pinObject(src, dd, PIN_DOWN)], [assign.c:190]): by the code's rule
    ([fy = false]) a [PIN_ANY] object whose unpin depth goes down becomes [PIN_DOWN]
    ([pin.c:103]); with the second fix ([fy = true]) the type only goes up, so a
    [PIN_ANY] object stays [PIN_ANY]. *)
Definition pk_down (fy : bool) (p : option nat) (u : nat) (old : bool) : bool :=
  match p with
  | None => false
  | Some ud => if fy then old else if u <? ud then false else old
  end.

Definition pin_down (fy : bool) (ps : pstate) (x o : nat) (p : option nat) (u : nat) : pstate :=
  mkp (setb (lz ps) (pin_word (pst ps) x o p u)) (ed ps) (rt ps) (mu ps) (su ps)
      (upd (pk ps) o (pk_down fy p u (pk ps o))).

(** [ES_add] ([entanglement-suspects.c:97-108]): a mutable object that is not a suspect is
    marked and listed at depth [u] of thread [V]'s chain. *)
Definition es_add (ps : pstate) (k : kind) (V u x o : nat) : pstate :=
  if mu ps o && negb (su ps o) then
    mkp (setb (lz ps) (set_ents (pst ps) ((mkloc k V u, mkent x o) :: ents (pst ps))))
        (ed ps) (rt ps) (mu ps) (upd (su ps) o true) (pk ps)
  else ps.

(** "[PIN_ANY] at or below [u]": the walk's test ([decheck.c:408], [:490-492]). *)
Definition anyle (ps : pstate) (o : nat) (p : option nat) (u : nat) : bool :=
  match p with Some ud => pk ps o && (ud <=? u) | None => false end.

Definition children (ps : pstate) (x : nat) : list nat :=
  map snd (filter (fun e => Nat.eqb (fst e) x) (ed ps)).

(** [make_entangled] ([decheck.c:384-458]) at depth [u], by thread [V]:
    - [PIN_ANY] at or below [u]: nothing but the [ES_add] of a mutable object ([:432-434],
      [:448-452]);
    - mutable: pinned [PIN_ANY] at [min(old, u)] ([:412]), then [ES_add] ([:448-452]);
    - immutable: every field is walked at [u], or at the object's unpin depth if it is
      pinned lower ([:416-421]), then the object is pinned [PIN_ANY] ([:422]). *)
Inductive mkE (V : nat) : nat -> nat -> pstate -> pstate -> Prop :=
| mkE_skip u x o p ps :
    wd (pst ps) x = WObj o p -> anyle ps o p u = true ->
    mkE V u x ps (es_add ps KHeldE V u x o)
| mkE_mut u x o p ps :
    wd (pst ps) x = WObj o p -> anyle ps o p u = false -> mu ps o = true ->
    mkE V u x ps (es_add (pin_any ps x o p u) KHeldE V u x o)
| mkE_imm u x o p p1 ps ps1 :
    wd (pst ps) x = WObj o p -> anyle ps o p u = false -> mu ps o = false ->
    mkEs V (newpin p u) (children ps x) ps ps1 ->
    wd (pst ps1) x = WObj o p1 ->
    mkE V u x ps (pin_any ps1 x o p1 u)
with mkEs (V : nat) : nat -> list nat -> pstate -> pstate -> Prop :=
| mkEs_nil u ps : mkEs V u [] ps ps
| mkEs_cons u x xs ps ps1 ps2 :
    mkE V u x ps ps1 -> mkEs V u xs ps1 ps2 -> mkEs V u (x :: xs) ps ps2.

(** The depth [manage_entangled] uses: [lcaHeapDepth(reader, allocator)] ([decheck.c:484])
    capped by the source's depth and the thread's ([:485-493] at 358949955, fork PR 50;
    [cap] of Cap.v).  For a read barrier the cap changes nothing ([cap_read_noop]). *)
Definition mdepth (ps : pstate) (V : nat) (lab : list bool) (c : nat) : nat :=
  cap (pst ps) V c (lca lab (clab (chunk_of (pst ps) c))).

(** [manage_entangled(c, ...)] by thread [V] at depth [u] ([decheck.c:461-534]): nothing
    for an object pinned at depth 0 ([:494-497]); the walk at [min(old, u)] unless the
    object is [PIN_ANY] at or below [u] ([:490-492], [:499-513]); otherwise only the
    [ES_add] of a mutable object ([:515-519]). *)
Inductive manage (V u c : nat) : pstate -> pstate -> Prop :=
| MG_zero ps o : wd (pst ps) c = WObj o (Some 0) -> manage V u c ps ps
| MG_walk ps ps' o p :
    wd (pst ps) c = WObj o p -> p <> Some 0 -> anyle ps o p u = false ->
    mkE V (newpin p u) c ps ps' -> manage V u c ps ps'
| MG_add ps o p :
    wd (pst ps) c = WObj o p -> p <> Some 0 -> anyle ps o p u = true ->
    manage V u c ps (es_add ps KHeldE V u c o).

(** ** The steps *)

(** Same heap: the write barrier's [srcHH == dstHH] ([assign.c:168]). *)
Definition same (s : state) (h c : nat) : Prop :=
  cown (chunk_of s h) = cown (chunk_of s c) /\ cdep (chunk_of s h) = cdep (chunk_of s c).

(** The write barrier's down-pointer branch ([assign.c:189-211]): the source is pinned
    [PIN_DOWN] at the destination's depth, and the destination, if it is not a suspect
    and not of depth 0, is marked and listed at that depth of the writer's chain. *)
Definition wb_down (fy : bool) (ps : pstate) (V h oh c oc : nat) (pc : option nat) : pstate :=
  let dd := cdep (chunk_of (pst ps) h) in
  let ps1 := pin_down fy ps c oc pc dd in
  if 0 <? dd then es_add ps1 KList V dd h oh else ps1.

(** The write barrier's precondition: [V] holds both, the destination is a mutable
    object, the source is an object. *)
Definition wpre (ps : pstate) (V h c oh : nat) (ph : option nat) : Prop :=
  active (pst ps) V /\ In h (rt ps V) /\ In c (rt ps V) /\ wd (pst ps) h = WObj oh ph /\
  mu ps oh = true /\ exists oc pc, wd (pst ps) c = WObj oc pc.

Definition alloc_p (ps : pstate) (t : nat) (m : bool) (fs : list nat) : pstate :=
  let n := fresh (pst ps) in
  mkp (setb (lz ps) (alloc_post (pst ps) t)) (map (fun f => (n, f)) fs ++ ed ps)
      (upd (rt ps) t (n :: rt ps t)) (upd (mu ps) n m) (upd (su ps) n false) (pk ps).

(** Where a collection puts an address: a copied object's copy is at [fresh + a]
    (Model.v). *)
Definition rl (n : nat) (cp : list nat) (x : nat) : nat := if inb x cp then n + x else x.

(** The collection updates the roots of its own thread and the fields of the objects of
    its own chain (the scope's, and the remembered down pointers into it); it does not see
    other threads' roots or objects. *)
Definition collect_p (ps : pstate) (T m : nat) (cp up : list nat) (fate : nat -> status) : pstate :=
  let s := pst ps in
  let r := rl (fresh s) cp in
  mkp (setb (lz ps) (collect_post s T m cp up fate))
      (map (fun e => if cown (chunk_of s (fst e)) =? T then (r (fst e), r (snd e)) else e) (ed ps))
      (upd (rt ps) T (map r (rt ps T))) (mu ps) (su ps) (pk ps).

(** The base steps that change only the entries (moves between lists, the clears' reads,
    takes, grains and commits, drops): no word, chunk, address, thread or id changes. *)
Definition entry_step (s s' : state) : Prop :=
  step wb_none s s' /\ thr s' = thr s /\ chk s' = chk s /\ ach s' = ach s /\ wd s' = wd s /\
  gc s' = gc s /\ fresh s' = fresh s.

(** Which fixes are in: [fx_lb], the write barrier's last branch; [fx_pk], the pin type
    that only goes up.  [code] has neither. *)
Record fixes := mkfx { fx_lb : bool; fx_pk : bool }.
Definition code : fixes := mkfx false false.

Inductive pstep (fx : fixes) : pstate -> pstate -> Prop :=
(** the scheduler (Lazy.v's steps, with the roots a thief and a join hand over) *)
| P_boot ps : boot (lz ps) = false ->
    pstep fx ps (set_lz ps (mkl (pst ps) (dq (lz ps)) (fr (lz ps)) true))
| P_spork ps t : active (pst ps) t -> pstep fx ps (set_lz ps (spork_st (lz ps) t))
| P_seq ps t fs : active (pst ps) t -> fr (lz ps) t = fs ++ [None] ->
    pstep fx ps (set_lz ps (mkl (pst ps) (dq (lz ps)) (upd (fr (lz ps)) t fs) (boot (lz ps))))
| P_promote ps t p f1 f2 :
    boot (lz ps) = true -> thr (pst ps) t = Some p -> fr (lz ps) t = f1 ++ None :: f2 ->
    pol_oldest f1 -> pstep fx ps (set_lz ps (promo_st (lz ps) t p f1 f2))
| P_steal ps t t' p r rest rs :
    (** the thief's roots are the right side's closure, captured at the promotion: roots
        of the owner, none of them in the owner's heaps deeper than the fork *)
    boot (lz ps) = true -> thr (pst ps) t = Some (p ++ false :: r) ->
    dq (lz ps) t = S (length p) :: rest -> thr (pst ps) t' = None ->
    (forall x, In x rs -> In x (rt ps t) /\
       ~ (cown (chunk_of (pst ps) x) = t /\ S (length p) < cdep (chunk_of (pst ps) x))) ->
    pstep fx ps (mkp (steal_st (lz ps) t t' p rest) (ed ps) (upd (rt ps) t' rs)
                     (mu ps) (su ps) (pk ps))
| P_join_fast ps t p b fs k rest k' :
    thr (pst ps) t = Some (p ++ [b]) -> fr (lz ps) t = fs ++ [Some k] ->
    dq (lz ps) t = rest ++ [k'] -> out_ok (pst ps) (Nat.eqb t) (S (length p)) ->
    pstep fx ps (set_lz ps (mkl (join_post (pst ps) (Nat.eqb t) t p (S (length p)))
                                (upd (dq (lz ps)) t rest) (upd (fr (lz ps)) t fs) (boot (lz ps))))
| P_join_slow ps t c q fs k :
    (** the thief's roots go to the thread that goes on (the result) *)
    thr (pst ps) t = Some (q ++ [false]) -> thr (pst ps) c = Some (q ++ [true]) ->
    fr (lz ps) t = fs ++ [Some k] -> k = S (length q) -> dq (lz ps) t = [] -> fr (lz ps) c = [] ->
    out_ok (pst ps) (fun x => Nat.eqb t x || Nat.eqb c x) (S (length q)) ->
    pstep fx ps
      (mkp (mkl (join_post (pst ps) (fun x => Nat.eqb t x || Nat.eqb c x) t q (S (length q)))
                (dq (lz ps)) (upd (fr (lz ps)) t fs) (boot (lz ps)))
           (ed ps) (upd (upd (rt ps) t (rt ps t ++ rt ps c)) c []) (mu ps) (su ps) (pk ps))
(** allocation, with fields from the thread's roots; a new object is not a suspect *)
| P_alloc ps t m fs :
    active (pst ps) t -> (forall f, In f fs -> In f (rt ps t)) -> pstep fx ps (alloc_p ps t m fs)
(** the lists' own steps, and frees *)
| P_entries ps s' : entry_step (pst ps) s' -> pstep fx ps (set_s ps s')
| P_free ps c : cst (chk (pst ps) c) <> Dead ->
    pstep fx ps (set_s ps (set_chk (pst ps) (upd (chk (pst ps)) c
       (mkchunk (cown (chk (pst ps) c)) (cdep (chk (pst ps) c)) Dead (clab (chk (pst ps) c))))))
(** a clear's successful CAS: the entry goes and the suspect bit is cleared, unless the
    object is [PIN_ANY] with an unpin depth above the list's depth
    ([entanglement-suspects.c:59-73], [:282-293]) *)
| P_unsus ps l1 l2 k t D e o p :
    ents (pst ps) = l1 ++ (mkloc k t D, e) :: l2 -> (k = KHeldC \/ k = KCS) ->
    wd (pst ps) (ea e) = WObj o p ->
    match p with Some ud => pk ps o && (ud <? D) | None => false end = false ->
    pstep fx ps (mkp (setb (lz ps) (set_ents (pst ps) (l1 ++ l2))) (ed ps) (rt ps) (mu ps)
                     (upd (su ps) o false) (pk ps))
(** reads: no barrier for an immutable holder, a holder that is not a suspect, or one of
    depth 0 ([assign.c:47]); with the barrier, nothing if [decheck] passes ([:52]), else
    [manage_entangled] ([:66]) *)
| P_read ps V h c o p :
    active (pst ps) V -> In h (rt ps V) -> In (h, c) (ed ps) -> wd (pst ps) h = WObj o p ->
    (mu ps o = false \/ su ps o = false \/ cdep (chunk_of (pst ps) h) = 0) ->
    pstep fx ps (add_root ps V c)
| P_readb ps V h c o p :
    active (pst ps) V -> In h (rt ps V) -> In (h, c) (ed ps) -> wd (pst ps) h = WObj o p ->
    mu ps o = true -> su ps o = true -> cdep (chunk_of (pst ps) h) <> 0 ->
    in_chain (pst ps) V c -> pstep fx ps (add_root ps V c)
| P_readm ps ps' V h c o p :
    active (pst ps) V -> In h (rt ps V) -> In (h, c) (ed ps) -> wd (pst ps) h = WObj o p ->
    mu ps o = true -> su ps o = true -> cdep (chunk_of (pst ps) h) <> 0 ->
    ~ in_chain (pst ps) V c -> cst (chunk_of (pst ps) c) = Live ->
    manage V (mdepth ps V (path (pst ps) V) c) c ps ps' -> pstep fx ps (add_root ps' V c)
(** writes ([assign.c:98-226]), [h] the destination, [c] the source *)
| P_wr_same ps V h c oh ph :
    wpre ps V h c oh ph -> same (pst ps) h c -> pstep fx ps (add_edge ps h c)
| P_wr_up ps V h c oh ph :
    wpre ps V h c oh ph -> ~ same (pst ps) h c -> in_chain (pst ps) V c -> in_chain (pst ps) V h ->
    cdep (chunk_of (pst ps) c) < cdep (chunk_of (pst ps) h) -> pstep fx ps (add_edge ps h c)
| P_wr_down ps V h c oh ph oc pc :
    wpre ps V h c oh ph -> ~ same (pst ps) h c -> in_chain (pst ps) V c -> in_chain (pst ps) V h ->
    cdep (chunk_of (pst ps) h) <= cdep (chunk_of (pst ps) c) -> wd (pst ps) c = WObj oc pc ->
    pstep fx ps (add_edge (wb_down (fx_pk fx) ps V h oh c oc pc) h c)
| P_wr_ent ps ps' V h c oh ph :
    wpre ps V h c oh ph -> ~ same (pst ps) h c -> in_chain (pst ps) V c ->
    ~ in_chain (pst ps) V h -> cdep (chunk_of (pst ps) h) <> 0 ->
    manage V (mdepth ps V (clab (chunk_of (pst ps) h)) c) c ps ps' -> pstep fx ps (add_edge ps' h c)
| P_wr_last_code ps V h c oh ph :
    (** the code: a source not ordered with the writer, nothing ([assign.c:222-224]) *)
    fx_lb fx = false -> wpre ps V h c oh ph -> ~ same (pst ps) h c -> ~ in_chain (pst ps) V c ->
    pstep fx ps (add_edge ps h c)
| P_wr_last_fix ps ps' V h c oh ph :
    (** the fix: as the entangled branch, [manage_entangled(src, label(dst))], with the
        depth capped by the destination's depth as well: a label can be longer than its
        heap's depth after joins (the comment of fork PR 50 at [decheck.c:485-488]), and
        the capped depth is then the depth of the two heaps' common ancestor *)
    fx_lb fx = true -> wpre ps V h c oh ph -> ~ same (pst ps) h c -> ~ in_chain (pst ps) V c ->
    cdep (chunk_of (pst ps) h) <> 0 ->
    manage V (Nat.min (mdepth ps V (clab (chunk_of (pst ps) h)) c) (cdep (chunk_of (pst ps) h))) c ps ps' ->
    pstep fx ps (add_edge ps' h c)
(** a local collection *)
| P_collect ps T m cp up fate :
    collect_pre (pst ps) T m cp up -> pstep fx ps (collect_p ps T m cp up fate).

Definition p0 : pstate :=
  mkp l0 [] (fun _ => []) (fun _ => false) (fun _ => false) (fun _ => false).

Inductive preach (fx : fixes) : pstate -> Prop :=
| pr_init : preach fx p0
| pr_step ps ps' : preach fx ps -> pstep fx ps ps' -> preach fx ps'.

(** ** The pointer invariant, and what follows from it *)

(** The write barrier and the read barrier stop at a suspect: [bfree] says a holder's
    fields can be read with no barrier ([assign.c:47]). *)
Definition bfree (ps : pstate) (x : nat) : Prop :=
  forall o p, wd (pst ps) x = WObj o p ->
    mu ps o = false \/ su ps o = false \/ cdep (chunk_of (pst ps) x) = 0.

(** [pcl ps h e]: [e] is reachable from [h] with no barrier on the way. *)
Inductive pcl (ps : pstate) (h : nat) : nat -> Prop :=
| pcl_refl : pcl ps h h
| pcl_step x y : pcl ps h x -> In (x, y) (ed ps) -> bfree ps x -> pcl ps h y.

(** [PLe s e x]: the object at [e] is at depth [x] or above, or pinned at [x] or above. *)
Definition PLe (s : state) (e x : nat) : Prop :=
  forall o p, wd s e = WObj o p ->
    cdep (chunk_of s e) <= x \/ exists ud, p = Some ud /\ ud <= x.

(** The depth of the lowest common ancestor of two objects' heaps. *)
Definition lcad (s : state) (h e : nat) : nat :=
  Nat.min (Nat.min (cdep (chunk_of s h)) (cdep (chunk_of s e)))
          (fd s (cown (chunk_of s h)) (cown (chunk_of s e))).

(** For every object, what it reaches with no barrier is in an ancestor heap of it, or
    pinned at or above the two heaps' common ancestor. *)
Definition INV_O (ps : pstate) : Prop :=
  forall h e, cst (chunk_of (pst ps) h) = Live -> cst (chunk_of (pst ps) e) = Live ->
    pcl ps h e -> PLe (pst ps) e (lcad (pst ps) h e).

(** For every thread, what it reaches from its roots with no barrier is ordered for it,
    or pinned at or above its fork with the object's owner. *)
Definition INV_R (ps : pstate) : Prop :=
  forall V x e, active (pst ps) V -> In x (rt ps V) -> pcl ps x e ->
    cst (chunk_of (pst ps) e) = Live -> PLe (pst ps) e (fd (pst ps) V (cown (chunk_of (pst ps) e))).

(** The walk recurses into an immutable object's fields: they are in its barrier-free
    reach. *)
Lemma children_pcl ps h x y o p :
  pcl ps h x -> wd (pst ps) x = WObj o p -> mu ps o = false -> In y (children ps x) -> pcl ps h y.
Proof.
  intros Hc Hw Hm Hy. unfold children in Hy. apply in_map_iff in Hy as [[x' y'] [E Hin]].
  simpl in E. subst y'. apply filter_In in Hin as [Hin Hx]. simpl in Hx.
  apply Nat.eqb_eq in Hx. subst x'.
  apply (pcl_step ps h x y Hc Hin). intros o' p' Hw'. rewrite Hw in Hw'. injection Hw' as <- <-.
  left; exact Hm.
Qed.

(** ENT from the invariant: an object that a walk from [r] can reach and that is not in
    the chain of [r]'s owner is pinned at or below the fork between [r]'s owner and its own
    owner. *)
Theorem ent_of_inv ps r a o p :
  INV_O ps -> cst (chunk_of (pst ps) r) = Live -> cst (chunk_of (pst ps) a) = Live ->
  pcl ps r a -> wd (pst ps) a = WObj o p ->
  ~ in_chain (pst ps) (cown (chunk_of (pst ps) r)) a ->
  ent_pinned (pst ps) (cown (chunk_of (pst ps) r)) a.
Proof.
  intros HI Hr Ha Hc Hw Hn.
  assert (Hle : lcad (pst ps) r a <= fd (pst ps) (cown (chunk_of (pst ps) r)) (cown (chunk_of (pst ps) a)))
    by (unfold lcad; lia).
  destruct (HI r a Hr Ha Hc o p Hw) as [Hd|[ud [-> Hud]]].
  - exfalso. apply Hn. right. lia.
  - exists o, ud. split; [exact Hw | lia].
Qed.

(** The collection from the invariant: no local collection copies an object that another
    thread can reach from its roots with no barrier (so no thread is left with the old
    address).  [Inv] gives the scope's fork facts ([scope_fd]). *)
Theorem no_copy_of_inv ps T m cp up V x a :
  INV_R ps -> Inv (pst ps) -> collect_pre (pst ps) T m cp up -> active (pst ps) V -> V <> T ->
  In x (rt ps V) -> pcl ps x a -> ~ In a cp.
Proof.
  intros HR HI [HT [_ [Hsc [Hcp _]]]] HV Hne Hx Hc Hin.
  destruct (Hcp a Hin) as [Hl [Ho [Hm [_ [o [pin [Hw Hu]]]]]]].
  pose proof (scope_fd (pst ps) T m V HI HT Hsc Hne HV) as Hf.
  rewrite fd_sym in Hf.
  destruct (HR V x a HV Hx Hc Hl o pin Hw) as [Hd|[ud [-> Hud]]]; rewrite Ho in *.
  - lia.
  - simpl in Hu. lia.
Qed.


(** ** Hole 1: the code's run, an entangled pointer reaches a thread without the pin

    Threads: 0 is the root task, later L1 and then T; 1 is U; 2 is Z.  Addresses (and
    object identities): 0 is [h], 1 is [g], 2 is [a], 3 is [r].

    1. The root task allocates [h = ref _] (depth 1) and forks; U steals the fork of
       depth 1 and holds [h].
    2. L1 (thread 0, depth 2) allocates [g = ref _] (depth 2) and forks; Z steals the fork
       of depth 2 and holds [g].  Thread 0 goes on as T (depth 3).
    3. Z allocates [a = ref _] (depth 3) and writes it into [g]: a down pointer; [a] is
       pinned [PIN_DOWN] at 2 and [g] becomes a suspect ([assign.c:189-211]).
    4. T reads [g]: an entangled read; [manage_entangled] pins [a] [PIN_ANY] at 2, the fork
       of T and Z, and lists it ([decheck.c:484], [:412], [:448-451]).
    5. T writes [a] into [h]: [a] is not ordered with T, the last branch, nothing
       ([assign.c:174], [:222-224]).  [h] (depth 1) is ordered for U and is not a suspect.
    6. U reads [h] with no barrier ([assign.c:47]) and holds [a]: an object of Z's heap,
       concurrent for U (their fork is at depth 1), pinned only at 2 ([hole_root]).
    7. T and Z join (depth 2); [a] is now at depth 2, pinned at 2, so unpinnable there.
       L1 collects depth 2 (its fork of depth 1 is stolen by U, so depth 2 is its
       shallowest) and copies [a] ([hole_copy]); U still holds [a]'s old address
       ([hole_dangling]).

    Each state is written as the output of its step, so no proof has to compute a state
    to match it. *)

Definition q1 : pstate := set_lz p0 (mkl (pst p0) (dq (lz p0)) (fr (lz p0)) true).
Definition q2 : pstate := alloc_p q1 0 true [].
Definition q3 : pstate := set_lz q2 (spork_st (lz q2) 0).
Definition q4 : pstate := set_lz q3 (promo_st (lz q3) 0 [] [] []).
Definition q5 : pstate :=
  mkp (steal_st (lz q4) 0 1 [] []) (ed q4) (upd (rt q4) 1 [0]) (mu q4) (su q4) (pk q4).
Definition q6 : pstate := alloc_p q5 0 true [].
Definition q7 : pstate := set_lz q6 (spork_st (lz q6) 0).
Definition q8 : pstate := set_lz q7 (promo_st (lz q7) 0 [false] [Some 1] []).
Definition q9 : pstate :=
  mkp (steal_st (lz q8) 0 2 [false] []) (ed q8) (upd (rt q8) 2 [1]) (mu q8) (su q8) (pk q8).
Definition q10 : pstate := alloc_p q9 2 true [].
Definition q11 : pstate := add_edge (wb_down false q10 2 1 1 2 2 None) 1 2.
Definition q12w : pstate := es_add (pin_any q11 2 2 (Some 2) 2) KHeldE 0 2 2 2.
Definition q12 : pstate := add_root q12w 0 2.
Definition q13 : pstate :=
  set_s q12 (set_ents (pst q12) ([] ++ (mkloc KList 0 2, mkent 2 2) :: [(mkloc KList 2 2, mkent 1 1)])).
Definition q14 : pstate := add_edge q13 0 2.
Definition q15 : pstate := add_root q14 1 2.

Ltac inlist := vm_compute; intuition auto.
(** [wpre] for a writer that holds both and a source [oc] pinned [pc] *)
Ltac wp oc pc :=
  split; [act|]; split; [inlist|]; split; [inlist|]; split; [cmp|]; split; [cmp|];
  exists oc, pc; cmp.
Ltac not_same := let H := fresh in intros [_ H]; vm_compute in H; discriminate.
Ltac not_same_o := let H := fresh in intros [H _]; vm_compute in H; discriminate.

Lemma not_in_chain s x a :
  cown (chunk_of s a) <> x -> fd s x (cown (chunk_of s a)) < cdep (chunk_of s a) -> ~ in_chain s x a.
Proof. intros H1 H2 [H|H]; [exact (H1 H) | lia]. Qed.
Ltac nic := apply not_in_chain; [vm_compute; discriminate | ltc].

(** A step that changes only the entries is an [entry_step]; proved once for any state, so
    that no run has to compare two concrete states. *)
Lemma ent_set s l : step wb_none s (set_ents s l) -> entry_step s (set_ents s l).
Proof. intros H. split; [exact H|]. repeat split. Qed.

(** Two checks by computation on the goal: a [vm_compute] in a hypothesis leaves the
    kernel a lazy conversion of a large state, which is slow for the long runs. *)
Lemma no_out_b s J F :
  forallb (fun x => negb (kind_eqb (lk (fst x)) KOut)) (ents s) = true -> out_ok s J F.
Proof.
  intros H l e Hin Hk _. rewrite forallb_forall in H. specialize (H _ Hin). simpl in H.
  rewrite Hk in H. simpl in H. discriminate H.
Qed.

Lemma not_busy_b s t :
  forallb (fun x => negb ((lt (fst x) =? t) &&
             (kind_eqb (lk (fst x)) KHeldC || kind_eqb (lk (fst x)) KHeldE))) (ents s) = true ->
  ~ busy s t.
Proof.
  intros H [l [e [Hin [Ht Hk]]]]. rewrite forallb_forall in H. specialize (H _ Hin). simpl in H.
  subst t. rewrite Nat.eqb_refl in H. destruct Hk as [Hk|Hk]; rewrite Hk in H; simpl in H; discriminate H.
Qed.

Lemma po_two a b : pol_oldest [Some a; Some b].
Proof. intros x [<-|[<-|[]]]; discriminate. Qed.

(** The forks of steps 1 and 2: reachable with any fixes. *)
Lemma rq9 fx : preach fx q9.
Proof.
  assert (H1 : preach fx q1) by (eapply pr_step; [apply pr_init | apply P_boot; reflexivity]).
  assert (H2 : preach fx q2).
  { eapply pr_step; [exact H1 | apply P_alloc; [act | intros f []]]. }
  assert (H3 : preach fx q3) by (eapply pr_step; [exact H2 | apply P_spork; act]).
  assert (H4 : preach fx q4).
  { eapply pr_step; [exact H3 | apply (P_promote fx q3 0 [] [] []); [cmp | cmp | cmp | exact po_nil]]. }
  assert (H5 : preach fx q5).
  { eapply pr_step; [exact H4|]. apply (P_steal fx q4 0 1 [] [] [] [0]); [cmp | cmp | cmp | cmp |].
    intros x [<-|[]]. split; [inlist|]. vm_compute. intros [_ H]. lia. }
  assert (H6 : preach fx q6).
  { eapply pr_step; [exact H5 | apply P_alloc; [act | intros f []]]. }
  assert (H7 : preach fx q7) by (eapply pr_step; [exact H6 | apply P_spork; act]).
  assert (H8 : preach fx q8).
  { eapply pr_step; [exact H7 | apply (P_promote fx q7 0 [false] [Some 1] []); [cmp | cmp | cmp | exact (po_one 1)]]. }
  eapply pr_step; [exact H8|]. apply (P_steal fx q8 0 2 [false] [] [] [1]); [cmp | cmp | cmp | cmp |].
  intros x [<-|[]]. split; [inlist|]. vm_compute. intros [_ H]. lia.
Qed.

Lemma rq13 lb : preach (mkfx lb false) q13.
Proof.
  assert (H10 : preach (mkfx lb false) q10).
  { eapply pr_step; [exact (rq9 _) | apply P_alloc; [act | intros f []]]. }
  assert (H11 : preach (mkfx lb false) q11).
  { eapply pr_step; [exact H10|]. apply (P_wr_down (mkfx lb false) q10 2 1 2 1 None 2 None).
    - wp 2 (@None nat). - not_same_o. - left; cmp. - right; lec. - lec. - cmp. }
  assert (H12 : preach (mkfx lb false) q12).
  { eapply pr_step; [exact H11|]. apply (P_readm (mkfx lb false) q11 q12w 0 1 2 1 None).
    - act. - inlist. - inlist. - cmp. - cmp. - cmp. - vm_compute; discriminate.
    - nic. - cmp.
    - apply (MG_walk 0 (mdepth q11 0 (path (pst q11) 0) 2) 2 q11 q12w 2 (Some 2)); [cmp | discriminate | cmp |].
      replace (newpin (Some 2) (mdepth q11 0 (path (pst q11) 0) 2)) with 2 by (vm_compute; reflexivity).
      apply (mkE_mut 0 2 2 2 (Some 2) q11); cmp. }
  eapply pr_step; [exact H12|]. apply P_entries. apply ent_set.
  apply (SEnt2 wb_none (pst q12) [] [(mkloc KList 2 2, mkent 1 1)] 0 2 (mkent 2 2)). cmp.
Qed.

Lemma rq14 : preach code q14.
Proof.
  eapply pr_step; [exact (rq13 false)|]. apply (P_wr_last_code code q13 0 0 2 0 None); [reflexivity | | |].
  - wp 2 (Some 2). - not_same_o. - nic.
Qed.

Lemma rq15 : preach code q15.
Proof.
  eapply pr_step; [exact rq14|]. apply (P_read code q14 1 0 2 0 None); [act | inlist | inlist | cmp |].
  right; left; cmp.
Qed.

(** The depths: [a] (address 2) is in Z's heap at depth 3, pinned [PIN_ANY] at 2; Z and T
    are apart at depth 2, Z and U at depth 1; [h] (address 0) is at depth 1 and not a
    suspect. *)
Lemma hole_depths :
  cown (chunk_of (pst q15) 2) = 2 /\ cdep (chunk_of (pst q15) 2) = 3 /\
  wd (pst q15) 2 = WObj 2 (Some 2) /\ pk q15 2 = true /\
  fd (pst q15) 0 2 = 2 /\ fd (pst q15) 1 2 = 1 /\
  cdep (chunk_of (pst q15) 0) = 1 /\ su q15 0 = false /\ In (0, 2) (ed q15).
Proof. vm_compute. intuition auto. Qed.

(** U holds an object of a heap concurrent for it, pinned deeper than its fork with that
    heap's owner. *)
Theorem hole_root : exists ps U a o ud,
  preach code ps /\ active (pst ps) U /\ In a (rt ps U) /\
  ~ in_chain (pst ps) U a /\ wd (pst ps) a = WObj o (Some ud) /\
  fd (pst ps) U (cown (chunk_of (pst ps) a)) < ud.
Proof.
  exists q15, 1, 2, 2, 2. split; [exact rq15|]. split; [act|]. split; [inlist|].
  split; [nic|]. split; [cmp | ltc].
Qed.

(** T and Z join; L1 collects depth 2 and copies [g] and [a]. *)
Definition q16 : pstate :=
  mkp (mkl (join_post (pst q15) (fun x => Nat.eqb 0 x || Nat.eqb 2 x) 0 [false] (S (length [false])))
           (dq (lz q15)) (upd (fr (lz q15)) 0 [Some 1]) (boot (lz q15)))
      (ed q15) (upd (upd (rt q15) 0 (rt q15 0 ++ rt q15 2)) 2 []) (mu q15) (su q15) (pk q15).
Definition q17 : pstate := collect_p q16 0 2 [1; 2] [] (fun _ => Dead).

Lemma rq16 : preach code q16.
Proof.
  eapply pr_step; [exact rq15|].
  apply (P_join_slow code q15 0 2 [false] [Some 1] 2); [cmp | cmp | cmp | reflexivity | cmp | cmp | no_out].
Qed.

Lemma pre16 : collect_pre (pst q16) 0 2 [1; 2] [].
Proof.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d H1 H2. exfalso.
    assert (E : cur (pst q16) 0 = 2) by cmp. lia.
  - split; [|intros a []]. intros a [<-|[<-|[]]]; unfold copyable.
    + split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
      exists 1, None. split; [cmp | exact I].
    + split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
      exists 2, (Some 2). split; [cmp | cbn [unpinnable]; lec].
Qed.

(** A collection of thread 0 copies [a] while thread 1 holds it. *)
Theorem hole_copy : exists ps T m cp up U a,
  preach code ps /\ collect_pre (pst ps) T m cp up /\ In a cp /\
  active (pst ps) U /\ U <> T /\ In a (rt ps U).
Proof.
  exists q16, 0, 2, [1; 2], [], 1, 2. split; [exact rq16|]. split; [exact pre16|].
  split; [inlist|]. split; [act|]. split; [discriminate | inlist].
Qed.

(** After it, U holds the old address: a forwarding pointer in a freed chunk. *)
Theorem hole_dangling : exists ps U a a' g,
  preach code ps /\ active (pst ps) U /\ In a (rt ps U) /\
  wd (pst ps) a = WFwd a' g /\ cst (chunk_of (pst ps) a) = Dead.
Proof.
  exists q17, 1, 2, 5, 0. split.
  - eapply pr_step; [exact rq16 | apply P_collect; exact pre16].
  - split; [act|]. split; [inlist|]. split; cmp.
Qed.

(** The invariant fails at the write of step 5 (for [h], which reaches [a] with no
    barrier: the heaps of [h] and [a] meet at depth 1, and [a] is pinned at 2) and at the
    read of step 6 (for U). *)
Theorem code_breaks_inv_O : preach code q14 /\ ~ INV_O q14.
Proof.
  split; [exact rq14|]. intros HI.
  assert (Hc : pcl q14 0 2).
  { apply (pcl_step q14 0 0 2); [apply pcl_refl | inlist |].
    intros o p Hw. right; left. vm_compute in Hw. injection Hw as <- <-. reflexivity. }
  destruct (HI 0 2 ltac:(cmp) ltac:(cmp) Hc 2 (Some 2) ltac:(cmp)) as [H|[ud [E H]]];
    vm_compute in H; [lia|]. injection E as <-. lia.
Qed.

Theorem code_breaks_inv_R : preach code q15 /\ ~ INV_R q15.
Proof.
  split; [exact rq15|]. intros HR.
  destruct (HR 1 2 2 ltac:(act) ltac:(inlist) (pcl_refl q15 2) ltac:(cmp) 2 (Some 2) ltac:(cmp))
    as [H|[ud [E H]]]; vm_compute in H; [lia|]. injection E as <-. lia.
Qed.

(** *** ENT is false in the code

    From step 6: U allocates the tuple [r = (a)] (immutable, depth 2, its own heap) and
    writes it into [h]: a down pointer; [r] is pinned [PIN_DOWN] at 1 and [h] becomes a
    suspect.  T reads [h] and gets [r]: an entangled read; [manage_entangled] walks [r]
    ([PIN_DOWN], so not skipped) and recurses into its field [a] ([decheck.c:416-421]).
    [a] is of Z's heap, not in the chain of [r]'s owner U, and pinned at 2, below the fork
    of U and Z (depth 1): Lazy.v's premise [ent_pinned] is false for this walk.  (Here the
    walk itself then pins [a] at 1; the harm is the one of [hole_copy], done before.) *)

Definition q15a : pstate := alloc_p q15 1 false [2].
Definition q15b : pstate := add_edge (wb_down false q15a 1 0 0 3 3 None) 0 3.

Lemma rq15b : preach code q15b.
Proof.
  assert (Ha : preach code q15a).
  { eapply pr_step; [exact rq15 | apply P_alloc; [act|]]. intros f [<-|[]]. inlist. }
  eapply pr_step; [exact Ha|]. apply (P_wr_down code q15a 1 0 3 0 None 3 None).
  - wp 3 (@None nat). - not_same_o. - left; cmp. - right; lec. - lec. - cmp.
Qed.

(** The walk of T's read of [r]: [r] is walked at depth 1, its field [a] is pinned at 1. *)
Definition q15w1 : pstate := es_add (pin_any q15b 2 2 (Some 2) 1) KHeldE 0 1 2 2.
Definition q15w : pstate := pin_any q15w1 3 3 (Some 1) 1.

Lemma walk15 : manage 0 (mdepth q15b 0 (path (pst q15b) 0) 3) 3 q15b q15w.
Proof.
  apply (MG_walk 0 (mdepth q15b 0 (path (pst q15b) 0) 3) 3 q15b q15w 3 (Some 1)); [cmp | discriminate | cmp |].
  replace (newpin (Some 1) (mdepth q15b 0 (path (pst q15b) 0) 3)) with 1 by (vm_compute; reflexivity).
  apply (mkE_imm 0 1 3 3 (Some 1) (Some 1) q15b q15w1); [cmp | cmp | cmp | | cmp].
  replace (children q15b 3) with [2] by (vm_compute; reflexivity).
  replace (newpin (Some 1) 1) with 1 by reflexivity.
  apply (mkEs_cons 0 1 2 [] q15b q15w1 q15w1); [|apply mkEs_nil].
  apply (mkE_mut 0 1 2 2 (Some 2) q15b); cmp.
Qed.

Theorem ent_false_code : exists ps ps' W h r a o p,
  preach code ps /\ pstep code ps ps' /\
  (** [W] reads [r] from [h] through the barrier: an entangled read *)
  In h (rt ps W) /\ In (h, r) (ed ps) /\ ~ in_chain (pst ps) W r /\
  (** [r] is immutable and not skipped: the walk recurses into its fields, [a] one of them *)
  wd (pst ps) r = WObj o p /\ mu ps o = false /\
  anyle ps o p (mdepth ps W (path (pst ps) W) r) = false /\ In a (children ps r) /\
  (** [a] is live, not in the chain of [r]'s owner, and ENT is false for it *)
  cst (chunk_of (pst ps) a) = Live /\ ~ in_chain (pst ps) (cown (chunk_of (pst ps) r)) a /\
  ~ ent_pinned (pst ps) (cown (chunk_of (pst ps) r)) a.
Proof.
  exists q15b, (add_root q15w 0 3), 0, 0, 3, 2, 3, (Some 1).
  split; [exact rq15b|]. split.
  { apply (P_readm code q15b q15w 0 0 3 0 None); [act | inlist | inlist | cmp | cmp | cmp | | | cmp | exact walk15].
    - vm_compute; discriminate.
    - nic. }
  split; [inlist|]. split; [inlist|]. split; [nic|].
  split; [cmp|]. split; [cmp|]. split; [cmp|]. split; [inlist|]. split; [cmp|].
  split; [nic|].
  intros [o' [ud [Hw Hle]]]. vm_compute in Hw. injection Hw as <- <-. vm_compute in Hle. lia.
Qed.

(** *** The same run with the first fix

    Step 5 with [fx_lb]: T's write of [a] into [h] calls [manage_entangled(a, label(h))];
    [h]'s label is the root task's, so the depth is 1 and [a] is pinned at 1.  U then reads
    [a] pinned at its fork with Z, and after the join [a] (depth 2, unpin depth 1) is not
    unpinnable: no collection can copy it. *)

Definition f14w : pstate := es_add (pin_any q13 2 2 (Some 2) 1) KHeldE 0 1 2 2.
Definition f14 : pstate := add_edge f14w 0 2.
Definition f15 : pstate := add_root f14 1 2.
Definition f16 : pstate :=
  mkp (mkl (join_post (pst f15) (fun x => Nat.eqb 0 x || Nat.eqb 2 x) 0 [false] (S (length [false])))
           (dq (lz f15)) (upd (fr (lz f15)) 0 [Some 1]) (boot (lz f15)))
      (ed f15) (upd (upd (rt f15) 0 (rt f15 0 ++ rt f15 2)) 2 []) (mu f15) (su f15) (pk f15).

Lemma rf16 : preach (mkfx true false) f16.
Proof.
  assert (H14 : preach (mkfx true false) f14).
  { eapply pr_step; [exact (rq13 true)|].
    apply (P_wr_last_fix (mkfx true false) q13 f14w 0 0 2 0 None); [reflexivity | | | | | ].
    - wp 2 (Some 2). - not_same_o. - nic. - vm_compute; discriminate.
    - apply (MG_walk 0 (Nat.min (mdepth q13 0 (clab (chunk_of (pst q13) 0)) 2) (cdep (chunk_of (pst q13) 0)))
               2 q13 f14w 2 (Some 2)); [cmp | discriminate | cmp |].
      replace (newpin (Some 2) (Nat.min (mdepth q13 0 (clab (chunk_of (pst q13) 0)) 2)
                                        (cdep (chunk_of (pst q13) 0)))) with 1
        by (vm_compute; reflexivity).
      apply (mkE_mut 0 1 2 2 (Some 2) q13); cmp. }
  assert (H15 : preach (mkfx true false) f15).
  { eapply pr_step; [exact H14|]. apply (P_read (mkfx true false) f14 1 0 2 0 None); [act | inlist | inlist | cmp |].
    right; left; cmp. }
  eapply pr_step; [exact H15|].
  apply (P_join_slow (mkfx true false) f15 0 2 [false] [Some 1] 2); [cmp | cmp | cmp | reflexivity | cmp | cmp | no_out].
Qed.

Theorem fix_blocks :
  preach (mkfx true false) f16 /\ In 2 (rt f16 1) /\ wd (pst f16) 2 = WObj 2 (Some 1) /\
  cdep (chunk_of (pst f16) 2) = 2 /\ fd (pst f16) 1 (cown (chunk_of (pst f16) 2)) = 1 /\
  forall T m, ~ copyable (pst f16) T m 2.
Proof.
  split; [exact rf16|]. split; [inlist|]. split; [cmp|]. split; [cmp|]. split; [cmp|].
  intros T m [_ [_ [_ [_ [o [pin [Hw Hu]]]]]]]. vm_compute in Hw. injection Hw as <- <-.
  vm_compute in Hu. lia.
Qed.

(** ** Hole 2: a [PIN_DOWN] pin turns a [PIN_ANY] object into one the clear lets go

    Threads: 0 is the root task, later L1, L2 and A; 1 is B; 2 is V; 3 is R.  Addresses:
    0 is [h] (depth 1), 1 is [h'] (depth 2), 2 is [g] (depth 3), 3 is [c], 4 is [x = ref c],
    5 is the tuple [t = (x)] (all three of A, depth 4).  The run has no write of the last
    branch, so it is a run of the code and of the code with [fx_lb] alike; the pin type's
    rule is the parameter [fy] up to the join.

    1. As in hole 1 the root task allocates [h] and B steals the fork of depth 1; L1
       allocates [h'] and V steals the fork of depth 2 and holds [h'].  L2 (thread 0,
       depth 3) allocates [g] and forks; R steals the fork of depth 3 and holds [g].
       Thread 0 goes on as A (depth 4).
    2. A allocates [c], [x = ref c] and writes [x] into [h']: a down pointer, [x] is
       pinned [PIN_DOWN] at 2, [h'] becomes a suspect.  A allocates [t = (x)] and writes it
       into [g]: [t] is pinned [PIN_DOWN] at 3, [g] becomes a suspect.
    3. R reads [g]: an entangled read; the walk pins [t] at 3 and its field [x] [PIN_ANY]
       at 2 (its old depth; [decheck.c:412], [pin.c:91-99]), and lists [x] at depth 3 of
       R ([decheck.c:448-452]).
    4. V reads [h']: an entangled read of [x]; [x] is [PIN_ANY] at 2, the fork of V and A,
       so nothing more ([decheck.c:490-492], [:515-519]).  V holds [x].
    5. A writes [x] into [h]: a down pointer; [x] is pinned [PIN_DOWN] at 1.  With the
       code the type becomes [PIN_DOWN] ([pin.c:103]); with [fx_pk] it stays [PIN_ANY].
    6. A and R join (depth 3).  The clear of depth 3 ([Scheduler.sml], [doClearSuspects])
       takes [x]'s entry: with the code [x] is [PIN_DOWN], not "not ready"
       ([entanglement-suspects.c:59]), and its suspect bit is cleared ([:67-73]).  With
       [fx_pk] it is [PIN_ANY] at 1 < 3 and stays a suspect ([fix2_keeps_suspect]).
    7. V reads [x]'s field with no barrier ([assign.c:47]) and holds [c]: depth 3 of A's
       heap, unpinned, concurrent for V (their fork is at depth 2) ([hole2_root]).  A
       collects depth 3 and copies [c] ([hole2_copy]); V holds the old address
       ([hole2_dangling]). *)

Definition r10 : pstate := alloc_p q9 0 true [].
Definition r11 : pstate := set_lz r10 (spork_st (lz r10) 0).
Definition r12 : pstate := set_lz r11 (promo_st (lz r11) 0 [false; false] [Some 1; Some 2] []).
Definition r13 : pstate :=
  mkp (steal_st (lz r12) 0 3 [false; false] []) (ed r12) (upd (rt r12) 3 [2]) (mu r12) (su r12) (pk r12).
Definition r14 : pstate := alloc_p r13 0 true [].
Definition r15 : pstate := alloc_p r14 0 true [3].
Definition r16 (fy : bool) : pstate := add_edge (wb_down fy r15 0 1 1 4 4 None) 1 4.
Definition r17 (fy : bool) : pstate := alloc_p (r16 fy) 0 false [4].
Definition r18 (fy : bool) : pstate := add_edge (wb_down fy (r17 fy) 0 2 2 5 5 None) 2 5.
Definition r19w1 (fy : bool) : pstate := es_add (pin_any (r18 fy) 4 4 (Some 2) 3) KHeldE 3 3 4 4.
Definition r19w (fy : bool) : pstate := pin_any (r19w1 fy) 5 5 (Some 3) 3.
Definition r19 (fy : bool) : pstate := add_root (r19w fy) 3 5.
Definition l2b : list (loc * entry) := [(mkloc KList 0 3, mkent 2 2); (mkloc KList 0 2, mkent 1 1)].
Definition r20 (fy : bool) : pstate :=
  set_s (r19 fy) (set_ents (pst (r19 fy)) ([] ++ (mkloc KList 3 3, mkent 4 4) :: l2b)).
Definition r21 (fy : bool) : pstate :=
  add_root (es_add (r20 fy) KHeldE 2 (mdepth (r20 fy) 2 (path (pst (r20 fy)) 2) 4) 4 4) 2 4.
Definition r22 (fy : bool) : pstate := add_edge (wb_down fy (r21 fy) 0 0 0 4 4 (Some 2)) 0 4.
Definition r23 (fy : bool) : pstate :=
  mkp (mkl (join_post (pst (r22 fy)) (fun x => Nat.eqb 0 x || Nat.eqb 3 x) 0 [false; false]
              (S (length [false; false])))
           (dq (lz (r22 fy))) (upd (fr (lz (r22 fy))) 0 [Some 1; Some 2]) (boot (lz (r22 fy))))
      (ed (r22 fy)) (upd (upd (rt (r22 fy)) 0 (rt (r22 fy) 0 ++ rt (r22 fy) 3)) 3 [])
      (mu (r22 fy)) (su (r22 fy)) (pk (r22 fy)).
Definition l1b : list (loc * entry) := [(mkloc KList 0 1, mkent 0 0)].
Definition r24 (fy : bool) : pstate :=
  set_s (r23 fy) (set_ents (pst (r23 fy)) (l1b ++ (mkloc KHeldC 0 3, mkent 4 4) :: l2b)).
Definition r25 : pstate :=
  mkp (setb (lz (r24 false)) (set_ents (pst (r24 false)) (l1b ++ l2b))) (ed (r24 false))
      (rt (r24 false)) (mu (r24 false)) (upd (su (r24 false)) 4 false) (pk (r24 false)).
Definition r26 : pstate := add_root r25 2 3.
Definition r27 : pstate := collect_p r26 0 3 [3] [] (fun _ => Dead).

Lemma rr15 fx : preach fx r15.
Proof.
  assert (H10 : preach fx r10).
  { eapply pr_step; [exact (rq9 _) | apply P_alloc; [act | intros f []]]. }
  assert (H11 : preach fx r11) by (eapply pr_step; [exact H10 | apply P_spork; act]).
  assert (H12 : preach fx r12).
  { eapply pr_step; [exact H11 | apply (P_promote fx r11 0 [false; false] [Some 1; Some 2] []);
      [cmp | cmp | cmp | exact (po_two 1 2)]]. }
  assert (H13 : preach fx r13).
  { eapply pr_step; [exact H12|]. apply (P_steal fx r12 0 3 [false; false] [] [] [2]); [cmp | cmp | cmp | cmp |].
    intros x [<-|[]]. split; [inlist|]. vm_compute. intros [_ H]. lia. }
  assert (H14 : preach fx r14).
  { eapply pr_step; [exact H13 | apply P_alloc; [act | intros f []]]. }
  eapply pr_step; [exact H14 | apply P_alloc; [act|]]. intros f [<-|[]]. inlist.
Qed.

Lemma rr22 lb fy : preach (mkfx lb fy) (r22 fy).
Proof.
  assert (H16 : preach (mkfx lb fy) (r16 fy)).
  { eapply pr_step; [exact (rr15 _)|]. apply (P_wr_down (mkfx lb fy) r15 0 1 4 1 None 4 None).
    - wp 4 (@None nat). - not_same. - left; cmp. - left; cmp. - lec. - cmp. }
  assert (H17 : preach (mkfx lb fy) (r17 fy)).
  { eapply pr_step; [exact H16 | apply P_alloc; [act|]]. intros f [<-|[]]. inlist. }
  assert (H18 : preach (mkfx lb fy) (r18 fy)).
  { eapply pr_step; [exact H17|]. apply (P_wr_down (mkfx lb fy) (r17 fy) 0 2 5 2 None 5 None).
    - wp 5 (@None nat). - not_same. - left; cmp. - left; cmp. - lec. - cmp. }
  assert (H19 : preach (mkfx lb fy) (r19 fy)).
  { eapply pr_step; [exact H18|]. apply (P_readm (mkfx lb fy) (r18 fy) (r19w fy) 3 2 5 2 None).
    - act. - inlist. - inlist. - cmp. - cmp. - cmp. - vm_compute; discriminate.
    - nic. - cmp.
    - apply (MG_walk 3 (mdepth (r18 fy) 3 (path (pst (r18 fy)) 3) 5) 5 (r18 fy) (r19w fy) 5 (Some 3));
        [cmp | discriminate | cmp |].
      replace (newpin (Some 3) (mdepth (r18 fy) 3 (path (pst (r18 fy)) 3) 5)) with 3
        by (vm_compute; reflexivity).
      apply (mkE_imm 3 3 5 5 (Some 3) (Some 3) (r18 fy) (r19w1 fy)); [cmp | cmp | cmp | | cmp].
      replace (children (r18 fy) 5) with [4] by (vm_compute; reflexivity).
      replace (newpin (Some 3) 3) with 3 by reflexivity.
      apply (mkEs_cons 3 3 4 [] (r18 fy) (r19w1 fy) (r19w1 fy)); [|apply mkEs_nil].
      apply (mkE_mut 3 3 4 4 (Some 2) (r18 fy)); cmp. }
  assert (H20 : preach (mkfx lb fy) (r20 fy)).
  { eapply pr_step; [exact H19|]. apply P_entries. apply ent_set.
    apply (SEnt2 wb_none (pst (r19 fy)) [] l2b 3 3 (mkent 4 4)). cmp. }
  assert (H21 : preach (mkfx lb fy) (r21 fy)).
  { eapply pr_step; [exact H20|].
    apply (P_readm (mkfx lb fy) (r20 fy)
             (es_add (r20 fy) KHeldE 2 (mdepth (r20 fy) 2 (path (pst (r20 fy)) 2) 4) 4 4) 2 1 4 1 None).
    - act. - inlist. - inlist. - cmp. - cmp. - cmp. - vm_compute; discriminate.
    - nic. - cmp.
    - apply (MG_add 2 (mdepth (r20 fy) 2 (path (pst (r20 fy)) 2) 4) 4 (r20 fy) 4 (Some 2));
        [cmp | discriminate | cmp]. }
  eapply pr_step; [exact H21|]. apply (P_wr_down (mkfx lb fy) (r21 fy) 0 0 4 0 None 4 (Some 2)).
  - wp 4 (Some 2). - not_same. - left; cmp. - left; cmp. - lec. - cmp.
Qed.

Lemma rr24 lb fy : preach (mkfx lb fy) (r24 fy).
Proof.
  assert (H23 : preach (mkfx lb fy) (r23 fy)).
  { eapply pr_step; [exact (rr22 lb fy)|].
    apply (P_join_slow (mkfx lb fy) (r22 fy) 0 3 [false; false] [Some 1; Some 2] 3);
      [cmp | cmp | cmp | reflexivity | cmp | cmp | apply no_out_b; cmp]. }
  eapply pr_step; [exact H23|]. apply P_entries. apply ent_set.
  apply (SClearRead wb_none (pst (r23 fy)) l1b l2b 0 3 (mkent 4 4)). cmp.
Qed.

Lemma rr26 lb : preach (mkfx lb false) r26.
Proof.
  assert (H25 : preach (mkfx lb false) r25).
  { eapply pr_step; [exact (rr24 lb false)|].
    apply (P_unsus (mkfx lb false) (r24 false) l1b l2b KHeldC 0 3 (mkent 4 4) 4 (Some 1));
      [cmp | left; reflexivity | cmp | cmp]. }
  eapply pr_step; [exact H25|]. apply (P_read (mkfx lb false) r25 2 4 3 4 (Some 1)); [act | inlist | inlist | cmp |].
  right; left; cmp.
Qed.

(** V holds [c]: an object of a heap concurrent for it, not pinned at all. *)
Theorem hole2_root : exists ps U a o,
  preach code ps /\ active (pst ps) U /\ In a (rt ps U) /\
  ~ in_chain (pst ps) U a /\ wd (pst ps) a = WObj o None.
Proof.
  exists r26, 2, 3, 3. split; [exact (rr26 false)|]. split; [act|]. split; [inlist|].
  split; [nic | cmp].
Qed.

Lemma pre26 : collect_pre (pst r26) 0 3 [3] [].
Proof.
  split; [act|]. split; [apply not_busy_b; cmp|]. split.
  - split; [lia|]. split; [lec|]. intros d H1 H2. exfalso.
    assert (E : cur (pst r26) 0 = 3) by cmp. lia.
  - split; [|intros a []]. intros a [<-|[]]; unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 3, None. split; [cmp | exact I].
Qed.

Theorem hole2_copy : exists ps T m cp up U a,
  preach code ps /\ collect_pre (pst ps) T m cp up /\ In a cp /\
  active (pst ps) U /\ U <> T /\ In a (rt ps U).
Proof.
  exists r26, 0, 3, [3], [], 2, 3. split; [exact (rr26 false)|]. split; [exact pre26|].
  split; [inlist|]. split; [act|]. split; [discriminate | inlist].
Qed.

Theorem hole2_dangling : exists ps U a a' g,
  preach code ps /\ active (pst ps) U /\ In a (rt ps U) /\
  wd (pst ps) a = WFwd a' g /\ cst (chunk_of (pst ps) a) = Dead.
Proof.
  exists r27, 2, 3, 9, 0. split.
  - eapply pr_step; [exact (rr26 false) | apply P_collect; exact pre26].
  - split; [act|]. split; [inlist|]. split; cmp.
Qed.

(** The first fix does not close hole 2: the run is a run of [fx_lb] too, and breaks the
    invariant for V's roots. *)
Theorem hole2_breaks_inv_R : forall lb, preach (mkfx lb false) r26 /\ ~ INV_R r26.
Proof.
  intros lb. split; [exact (rr26 lb)|]. intros HR.
  destruct (HR 2 3 3 ltac:(act) ltac:(inlist) (pcl_refl r26 3) ltac:(cmp) 3 None ltac:(cmp))
    as [H|[ud [E H]]]; [revert H; vm_compute; intros H; lia | discriminate].
Qed.

(** With the second fix, at the clear of step 6 [x] is [PIN_ANY] with unpin depth 1 below
    the list's depth 3: the clear cannot drop its suspect bit ([P_unsus]'s guard is true;
    the code moves it to the list of depth 1, [entanglement-suspects.c:296-302]), so V's
    read of [x]'s field goes through the barrier. *)
Theorem fix2_keeps_suspect :
  preach (mkfx true true) (r24 true) /\
  ents (pst (r24 true)) = l1b ++ (mkloc KHeldC 0 3, mkent 4 4) :: l2b /\
  wd (pst (r24 true)) 4 = WObj 4 (Some 1) /\ su (r24 true) 4 = true /\ In 4 (rt (r24 true) 2) /\
  (pk (r24 true) 4 && (1 <? 3)) = true.
Proof.
  split; [exact (rr24 true true)|]. vm_compute. intuition auto.
Qed.
