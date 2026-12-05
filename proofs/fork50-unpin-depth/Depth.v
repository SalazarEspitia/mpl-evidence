(** * The unpin depth of [manage_entangled], and the cap of fork PR 50 (upstream PR 293).

    Issue MPLLang/mpl#270: [manage_entangled] takes its unpin depth from two chunk labels
    ([lcaHeapDepth(reader, allocator)], [decheck.c:484] at ad125186b).  A label is the path
    of the task that made the chunk, and it outlives the heap level: after joins the
    chunk's objects are in an ancestor's heap, and a later task can have the same path.
    The fix (358949955, [decheck.c:489-492]) caps the depth by the source's current heap
    depth and by the running thread's depth.

    Three parts.
    - Part 1, labels.  A heap is a node of the task tree (a path); an object's label
      extends its heap's node.  The label-derived depth capped by the two objects' depths
      IS the depth of the lowest common ancestor of the two heaps ([cap_is_heap_lca]).
      From it: on the write barrier's entangled branch the capped depth of the PR is that
      depth ([wb_cap_exact]) and is within the source and the thread; on the read
      barriers the cap changes nothing ([read_cap_noop]); main's depth can exceed the
      thread ([i270_main]); the thread's cap alone leaves it deeper than the source
      ([i270_thread_cap_only]); the proposed fix 1 of ENT's hole 1 needs the destination's
      cap as well ([fix1_needs_dst]) and with it is the common ancestor's depth capped by
      the thread ([fix1_exact]); the caps commute ([fix1_commutes]).
    - Part 2, the walk.  Every depth [make_entangled] passes to [HM_HH_getHeapAtDepth] is
      at most the depth [manage_entangled] started with ([manage_adds_le]).
    - Part 3, the thread's chain.  A thread's heap chain with [HM_HH_getHeapAtDepth],
      [HM_HH_extend], the fork and [HM_HH_promoteChunks].  "No heap deeper than the thread"
      is kept by every step when [HM_HH_getHeapAtDepth] is called within the thread's depth
      ([chain_inv]); then a fork's join point is allocated at the forking depth, outside
      every local collection of the left branch while the right is stolen
      ([jp_not_in_left_scope]).  Main's run of issue 270 breaks it and the next fork's join
      point is in the left branch's scope ([i270_chain_main]); with the cap it is not
      ([i270_chain_cap]).

    Depths: 1 is the root heap; a task of path [p] has depth [S (length p)]. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.

(** ** Part 1: labels *)

Fixpoint lcp (p q : list bool) : nat :=
  match p, q with
  | a :: p', b :: q' => if Bool.eqb a b then S (lcp p' q') else 0
  | _, _ => 0
  end.

(** [lcaHeapDepth] ([decheck.c:273-291]): the common prefix's length plus one; for equal
    paths the code returns [tree_depth + 1], the same number ([lca_same]). *)
Definition lca (p q : list bool) : nat := S (lcp p q).

Definition prefix (p q : list bool) : Prop := exists r, q = p ++ r.

Lemma lcp_refl p : lcp p p = length p.
Proof.
  induction p as [|a p IH]; simpl; [reflexivity|].
  destruct a; simpl; rewrite IH; reflexivity.
Qed.

Theorem lca_same p : lca p p = S (length p).
Proof. unfold lca. rewrite lcp_refl. reflexivity. Qed.

Lemma lcp_comm p q : lcp p q = lcp q p.
Proof.
  revert q. induction p as [|a p IH]; intros [|b q]; simpl; try reflexivity.
  destruct a, b; simpl; try reflexivity; rewrite IH; reflexivity.
Qed.

Lemma lcp_le_l p q : lcp p q <= length p.
Proof.
  revert q. induction p as [|a p IH]; intros [|b q]; simpl; try lia.
  destruct (Bool.eqb a b); [specialize (IH q)|]; lia.
Qed.

Lemma lcp_le_r p q : lcp p q <= length q.
Proof. rewrite lcp_comm. apply lcp_le_l. Qed.

Lemma not_prefix_lcp p q : ~ prefix p q -> lcp p q < length p.
Proof.
  revert q. induction p as [|a p IH]; intros q H.
  - exfalso. apply H. exists q. reflexivity.
  - destruct q as [|b q]; simpl; [lia|].
    destruct (Bool.eqb a b) eqn:E; [|lia].
    apply Bool.eqb_prop in E. subst b.
    assert (Hn : ~ prefix p q).
    { intros [r Hr]. apply H. exists r. rewrite Hr. reflexivity. }
    specialize (IH q Hn). lia.
Qed.

(** Two heaps whose nodes part before the end of the first: longer labels part at the same
    place, unless the second node is an ancestor of the first. *)
Lemma lcp_ext n1 n2 r1 r2 :
  lcp n1 n2 < length n1 -> Nat.min (lcp (n1 ++ r1) (n2 ++ r2)) (length n2) = lcp n1 n2.
Proof.
  revert n2. induction n1 as [|a n1 IH]; intros n2 H.
  - cbn [lcp length] in H. lia.
  - destruct n2 as [|b n2].
    + cbn [length lcp]. lia.
    + cbn [app length lcp] in *. revert H. destruct (Bool.eqb a b); intros H.
      * assert (IH' := IH n2 ltac:(lia)). lia.
      * lia.
Qed.

(** The label-derived depth, capped by both objects' depths, is the depth of the lowest
    common ancestor of the two heaps, whatever the labels' tails. *)
Theorem cap_is_heap_lca n1 n2 r1 r2 :
  Nat.min (lca (n1 ++ r1) (n2 ++ r2)) (Nat.min (S (length n1)) (S (length n2))) = lca n1 n2.
Proof.
  unfold lca. revert n2. induction n1 as [|a n1 IH]; intros n2.
  - cbn [length lcp]. lia.
  - destruct n2 as [|b n2].
    + cbn [length lcp]. lia.
    + cbn [app length lcp]. destruct (Bool.eqb a b); [|lia].
      specialize (IH n2). lia.
Qed.

(** The cap of 358949955 ([decheck.c:489-492]): by the source's depth unless it is 0 (the
    global heap), then by the thread's depth. *)
Definition cap (u0 sd cur : nat) : nat :=
  Nat.min (if sd =? 0 then u0 else Nat.min u0 sd) cur.

Lemma cap_le_u0 u0 sd cur : cap u0 sd cur <= u0.
Proof. unfold cap. destruct (sd =? 0); lia. Qed.

Lemma cap_le_cur u0 sd cur : cap u0 sd cur <= cur.
Proof. unfold cap. lia. Qed.

Lemma cap_le_src u0 sd cur : sd <> 0 -> cap u0 sd cur <= sd.
Proof. unfold cap. intros H. apply Nat.eqb_neq in H. rewrite H. lia. Qed.

Lemma cap_S u0 d cur : cap u0 (S d) cur = Nat.min (Nat.min u0 (S d)) cur.
Proof. reflexivity. Qed.

(** The write barrier's entangled branch ([assign.c:213-217]): the source (heap [nc], label
    [nc ++ rc]) is ordered for the writer (path [pv]), so its heap is an ancestor's; the
    destination (heap [nh], label [nh ++ rh]) is not.  The capped depth is the depth of the
    lowest common ancestor of the two heaps, and it is within the source and the thread. *)
Theorem wb_cap_exact pv nc rc nh rh :
  prefix nc pv -> ~ prefix nh pv ->
  cap (lca (nh ++ rh) (nc ++ rc)) (S (length nc)) (S (length pv)) = lca nh nc /\
  lca nh nc <= S (length nc) /\ lca nh nc <= S (length pv).
Proof.
  intros Hc Hh.
  assert (Hlen : length nc <= length pv).
  { destruct Hc as [r Hr]. rewrite Hr, length_app. lia. }
  assert (Hn : ~ prefix nh nc).
  { intros [r Hr]. destruct Hc as [r' Hr']. apply Hh. exists (r ++ r').
    rewrite Hr', Hr. symmetry. apply app_assoc. }
  pose proof (not_prefix_lcp nh nc Hn) as Hlt.
  pose proof (lcp_ext nh nc rh rc Hlt) as He.
  pose proof (lcp_le_r nh nc) as Hr.
  rewrite cap_S. unfold lca. repeat split; lia.
Qed.

(** The thread's cap does not bind on that branch once the source's is applied. *)
Corollary wb_thread_cap_redundant pv nc rc nh rh :
  prefix nc pv -> ~ prefix nh pv ->
  Nat.min (lca (nh ++ rh) (nc ++ rc)) (S (length nc)) = lca nh nc.
Proof.
  intros Hc Hh. destruct (wb_cap_exact pv nc rc nh rh Hc Hh) as [E [H1 H2]].
  assert (Hlen : length nc <= length pv).
  { destruct Hc as [r Hr]. rewrite Hr, length_app. lia. }
  rewrite cap_S in E. lia.
Qed.

(** The read barriers ([assign.c:28], [:66]): the reader is the running thread (label = its
    path), the object read (heap [nc]) is not ordered for it, and no heap is below a
    running thread.  The label-derived depth is already the fork's depth: the cap changes
    nothing. *)
Theorem read_cap_noop pv nc rc :
  ~ prefix nc pv -> ~ prefix pv nc ->
  cap (lca pv (nc ++ rc)) (S (length nc)) (S (length pv)) = lca pv (nc ++ rc) /\
  lca pv (nc ++ rc) = lca pv nc.
Proof.
  intros H1 H2.
  pose proof (not_prefix_lcp nc pv H1) as L1. pose proof (not_prefix_lcp pv nc H2) as L2.
  pose proof (lcp_ext pv nc [] rc L2) as E1. rewrite app_nil_r in E1.
  rewrite (lcp_comm nc pv) in L1.
  pose proof (lcp_le_l pv (nc ++ rc)) as B.
  rewrite cap_S. unfold lca. split; lia.
Qed.

(** Issue 270's write ([wb-entangled-unpin-depth.md] section 3): X was allocated by A (path
    L.L.L) and is in E's heap (path L, depth 2); D by T (path L.L.L, depth 4); the writer W
    has path L.R (depth 3).  [false] is L. *)
Definition L := false.
Definition R := true.

Theorem i270_main :
  lca [L; L; L] [L; L; L] = 4 /\ S (length [L; R]) = 3 /\ S (length [L]) = 2.
Proof. vm_compute. repeat split. Qed.

Theorem i270_cap : cap (lca [L; L; L] [L; L; L]) 2 3 = 2 /\ lca [L; L; L] [L] = 2.
Proof. vm_compute. repeat split. Qed.

(** The thread's cap alone gives 3: within the thread, deeper than the source. *)
Theorem i270_thread_cap_only : Nat.min (lca [L; L; L] [L; L; L]) 3 = 3.
Proof. vm_compute. reflexivity. Qed.

(** Without the caps the depth is at least the common ancestor's, never less: main's depth
    is wrong only by being too deep, when the labels agree beyond the heaps. *)
Theorem main_ge_heap_lca n1 n2 r1 r2 : lca n1 n2 <= lca (n1 ++ r1) (n2 ++ r2).
Proof. pose proof (cap_is_heap_lca n1 n2 r1 r2). lia. Qed.

(** *** Fix 1 of ENT's hole 1

    The write barrier's last branch ([assign.c:222-224]: the source is not ordered for the
    writer) does nothing in the code.  Fix 1 calls [manage_entangled(src, label(dst))] there
    with the depth capped by the destination's depth as well. *)
Definition fix1 (u0 sd cur dd : nat) : nat := Nat.min (cap u0 sd cur) dd.

Theorem fix1_exact (pv : list bool) nc rc nh rh :
  fix1 (lca (nh ++ rh) (nc ++ rc)) (S (length nc)) (S (length pv)) (S (length nh))
  = Nat.min (lca nh nc) (S (length pv)).
Proof. unfold fix1. rewrite cap_S. pose proof (cap_is_heap_lca nh nc rh rc). lia. Qed.

Corollary fix1_le_heap_lca (pv : list bool) nc rc nh rh :
  fix1 (lca (nh ++ rh) (nc ++ rc)) (S (length nc)) (S (length pv)) (S (length nh)) <= lca nh nc.
Proof. rewrite fix1_exact. lia. Qed.

(** The order of the caps does not matter: fix 1 on top of the PR's cap is the PR's cap on
    top of fix 1's. *)
Theorem fix1_commutes u0 sd cur dd : sd <> 0 ->
  fix1 u0 sd cur dd = cap (Nat.min u0 dd) sd cur.
Proof. intros H. destruct sd as [|d]; [lia|]. unfold fix1. rewrite !cap_S. lia. Qed.

(** Without the destination's cap the PR's cap is not enough on that branch: h was
    allocated by an earlier task of path L.L and is now in the root heap (depth 1); a (in
    the heap of Z, path L.L, depth 3) is written into h by T (path L.R).  The capped depth
    is 3; the common ancestor of the two heaps is the root, depth 1. *)
Theorem fix1_needs_dst :
  cap (lca ([] ++ [L; L]) ([L; L] ++ [])) 3 3 = 3 /\ lca [] [L; L] = 1 /\
  fix1 (lca ([] ++ [L; L]) ([L; L] ++ [])) 3 3 1 = 1.
Proof. vm_compute. repeat split. Qed.

(** ** Part 2: the walk's depths

    [make_entangled] ([decheck.c:384-458]) at depth [u] on object [x]: unless [x] is
    [PIN_ANY] at or below [u], an immutable [x] has its fields walked at [u], or at [x]'s
    own unpin depth if lower ([:416-421]); then [x], if mutable and not a suspect, is added
    at [HM_HH_getHeapAtDepth(thread, u)] ([:448-451]).  [adds] lists every depth that can
    reach [HM_HH_getHeapAtDepth] (as if every object were mutable and not a suspect). *)
Inductive obj := Obj (mut : bool) (pin : option (nat * bool)) (kids : list obj).

Definition anyle (pin : option (nat * bool)) (u : nat) : bool :=
  match pin with Some (ud, true) => ud <=? u | _ => false end.

Definition newpin (pin : option (nat * bool)) (u : nat) : nat :=
  match pin with None => u | Some (ud, _) => Nat.min ud u end.

Fixpoint adds (fuel u : nat) (x : obj) : list nat :=
  match fuel with
  | 0 => [u]
  | S f =>
    match x with
    | Obj mut pin kids =>
      (if anyle pin u then [] else if mut then [] else flat_map (adds f (newpin pin u)) kids)
        ++ [u]
    end
  end.

Lemma newpin_le pin u : newpin pin u <= u.
Proof. destruct pin as [[ud b]|]; cbn [newpin]; lia. Qed.

Theorem adds_le fuel : forall u x d, In d (adds fuel u x) -> d <= u.
Proof.
  induction fuel as [|f IH]; intros u x d H.
  - cbn [adds] in H. simpl in H. destruct H as [H|H]; [lia | contradiction].
  - destruct x as [mut pin kids]. cbn [adds] in H.
    apply in_app_or in H. destruct H as [H|H].
    + revert H. destruct (anyle pin u); [intros H; simpl in H; contradiction|].
      destruct mut; intros H; [simpl in H; contradiction|].
      apply in_flat_map in H. destruct H as [k [_ Hk]]. apply IH in Hk.
      pose proof (newpin_le pin u). lia.
    + simpl in H. destruct H as [H|H]; [lia | contradiction].
Qed.

(** [manage_entangled] ([decheck.c:490-519] at ad125186b) at the (capped) depth [u]: the
    walk starts at [min(old, u)] ([:500]), or only the root is added at [u] ([:515-518]). *)
Definition manage_adds (fuel u : nat) (x : obj) : list nat :=
  match x with
  | Obj _ pin _ => if anyle pin u then [u] else adds fuel (newpin pin u) x
  end.

Theorem manage_adds_le fuel u x d : In d (manage_adds fuel u x) -> d <= u.
Proof.
  destruct x as [mut pin kids]. unfold manage_adds. destruct (anyle pin u); intros H.
  - simpl in H. destruct H as [H|H]; [lia | contradiction].
  - apply adds_le in H. pose proof (newpin_le pin u). lia.
Qed.

(** With the cap, every depth the barriers pass to [HM_HH_getHeapAtDepth] through
    [manage_entangled] is within the thread. *)
Corollary manage_cap_within_thread fuel u0 sd cur x d :
  In d (manage_adds fuel (cap u0 sd cur) x) -> d <= cur.
Proof. intros H. apply manage_adds_le in H. pose proof (cap_le_cur u0 sd cur). lia. Qed.

(** ** Part 3: the thread's heap chain

    [chain]: the depths of the heaps of a thread's chain, head first, strictly decreasing
    ([thread->hierarchicalHeap], [nextAncestor]).  [cur]: [thread->currentDepth]. *)
Record thread := mkth { cur : nat; chain : list nat }.

(** [HM_HH_getHeapAtDepth] ([hierarchical-heap.c:567-591]): find the heap at depth [d], or
    make one and link it at its place.  The release runtime has no check of
    [d <= currentDepth] ([:571] is an assertion). *)
Fixpoint insert (d : nat) (c : list nat) : list nat :=
  match c with
  | [] => [d]
  | h :: t => if d <? h then h :: insert d t else if d =? h then h :: t else d :: h :: t
  end.

Definition heap_at (d : nat) (t : thread) : thread := mkth (cur t) (insert d (chain t)).

(** [HM_HH_extend] ([hierarchical-heap.c:608-629]): a new heap at the thread's depth only
    when the head is shallower; otherwise the new chunk goes to the head.  [alloc_depth]:
    the depth the next object is allocated at. *)
Definition hdepth (t : thread) : nat := hd 0 (chain t).
Definition extend (t : thread) : thread :=
  if hdepth t <? cur t then mkth (cur t) (cur t :: chain t) else t.
Definition alloc_depth (t : thread) : nat := hdepth (extend t).

(** A promoted fork ([Scheduler.sml:598-637]): the join point ([incounter] and the two
    slots, [:598-600]) is allocated, then [HH.setDepth (thread, depth + 1)] ([:637]). *)
Definition jp_depth (t : thread) : nat := alloc_depth t.
Definition fork (t : thread) : thread := mkth (S (cur t)) (chain (extend t)).

(** The join's [HM_HH_promoteChunks] ([hierarchical-heap.c:364-413]) and the depth going
    back by one: nothing if the head is shallower than the thread ([:370-375]); else the
    head's depth is decremented when no heap is right above it ([:380-387]), or the head
    is merged into the next heap ([:388-412]). *)
Definition promote (t : thread) : thread :=
  match chain t with
  | [] => mkth (pred (cur t)) []
  | h :: rest =>
    if h <? cur t then mkth (pred (cur t)) (h :: rest)
    else match rest with
         | [] => mkth (pred (cur t)) [pred h]
         | a :: _ => if a <? pred (cur t) then mkth (pred (cur t)) (pred h :: rest)
                     else mkth (pred (cur t)) rest
         end
  end.

(** The chain is strictly decreasing, and no heap of it is deeper than the thread. *)
Fixpoint dec (c : list nat) : Prop :=
  match c with
  | [] => True
  | h :: t => match t with [] => True | a :: _ => a < h end /\ dec t
  end.

Definition CH (t : thread) : Prop := dec (chain t) /\ hdepth t <= cur t.

Lemma insert_hd d c : hd 0 (insert d c) = Nat.max d (hd 0 c).
Proof.
  destruct c as [|h t]; cbn [insert hd]; [lia|].
  destruct (d <? h) eqn:E1.
  - apply Nat.ltb_lt in E1. cbn [hd]. lia.
  - apply Nat.ltb_ge in E1. destruct (d =? h) eqn:E2; cbn [hd].
    + apply Nat.eqb_eq in E2. lia.
    + lia.
Qed.

Lemma insert_dec d c : dec c -> dec (insert d c).
Proof.
  induction c as [|h t IH]; intros Hd.
  - cbn [insert dec]. auto.
  - cbn [dec] in Hd. destruct Hd as [H1 H2]. specialize (IH H2).
    pose proof (insert_hd d t) as Eh. cbn [insert].
    destruct (d <? h) eqn:E1.
    + apply Nat.ltb_lt in E1. cbn [dec]. split; [|exact IH].
      revert Eh. destruct (insert d t) as [|a l]; intros Eh; [exact I|].
      cbv beta iota. cbn [hd] in Eh.
      destruct t as [|b t']; cbv beta iota in H1; cbn [hd] in Eh; lia.
    + apply Nat.ltb_ge in E1. destruct (d =? h) eqn:E2.
      * cbn [dec]. split; assumption.
      * apply Nat.eqb_neq in E2. cbn [dec]. split; [lia|]. split; assumption.
Qed.

(** The steps of a thread on its own chain.  [T_heap_at d]: a call of
    [HM_HH_getHeapAtDepth] with depth [d]. *)
Inductive tstep (ok : thread -> nat -> Prop) : thread -> thread -> Prop :=
| T_heap_at t d : ok t d -> tstep ok t (heap_at d t)
| T_extend t : tstep ok t (extend t)
| T_fork t : tstep ok t (fork t)
| T_join t : 1 < cur t -> tstep ok t (promote t).

(** "Within the thread": what the cap gives ([manage_cap_within_thread]), and what the
    other callers give when the chain is right (the depth of a heap of the chain, or of an
    ancestor: [assign.c:197], [:209], [entanglement-suspects.c:61], [:354],
    [garbage-collection.c:81], [hierarchical-heap.c:1110], [thread.c:194]). *)
Definition within (t : thread) (d : nat) : Prop := d <= cur t.

Lemma dec_cons_cur t : hd 0 (chain t) < cur t -> dec (chain t) -> dec (cur t :: chain t).
Proof.
  intros E Hd. cbn [dec]. split; [|exact Hd].
  revert E. destruct (chain t) as [|a l]; intros E; [exact I | exact E].
Qed.

Theorem chain_inv t t' : CH t -> tstep within t t' -> CH t'.
Proof.
  intros [Hd Hh] Hs. unfold hdepth in Hh. destruct Hs as [t d Hok|t|t|t Hc]; unfold CH, hdepth.
  - cbn [heap_at chain cur]. rewrite insert_hd. unfold within in Hok.
    split; [apply insert_dec; exact Hd | lia].
  - unfold extend, hdepth. destruct (hd 0 (chain t) <? cur t) eqn:E.
    + apply Nat.ltb_lt in E. cbn [chain cur hd]. split; [apply dec_cons_cur; assumption | lia].
    + split; assumption.
  - unfold fork, extend, hdepth. destruct (hd 0 (chain t) <? cur t) eqn:E.
    + apply Nat.ltb_lt in E. cbn [chain cur hd]. split; [apply dec_cons_cur; assumption | lia].
    + cbn [chain cur]. split; [exact Hd | lia].
  - revert Hd Hh. unfold promote. destruct (chain t) as [|h rest]; intros Hd Hh.
    + cbn [chain cur dec hd]. split; [exact I | lia].
    + cbn [dec] in Hd. cbn [hd] in Hh. destruct Hd as [H1 H2].
      destruct (h <? cur t) eqn:E.
      * apply Nat.ltb_lt in E. cbn [chain cur dec hd]. split; [split; assumption | lia].
      * apply Nat.ltb_ge in E. destruct rest as [|a rest'].
        -- cbn [chain cur dec hd]. split; [split; exact I | lia].
        -- simpl in H1. cbv beta iota. destruct (a <? pred (cur t)) eqn:E2.
           ++ apply Nat.ltb_lt in E2. cbn [chain cur hd].
              split; [split; [lia | exact H2] | lia].
           ++ cbn [chain cur hd]. split; [exact H2 | lia].
Qed.

Inductive treach (ok : thread -> nat -> Prop) (t0 : thread) : thread -> Prop :=
| tr_init : treach ok t0 t0
| tr_step t t' : treach ok t0 t -> tstep ok t t' -> treach ok t0 t'.

Theorem chain_inv_reach t0 t : CH t0 -> treach within t0 t -> CH t.
Proof. intros H0 Hr. induction Hr; [exact H0 | eapply chain_inv; eauto]. Qed.

(** Under [CH] an object is allocated at the thread's depth, so a fork's join point is at
    the forking depth. *)
Theorem alloc_at_cur t : CH t -> alloc_depth t = cur t.
Proof.
  intros [Hd Hh]. unfold alloc_depth, extend, hdepth in *.
  destruct (hd 0 (chain t) <? cur t) eqn:E.
  - cbn [chain hd]. reflexivity.
  - apply Nat.ltb_ge in E. lia.
Qed.

(** A local collection of a thread at depth [c] with scope [m .. c]
    ([hierarchical-heap-collection.c:254-311]) collects the heaps of its chain at those
    depths.  While the other side of the fork at depth [f] runs, [f < m] (C4 of
    [proofs/weakcells-forward]; [local-scope.c:7-16]).  A join point made by a fork at
    depth [cur t] is then outside every such scope. *)
Definition in_scope (m c d : nat) : Prop := m <= d /\ d <= c.

Theorem jp_not_in_left_scope t m c :
  CH t -> cur t < m -> ~ in_scope m c (jp_depth t).
Proof.
  intros H Hm Hs. unfold in_scope, jp_depth in Hs. rewrite (alloc_at_cur t H) in Hs. lia.
Qed.

(** *** Issue 270's run on the chain

    W's thread is at depth 3 with heaps at depths 3 and 2.  Main: the write adds X's entry
    at depth 4.  At W's join its chain is zipped with the left side's ([HM_HH_zip]; the left
    side has heaps at depths 3 and 2, so the zip adds no depth) and promoted, and E goes on
    at depth 2 with it. *)
Definition w0 : thread := mkth 3 [3; 2].

Definition main_run : thread := promote (heap_at 4 w0).     (* E after the join *)
Definition cap_run : thread := promote (heap_at 2 w0).

(** Main: the head (3) is deeper than the thread (2); the next fork's join point is
    allocated at depth 3, the depth of the left branch, whose local collections have scope
    3 .. 3 while the right side is stolen: the join point is in scope. *)
Theorem i270_chain_main :
  ~ within w0 4 /\ main_run = mkth 2 [3; 2] /\ ~ CH main_run /\
  jp_depth main_run = 3 /\ cur (fork main_run) = 3 /\ in_scope 3 3 (jp_depth main_run).
Proof.
  unfold within, CH, in_scope, hdepth. vm_compute.
  repeat split; try lia; try (intros [_ H]; lia).
Qed.

(** With the cap: the entry goes to depth 2; the chain is right, the join point is at
    depth 2, above the left branch's scope. *)
Theorem i270_chain_cap :
  within w0 2 /\ cap_run = mkth 2 [2] /\ CH cap_run /\ jp_depth cap_run = 2 /\
  ~ in_scope 3 3 (jp_depth cap_run).
Proof.
  unfold within, CH, in_scope, hdepth. vm_compute.
  repeat split; try lia; try (intros [H _]; lia).
Qed.
