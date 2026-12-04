(** * Weak cells, P2's forwarding case (F1): the model.

    SalazarEspitia/mpl PR 36, branch [cc-suspects-weakcells] at a10b92dc1.  This mechanizes
    section 8 of the written weak-cells proof (F1, lemma S, invariant F) and takes its
    follow-up note on D1 and C4 (and upstream issue 270) into account; neither note is in
    this repository, and README.md says what each named claim is.  Sequentially consistent
    and atomic per step: the cell protocol (P1, leases, dead cells) is level 2's
    ([../weakcells-gpfsl/]); here an entry whose chunk is freed is simply dropped at its
    next use, which is what P1 gives.

    Identities are natural numbers and every table is a total function, so a state holds
    any number of threads, chunks, objects and entries.  The file:line table that links
    each step to the C and SML code is in README.md. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.

(** ** Task paths (decheck ids, [decheck.h:15-21]) *)

(** A thread's path: one bit per fork on the way from the root ([false] = left side, the
    thread that forked; [true] = the right side).  Thread depth = length + 1. *)
Fixpoint lcp (p q : list bool) : nat :=
  match p, q with
  | a :: p', b :: q' => if Bool.eqb a b then S (lcp p' q') else 0
  | _, _ => 0
  end.

Definition prefix (p q : list bool) : Prop := exists r, q = p ++ r.

(** [lcaHeapDepth] ([decheck.c:272-291]): the length of the common prefix plus one; for two
    equal paths the code's [tree_depth(t1) + 1] is the same number. *)
Definition lca (p q : list bool) : nat := S (lcp p q).

(** ** Chunks, words, entries *)

(** [Live]: in a heap's chunk list.  [Retired]: handed to EBR by a collection
    ([hierarchical-heap-collection.c:738-741]); its memory and cell stay until EBR frees it,
    and its level head still resolves to the heap (the written proof's 8.5).
    [Dead]: freed (by a collection, the CC sweep, EBR, anyone). *)
Inductive status := Live | Retired | Dead.

Definition st_eqb (a b : status) : bool :=
  match a, b with
  | Live, Live | Retired, Retired | Dead, Dead => true
  | _, _ => false
  end.

(** A chunk: the thread whose chain holds it (its level head's heap), that heap's depth,
    its status, and its decheck label: the path of the thread that made it
    ([hierarchical-heap.c:626-650]); a to-space chunk takes the label of the old one
    ([hierarchical-heap-collection.c:1981-1991]). *)
Record chunk := mkchunk { cown : nat; cdep : nat; cst : status; clab : list bool }.

Definition nochunk : chunk := mkchunk 0 0 Dead [].

(** The word at an object's address: nothing yet; a header (the object's identity, a ghost,
    and its pin: [None] unpinned, [Some ud] pinned with unpin depth [ud]); or a forwarding
    pointer to the copy, with the number of the collection that wrote it (a ghost). *)
Inductive word := WNone | WObj (o : nat) (pin : option nat) | WFwd (a : nat) (g : nat).

(** Where an entry is: a suspect list of a thread's chain at a depth; held by a serial clear
    between its header read and its CAS ([entanglement-suspects.c:289-317]); held by an
    entangled read between its pin and its add ([decheck.c:405-451]); in the input of a
    taken clear set ([entanglement-suspects.c:464-503]); in a grain's output for an unpin
    depth ([entanglement-suspects.c:541-547]). *)
Inductive kind := KList | KHeldC | KHeldE | KCS | KOut.

Definition kind_eqb (a b : kind) : bool :=
  match a, b with
  | KList, KList | KHeldC, KHeldC | KHeldE, KHeldE | KCS, KCS | KOut, KOut => true
  | _, _ => false
  end.

Record loc := mkloc { lk : kind; lt : nat; lL : nat }.

(** An entry [(op, cell)] ([entanglement-suspects.h:57-60]): the address, and (a ghost) the
    object it was made for.  The cell is level 2's. *)
Record entry := mkent { ea : nat; eo : nat }.

Record state := mkst {
  thr   : nat -> option (list bool);  (** active threads and their paths *)
  chk   : nat -> chunk;               (** chunk table *)
  ach   : nat -> nat;                 (** the chunk of an address ([HM_getChunkOf]) *)
  wd    : nat -> word;                (** the word at an address ([getHeader]) *)
  ents  : list (loc * entry);         (** every entry, with where it is *)
  gc    : nat;                        (** number of local collections so far (a ghost) *)
  fresh : nat                         (** every id at or above it is unused *)
}.

Definition upd {A} (f : nat -> A) (x : nat) (v : A) : nat -> A :=
  fun y => if Nat.eqb y x then v else f y.

Definition active (s : state) (t : nat) : Prop := thr s t <> None.
Definition path (s : state) (t : nat) : list bool :=
  match thr s t with Some p => p | None => [] end.
Definition cur (s : state) (t : nat) : nat := S (length (path s t)).
(** The depth of the heap of the lowest common ancestor of two threads: the depth of the
    fork that separates them. *)
Definition fd (s : state) (t x : nat) : nat := S (lcp (path s t) (path s x)).
Definition chunk_of (s : state) (a : nat) : chunk := chk s (ach s a).

Definition set_thr (s : state) f := mkst f (chk s) (ach s) (wd s) (ents s) (gc s) (fresh s).
Definition set_chk (s : state) f := mkst (thr s) f (ach s) (wd s) (ents s) (gc s) (fresh s).
Definition set_wd (s : state) f := mkst (thr s) (chk s) (ach s) f (ents s) (gc s) (fresh s).
Definition set_ents (s : state) l := mkst (thr s) (chk s) (ach s) (wd s) l (gc s) (fresh s).

(** [pinObjectInfo] ([pin.c:82-133]): the unpin depth only goes down. *)
Definition newpin (p : option nat) (u : nat) : nat :=
  match p with None => u | Some x => Nat.min x u end.

(** ** Allocation *)

(** A new chunk at the thread's depth, labelled with its path, with one object. *)
Definition alloc_post (s : state) (t : nat) : state :=
  let n := fresh s in
  mkst (thr s) (upd (chk s) n (mkchunk t (cur s t) Live (path s t))) (upd (ach s) n n)
       (upd (wd s) n (WObj n None)) (ents s) (gc s) (S n).

(** A new object in a live chunk of the thread (any depth: the left side of a fork keeps
    allocating in the parent's chunk). *)
Definition alloc_in_post (s : state) (c : nat) : state :=
  let n := fresh s in
  mkst (thr s) (chk s) (upd (ach s) n c) (upd (wd s) n (WObj n None)) (ents s) (gc s) (S n).

(** ** Joins: the child's chain is zipped into the parent's ([HM_HH_zip],
    [hierarchical-heap.c:200-241]) and the heap at the joined depth [F+1] is promoted into
    depth [F] ([HM_HH_promoteChunks], [:364-413]).  Heaps and their suspect lists move together
    (C5).  [J] marks the joining threads, [p] the one that goes on. *)

Definition promote (F d : nat) : nat := if Nat.eqb d (S F) then F else d.

Definition mvchunk (J : nat -> bool) (p F : nat) (ch : chunk) : chunk :=
  if J (cown ch) then mkchunk p (promote F (cdep ch)) (cst ch) (clab ch) else ch.

Definition mvloc (J : nat -> bool) (p F : nat) (l : loc) : loc :=
  if J (lt l) then mkloc (lk l) p (promote F (lL l)) else l.

Definition mvent (J : nat -> bool) (p F : nat) (x : loc * entry) : loc * entry :=
  (mvloc J p F (fst x), snd x).

Definition join_post (s : state) (J : nat -> bool) (p : nat) (q : list bool) (F : nat) : state :=
  mkst (fun x => if J x then (if Nat.eqb x p then Some q else None) else thr s x)
       (fun c => mvchunk J p F (chk s c)) (ach s) (wd s)
       (map (mvent J p F) (ents s)) (gc s) (fresh s).

(** A join happens with no grain output of the joining threads at the joined depth or
    deeper: the parallel clear commits its outputs before the thread goes on
    ([Scheduler.sml:1014-1023]); the joins inside [processLoop] are at the clear's depth,
    above every output. *)
Definition out_ok (s : state) (J : nat -> bool) (F : nat) : Prop :=
  forall l e, In (l, e) (ents s) -> lk l = KOut -> J (lt l) = true -> lL l < F.

(** ** Local collections *)

(** A thread in the middle of a clear or an entangled read is not collecting. *)
Definition busy (s : state) (t : nat) : Prop :=
  exists l e, In (l, e) (ents s) /\ lt l = t /\ (lk l = KHeldC \/ lk l = KHeldE).

(** The collection's scope, depths [m .. cur T]: the thread claims one more level per
    successful pop of its deque's bottom ([hierarchical-heap-collection.c:231-263],
    [local-scope.c:7-16]); a pop fails at a fork whose other side has been stolen.  "The fork
    of [T] at depth [d] has a thread on its other side" is "some other active thread [x]
    has [fd T x = d]". *)
Definition scope_ok (s : state) (T m : nat) : Prop :=
  1 <= m /\ m <= cur s T /\
  forall d, m <= d -> d < cur s T -> forall x, x <> T -> active s x -> fd s T x <> d.

(** C1, C2: a pinned object is not copied; it is unpinned (and may then be copied) only if
    its unpin depth is at least its depth ([pin.c:169-184], [hierarchical-heap-collection.c:
    1062-1069, 1327]). *)
Definition unpinnable (pin : option nat) (d : nat) : Prop :=
  match pin with None => True | Some ud => d <= ud end.

Definition copyable (s : state) (T m a : nat) : Prop :=
  cst (chunk_of s a) = Live /\ cown (chunk_of s a) = T /\ m <= cdep (chunk_of s a) /\
  cdep (chunk_of s a) <= cur s T /\
  exists o pin, wd s a = WObj o pin /\ unpinnable pin (cdep (chunk_of s a)).

(** [cp]: the objects the collection copies (reached, not pinned or unpinned by it).
    [up]: objects it unpins without copying.  Any choice is allowed: the model does not
    track pointers, so reachability is free. *)
Definition collect_pre (s : state) (T m : nat) (cp up : list nat) : Prop :=
  active s T /\ ~ busy s T /\ scope_ok s T m /\
  (forall a, In a cp -> copyable s T m a) /\ (forall a, In a up -> copyable s T m a).

Definition inb (x : nat) (l : list nat) : bool := existsb (Nat.eqb x) l.

(** The copy of address [a] is address [fresh + a], alone in chunk [fresh + a]. *)
Definition isnew (s : state) (cp : list nat) (x : nat) : bool :=
  (fresh s <=? x) && inb (x - fresh s) cp.

Definition copyword (w : word) : word :=
  match w with WObj o _ => WObj o None | _ => w end.

(** The words after the copying ([relocateObject], [:1106-1153]): forwarding pointers at
    the copied objects, the copies (unpinned, same object), the unpinned objects. *)
Definition cwd (s : state) (G : nat) (cp up : list nat) (x : nat) : word :=
  if inb x cp then WFwd (fresh s + x) G
  else if isnew s cp x then copyword (wd s (x - fresh s))
  else if inb x up then copyword (wd s x)
  else wd s x.

Definition cach (s : state) (cp : list nat) (x : nat) : nat :=
  if isnew s cp x then x else ach s x.

(** The from-space chunks: live chunks of [T]'s chain at depths [m .. cur T]. *)
Definition in_from (s : state) (T m : nat) (ch : chunk) : bool :=
  (cown ch =? T) && (m <=? cdep ch) && (cdep ch <=? cur s T) && st_eqb (cst ch) Live.

(** [fate c]: what the collection does with a from-space chunk: frees it ([:744]), retires
    it to EBR ([:738-741]) or keeps it, pinned, in the heap ([:794-805]).  Any choice. *)
Definition cchk (s : state) (T m : nat) (cp : list nat) (fate : nat -> status) (c : nat) : chunk :=
  if isnew s cp c then
    mkchunk T (cdep (chunk_of s (c - fresh s))) Live (clab (chunk_of s (c - fresh s)))
  else if in_from s T m (chk s c) then
    mkchunk (cown (chk s c)) (cdep (chk s c)) (fate c) (clab (chk s c))
  else chk s c.

(** [suspectChunkInFromSpace] ([:1167-1186]): depth in the collection's range and level
    head the from-space heap of that depth.  A live or retired chunk of [T]'s chain passes;
    so does a chunk kept by an earlier collection. *)
Definition scope_test (s : state) (T m : nat) (ch : chunk) : bool :=
  (cown ch =? T) && (m <=? cdep ch) && (cdep ch <=? cur s T) && negb (st_eqb (cst ch) Dead).

(** The lists the suspects pass walks: every heap of the chain with depth >= minDepth
    ([:677-680]). *)
Definition walkedb (T m : nat) (l : loc) : bool :=
  kind_eqb (lk l) KList && (lt l =? T) && (m <=? lL l).

(** [copySuspect] ([:1195-1281]) on one entry: a dead cell drops it ([:1207]); a header keeps
    it ([:1272-1280]); a forwarding pointer is followed if the scope test passes ([:1243-1253];
    the entry for the copy goes to the same depth, [toSpaceHH(toDepth)], [:1274-1280]), and
    dropped otherwise ([:1245-1248]).  The pass runs after all the copying ([:677-693]). *)
Definition pass (s : state) (T m : nat) (cp up : list nat) (x : loc * entry) : list (loc * entry) :=
  let (l, e) := x in
  if walkedb T m l then
    let ch := chunk_of s (ea e) in
    if st_eqb (cst ch) Dead then []
    else match cwd s (gc s) cp up (ea e) with
         | WFwd a' _ => if scope_test s T m ch then [(l, mkent a' (eo e))] else []
         | _ => [(l, e)]
         end
  else [(l, e)].

Definition collect_post (s : state) (T m : nat) (cp up : list nat) (fate : nat -> status) : state :=
  mkst (thr s) (cchk s T m cp fate) (cach s cp) (cwd s (gc s) cp up)
       (flat_map (pass s T m cp up) (ents s)) (S (gc s)) (fresh s + fresh s).

(** ** The parallel clear's take ([ES_takeClearSet]): the list leaves the heap. *)
Definition take_ent (t D : nat) (x : loc * entry) : loc * entry :=
  if kind_eqb (lk (fst x)) KList && (lt (fst x) =? t) && (lL (fst x) =? D)
  then (mkloc KCS t D, snd x) else x.

(** ** Steps

    [wbok s a u] restricts the unpin depth [u] that the write barrier's entangled branch
    ([assign.c:213-217]) computes for its source [a].  [wb_code] is the code (no
    restriction); [wb_bounded] is [u <= ] the source's depth. *)
Inductive step (wbok : state -> nat -> nat -> Prop) : state -> state -> Prop :=
| SAlloc s t :
    active s t -> step wbok s (alloc_post s t)
| SAllocIn s t c :
    active s t -> cst (chk s c) = Live -> cown (chk s c) = t -> step wbok s (alloc_in_post s c)
| SForkLocal s t p b :
    (** a fork whose right side is not stolen (it runs later on the same thread) *)
    thr s t = Some p -> step wbok s (set_thr s (upd (thr s) t (Some (p ++ [b]))))
| SForkSteal s t t' p :
    thr s t = Some p -> thr s t' = None ->
    step wbok s (set_thr s (upd (upd (thr s) t (Some (p ++ [false]))) t' (Some (p ++ [true]))))
| SJoinLocal s t p b :
    thr s t = Some (p ++ [b]) ->
    (forall x px, x <> t -> thr s x = Some px -> ~ prefix p px) ->
    out_ok s (Nat.eqb t) (S (length p)) ->
    step wbok s (join_post s (Nat.eqb t) t p (S (length p)))
| SJoinSteal s p c q :
    thr s p = Some (q ++ [false]) -> thr s c = Some (q ++ [true]) ->
    out_ok s (fun x => Nat.eqb p x || Nat.eqb c x) (S (length q)) ->
    step wbok s (join_post s (fun x => Nat.eqb p x || Nat.eqb c x) p q (S (length q)))
| SWB s t a o pin :
    (** the write barrier's down-pointer branch: an entry for the destination, which is in
        the writer's heap or an ancestor's, at its depth [dd] ([assign.c:172-210]) *)
    active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
    (cown (chunk_of s a) = t \/ cdep (chunk_of s a) <= fd s t (cown (chunk_of s a))) ->
    step wbok s (set_ents s ((mkloc KList t (cdep (chunk_of s a)), mkent a o) :: ents s))
| SPin s t a o pin ud :
    (** any pin: [PIN_DOWN] for a down pointer ([assign.c:187]), the objects
        [make_entangled] reaches; the unpin depth only goes down *)
    active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
    step wbok s (set_wd s (upd (wd s) a (WObj o (Some (newpin pin ud)))))
| SEnt1 s t a o pin u L :
    (** an entangled read of an object of a concurrent thread's heap: pin with
        [u = lcaHeapDepth(reader, label)] ([decheck.c:473-502]), the entry to depth [L]
        ([decheck.c:448-451, 517-519]: [min(old, u)] or [u]) *)
    active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
    cown (chunk_of s a) <> t -> fd s t (cown (chunk_of s a)) < cdep (chunk_of s a) ->
    u = lca (path s t) (clab (chunk_of s a)) -> newpin pin u <= L -> L <= u ->
    step wbok s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                      ((mkloc KHeldE t L, mkent a o) :: ents s) (gc s) (fresh s))
| SEnt2 s l1 l2 t L e :
    ents s = l1 ++ (mkloc KHeldE t L, e) :: l2 ->
    step wbok s (set_ents s (l1 ++ (mkloc KList t L, e) :: l2))
| SWBE s t a o pin b u L :
    (** the write barrier's entangled branch: the source [a] is ordered for the writer (its
        heap or an ancestor's), the destination [b] is not; [manage_entangled(src,
        label(dst))]: [u = lcaHeapDepth(label(dst), label(src))] ([assign.c:213-217]) *)
    active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
    (cown (chunk_of s a) = t \/ cdep (chunk_of s a) <= fd s t (cown (chunk_of s a))) ->
    cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
    fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
    u = lca (clab (chunk_of s b)) (clab (chunk_of s a)) -> wbok s a u ->
    newpin pin u <= L -> L <= u ->
    step wbok s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                      ((mkloc KList t L, mkent a o) :: ents s) (gc s) (fresh s))
| SDrop s l1 l2 l e :
    (** a dead cell, a forwarding pointer, a successful CAS: the entry is dropped *)
    ents s = l1 ++ (l, e) :: l2 -> lk l = KList \/ lk l = KHeldC \/ lk l = KCS ->
    step wbok s (set_ents s (l1 ++ l2))
| SClearMove s l1 l2 t D e o ud :
    (** [clear_suspect], not ready: to the list at the unpin depth ([:296-302]) *)
    ents s = l1 ++ (mkloc KList t D, e) :: l2 -> wd s (ea e) = WObj o (Some ud) -> ud < D ->
    step wbok s (set_ents s (l1 ++ (mkloc KList t ud, e) :: l2))
| SClearRead s l1 l2 t D e :
    ents s = l1 ++ (mkloc KList t D, e) :: l2 ->
    step wbok s (set_ents s (l1 ++ (mkloc KHeldC t D, e) :: l2))
| SClearRestore s l1 l2 t D e :
    (** the CAS failed: the entry goes back, whatever the word is now ([:314-317]) *)
    ents s = l1 ++ (mkloc KHeldC t D, e) :: l2 ->
    step wbok s (set_ents s (l1 ++ (mkloc KList t D, e) :: l2))
| STake s t D :
    step wbok s (set_ents s (map (take_ent t D) (ents s)))
| SGrainOut s l1 l2 t D e o ud :
    (** [clear_suspect_par_safe], not ready: to the output at the unpin depth ([:541-547]) *)
    ents s = l1 ++ (mkloc KCS t D, e) :: l2 -> wd s (ea e) = WObj o (Some ud) -> ud < D ->
    step wbok s (set_ents s (l1 ++ (mkloc KOut t ud, e) :: l2))
| SCommit s l1 l2 t u e :
    (** [ES_commitFinishedClearSetGrain] ([:608-623]) *)
    ents s = l1 ++ (mkloc KOut t u, e) :: l2 ->
    step wbok s (set_ents s (l1 ++ (mkloc KList t u, e) :: l2))
| SCollect s T m cp up fate :
    collect_pre s T m cp up -> step wbok s (collect_post s T m cp up fate)
| SFree s c :
    (** any free: CC sweep, EBR, a collection's from-space *)
    cst (chk s c) <> Dead ->
    step wbok s (set_chk s (upd (chk s) c (mkchunk (cown (chk s c)) (cdep (chk s c)) Dead (clab (chk s c))))).

(** The start: one thread (the root, path [], depth 1), nothing allocated. *)
Definition s0 : state :=
  mkst (fun x => if Nat.eqb x 0 then Some [] else None) (fun _ => nochunk) (fun _ => 0)
       (fun _ => WNone) [] 0 0.

Inductive reachable (wbok : state -> nat -> nat -> Prop) : state -> Prop :=
| r_init : reachable wbok s0
| r_step s s' : reachable wbok s -> step wbok s s' -> reachable wbok s'.

Definition wb_code : state -> nat -> nat -> Prop := fun _ _ _ => True.
Definition wb_bounded : state -> nat -> nat -> Prop := fun s a u => u <= cdep (chunk_of s a).
