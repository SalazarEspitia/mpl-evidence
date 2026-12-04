(** * Lazy steals, objects of a third thread's heap, and depth 0 (added on 2026-12-03).

    Walk.v proves the walk's theorems under a premise on the scheduler ([sched_sf]: the
    forks of a thread's path that have a thread on their other side are closed downwards),
    for a model that steals a fork at the fork.  Its "What remains" lists three gaps; this
    file closes them in the model.  LAZY-NOTES.md has the code reading.

    1. Lazy steals.  MaPLe's spork scheduler doesn't fork at a [par]: the frame waits on the
       stack, unpromoted.  At a heartbeat the runtime promotes the oldest promotable frame
       ([GC_HH_forkThread], [thread.c:499]): the scheduler pushes the right side on the
       worker's deque at the thread's current depth and the thread goes one deeper
       ([Scheduler.sml:636-637]).  A thief takes the deque's top, the shallowest entry
       ([abp-deque.c:110-142]).  At the frame's join the thread pops the deque's bottom: if
       that succeeds the right side was not stolen and the thread joins alone
       ([Scheduler.sml:793-805]); if not, it waits for the thief and joins with it
       ([:826-862]).  Here: a layer over the model's state with, per thread, the frames of
       its stack and its deque; the steps [L_spork], [L_seq], [L_promote], [L_steal],
       [L_join_fast], [L_join_slow].  The deque's shape is an invariant ([LQ]), [sched_sf]
       follows from it ([lazy_sched_sf]), and with it the walk's theorems.  None of this
       depends on which frame a promotion takes.  What depends on it is the scheduler
       itself: with oldest-first, the entry a join pops is the joining frame's own
       ([fast_join_own]); with any frame, a run reaches a join that pops another frame's
       entry while its own right side runs on a thief ([young_double_run]), and then a
       frame that no join step can take ([young_stuck]).

    2. Objects the root reaches in a third thread's heap.  [L_walk3], [L_walk3wb]: the
       walk's entry for any live object, under a premise [ent] on the object.  With
       [ent_pinned] (the object is already pinned at or below the fork between the root's
       owner and its own owner: what an entangled pointer held in the root's heap gives),
       the invariant holds with the new case [goodB] of Invariant.v, and such an entry can
       be deeper than the fork between its thread and the object's owner
       ([third_deep_entry]).  With no premise, a run breaks P2 ([third_S_fails],
       [third_P2_fails]).

    3. Depth 0, the global heap.  Chunks of depth 0 ([Z_alloc0]); pins and entries for
       their objects at any depth, which is the cap skipped for a source of depth 0
       ([Z_ent0]); no local collection has depth 0 in its scope ([scope_ok] of Model.v,
       [depth0_out_of_scope], [depth0_stays]) except design E's before the boot
       ([Z_collect0]), which the step allows only when no entry exists (assumption A4, a
       premise here). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve Theorems Runs Cap Walk.

(** ** Lists and paths *)

Lemma repeat_snoc {A} (x : A) n : repeat x n ++ [x] = repeat x (S n).
Proof. induction n as [|n IH]; simpl; [reflexivity | rewrite IH; reflexivity]. Qed.

Lemma seq_cons_inv a n k rest :
  seq a n = k :: rest -> a = k /\ exists n', n = S n' /\ rest = seq (S a) n'.
Proof.
  destruct n as [|n]; simpl; intros H; [discriminate|].
  injection H as E1 E2. split; [exact E1|]. exists n. split; [reflexivity | symmetry; exact E2].
Qed.

Lemma seq_snoc_inv a n rest k :
  seq a n = rest ++ [k] -> exists n', n = S n' /\ rest = seq a n' /\ k = a + n'.
Proof.
  destruct n as [|n]; intros H.
  - simpl in H. destruct rest; discriminate.
  - rewrite seq_S in H. apply app_inj_tail in H as [E1 E2]. exists n. auto.
Qed.

Lemma removelast_seq a F :
  a <= S F -> removelast (seq a (S F - a)) = seq (Nat.min a F) (F - Nat.min a F).
Proof.
  intros H. destruct (Nat.eq_dec a (S F)) as [E|E].
  - subst a. rewrite Nat.sub_diag. rewrite Nat.min_r by lia. rewrite Nat.sub_diag. reflexivity.
  - replace (S F - a) with (S (F - a)) by lia.
    rewrite seq_S, removelast_last. rewrite Nat.min_l by lia. reflexivity.
Qed.

Lemma lcp_app_diff p r r' : lcp (p ++ false :: r) (p ++ true :: r') = length p.
Proof.
  induction p as [|a p IH]; simpl; [reflexivity|]. destruct a; simpl; rewrite IH; reflexivity.
Qed.

Lemma lcp_app_ge (r a b : list bool) : length r <= lcp (r ++ a) (r ++ b).
Proof. induction r as [|c r IH]; simpl; [lia|]. destruct c; simpl; lia. Qed.

Lemma lcp_prefix_ge p x px : prefix p px -> length p <= lcp (p ++ x) px.
Proof. intros [r E]. subst px. apply lcp_app_ge. Qed.

(** ** The layer's state

    [bs]: the model's state.  [dq t]: the deque of the worker that runs thread [t], as the
    depths of its entries, top first; a thread's unstolen promoted forks are on the deque of
    its worker, and a thread changes worker only when that deque is empty (a thread suspended
    for a concurrent collection is pushed at the bottom, [Scheduler.sml:1276], and a thief
    takes the top).  [fr t]: the spork frames of [t]'s stack, oldest first: [None] is an
    unpromoted frame, [Some k] a frame promoted when the thread was at depth [k].  [boot]:
    the scheduler has booted ([Scheduler.sml:1417]). *)
Record lstate := mkl {
  bs : state;
  dq : nat -> list nat;
  fr : nat -> list (option nat);
  boot : bool
}.

Definition setb (ls : lstate) (s' : state) : lstate := mkl s' (dq ls) (fr ls) (boot ls).

(** Which frame a promotion may take, given the frames older than it: only the oldest
    unpromoted one (the code), or any. *)
Definition pol_oldest (older : list (option nat)) : Prop := forall x, In x older -> x <> None.
Definition pol_any (older : list (option nat)) : Prop := True.

(** The premise on an object [a] that the walk reaches outside the chain of the root's owner
    [x]: it is pinned at or below the fork between [x] and its own owner. *)
Definition ent_pinned (s : state) (x a : nat) : Prop :=
  exists o ud, wd s a = WObj o (Some ud) /\ ud <= fd s x (cown (chunk_of s a)).
Definition ent_any (s : state) (x a : nat) : Prop := True.

(** Assumption A4 of design E, as far as this model sees it: no entry exists. *)
Definition A4 (s : state) : Prop := ents s = [].

(** A new chunk of depth 0, with any label ([decheckInit] gives the root's, [chunk.c:109]
    the bogus one), and one object. *)
Definition alloc0_post (s : state) (t : nat) (lab : list bool) : state :=
  let n := fresh s in
  mkst (thr s) (upd (chk s) n (mkchunk t 0 Live lab)) (upd (ach s) n n)
       (upd (wd s) n (WObj n None)) (ents s) (gc s) (S n).

(** ** The steps *)

Inductive lstep (pol : list (option nat) -> Prop) (ent : state -> nat -> nat -> Prop) :
  lstate -> lstate -> Prop :=
| L_base ls s' :
    (** every step of Walk.v that leaves the threads as they are (no fork, no join); the
        walk has no premise of its own here *)
    stepw sched_any (bs ls) s' -> (forall x, thr s' x = thr (bs ls) x) ->
    lstep pol ent ls (setb ls s')
| L_spork ls t :
    (** a [par]: a new frame, unpromoted; no fork, the depth stays *)
    active (bs ls) t ->
    lstep pol ent ls (mkl (bs ls) (dq ls) (upd (fr ls) t (fr ls t ++ [None])) (boot ls))
| L_seq ls t fs :
    (** the youngest frame ends unpromoted: its right side runs in sequence *)
    active (bs ls) t -> fr ls t = fs ++ [None] ->
    lstep pol ent ls (mkl (bs ls) (dq ls) (upd (fr ls) t fs) (boot ls))
| L_promote ls t p f1 f2 :
    (** a promotion: the frame becomes a fork at the thread's depth, its right side is
        pushed on the deque's bottom, the thread goes one deeper ([Scheduler.sml:636-637]) *)
    boot ls = true -> thr (bs ls) t = Some p -> fr ls t = f1 ++ None :: f2 -> pol f1 ->
    lstep pol ent ls
      (mkl (set_thr (bs ls) (upd (thr (bs ls)) t (Some (p ++ [false]))))
           (upd (dq ls) t (dq ls t ++ [S (length p)]))
           (upd (fr ls) t (f1 ++ Some (S (length p)) :: f2)) (boot ls))
| L_steal ls t t' p r rest :
    (** a steal: the deque's top, while its owner is at any depth below it *)
    boot ls = true -> thr (bs ls) t = Some (p ++ false :: r) -> dq ls t = S (length p) :: rest ->
    thr (bs ls) t' = None ->
    lstep pol ent ls
      (mkl (set_thr (bs ls) (upd (thr (bs ls)) t' (Some (p ++ [true]))))
           (upd (upd (dq ls) t rest) t' []) (upd (fr ls) t' []) (boot ls))
| L_join_fast ls t p b fs k rest k' :
    (** the youngest frame ends promoted and the pop of the deque's bottom succeeds: the
        thread joins alone.  The code does not compare the popped entry [k'] with the
        frame [k]. *)
    thr (bs ls) t = Some (p ++ [b]) -> fr ls t = fs ++ [Some k] -> dq ls t = rest ++ [k'] ->
    out_ok (bs ls) (Nat.eqb t) (S (length p)) ->
    lstep pol ent ls
      (mkl (join_post (bs ls) (Nat.eqb t) t p (S (length p)))
           (upd (dq ls) t rest) (upd (fr ls) t fs) (boot ls))
| L_join_slow ls t c q fs k :
    (** the pop fails: the thread waits for the thief of this frame's entry, the thread
        that took the right side of the fork at depth [k], and joins with it *)
    thr (bs ls) t = Some (q ++ [false]) -> thr (bs ls) c = Some (q ++ [true]) ->
    fr ls t = fs ++ [Some k] -> k = S (length q) -> dq ls t = [] -> fr ls c = [] ->
    out_ok (bs ls) (fun x => Nat.eqb t x || Nat.eqb c x) (S (length q)) ->
    lstep pol ent ls
      (mkl (join_post (bs ls) (fun x => Nat.eqb t x || Nat.eqb c x) t q (S (length q)))
           (dq ls) (upd (fr ls) t fs) (boot ls))
| L_walk3 ls t r a o pin u :
    (** the read barriers' walk ([W_walk]) reaching any live object [a] *)
    active (bs ls) t -> cst (chunk_of (bs ls) r) = Live -> cown (chunk_of (bs ls) r) <> t ->
    fd (bs ls) t (cown (chunk_of (bs ls) r)) < cdep (chunk_of (bs ls) r) ->
    u <= cap (bs ls) t r (lca (path (bs ls) t) (clab (chunk_of (bs ls) r))) ->
    wd (bs ls) a = WObj o pin -> cst (chunk_of (bs ls) a) = Live ->
    ent (bs ls) (cown (chunk_of (bs ls) r)) a ->
    lstep pol ent ls
      (setb ls (mkst (thr (bs ls)) (chk (bs ls)) (ach (bs ls))
                     (upd (wd (bs ls)) a (WObj o (Some (newpin pin u))))
                     ((mkloc KHeldE t u, mkent a o) :: ents (bs ls)) (gc (bs ls)) (fresh (bs ls))))
| L_walk3wb ls t r b a o pin u :
    (** the write barrier's walk ([W_walkwb]) reaching any live object [a] *)
    active (bs ls) t -> cst (chunk_of (bs ls) r) = Live -> in_chain (bs ls) t r ->
    cst (chunk_of (bs ls) b) = Live -> cown (chunk_of (bs ls) b) <> t ->
    fd (bs ls) t (cown (chunk_of (bs ls) b)) < cdep (chunk_of (bs ls) b) ->
    u <= cap (bs ls) t r (lca (clab (chunk_of (bs ls) b)) (clab (chunk_of (bs ls) r))) ->
    wd (bs ls) a = WObj o pin -> cst (chunk_of (bs ls) a) = Live ->
    ent (bs ls) (cown (chunk_of (bs ls) r)) a ->
    lstep pol ent ls
      (setb ls (mkst (thr (bs ls)) (chk (bs ls)) (ach (bs ls))
                     (upd (wd (bs ls)) a (WObj o (Some (newpin pin u))))
                     ((mkloc KHeldE t u, mkent a o) :: ents (bs ls)) (gc (bs ls)) (fresh (bs ls))))
| Z_alloc0 ls t lab :
    active (bs ls) t -> lstep pol ent ls (setb ls (alloc0_post (bs ls) t lab))
| Z_ent0 ls t a o pin u L k :
    (** an object of depth 0: a pin with any unpin depth and an entry at any depth of any
        thread's chain.  [manage_entangled] skips the cap by the source's depth for a source
        of depth 0 ([decheck.c:489-491]), and the walk can reach such an object from any
        root. *)
    active (bs ls) t -> wd (bs ls) a = WObj o pin -> cst (chunk_of (bs ls) a) = Live ->
    cdep (chunk_of (bs ls) a) = 0 -> k = KList \/ k = KHeldE ->
    lstep pol ent ls
      (setb ls (mkst (thr (bs ls)) (chk (bs ls)) (ach (bs ls))
                     (upd (wd (bs ls)) a (WObj o (Some (newpin pin u))))
                     ((mkloc k t L, mkent a o) :: ents (bs ls)) (gc (bs ls)) (fresh (bs ls))))
| Z_collect0 ls T cp up fate :
    (** design E's collection of the root heap, depths [0 .. cur T], before the boot, under
        A4 *)
    boot ls = false -> A4 (bs ls) -> active (bs ls) T ->
    (forall a, In a cp -> copyable (bs ls) T 0 a) -> (forall a, In a up -> copyable (bs ls) T 0 a) ->
    lstep pol ent ls (setb ls (collect_post (bs ls) T 0 cp up fate))
| Z_boot ls :
    boot ls = false -> lstep pol ent ls (mkl (bs ls) (dq ls) (fr ls) true).

Definition l0 : lstate := mkl s0 (fun _ => []) (fun _ => []) false.

Inductive lreach (pol : list (option nat) -> Prop) (ent : state -> nat -> nat -> Prop) :
  lstate -> Prop :=
| lr_init : lreach pol ent l0
| lr_step ls ls' : lreach pol ent ls -> lstep pol ent ls ls' -> lreach pol ent ls'.

(** ** The deque's invariant

    For each thread there is a depth [a], the deque's top: the deque holds the depths
    [a .. cur - 1]; every fork of the thread's path at depths [1 .. a-1] has a thread on its
    other side, and no fork at depth [a] or deeper has; the thread is on the left side of
    the forks at depths [a .. cur - 1]. *)
Definition LQt (ls : lstate) (t : nat) : Prop :=
  exists a, 1 <= a /\ a <= cur (bs ls) t /\ dq ls t = seq a (cur (bs ls) t - a) /\
            (forall d, 1 <= d -> d < a -> stolen (bs ls) t d) /\
            (forall F, stolen (bs ls) t F -> F < a) /\
            (forall k, a <= k -> k < cur (bs ls) t -> nth (k - 1) (path (bs ls) t) true = false).

Definition LQ (ls : lstate) : Prop := forall t, active (bs ls) t -> LQt ls t.

(** [sched_sf] at every thread follows. *)
Lemma LQ_DC ls : LQ ls -> DC (bs ls).
Proof.
  intros HQ t Ht F d HF H1 H2. destruct (HQ t Ht) as [a [_ [_ [_ [A4' [A5 _]]]]]].
  apply A4'; auto. specialize (A5 F HF). lia.
Qed.

Lemma LQ_init : LQ l0.
Proof.
  intros t Ht. exists 1.
  assert (Et : t = 0).
  { unfold active, l0, s0 in Ht; simpl in Ht. destruct (Nat.eqb_spec t 0); [auto | exfalso; apply Ht; reflexivity]. }
  subst t. simpl. unfold cur, path; simpl.
  split; [lia|]. split; [lia|]. split; [reflexivity|]. split; [intros; lia|]. split; [|intros; lia].
  intros F [x [Hx [Ax _]]]. exfalso. unfold active, s0 in Ax; simpl in Ax.
  destruct (Nat.eqb_spec x 0); [contradiction | apply Ax; reflexivity].
Qed.

(** What the deque's top says. *)
Lemma LQt_top ls t k rest :
  LQt ls t -> dq ls t = k :: rest ->
  1 <= k /\ k < cur (bs ls) t /\ rest = seq (S k) (cur (bs ls) t - S k) /\
  (forall d, 1 <= d -> d < k -> stolen (bs ls) t d) /\
  (forall F, stolen (bs ls) t F -> F < k) /\
  (forall k', k <= k' -> k' < cur (bs ls) t -> nth (k' - 1) (path (bs ls) t) true = false).
Proof.
  intros [a [A1 [A2 [A3 [A4' [A5 A6]]]]]] Hd. rewrite A3 in Hd.
  apply seq_cons_inv in Hd as [Ea [n' [En Er]]]. subst a.
  split; [exact A1|]. split; [lia|]. split; [|auto].
  rewrite Er. f_equal. lia.
Qed.

(** A step that leaves the threads as they are. *)
Lemma LQ_thr ls s' f' b' :
  (forall x, thr s' x = thr (bs ls) x) -> LQ ls -> LQ (mkl s' (dq ls) f' b').
Proof.
  intros H HQ t Ht. cbn [bs] in Ht.
  assert (Ec : forall x, cur s' x = cur (bs ls) x) by (intros; unfold cur, path; rewrite H; reflexivity).
  assert (Ep : forall x, path s' x = path (bs ls) x) by (intros; unfold path; rewrite H; reflexivity).
  assert (At : active (bs ls) t) by (unfold active in *; rewrite <- H; exact Ht).
  destruct (HQ t At) as [a [A1 [A2 [A3 [A4' [A5 A6]]]]]].
  exists a. cbn [bs dq]. rewrite Ec, Ep. split; [exact A1|]. split; [exact A2|]. split; [exact A3|].
  split; [|split; [|exact A6]].
  - intros d0 H1 H2. apply (stolen_thr (bs ls)); auto.
  - intros F HF. apply A5. apply (stolen_thr s' (bs ls)); [intros; symmetry; apply H | exact HF].
Qed.

(** *** A promotion *)

Lemma LQ_promote ls t p f :
  Inv (bs ls) -> LQ ls -> thr (bs ls) t = Some p ->
  LQ (mkl (set_thr (bs ls) (upd (thr (bs ls)) t (Some (p ++ [false]))))
          (upd (dq ls) t (dq ls t ++ [S (length p)])) f (boot ls)).
Proof.
  intros HI HQ Ht. set (s := bs ls) in *.
  set (s' := set_thr s (upd (thr s) t (Some (p ++ [false])))).
  assert (Hact : forall x, active s' x <-> active s x).
  { intros x. unfold s', active; simpl; unfold upd.
    destruct (Nat.eqb_spec x t); [subst; rewrite Ht|]; split; auto; discriminate. }
  assert (Hpath : forall x, path s' x = if Nat.eqb x t then p ++ [false] else path s x).
  { intros x. unfold s', path; simpl; unfold upd. destruct (Nat.eqb x t); reflexivity. }
  assert (Hfd : forall x y, x <> y -> active s x -> active s y -> fd s' x y = fd s x y).
  { intros x y Hne Hx Hy. unfold fd. rewrite !Hpath. f_equal. apply (fd_fork_old s t p [false]); auto. }
  assert (Hst : forall z d, active s z -> (stolen s' z d <-> stolen s z d)).
  { intros z d Hz. split; intros [x [Hx [Ha E]]]; exists x; (split; [exact Hx|]).
    - apply Hact in Ha. split; [exact Ha|]. rewrite <- Hfd; auto.
    - split; [apply Hact; exact Ha|]. rewrite Hfd; auto. }
  intros z Hz. cbn [bs] in Hz. fold s' in Hz. apply Hact in Hz.
  destruct (HQ z Hz) as [a [A1 [A2 [A3 [A4' [A5 A6]]]]]]. fold s in A2, A3, A4', A5, A6.
  exists a. cbn [bs dq]. fold s'.
  destruct (Nat.eq_dec z t) as [E|E].
  - subst z.
    assert (Ec : cur s t = S (length p)) by (unfold cur; rewrite (path_some _ _ _ Ht); reflexivity).
    assert (Ep' : path s' t = p ++ [false]) by (rewrite Hpath, Nat.eqb_refl; reflexivity).
    assert (Ec' : cur s' t = S (S (length p))).
    { unfold cur. rewrite Ep', length_app. simpl. lia. }
    rewrite Ec in A2, A3, A6. rewrite (path_some _ _ _ Ht) in A6.
    rewrite Ec', Ep'. unfold upd. rewrite Nat.eqb_refl.
    split; [exact A1|]. split; [lia|]. split.
    { rewrite A3. replace (S (S (length p)) - a) with (S (S (length p) - a)) by lia.
      rewrite seq_S. replace (a + (S (length p) - a)) with (S (length p)) by lia. reflexivity. }
    split; [intros d H1 H2; apply Hst; auto|]. split; [intros F HF; apply A5; apply Hst; auto|].
    intros k H1 H2. destruct (Nat.eq_dec k (S (length p))) as [Ek|Ek].
    + subst k. replace (S (length p) - 1) with (length p) by lia. apply nth_middle.
    + rewrite app_nth1 by lia. apply A6; lia.
  - assert (Ep' : path s' z = path s z).
    { rewrite Hpath. destruct (Nat.eqb_spec z t); [contradiction | reflexivity]. }
    assert (Ec' : cur s' z = cur s z) by (unfold cur; rewrite Ep'; reflexivity).
    rewrite Ec', Ep'. unfold upd. destruct (Nat.eqb_spec z t); [contradiction|].
    split; [exact A1|]. split; [exact A2|]. split; [exact A3|].
    split; [intros d H1 H2; apply Hst; auto|]. split; [intros F HF; apply A5; apply Hst; auto|].
    exact A6.
Qed.

(** *** A steal *)

Section Steal.
Variables (s : state) (t t' : nat) (p r : list bool).
Hypothesis HI : Inv s.
Hypothesis Ht : thr s t = Some (p ++ false :: r).
Hypothesis Ht' : thr s t' = None.
(** No fork of [t]'s path at the stolen depth or deeper has a thread on its other side. *)
Hypothesis Hlt : forall x, x <> t -> active s x -> fd s t x < S (length p).

Let s' := set_thr s (upd (thr s) t' (Some (p ++ [true]))).

Lemma st_ne : t <> t'.
Proof using All. intro E. subst. congruence. Qed.

Lemma st_old x : active s x -> x <> t'.
Proof using All. intros Hx E. subst. unfold active in Hx. congruence. Qed.

Lemma st_active x : active s' x <-> (x = t' \/ active s x).
Proof using All.
  unfold s', active; simpl; unfold upd.
  destruct (Nat.eqb_spec x t'); [subst; split; [auto | discriminate]|].
  split; [auto | intros [E|E]; [contradiction | exact E]].
Qed.

Lemma st_thr x : x <> t' -> thr s' x = thr s x.
Proof using All.
  intros Hx. unfold s'; simpl; unfold upd. destruct (Nat.eqb_spec x t'); [contradiction | reflexivity].
Qed.

Lemma st_path x : x <> t' -> path s' x = path s x.
Proof using All. intros Hx. unfold path. rewrite st_thr; auto. Qed.

Lemma st_path' : path s' t' = p ++ [true].
Proof using All. unfold s', path; simpl; unfold upd. rewrite Nat.eqb_refl. reflexivity. Qed.

Lemma st_fd x y : x <> t' -> y <> t' -> fd s' x y = fd s x y.
Proof using All. intros Hx Hy. unfold fd. rewrite !st_path; auto. Qed.

Lemma st_notprefix x : x <> t -> active s x -> ~ prefix p (path s x).
Proof using All.
  intros Hx Ax Hp. pose proof (Hlt x Hx Ax) as Hl. unfold fd in Hl. rewrite (path_some _ _ _ Ht) in Hl.
  pose proof (lcp_prefix_ge p (false :: r) (path s x) Hp). lia.
Qed.

(** The thief sees every other thread where [t] saw it. *)
Lemma st_fd' x : x <> t -> active s x -> fd s' t' x = fd s t x.
Proof using All.
  intros Hx Ax. unfold fd. rewrite st_path', (st_path x (st_old x Ax)), (path_some _ _ _ Ht).
  pose proof (st_notprefix x Hx Ax) as Hn.
  rewrite !lcp_app_notprefix by exact Hn. reflexivity.
Qed.

Lemma st_fdtt : fd s' t' t = S (length p).
Proof using All.
  unfold fd. rewrite st_path', (st_path t st_ne), (path_some _ _ _ Ht).
  rewrite lcp_sym. rewrite (lcp_app_diff p r []). reflexivity.
Qed.

Lemma st_up z d : active s z -> stolen s z d -> stolen s' z d.
Proof using All.
  intros Az [x [Hx [Ax E]]]. exists x. split; [exact Hx|]. split; [apply st_active; auto|].
  rewrite st_fd; auto using st_old.
Qed.

Lemma st_down z d : active s z -> stolen s' z d -> stolen s z d \/ (z = t /\ d = S (length p)).
Proof using All.
  intros Az [x [Hx [Ax E]]]. apply st_active in Ax as [Ax|Ax].
  - subst x. destruct (Nat.eq_dec z t) as [Ez|Ez].
    + right. subst z. rewrite fd_sym, st_fdtt in E. auto.
    + left. rewrite fd_sym, (st_fd' z Ez Az) in E.
      exists t. split; [auto|]. split; [unfold active; rewrite Ht; discriminate|].
      rewrite fd_sym. exact E.
  - left. exists x. split; [exact Hx|]. split; [exact Ax|].
    rewrite <- (st_fd z x (st_old z Az) (st_old x Ax)). exact E.
Qed.

Lemma inv_lazy_steal : Inv s'.
Proof using All.
  assert (At : active s t) by (unfold active; rewrite Ht; discriminate).
  apply inv_extend; auto.
  - intros x px Hx. unfold upd. destruct (Nat.eqb_spec x t'); [subst; congruence|].
    exists []. rewrite app_nil_r; auto.
  - intros x y Hne Hx Hy. apply st_fd; auto using st_old.
  - assert (Hold : forall z pz, thr s z = Some pz ->
                     ~ prefix (p ++ [true]) pz /\ ~ prefix pz (p ++ [true])).
    { intros z pz Ez. destruct (Nat.eq_dec z t) as [E|E].
      - subst z. rewrite Ht in Ez. injection Ez as <-. split; intros [r' Hr].
        + rewrite <- app_assoc in Hr. apply app_inv_head in Hr. discriminate.
        + rewrite <- app_assoc in Hr. apply app_inv_head in Hr. discriminate.
      - assert (Az : active s z) by (unfold active; rewrite Ez; discriminate).
        pose proof (st_notprefix z E Az) as Hn. rewrite (path_some _ _ _ Ez) in Hn. split.
        + intros Hp. apply Hn. exact (prefix_trans _ _ _ (prefix_app p [true]) Hp).
        + intros Hp. apply prefix_app_one in Hp as [Hp|Hp].
          * apply (i_pf s HI z t pz (p ++ false :: r) E Ez Ht).
            exact (prefix_trans _ _ _ Hp (prefix_app p (false :: r))).
          * subst pz. apply Hn. apply prefix_app. }
    intros u x p1 p2 Hne H1 H2. unfold upd in H1, H2.
    destruct (Nat.eqb_spec u t'), (Nat.eqb_spec x t'); subst; try congruence.
    + injection H1 as <-. exact (proj1 (Hold x p2 H2)).
    + injection H2 as <-. exact (proj2 (Hold u p1 H1)).
    + exact (i_pf s HI u x p1 p2 Hne H1 H2).
Qed.

End Steal.

Lemma LQ_steal ls t t' p r rest :
  Inv (bs ls) -> LQ ls -> thr (bs ls) t = Some (p ++ false :: r) -> dq ls t = S (length p) :: rest ->
  thr (bs ls) t' = None ->
  Inv (set_thr (bs ls) (upd (thr (bs ls)) t' (Some (p ++ [true])))) /\
  LQ (mkl (set_thr (bs ls) (upd (thr (bs ls)) t' (Some (p ++ [true]))))
          (upd (upd (dq ls) t rest) t' []) (upd (fr ls) t' []) (boot ls)).
Proof.
  intros HI HQ Ht Hd Ht'.
  assert (At : active (bs ls) t) by (unfold active; rewrite Ht; discriminate).
  destruct (LQt_top ls t _ rest (HQ t At) Hd) as [T1 [T2 [T3 [T4 [T5 T6]]]]].
  assert (Hlt : forall x, x <> t -> active (bs ls) x -> fd (bs ls) t x < S (length p)).
  { intros x Hx Ax. apply T5. exists x. auto. }
  pose proof (st_ne _ t t' p r HI Ht Ht' Hlt) as Htt.
  pose proof (st_old _ t t' p r HI Ht Ht' Hlt) as Sold.
  pose proof (st_active _ t t' p r HI Ht Ht' Hlt) as Sact.
  pose proof (st_path _ t t' p r HI Ht Ht' Hlt) as Spath.
  pose proof (st_path' _ t t' p r HI Ht Ht' Hlt) as Spath'.
  pose proof (st_fd' _ t t' p r HI Ht Ht' Hlt) as Sfd'.
  pose proof (st_fdtt _ t t' p r HI Ht Ht' Hlt) as Sfdtt.
  pose proof (st_up _ t t' p r HI Ht Ht' Hlt) as Sup.
  pose proof (st_down _ t t' p r HI Ht Ht' Hlt) as Sdown.
  split; [exact (inv_lazy_steal _ t t' p r HI Ht Ht' Hlt)|].
  set (s := bs ls) in *.
  set (s' := set_thr s (upd (thr s) t' (Some (p ++ [true])))) in *.
  intros z Az. cbn [bs] in Az. apply Sact in Az.
  unfold LQt. cbn [bs dq].
  destruct Az as [Ez|Az].
  - (* the thief *)
    subst z. exists (S (S (length p))).
    assert (Ec : cur s' t' = S (S (length p))).
    { unfold cur. rewrite Spath', length_app. simpl. lia. }
    rewrite Ec. unfold upd. rewrite Nat.eqb_refl, Nat.sub_diag.
    split; [lia|]. split; [lia|]. split; [reflexivity|]. split; [|split; [|intros; lia]].
    + intros d H1 H2. destruct (Nat.eq_dec d (S (length p))) as [Ed|Ed].
      * subst d. exists t. split; [exact Htt|]. split; [apply Sact; right; exact At|]. exact Sfdtt.
      * destruct (T4 d H1 ltac:(lia)) as [x [Hx [Ax E]]].
        exists x. split; [exact (Sold x Ax)|]. split; [apply Sact; right; exact Ax|].
        rewrite (Sfd' x Hx Ax). exact E.
    + intros F [x [Hx [Ax E]]]. apply Sact in Ax. destruct Ax as [Ax|Ax]; [congruence|].
      destruct (Nat.eq_dec x t) as [Ext|Ext].
      * subst x. rewrite Sfdtt in E. lia.
      * rewrite (Sfd' x Ext Ax) in E. specialize (Hlt x Ext Ax). lia.
  - pose proof (Sold z Az) as Hzt'.
    assert (Ec : cur s' z = cur s z) by (unfold cur; rewrite (Spath z Hzt'); reflexivity).
    rewrite Ec, (Spath z Hzt'). unfold upd.
    destruct (Nat.eqb_spec z t') as [|_]; [contradiction|].
    destruct (Nat.eqb_spec z t) as [Ezt|Ezt].
    + (* the owner: the top moves one down *)
      subst z. exists (S (S (length p))).
      split; [lia|]. split; [lia|]. split; [exact T3|]. split; [|split].
      * intros d H1 H2. destruct (Nat.eq_dec d (S (length p))) as [Ed|Ed].
        -- subst d. exists t'. split; [exact (fun e => Htt (eq_sym e))|].
           split; [apply Sact; left; reflexivity|]. rewrite fd_sym. exact Sfdtt.
        -- apply Sup; auto. apply T4; lia.
      * intros F HF. destruct (Sdown t F At HF) as [H|[_ H]]; [|lia].
        specialize (T5 F H). lia.
      * intros k H1 H2. apply T6; lia.
    + destruct (HQ z Az) as [a [A1 [A2 [A3 [A4' [A5 A6]]]]]].
      exists a. split; [exact A1|]. split; [exact A2|]. split; [exact A3|]. split; [|split; [|exact A6]].
      * intros d H1 H2. apply Sup; auto.
      * intros F HF. destruct (Sdown z F Az HF) as [H|[H _]]; [|contradiction].
        exact (A5 F H).
Qed.

(** *** Joins *)

Section JoinLQ.
Variables (s : state) (J : nat -> bool) (p : nat) (q : list bool) (bp : bool).
Hypothesis HI : Inv s.
Hypothesis HJp : J p = true.
Hypothesis Hp : thr s p = Some (q ++ [bp]).
Hypothesis HJ : forall y py, J y = true -> thr s y = Some py -> exists b, py = q ++ [b].
Hypothesis HnJ : forall x px, J x = false -> thr s x = Some px -> ~ prefix q px.

Let F := S (length q).
Let s' := join_post s J p q F.

Lemma jq_Ap : active s p.
Proof using All. unfold active; rewrite Hp; discriminate. Qed.

Lemma jq_active x : active s' x -> (x = p \/ J x = false) /\ (x <> p -> active s x).
Proof using All.
  unfold s', active; simpl. destruct (J x) eqn:E.
  - destruct (Nat.eqb_spec x p); [intros _; split; [left; auto | contradiction] | intros H; contradiction].
  - intros H. split; [right; reflexivity | intros _; exact H].
Qed.

Lemma jq_thr_nJ x : J x = false -> thr s' x = thr s x.
Proof using All. intros H. unfold s'; simpl. rewrite H. reflexivity. Qed.

Lemma jq_cur_p : cur s p = S F /\ cur s' p = F /\ path s' p = q.
Proof using All.
  assert (E : path s' p = q) by (unfold s', path; simpl; rewrite HJp, Nat.eqb_refl; reflexivity).
  unfold cur. rewrite E, (path_some _ _ _ Hp), length_app. simpl. unfold F.
  split; [lia|]. split; reflexivity.
Qed.

Lemma jq_back_p d : stolen s' p d -> stolen s p d /\ d < F.
Proof using All.
  intros [x [Hx [Ax E]]]. destruct (jq_active x Ax) as [[H1|H1] H2]; [contradiction|].
  specialize (H2 Hx).
  destruct (j_fd_mixed s J p q HJp HJ HnJ p x HJp jq_Ap H1 H2) as [Ef Hl].
  fold F in Hl. fold F s' in Ef.
  split; [|lia]. exists x. split; [exact Hx|]. split; [exact H2|]. lia.
Qed.

Lemma jq_back_nJ z d : J z = false -> active s z -> stolen s' z d -> stolen s z d.
Proof using All.
  intros Hz Az [x [Hx [Ax E]]]. destruct (jq_active x Ax) as [H1 H2].
  destruct (Nat.eq_dec x p) as [Exp|Exp].
  - subst x. destruct (j_fd_mixed s J p q HJp HJ HnJ p z HJp jq_Ap Hz Az) as [Ef _].
    fold F s' in Ef. exists p. split; [exact Hx|]. split; [exact jq_Ap|].
    rewrite fd_sym, Ef, fd_sym. exact E.
  - destruct H1 as [H1|H1]; [contradiction|]. specialize (H2 Exp).
    exists x. split; [exact Hx|]. split; [exact H2|].
    rewrite <- (j_fd_nJ s J p q z x Hz H1). exact E.
Qed.

(** The joined thread's deque loses its bottom, if it has one. *)
Lemma LQ_join (dq0 dq1 : nat -> list nat) fr0 fr1 b0 b1 :
  LQ (mkl s dq0 fr0 b0) -> dq1 p = removelast (dq0 p) -> (forall z, z <> p -> dq1 z = dq0 z) ->
  LQ (mkl s' dq1 fr1 b1).
Proof using All.
  intros HQ Hd1 Hd2 z Az. cbn [bs] in Az. destruct (jq_active z Az) as [Hz1 Hz2].
  destruct jq_cur_p as [Hc [Hc' Hpp]].
  destruct (Nat.eq_dec z p) as [E|E].
  - subst z. destruct (HQ p jq_Ap) as [a [A1 [A2 [A3 [A4' [A5 A6]]]]]]. cbn [bs dq] in *.
    rewrite Hc in A2, A3, A6. rewrite (path_some _ _ _ Hp) in A6.
    exists (Nat.min a F). cbn [bs dq]. rewrite Hc', Hpp, Hd1, A3.
    split; [unfold F; lia|]. split; [lia|]. split; [apply removelast_seq; exact A2|].
    split; [|split].
    + intros d H1 H2. apply (j_stolen_J s J p q HJp HJ HnJ p d HJp jq_Ap); [|fold F; lia].
      apply A4'; lia.
    + intros F0 HF. destruct (jq_back_p F0 HF) as [H1 H2]. specialize (A5 F0 H1). lia.
    + intros k H1 H2. specialize (A6 k ltac:(lia) ltac:(lia)).
      rewrite app_nth1 in A6; [exact A6 | unfold F in *; lia].
  - destruct Hz1 as [Hz1|Hz1]; [contradiction|]. specialize (Hz2 E).
    destruct (HQ z Hz2) as [a [A1 [A2 [A3 [A4' [A5 A6]]]]]]. cbn [bs dq] in *.
    assert (Ec : cur s' z = cur s z) by (unfold cur, path; rewrite jq_thr_nJ; auto).
    assert (Epz : path s' z = path s z) by (unfold path; rewrite jq_thr_nJ; auto).
    exists a. cbn [bs dq]. rewrite Ec, Epz, (Hd2 z E).
    split; [exact A1|]. split; [exact A2|]. split; [exact A3|]. split; [|split; [|exact A6]].
    + intros d H1 H2. apply (j_stolen_nJ s J p q bp HJp Hp HJ HnJ z d Hz1 Hz2). auto.
    + intros F0 HF. apply A5. exact (jq_back_nJ z F0 Hz1 Hz2 HF).
Qed.

End JoinLQ.

(** The fast join is a join of the model: a successful pop means that the fork at the
    thread's depth has nobody on its other side, and the popped entry is that fork's. *)
Lemma fast_join_alone ls t p b rest k' :
  Inv (bs ls) -> LQ ls -> thr (bs ls) t = Some (p ++ [b]) -> dq ls t = rest ++ [k'] ->
  k' = S (length p) /\
  forall x px, x <> t -> thr (bs ls) x = Some px -> ~ prefix p px.
Proof.
  intros HI HQ Ht Hd.
  assert (At : active (bs ls) t) by (unfold active; rewrite Ht; discriminate).
  destruct (HQ t At) as [a [A1 [A2 [A3 [A4' [A5 A6]]]]]].
  assert (Ec : cur (bs ls) t = S (S (length p))).
  { unfold cur. rewrite (path_some _ _ _ Ht), length_app. simpl. lia. }
  rewrite Ec in A2, A3. rewrite A3 in Hd.
  apply seq_snoc_inv in Hd as [n' [En [Er Ek]]].
  split; [lia|].
  intros x px Hx Ex Hp.
  assert (Ax : active (bs ls) x) by (unfold active; rewrite Ex; discriminate).
  assert (Hst : stolen (bs ls) t (fd (bs ls) t x)) by (exists x; auto).
  specialize (A5 _ Hst). unfold fd in A5. rewrite (path_some _ _ _ Ht), (path_some _ _ _ Ex) in A5.
  pose proof (lcp_prefix_ge p [b] px Hp). lia.
Qed.

(** ** The invariant of the model with the walk reaching any object *)

(** The walk's entry for an object that is in the thread's chain, ancestor data for it, or
    pinned so that the new unpin depth is at most the fork between the thread and the
    object's owner. *)
Lemma inv_walk_entry3 s t a o pin u F :
  Inv s -> active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  (t = cown (chunk_of s a) \/ Nat.min u (cdep (chunk_of s a)) <= fd s t (cown (chunk_of s a)) \/
   exists ud0, pin = Some ud0 /\ Nat.min ud0 u <= fd s t (cown (chunk_of s a))) ->
  u <= F -> stolen s t F -> DCt s t ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s)).
Proof.
  intros HI Ht Hw Hl Hown HuF HF Hdc.
  destruct Hown as [H|[H|[ud0 [Ep H]]]].
  - apply (inv_walk_entry s t a o pin u F); auto.
  - apply (inv_walk_entry s t a o pin u F); auto.
  - destruct (Nat.le_gt_cases (cdep (chunk_of s a)) (fd s t (cown (chunk_of s a)))) as [Hle|Hgt].
    + apply (inv_walk_entry s t a o pin u F); auto. right. lia.
    + apply inv_pin_add; auto. right; right. subst pin. split; [exact Ht|].
      exists (Nat.min ud0 u).
      pose proof (stolen_lt_cur s t F HI Ht HF).
      refine (conj eq_refl (conj H (conj Hgt (conj _ _)))); simpl; lia.
Qed.

Lemma inv_walk3 s t r a o pin u :
  Inv s -> DCt s t ->
  active s t -> cst (chunk_of s r) = Live -> cown (chunk_of s r) <> t ->
  fd s t (cown (chunk_of s r)) < cdep (chunk_of s r) ->
  u <= cap s t r (lca (path s t) (clab (chunk_of s r))) ->
  wd s a = WObj o pin -> cst (chunk_of s a) = Live -> ent_pinned s (cown (chunk_of s r)) a ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s)).
Proof.
  intros HI Hdc Ht Hlr Hne Hcon Hu Hw Hl [o' [ud0 [Hw' Hud]]].
  rewrite Hw in Hw'. injection Hw' as _ Ep.
  pose proof (live_chunk_ok s r HI Hlr) as Hokr.
  assert (HuF : u <= fd s t (cown (chunk_of s r))).
  { rewrite (D1_lca s t _ Hokr Hcon) in Hu. unfold cap in Hu. lia. }
  apply (inv_walk_entry3 s t a o pin u (fd s t (cown (chunk_of s r)))); auto.
  - right; right. exists ud0. split; [exact Ep|].
    pose proof (fd_ultra s t (cown (chunk_of s r)) (cown (chunk_of s a))). lia.
  - exists (cown (chunk_of s r)). split; [exact Hne|]. split; [|reflexivity].
    destruct Hokr as [A _]. exact A.
Qed.

Lemma inv_walk3wb s t r b a o pin u :
  Inv s -> DCt s t ->
  active s t -> cst (chunk_of s r) = Live -> in_chain s t r ->
  cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
  fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
  u <= cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) ->
  wd s a = WObj o pin -> cst (chunk_of s a) = Live -> ent_pinned s (cown (chunk_of s r)) a ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s)).
Proof.
  intros HI Hdc Ht Hlr Hord Hlb Hne Hcon Hu Hw Hl [o' [ud0 [Hw' Hud]]].
  rewrite Hw in Hw'. injection Hw' as _ Ep.
  pose proof (live_chunk_ok s b HI Hlb) as Hokb.
  pose proof (capwb_le_fork s t r b HI Ht Hlr Hord Hlb Hne Hcon) as Hcap.
  assert (Hur : u <= cdep (chunk_of s r)) by (unfold cap in Hu; lia).
  assert (HuF : u <= fd s t (cown (chunk_of s b))) by lia.
  apply (inv_walk_entry3 s t a o pin u (fd s t (cown (chunk_of s b)))); auto.
  - right; right. exists ud0. split; [exact Ep|].
    destruct Hord as [Er|Er].
    + rewrite Er in Hud. lia.
    + pose proof (fd_ultra s t (cown (chunk_of s r)) (cown (chunk_of s a))). lia.
  - exists (cown (chunk_of s b)). split; [exact Hne|]. split; [|reflexivity].
    destruct Hokb as [A _]. exact A.
Qed.

(** ** Depth 0 *)

Lemma inv_alloc0 s t lab : Inv s -> active s t -> Inv (alloc0_post s t lab).
Proof.
  intros HI Ht. destruct HI as [P1 P2 P3 P4 P5 P6 P7 P8]. unfold alloc0_post.
  constructor; simpl; unfold upd.
  - exact P1.
  - intros c Hc. destruct (Nat.eqb_spec c (fresh s)).
    + unfold chunk_ok; simpl. repeat split; auto; lia.
    + apply (chunk_ok_thr s); auto.
  - intros c Hc. destruct (Nat.eqb_spec c (fresh s)); [lia|]. apply P3; lia.
  - intros a Ha. destruct (Nat.eqb_spec a (fresh s)); [lia|]. specialize (P4 a Ha); lia.
  - intros a o p Ha. destruct (Nat.eqb_spec a (fresh s)); [inversion Ha; lia|]. specialize (P5 a o p Ha); lia.
  - intros a1 a2 o p1 p2 H1 H2.
    destruct (Nat.eqb_spec a1 (fresh s)), (Nat.eqb_spec a2 (fresh s)); subst; auto.
    + inversion H1; subst. specialize (P5 _ _ _ H2); lia.
    + inversion H2; subst. specialize (P5 _ _ _ H1); lia.
    + eauto.
  - intros a a' g Ha. destruct (Nat.eqb_spec a (fresh s)); [discriminate | eauto].
  - intros l e Hin. destruct (P8 l e Hin) as [B1 [B2 B3]].
    assert (E1 : (ea e =? fresh s) = false) by (apply Nat.eqb_neq; lia).
    assert (E2 : (ach s (ea e) =? fresh s) = false) by (apply Nat.eqb_neq; lia).
    rewrite E1. split; [lia|]. split; [lia|].
    apply (entry_ok_frame (mkst (thr s) (chk s) (ach s) (wd s) (ents s) (gc s) (fresh s))); auto;
      unfold chunk_of; simpl; unfold upd; rewrite ?E1, ?E2; reflexivity.
Qed.

Lemma inv_ent0 s a o pin u l :
  Inv s -> wd s a = WObj o pin -> cst (chunk_of s a) = Live -> cdep (chunk_of s a) = 0 ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((l, mkent a o) :: ents s) (gc s) (fresh s)).
Proof. intros HI Hw Hl H0. apply inv_pin_add; auto. left. exact H0. Qed.

(** Design E's collection before the boot: with no entry, any scope keeps the invariant. *)
Lemma inv_collect0 s T cp up fate :
  Inv s -> A4 s -> active s T ->
  (forall a, In a cp -> copyable s T 0 a) -> (forall a, In a up -> copyable s T 0 a) ->
  Inv (collect_post s T 0 cp up fate).
Proof.
  intros HI HA HT Hcp Hup. apply inv_collect; [exact HI|].
  split; [exact HT|]. split; [|split; [right; exact HA | split; assumption]].
  intros [l [e [Hin _]]]. unfold A4 in HA. rewrite HA in Hin. destruct Hin.
Qed.

(** ** Every step keeps the invariant and the deque's invariant *)

Lemma inv_stepw_any s s' : Inv s -> DC s -> stepw sched_any s s' -> Inv s'.
Proof.
  intros HI Hd Hs. apply (inv_stepw s s' HI).
  destruct Hs as [s s' Hc | s t r a o pin u Ht | s t r b a o pin u Ht].
  - apply W_step; exact Hc.
  - apply W_walk with (r := r); auto. exact (Hd t Ht).
  - apply W_walkwb with (r := r) (b := b); auto. exact (Hd t Ht).
Qed.

Theorem lstep_inv pol ls ls' :
  Inv (bs ls) -> LQ ls -> lstep pol ent_pinned ls ls' -> Inv (bs ls') /\ LQ ls'.
Proof.
  intros HI HQ Hs. pose proof (LQ_DC ls HQ) as Hdc.
  destruct Hs as [ls s' Hst Hthr | ls t Ht | ls t fs Ht Hf | ls t p f1 f2 Hb Ht Hf Hpol
    | ls t t' p r rest Hb Ht Hd Ht' | ls t p b fs k rest k' Ht Hf Hd Hout
    | ls t c q fs k Ht Hc Hf Hk Hd Hfc Hout
    | ls t r a o pin u Ht Hlr Hne Hcon Hu Hw Hl Hent
    | ls t r b a o pin u Ht Hlr Hord Hlb Hne Hcon Hu Hw Hl Hent
    | ls t lab Ht | ls t a o pin u L k Ht Hw Hl H0 Hk
    | ls T cp up fate Hb HA HT Hcp Hup | ls Hb]; unfold setb; cbn [bs].
  - (* L_base *)
    split; [exact (inv_stepw_any _ s' HI Hdc Hst) | exact (LQ_thr ls s' _ _ Hthr HQ)].
  - split; [exact HI | apply (LQ_thr ls); auto].
  - split; [exact HI | apply (LQ_thr ls); auto].
  - (* L_promote *)
    split; [apply inv_fork_local; auto | exact (LQ_promote ls t p _ HI HQ Ht)].
  - (* L_steal *)
    exact (LQ_steal ls t t' p r rest HI HQ Ht Hd Ht').
  - (* L_join_fast *)
    destruct (fast_join_alone ls t p b rest k' HI HQ Ht Hd) as [Ek Hal].
    assert (HJ : forall y py, Nat.eqb t y = true -> thr (bs ls) y = Some py -> exists b1, py = p ++ [b1]).
    { intros y py Hy Ey. apply Nat.eqb_eq in Hy. subst. rewrite Ht in Ey. inversion Ey; eauto. }
    assert (HnJ : forall x px, Nat.eqb t x = false -> thr (bs ls) x = Some px -> ~ prefix p px).
    { intros x px Hx Ex. apply Nat.eqb_neq in Hx. apply (Hal x); auto. }
    split; [apply (inv_join_local _ t p b); auto|].
    apply (LQ_join (bs ls) (Nat.eqb t) t p b HI (Nat.eqb_refl t) Ht HJ HnJ
                   (dq ls) _ (fr ls) _ (boot ls) (boot ls) HQ).
    + unfold upd. rewrite Nat.eqb_refl, Hd, removelast_last. reflexivity.
    + intros z Hz. unfold upd. destruct (Nat.eqb_spec z t); [contradiction | reflexivity].
  - (* L_join_slow *)
    assert (HJp : (fun x => Nat.eqb t x || Nat.eqb c x) t = true)
      by (cbn beta; rewrite Nat.eqb_refl; reflexivity).
    assert (HJ : forall y py, (fun x => Nat.eqb t x || Nat.eqb c x) y = true ->
                   thr (bs ls) y = Some py -> exists b1, py = q ++ [b1]).
    { intros y py Hy Ey. cbn beta in Hy.
      apply orb_true_iff in Hy as [Hy|Hy]; apply Nat.eqb_eq in Hy; subst.
      - rewrite Ht in Ey. inversion Ey; eauto.
      - rewrite Hc in Ey. inversion Ey; eauto. }
    assert (HnJ : forall x px, (fun x => Nat.eqb t x || Nat.eqb c x) x = false ->
                    thr (bs ls) x = Some px -> ~ prefix q px).
    { intros x px Hx Ex. cbn beta in Hx. apply orb_false_iff in Hx as [Hx1 Hx2].
      apply Nat.eqb_neq in Hx1. apply Nat.eqb_neq in Hx2.
      intros [r Er]. subst px. destruct r as [|b1 r].
      - rewrite app_nil_r in Ex. apply (i_pf _ HI x t q (q ++ [false])); auto. apply prefix_app.
      - destruct b1.
        + apply (i_pf _ HI c x (q ++ [true]) (q ++ true :: r)); auto.
          exists r. rewrite <- app_assoc. reflexivity.
        + apply (i_pf _ HI t x (q ++ [false]) (q ++ false :: r)); auto.
          exists r. rewrite <- app_assoc. reflexivity. }
    split; [apply (inv_join_steal _ t c q); auto|].
    apply (LQ_join (bs ls) (fun x => Nat.eqb t x || Nat.eqb c x) t q false HI HJp Ht HJ HnJ
                   (dq ls) (dq ls) (fr ls) _ (boot ls) (boot ls) HQ).
    + rewrite Hd. reflexivity.
    + intros; reflexivity.
  - (* L_walk3 *)
    split; [apply (inv_walk3 _ t r a o pin u HI (Hdc t Ht)); auto | apply (LQ_thr ls); auto].
  - (* L_walk3wb *)
    split; [apply (inv_walk3wb _ t r b a o pin u HI (Hdc t Ht)); auto | apply (LQ_thr ls); auto].
  - (* Z_alloc0 *)
    split; [apply inv_alloc0; auto | apply (LQ_thr ls); auto].
  - (* Z_ent0 *)
    split; [apply inv_ent0; auto | apply (LQ_thr ls); auto].
  - (* Z_collect0 *)
    split; [apply inv_collect0; auto | apply (LQ_thr ls); auto].
  - (* Z_boot *)
    split; [exact HI | apply (LQ_thr ls); auto].
Qed.

Theorem lazy_inv pol ls : lreach pol ent_pinned ls -> Inv (bs ls) /\ LQ ls.
Proof.
  intros Hr. induction Hr as [|ls ls' Hr [IH1 IH2] Hs].
  - split; [exact inv_init | exact LQ_init].
  - exact (lstep_inv pol ls ls' IH1 IH2 Hs).
Qed.

(** ** Gap 1: [sched_sf] is a theorem of the lazy scheduler, for any promotion policy *)

Theorem lazy_sched_sf pol ls t :
  lreach pol ent_pinned ls -> active (bs ls) t -> sched_sf (bs ls) t.
Proof. intros Hr Ht. exact (LQ_DC ls (proj2 (lazy_inv pol ls Hr)) t Ht). Qed.

(** Whenever a deque is not empty, its top can be stolen (given a free thread id): the
    shape that [L_steal] asks of the owner's path is no restriction. *)
Theorem steal_enabled pol ls t k rest :
  lreach pol ent_pinned ls -> active (bs ls) t -> dq ls t = k :: rest ->
  exists p r, thr (bs ls) t = Some (p ++ false :: r) /\ k = S (length p).
Proof.
  intros Hr Ht Hd. destruct (lazy_inv pol ls Hr) as [HI HQ].
  destruct (LQt_top ls t k rest (HQ t Ht) Hd) as [T1 [T2 [_ [_ [_ T6]]]]].
  destruct (active_some _ _ Ht) as [pt Et].
  specialize (T6 k (le_n k) T2). rewrite (path_some _ _ _ Et) in T6.
  unfold cur in T2. rewrite (path_some _ _ _ Et) in T2.
  destruct (nth_split pt true (n := k - 1)) as [l1 [l2 [E1 E2]]]; [lia|].
  rewrite T6 in E1. exists l1, l2. split; [rewrite Et, E1; reflexivity | lia].
Qed.

(** The walk's theorems with lazy steals, third-thread objects and depth 0. *)

Theorem P2_entry_lazy pol ls l e :
  lreach pol ent_pinned ls -> In (l, e) (ents (bs ls)) -> lk l <> KCS ->
  cst (chunk_of (bs ls) (ea e)) <> Dead ->
  exists pin, wd (bs ls) (ea e) = WObj (eo e) pin /\
              (forall a2 p2, wd (bs ls) a2 = WObj (eo e) p2 -> a2 = ea e).
Proof. intros Hr. apply P2_entry_inv. exact (proj1 (lazy_inv pol ls Hr)). Qed.

Theorem lemma_S_lazy pol ls T m cp up a l e :
  lreach pol ent_pinned ls -> collect_pre (bs ls) T m cp up -> In a cp ->
  In (l, e) (ents (bs ls)) -> ea e = a ->
  lk l = KCS \/
  (lk l = KList /\ lt l = T /\ lL l = cdep (chunk_of (bs ls) a) /\ walkedb T m l = true).
Proof. intros Hr. apply lemma_S_inv. exact (proj1 (lazy_inv pol ls Hr)). Qed.

Theorem P2_copySuspect_lazy pol ls T m cp up fate l e a' g :
  lreach pol ent_pinned ls -> collect_pre (bs ls) T m cp up -> In (l, e) (ents (bs ls)) ->
  walkedb T m l = true -> cst (chunk_of (bs ls) (ea e)) <> Dead ->
  cwd (bs ls) (gc (bs ls)) cp up (ea e) = WFwd a' g ->
  g = gc (bs ls) /\ scope_test (bs ls) T m (chunk_of (bs ls) (ea e)) = true /\
  wd (collect_post (bs ls) T m cp up fate) a' = WObj (eo e) None /\
  cst (chunk_of (collect_post (bs ls) T m cp up fate) a') = Live /\
  cown (chunk_of (collect_post (bs ls) T m cp up fate) a') = T /\
  (forall a2 p2, wd (collect_post (bs ls) T m cp up fate) a2 = WObj (eo e) p2 -> a2 = a').
Proof. intros Hr. apply P2_copySuspect_inv. exact (proj1 (lazy_inv pol ls Hr)). Qed.

Theorem out_not_copied_lazy pol ls T m cp up l e :
  lreach pol ent_pinned ls -> collect_pre (bs ls) T m cp up -> In (l, e) (ents (bs ls)) ->
  lk l = KOut -> ~ In (ea e) cp.
Proof.
  intros Hr Hpre Hin Hk Hcp.
  destruct (lemma_S_lazy pol ls T m cp up (ea e) l e Hr Hpre Hcp Hin eq_refl) as [H|[H _]];
    rewrite Hk in H; discriminate.
Qed.

Theorem deep_not_copied_lazy pol ls T m cp up l e :
  lreach pol ent_pinned ls -> collect_pre (bs ls) T m cp up -> In (l, e) (ents (bs ls)) ->
  lk l <> KCS -> cdep (chunk_of (bs ls) (ea e)) < lL l -> ~ In (ea e) cp.
Proof.
  intros Hr Hpre Hin Hk Hdeep Hcp.
  destruct (lemma_S_lazy pol ls T m cp up (ea e) l e Hr Hpre Hcp Hin eq_refl) as [H|[_ [_ [H _]]]];
    [contradiction | lia].
Qed.

(** Gap 2's form of the same: no collection copies an object that has an entry of another
    thread (outside a taken clear set's input). *)
Theorem other_thread_not_copied pol ls T m cp up l e :
  lreach pol ent_pinned ls -> collect_pre (bs ls) T m cp up -> In (l, e) (ents (bs ls)) ->
  lk l <> KCS -> lt l <> T -> ~ In (ea e) cp.
Proof.
  intros Hr Hpre Hin Hk Hne Hcp.
  destruct (lemma_S_lazy pol ls T m cp up (ea e) l e Hr Hpre Hcp Hin eq_refl) as [H|[_ [H _]]];
    contradiction.
Qed.

(** ** Gap 3: no object of depth 0 moves after the boot *)

Theorem depth0_out_of_scope s T m cp up a :
  collect_pre s T m cp up -> In a cp \/ In a up -> 1 <= cdep (chunk_of s a).
Proof.
  intros [_ [_ [[H1 _] [Hcp Hup]]]] [H|H]; [apply Hcp in H | apply Hup in H];
    destruct H as [_ [_ [Hm _]]]; lia.
Qed.

Lemma upd_obj (w : nat -> word) a0 o0 p0 pnew a o pin :
  w a0 = WObj o0 p0 -> w a = WObj o pin -> exists pin', upd w a0 (WObj o0 pnew) a = WObj o pin'.
Proof.
  intros H0 H. unfold upd. destruct (Nat.eqb_spec a a0); [|eauto].
  subst. rewrite H0 in H. injection H as -> _. eauto.
Qed.

Lemma upd_fresh_obj (w : nat -> word) n v a o pin :
  a < n -> w a = WObj o pin -> exists pin', upd w n v a = WObj o pin'.
Proof. intros Hlt H. unfold upd. destruct (Nat.eqb_spec a n); [lia | eauto]. Qed.

Lemma collect_obj0 s T m cp up a o pin :
  Inv s -> collect_pre s T m cp up -> wd s a = WObj o pin -> cdep (chunk_of s a) = 0 ->
  cwd s (gc s) cp up a = WObj o pin.
Proof.
  intros HI Hpre Hw H0. pose proof (wobj_lt_fresh s a o pin HI Hw) as Hlt.
  unfold cwd.
  destruct (inb a cp) eqn:E1.
  { apply inb_In in E1. pose proof (depth0_out_of_scope s T m cp up a Hpre (or_introl E1)). lia. }
  assert (E2 : isnew s cp a = false).
  { unfold isnew. destruct (Nat.leb_spec (fresh s) a); [lia | reflexivity]. }
  rewrite E2.
  destruct (inb a up) eqn:E3.
  { apply inb_In in E3. pose proof (depth0_out_of_scope s T m cp up a Hpre (or_intror E3)). lia. }
  exact Hw.
Qed.

Lemma step_obj0 wbok s s' a o pin :
  Inv s -> step wbok s s' -> wd s a = WObj o pin -> cdep (chunk_of s a) = 0 ->
  exists pin', wd s' a = WObj o pin'.
Proof.
  intros HI Hs Hw H0. pose proof (wobj_lt_fresh s a o pin HI Hw) as Hlt.
  destruct Hs;
    cbn [wd alloc_post alloc_in_post set_thr set_ents set_wd set_chk join_post collect_post];
    eauto using upd_obj, upd_fresh_obj.
  eexists. eapply collect_obj0; eauto.
Qed.

Lemma stepw_obj0 sched s s' a o pin :
  Inv s -> stepw sched s s' -> wd s a = WObj o pin -> cdep (chunk_of s a) = 0 ->
  exists pin', wd s' a = WObj o pin'.
Proof.
  intros HI Hs Hw H0.
  destruct Hs as [s s' Hc | |]; cbn [wd]; eauto using upd_obj.
  destruct Hc as [s s' Hb|]; cbn [wd]; eauto using upd_obj, step_obj0.
Qed.

(** After the boot, an object of depth 0 stays at its address in every step. *)
Theorem depth0_stays pol ent ls ls' a o pin :
  Inv (bs ls) -> lstep pol ent ls ls' -> boot ls = true ->
  wd (bs ls) a = WObj o pin -> cdep (chunk_of (bs ls) a) = 0 ->
  exists pin', wd (bs ls') a = WObj o pin'.
Proof.
  intros HI Hs Hb Hw H0. pose proof (wobj_lt_fresh _ a o pin HI Hw) as Hlt.
  destruct Hs; unfold setb; cbn [bs wd set_thr join_post alloc0_post];
    eauto using upd_obj, upd_fresh_obj, stepw_obj0.
  congruence.
Qed.

(** ** Frames: with oldest-first promotion a join pops its own frame's entry *)

(** The promoted frames of a thread are the oldest frames of its stack, and they are the
    forks at its [m] deepest depths. *)
Definition FRt (s : state) (f : list (option nat)) (t : nat) : Prop :=
  exists m n, m < cur s t /\ f = map Some (seq (cur s t - m) m) ++ repeat None n.

Definition FR (ls : lstate) : Prop := forall t, active (bs ls) t -> FRt (bs ls) (fr ls t) t.

Lemma FRt_thr s s' f t : thr s' t = thr s t -> FRt s f t -> FRt s' f t.
Proof. intros H. unfold FRt, cur, path. rewrite H. auto. Qed.

Lemma fr_last_none (ks : list nat) n (fs : list (option nat)) :
  map Some ks ++ repeat None n = fs ++ [None] ->
  exists n', n = S n' /\ fs = map Some ks ++ repeat None n'.
Proof.
  destruct n as [|n].
  - simpl. rewrite app_nil_r. intros H. exfalso.
    assert (Hin : In (@None nat) (map Some ks)) by (rewrite H; apply in_app_iff; right; left; reflexivity).
    apply in_map_iff in Hin as [x [Hx _]]. discriminate.
  - rewrite <- repeat_snoc, app_assoc. intros H. apply app_inj_tail in H as [H _]. eauto.
Qed.

Lemma fr_last_some (ks : list nat) n (fs : list (option nat)) (k : nat) :
  map Some ks ++ repeat None n = fs ++ [Some k] ->
  n = 0 /\ exists ks', ks = ks' ++ [k] /\ fs = map Some ks'.
Proof.
  destruct n as [|n].
  - simpl. rewrite app_nil_r. intros H. split; [reflexivity|].
    destruct ks as [|k0 ks0 _] using rev_ind.
    + destruct fs; discriminate.
    + rewrite map_app in H. simpl in H. apply app_inj_tail in H as [H1 H2].
      injection H2 as ->. eauto.
  - rewrite <- repeat_snoc, app_assoc. intros H. apply app_inj_tail in H as [_ H]. discriminate.
Qed.

Lemma fr_oldest (ks : list nat) n (f1 f2 : list (option nat)) :
  map Some ks ++ repeat None n = f1 ++ None :: f2 -> pol_oldest f1 ->
  f1 = map Some ks /\ exists n', n = S n' /\ f2 = repeat None n'.
Proof.
  revert f1. induction ks as [|k ks IH]; intros f1 H Hp; simpl in H.
  - destruct f1 as [|x f1]; simpl in H.
    + destruct n as [|n]; [discriminate|]. simpl in H. injection H as H.
      split; [reflexivity|]. exists n. auto.
    + exfalso. destruct n as [|n]; [discriminate|]. simpl in H. injection H as Hx _.
      apply (Hp x); [left; reflexivity | auto].
  - destruct f1 as [|x f1]; simpl in H; [discriminate|].
    injection H as Hx H.
    destruct (IH f1 H) as [E [n' [En Ef]]].
    { intros y Hy. apply Hp. right. exact Hy. }
    split; [simpl; rewrite Hx, E; reflexivity | eauto].
Qed.

Lemma FR_init : FR l0.
Proof.
  intros t Ht. exists 0, 0. simpl. split; [unfold cur; lia | reflexivity].
Qed.

Theorem lstep_FR ent ls ls' : FR ls -> lstep pol_oldest ent ls ls' -> FR ls'.
Proof.
  intros HF Hs.
  destruct Hs as [ls s' Hst Hthr | ls t Ht | ls t fs Ht Hf | ls t p f1 f2 Hb Ht Hf Hpol
    | ls t t' p r rest Hb Ht Hd Ht' | ls t p b fs k rest k' Ht Hf Hd Hout
    | ls t c q fs k Ht Hc Hf Hk Hd Hfc Hout
    | ls t r a o pin u Ht Hlr Hne Hcon Hu Hw Hl Hent
    | ls t r b a o pin u Ht Hlr Hord Hlb Hne Hcon Hu Hw Hl Hent
    | ls t lab Ht | ls t a o pin u L k Ht Hw Hl H0 Hk
    | ls T cp up fate Hb HA HT Hcp Hup | ls Hb]; unfold setb; intros z Az; cbn [bs fr] in Az |- *.
  - (* L_base *)
    apply (FRt_thr (bs ls)); [apply Hthr|]. apply HF. unfold active in *. rewrite <- Hthr. exact Az.
  - (* L_spork *)
    unfold upd. destruct (Nat.eqb_spec z t) as [E|E]; [subst z | exact (HF z Az)].
    destruct (HF t Az) as [m [n [Hm E]]]. exists m, (S n). split; [exact Hm|].
    rewrite E, <- app_assoc, repeat_snoc. reflexivity.
  - (* L_seq *)
    unfold upd. destruct (Nat.eqb_spec z t) as [E|E]; [subst z | exact (HF z Az)].
    destruct (HF t Az) as [m [n [Hm E]]]. rewrite Hf in E. symmetry in E.
    apply fr_last_none in E as [n' [En Ef]]. exists m, n'. split; [exact Hm | exact Ef].
  - (* L_promote *)
    assert (Az' : active (bs ls) z).
    { unfold active in *; cbn [thr set_thr] in Az; unfold upd in Az.
      destruct (Nat.eqb_spec z t); [subst; rewrite Ht; discriminate | exact Az]. }
    destruct (Nat.eq_dec z t) as [E|E].
    + subst z. destruct (HF t Az') as [m [n [Hm E]]]. rewrite Hf in E. symmetry in E.
      apply fr_oldest in E as [E1 [n' [En E2]]]; [|exact Hpol].
      assert (Ec : cur (bs ls) t = S (length p))
        by (unfold cur; rewrite (path_some _ _ _ Ht); reflexivity).
      assert (Ec' : cur (set_thr (bs ls) (upd (thr (bs ls)) t (Some (p ++ [false])))) t
                    = S (S (length p))).
      { unfold cur, path; cbn [thr set_thr]; unfold upd. rewrite Nat.eqb_refl, length_app. simpl. lia. }
      rewrite Ec in Hm, E1.
      assert (Ef : upd (fr ls) t (f1 ++ Some (S (length p)) :: f2) t = f1 ++ Some (S (length p)) :: f2)
        by (unfold upd; rewrite Nat.eqb_refl; reflexivity).
      rewrite Ef. exists (S m), n'. rewrite Ec'. split; [lia|].
      rewrite E1, E2. replace (S (S (length p)) - S m) with (S (length p) - m) by lia.
      rewrite seq_S, map_app, <- app_assoc. cbn [map app].
      replace (S (length p) - m + m) with (S (length p)) by lia. reflexivity.
    + assert (Ef : upd (fr ls) t (f1 ++ Some (S (length p)) :: f2) z = fr ls z)
        by (unfold upd; destruct (Nat.eqb_spec z t); [contradiction | reflexivity]).
      rewrite Ef. apply (FRt_thr (bs ls)); [|exact (HF z Az')].
      cbn [thr set_thr]; unfold upd. destruct (Nat.eqb_spec z t); [contradiction | reflexivity].
  - (* L_steal *)
    destruct (Nat.eq_dec z t') as [E|E].
    + subst z.
      assert (Ef : upd (fr ls) t' [] t' = []) by (unfold upd; rewrite Nat.eqb_refl; reflexivity).
      rewrite Ef. exists 0, 0. split; [unfold cur; lia | reflexivity].
    + assert (Ef : upd (fr ls) t' [] z = fr ls z)
        by (unfold upd; destruct (Nat.eqb_spec z t'); [contradiction | reflexivity]).
      rewrite Ef. apply (FRt_thr (bs ls)).
      * cbn [thr set_thr]; unfold upd. destruct (Nat.eqb_spec z t'); [contradiction | reflexivity].
      * apply HF. unfold active in *; cbn [thr set_thr] in Az; unfold upd in Az.
        destruct (Nat.eqb_spec z t'); [contradiction | exact Az].
  - (* L_join_fast *)
    destruct (Nat.eq_dec z t) as [E|E].
    + subst z.
      assert (At : active (bs ls) t) by (unfold active; rewrite Ht; discriminate).
      destruct (HF t At) as [m [n [Hm E]]]. rewrite Hf in E. symmetry in E.
      apply fr_last_some in E as [En [ks' [E1 E2]]].
      apply seq_snoc_inv in E1 as [m' [Em [E3 E4]]].
      assert (Ec : cur (bs ls) t = S (S (length p)))
        by (unfold cur; rewrite (path_some _ _ _ Ht), length_app; simpl; lia).
      assert (Ec' : cur (join_post (bs ls) (Nat.eqb t) t p (S (length p))) t = S (length p)).
      { unfold cur, path; cbn [thr join_post]. rewrite !Nat.eqb_refl. reflexivity. }
      rewrite Ec in Hm, E3.
      assert (Ef : upd (fr ls) t fs t = fs) by (unfold upd; rewrite Nat.eqb_refl; reflexivity).
      rewrite Ef. exists m', 0. rewrite Ec'. split; [lia|]. cbn [repeat].
      rewrite app_nil_r, E2, E3.
      replace (S (S (length p)) - m) with (S (length p) - m') by lia. reflexivity.
    + assert (Et : Nat.eqb t z = false) by (apply Nat.eqb_neq; congruence).
      assert (Ef : upd (fr ls) t fs z = fr ls z)
        by (unfold upd; destruct (Nat.eqb_spec z t); [contradiction | reflexivity]).
      rewrite Ef. apply (FRt_thr (bs ls)); [cbn [thr join_post]; rewrite Et; reflexivity|].
      apply HF. unfold active in *. cbn [thr join_post] in Az. rewrite Et in Az. exact Az.
  - (* L_join_slow *)
    destruct (Nat.eq_dec z t) as [E|E].
    + subst z.
      assert (At : active (bs ls) t) by (unfold active; rewrite Ht; discriminate).
      destruct (HF t At) as [m [n [Hm E]]]. rewrite Hf in E. symmetry in E.
      apply fr_last_some in E as [En [ks' [E1 E2]]].
      apply seq_snoc_inv in E1 as [m' [Em [E3 E4]]].
      assert (Ec : cur (bs ls) t = S (S (length q)))
        by (unfold cur; rewrite (path_some _ _ _ Ht), length_app; simpl; lia).
      assert (Ec' : cur (join_post (bs ls) (fun x => Nat.eqb t x || Nat.eqb c x) t q (S (length q))) t
                    = S (length q)).
      { unfold cur, path; cbn [thr join_post]. rewrite !Nat.eqb_refl. reflexivity. }
      rewrite Ec in Hm, E3.
      assert (Ef : upd (fr ls) t fs t = fs) by (unfold upd; rewrite Nat.eqb_refl; reflexivity).
      rewrite Ef. exists m', 0. rewrite Ec'. split; [lia|]. cbn [repeat].
      rewrite app_nil_r, E2, E3.
      replace (S (S (length q)) - m) with (S (length q) - m') by lia. reflexivity.
    + assert (Ef : upd (fr ls) t fs z = fr ls z)
        by (unfold upd; destruct (Nat.eqb_spec z t); [contradiction | reflexivity]).
      rewrite Ef. unfold active in Az. cbn [thr join_post] in Az.
      destruct (Nat.eqb t z || Nat.eqb c z) eqn:EJ.
      * exfalso. destruct (Nat.eqb_spec z t); [contradiction | apply Az; reflexivity].
      * apply (FRt_thr (bs ls)); [cbn [thr join_post]; rewrite EJ; reflexivity | exact (HF z Az)].
  - apply (FRt_thr (bs ls)); [reflexivity | exact (HF z Az)].
  - apply (FRt_thr (bs ls)); [reflexivity | exact (HF z Az)].
  - apply (FRt_thr (bs ls)); [reflexivity | exact (HF z Az)].
  - apply (FRt_thr (bs ls)); [reflexivity | exact (HF z Az)].
  - apply (FRt_thr (bs ls)); [reflexivity | exact (HF z Az)].
  - exact (HF z Az).
Qed.

Theorem lazy_frames ent ls : lreach pol_oldest ent ls -> FR ls.
Proof. intros Hr. induction Hr; [exact FR_init | eapply lstep_FR; eauto]. Qed.

(** With oldest-first promotion, when the youngest frame is promoted and the pop succeeds,
    the frame is the fork at the thread's depth and the popped entry is that fork's: the
    join joins the frame with its own, unstolen, right side. *)
Theorem fast_join_own ls t p b fs k rest k' :
  lreach pol_oldest ent_pinned ls ->
  thr (bs ls) t = Some (p ++ [b]) -> fr ls t = fs ++ [Some k] -> dq ls t = rest ++ [k'] ->
  k = S (length p) /\ k' = S (length p) /\
  forall x px, x <> t -> thr (bs ls) x = Some px -> ~ prefix p px.
Proof.
  intros Hr Ht Hf Hd. destruct (lazy_inv pol_oldest ls Hr) as [HI HQ].
  destruct (fast_join_alone ls t p b rest k' HI HQ Ht Hd) as [Ek Hal].
  split; [|split; [exact Ek | exact Hal]].
  assert (At : active (bs ls) t) by (unfold active; rewrite Ht; discriminate).
  destruct (lazy_frames ent_pinned ls Hr t At) as [m [n [Hm E]]]. rewrite Hf in E. symmetry in E.
  apply fr_last_some in E as [En [ks' [E1 E2]]].
  apply seq_snoc_inv in E1 as [m' [Em [E3 E4]]].
  assert (Ec : cur (bs ls) t = S (S (length p)))
    by (unfold cur; rewrite (path_some _ _ _ Ht), length_app; simpl; lia).
  rewrite Ec in Hm, E4. lia.
Qed.

(** ** Runs

    Threads: 0 is the root task W.  [false] is the left side of a fork, [true] the right. *)

Lemma lbase pol ent ls s' :
  step wb_none (bs ls) s' -> (forall x, thr s' x = thr (bs ls) x) -> lstep pol ent ls (setb ls s').
Proof. intros H Ht. apply L_base; [apply base; exact H | exact Ht]. Qed.

Lemma po_nil : pol_oldest [].
Proof. intros x []. Qed.

Lemma po_one k : pol_oldest [Some k].
Proof. intros x [<-|[]]. discriminate. Qed.

Definition spork_st (ls : lstate) (t : nat) : lstate :=
  mkl (bs ls) (dq ls) (upd (fr ls) t (fr ls t ++ [None])) (boot ls).
Definition promo_st (ls : lstate) (t : nat) (p : list bool) (f1 f2 : list (option nat)) : lstate :=
  mkl (set_thr (bs ls) (upd (thr (bs ls)) t (Some (p ++ [false]))))
      (upd (dq ls) t (dq ls t ++ [S (length p)]))
      (upd (fr ls) t (f1 ++ Some (S (length p)) :: f2)) (boot ls).
Definition steal_st (ls : lstate) (t t' : nat) (p : list bool) (rest : list nat) : lstate :=
  mkl (set_thr (bs ls) (upd (thr (bs ls)) t' (Some (p ++ [true]))))
      (upd (upd (dq ls) t rest) t' []) (upd (fr ls) t' []) (boot ls).
Definition walk_st (s : state) (t a o : nat) (pin : option nat) (u : nat) : state :=
  mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
       ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s).

Definition m0 : lstate := mkl (bs l0) (dq l0) (fr l0) true.

Lemma rm0 pol ent : lreach pol ent m0.
Proof. eapply lr_step; [apply lr_init | apply Z_boot; reflexivity]. Qed.

(** *** A lazy steal, and the walk's deep entry after it (oldest-first, with the premise)

    W allocates X (depth 1), enters two [par]s and promotes both, oldest first: it is at
    depth 3 with the forks of depths 1 and 2 on its deque.  Only then Y (thread 2) steals
    the top, the fork of depth 1, and E (thread 1) the next, the fork of depth 2.  E
    allocates R; W's walk from R reaches X: an entry at depth 2 for an object of depth 1. *)

Definition m1 := setb m0 (alloc_post (bs m0) 0).
Definition m2 := spork_st m1 0.
Definition m3 := promo_st m2 0 [] [] [].
Definition m4 := spork_st m3 0.
Definition m5 := promo_st m4 0 [false] [Some 1] [].
Definition m6 := steal_st m5 0 2 [] [2].
Definition m7 := steal_st m6 0 1 [false] [].
Definition m8 := setb m7 (alloc_post (bs m7) 1).
Definition m9 := setb m8 (walk_st (bs m8) 0 0 0 None 2).
Definition m10 := setb m9 (set_ents (bs m9) ([] ++ (mkloc KList 0 2, mkent 0 0) :: [])).

Lemma rm7 ent : lreach pol_oldest ent m7.
Proof.
  assert (H1 : lreach pol_oldest ent m1).
  { eapply lr_step; [apply rm0 | apply lbase; [apply (SAlloc _ (bs m0) 0); act | intros; reflexivity]]. }
  assert (H2 : lreach pol_oldest ent m2) by (eapply lr_step; [exact H1 | apply (L_spork _ _ m1 0); act]).
  assert (H3 : lreach pol_oldest ent m3).
  { eapply lr_step; [exact H2 | apply (L_promote _ _ m2 0 [] [] []); [cmp | cmp | cmp | exact po_nil]]. }
  assert (H4 : lreach pol_oldest ent m4) by (eapply lr_step; [exact H3 | apply (L_spork _ _ m3 0); act]).
  assert (H5 : lreach pol_oldest ent m5).
  { eapply lr_step; [exact H4 | apply (L_promote _ _ m4 0 [false] [Some 1] []); [cmp | cmp | cmp | exact (po_one 1)]]. }
  assert (H6 : lreach pol_oldest ent m6).
  { eapply lr_step; [exact H5 | apply (L_steal _ _ m5 0 2 [] [false] [2]); cmp]. }
  eapply lr_step; [exact H6 | apply (L_steal _ _ m6 0 1 [false] [] []); cmp].
Qed.

(** The steals are lazy: when Y takes the fork of depth 1, W is at depth 3 and its deque
    holds the depths 1 and 2; afterwards it holds depth 2. *)
Lemma lazy_steal_depths :
  cur (bs m5) 0 = 3 /\ dq m5 0 = [1; 2] /\ path (bs m6) 2 = [true] /\ cur (bs m6) 0 = 3 /\
  dq m6 0 = [2] /\ path (bs m7) 1 = [false; true] /\ dq m7 0 = [].
Proof. vm_compute. repeat split. Qed.

Lemma rm10 : lreach pol_oldest ent_pinned m10.
Proof.
  assert (H8 : lreach pol_oldest ent_pinned m8).
  { eapply lr_step; [apply rm7 | apply lbase; [apply (SAlloc _ (bs m7) 1); act | intros; reflexivity]]. }
  assert (H9 : lreach pol_oldest ent_pinned m9).
  { eapply lr_step; [exact H8|]. apply L_base; [|intros; reflexivity].
    apply (W_walk sched_any (bs m8) 0 1 0 0 None 2).
    - act. - cmp. - vm_compute; discriminate. - ltc. - lec. - cmp. - cmp.
    - right. lec. - exact I. }
  eapply lr_step; [exact H9|].
  apply lbase; [apply (SEnt2 _ (bs m9) [] [] 0 2 (mkent 0 0)); cmp | intros; reflexivity].
Qed.

Theorem lazy_deep_entry : exists ls l e,
  lreach pol_oldest ent_pinned ls /\ In (l, e) (ents (bs ls)) /\ lk l = KList /\
  cdep (chunk_of (bs ls) (ea e)) < lL l.
Proof.
  exists m10, (mkloc KList 0 2), (mkent 0 0).
  split; [exact rm10|]. split; [vm_compute; left; reflexivity|]. split; [reflexivity | ltc].
Qed.

(** *** Promotion of a younger frame while an older one is promotable

    W enters two [par]s; the frames are [None; None], the older first.  A promotion takes
    the younger: it is the fork of depth 1.  The next takes the older: it is the fork of
    depth 2, nested the wrong way round (the older frame's body contains the younger
    frame).  A thief (thread 1) takes the deque's top, the entry of depth 1, which is the
    younger frame's right side, and runs it.  The younger frame ends first.  Its join pops
    the deque's bottom, the older frame's entry, and succeeds: by the code's rule the right
    side was not stolen, so W runs it in sequence, a second time ([young_double_run]).
    After it the older frame is left with an empty deque and no thread that holds its
    right side: neither join step can take it ([young_stuck]).

    The model's safety theorems hold in this run too ([lazy_inv] is for any policy): the
    deque is indexed by depth, so thieves still take the shallowest fork first. *)

Definition y1 := spork_st m0 0.
Definition y2 := spork_st y1 0.
Definition y3 := promo_st y2 0 [] [None] [].
Definition y4 := promo_st y3 0 [false] [] [Some 1].
Definition y5 := steal_st y4 0 1 [] [2].
Definition y6 :=
  mkl (join_post (bs y5) (Nat.eqb 0) 0 [false] (S (length [false])))
      (upd (dq y5) 0 []) (upd (fr y5) 0 [Some 2]) (boot y5).

Lemma ry5 : lreach pol_any ent_pinned y5.
Proof.
  assert (H1 : lreach pol_any ent_pinned y1) by (eapply lr_step; [apply rm0 | apply (L_spork _ _ m0 0); act]).
  assert (H2 : lreach pol_any ent_pinned y2) by (eapply lr_step; [exact H1 | apply (L_spork _ _ y1 0); act]).
  assert (H3 : lreach pol_any ent_pinned y3).
  { eapply lr_step; [exact H2 | apply (L_promote _ _ y2 0 [] [None] []); [cmp | cmp | cmp | exact I]]. }
  assert (H4 : lreach pol_any ent_pinned y4).
  { eapply lr_step; [exact H3 | apply (L_promote _ _ y3 0 [false] [] [Some 1]); [cmp | cmp | cmp | exact I]]. }
  eapply lr_step; [exact H4 | apply (L_steal _ _ y4 0 1 [] [false] [2]); cmp].
Qed.

Lemma sy56 : lstep pol_any ent_pinned y5 y6.
Proof. apply (L_join_fast _ _ y5 0 [false] false [Some 2] 1 [] 2); [cmp | cmp | cmp | no_out]. Qed.

(** The promotion of step 3 is not the code's: an older frame was promotable. *)
Lemma young_not_oldest : ~ pol_oldest [@None nat].
Proof. intros H. apply (H None); [left; reflexivity | reflexivity]. Qed.

Theorem young_double_run : exists ls ls' c,
  lreach pol_any ent_pinned ls /\ lstep pol_any ent_pinned ls ls' /\
  (** before: W at depth 3, frames (older first) promoted at depths 2 and 1, the deque
      holds depth 2, and thread [c] runs the right side of the fork of depth 1 *)
  thr (bs ls) 0 = Some [false; false] /\ fr ls 0 = [Some 2; Some 1] /\ dq ls 0 = [2] /\
  thr (bs ls) c = Some [true] /\
  (** after the fast join of the frame promoted at depth 1: [c] still runs its right side *)
  thr (bs ls') 0 = Some [false] /\ fr ls' 0 = [Some 2] /\ dq ls' 0 = [] /\
  thr (bs ls') c = Some [true].
Proof.
  exists y5, y6, 1. split; [exact ry5|]. split; [exact sy56|]. vm_compute. repeat split.
Qed.

Theorem young_stuck :
  lreach pol_any ent_pinned y6 /\
  (forall rest k', dq y6 0 <> rest ++ [k']) /\
  (forall q fs k, thr (bs y6) 0 = Some (q ++ [false]) -> fr y6 0 = fs ++ [Some k] -> k <> S (length q)).
Proof.
  assert (E1 : thr (bs y6) 0 = Some [false]) by cmp.
  assert (E2 : fr y6 0 = [Some 2]) by cmp.
  assert (E3 : dq y6 0 = []) by cmp.
  split; [eapply lr_step; [exact ry5 | exact sy56]|]. split.
  - intros rest k' H. rewrite E3 in H. destruct rest; discriminate.
  - intros q fs k Ht Hf Hk. rewrite E1 in Ht. rewrite E2 in Hf. injection Ht as Ht.
    destruct q as [|b q].
    2: { simpl in Ht. injection Ht as _ Ht. destruct q; discriminate. }
    destruct fs as [|x fs].
    2: { simpl in Hf. injection Hf as _ Hf. destruct fs; discriminate. }
    simpl in Hf, Hk. injection Hf as Hf. lia.
Qed.

(** *** An object of a third thread's heap

    W forks, Z (thread 2) steals the fork of depth 1; W forks again, R (thread 1) steals the
    fork of depth 2.  W and R are apart at depth 2; Z is apart from both at depth 1.  Z
    allocates A in its heap (depth 2); R allocates the root (depth 3), which holds a pointer
    to A.  W reads the root through entanglement: the walk's depth is 2 and it reaches A. *)

Definition t1 := spork_st m0 0.
Definition t2 := promo_st t1 0 [] [] [].
Definition t3 := steal_st t2 0 2 [] [].
Definition t4 := spork_st t3 0.
Definition t5 := promo_st t4 0 [false] [Some 1] [].
Definition t6 := steal_st t5 0 1 [false] [].
Definition t7 := setb t6 (alloc_post (bs t6) 2).
Definition t8 := setb t7 (alloc_post (bs t7) 1).

Lemma rt8 ent : lreach pol_oldest ent t8.
Proof.
  assert (H1 : lreach pol_oldest ent t1) by (eapply lr_step; [apply rm0 | apply (L_spork _ _ m0 0); act]).
  assert (H2 : lreach pol_oldest ent t2).
  { eapply lr_step; [exact H1 | apply (L_promote _ _ t1 0 [] [] []); [cmp | cmp | cmp | exact po_nil]]. }
  assert (H3 : lreach pol_oldest ent t3).
  { eapply lr_step; [exact H2 | apply (L_steal _ _ t2 0 2 [] [] []); cmp]. }
  assert (H4 : lreach pol_oldest ent t4) by (eapply lr_step; [exact H3 | apply (L_spork _ _ t3 0); act]).
  assert (H5 : lreach pol_oldest ent t5).
  { eapply lr_step; [exact H4 | apply (L_promote _ _ t4 0 [false] [Some 1] []); [cmp | cmp | cmp | exact (po_one 1)]]. }
  assert (H6 : lreach pol_oldest ent t6).
  { eapply lr_step; [exact H5 | apply (L_steal _ _ t5 0 1 [false] [] []); cmp]. }
  assert (H7 : lreach pol_oldest ent t7).
  { eapply lr_step; [exact H6 | apply lbase; [apply (SAlloc _ (bs t6) 2); act | intros; reflexivity]]. }
  eapply lr_step; [exact H7 | apply lbase; [apply (SAlloc _ (bs t7) 1); act | intros; reflexivity]].
Qed.

(** A (address 0) is at depth 2 in Z's heap; the root (address 1) at depth 3 in R's; the
    forks: W-R at depth 2, W-Z and R-Z at depth 1; the walk's capped depth is 2. *)
Lemma third_depths :
  cown (chunk_of (bs t8) 0) = 2 /\ cdep (chunk_of (bs t8) 0) = 2 /\
  cown (chunk_of (bs t8) 1) = 1 /\ cdep (chunk_of (bs t8) 1) = 3 /\
  fd (bs t8) 0 1 = 2 /\ fd (bs t8) 0 2 = 1 /\ fd (bs t8) 1 2 = 1 /\
  cap (bs t8) 0 1 (lca (path (bs t8) 0) (clab (chunk_of (bs t8) 1))) = 2.
Proof. vm_compute. repeat split. Qed.

(** Without the premise: A is not pinned.  The walk pins it at 2, its own depth, and lists
    it at depth 2 of W's chain.  Z collects depth 2 and copies A; W's entry is left at the
    forwarding pointer. *)

Definition t9 := setb t8 (walk_st (bs t8) 0 0 0 None 2).
Definition t10 := setb t9 (set_ents (bs t9) ([] ++ (mkloc KList 0 2, mkent 0 0) :: [])).
Definition t11 := setb t10 (collect_post (bs t10) 2 2 [0] [] (fun _ => Live)).

Lemma rt10 : lreach pol_oldest ent_any t10.
Proof.
  assert (H9 : lreach pol_oldest ent_any t9).
  { eapply lr_step; [apply rt8|].
    apply (L_walk3 _ _ t8 0 1 0 0 None 2);
      [act | cmp | vm_compute; discriminate | ltc | lec | cmp | cmp | exact I]. }
  eapply lr_step; [exact H9|].
  apply lbase; [apply (SEnt2 _ (bs t9) [] [] 0 2 (mkent 0 0)); cmp | intros; reflexivity].
Qed.

Lemma tpre10 : collect_pre (bs t10) 2 2 [0] [].
Proof.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d H1 H2. exfalso.
    assert (E : cur (bs t10) 2 = 2) by cmp. lia.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 0, (Some 2). split; [cmp | cbn [unpinnable]; lec].
Qed.

Theorem third_S_fails : exists ls T m cp up a l e,
  lreach pol_oldest ent_any ls /\ collect_pre (bs ls) T m cp up /\ In a cp /\
  In (l, e) (ents (bs ls)) /\ ea e = a /\ lk l = KList /\ lt l <> T.
Proof.
  exists t10, 2, 2, [0], [], 0, (mkloc KList 0 2), (mkent 0 0).
  split; [exact rt10|]. split; [exact tpre10|]. split; [left; reflexivity|].
  split; [vm_compute; left; reflexivity|]. split; [reflexivity|]. split; [reflexivity | discriminate].
Qed.

Theorem third_P2_fails : exists ls l e a' g,
  lreach pol_oldest ent_any ls /\ In (l, e) (ents (bs ls)) /\ lk l = KList /\
  cst (chunk_of (bs ls) (ea e)) = Live /\ wd (bs ls) (ea e) = WFwd a' g.
Proof.
  exists t11, (mkloc KList 0 2), (mkent 0 0), 2, 0.
  split.
  { eapply lr_step; [exact rt10|]. apply lbase; [apply SCollect; exact tpre10 | intros; reflexivity]. }
  split; [vm_compute; left; reflexivity|]. split; [reflexivity|]. split; cmp.
Qed.

(** With the premise: R had read A through entanglement before it made the root, so A is
    pinned at 1, the fork between R and Z, and R's chain lists it at depth 1.  W's walk
    then lists A at depth 2 of W's chain: an entry deeper than the fork (depth 1) between
    its thread and the object's owner, for an object that is concurrent for that thread.
    The invariant holds ([goodB]) and the theorems above apply. *)

Definition e9 := setb t8 (walk_st (bs t8) 1 0 0 None 1).
Definition e10 := setb e9 (set_ents (bs e9) ([] ++ (mkloc KList 1 1, mkent 0 0) :: [])).
Definition e11 := setb e10 (walk_st (bs e10) 0 0 0 (Some 1) 2).
Definition e12 :=
  setb e11 (set_ents (bs e11) ([] ++ (mkloc KList 0 2, mkent 0 0) :: [(mkloc KList 1 1, mkent 0 0)])).

Lemma re12 : lreach pol_oldest ent_pinned e12.
Proof.
  assert (H9 : lreach pol_oldest ent_pinned e9).
  { eapply lr_step; [apply rt8|]. apply lbase; [|intros; reflexivity].
    apply (SEnt1 _ (bs t8) 1 0 0 None 1 1).
    - act. - cmp. - cmp. - vm_compute; discriminate. - ltc. - cmp. - lec. - lec. }
  assert (H10 : lreach pol_oldest ent_pinned e10).
  { eapply lr_step; [exact H9|].
    apply lbase; [apply (SEnt2 _ (bs e9) [] [] 1 1 (mkent 0 0)); cmp | intros; reflexivity]. }
  assert (H11 : lreach pol_oldest ent_pinned e11).
  { eapply lr_step; [exact H10|].
    apply (L_walk3 _ _ e10 0 1 0 0 (Some 1) 2);
      [act | cmp | vm_compute; discriminate | ltc | lec | cmp | cmp | exists 0, 1; split; [cmp | lec]]. }
  eapply lr_step; [exact H11|].
  apply lbase; [|intros; reflexivity].
  apply (SEnt2 _ (bs e11) [] [(mkloc KList 1 1, mkent 0 0)] 0 2 (mkent 0 0)). cmp.
Qed.

Theorem third_deep_entry : exists ls l e,
  lreach pol_oldest ent_pinned ls /\ In (l, e) (ents (bs ls)) /\ lk l = KList /\
  lt l <> cown (chunk_of (bs ls) (ea e)) /\
  fd (bs ls) (lt l) (cown (chunk_of (bs ls) (ea e))) < lL l /\
  fd (bs ls) (lt l) (cown (chunk_of (bs ls) (ea e))) < cdep (chunk_of (bs ls) (ea e)).
Proof.
  exists e12, (mkloc KList 0 2), (mkent 0 0).
  split; [exact re12|]. split; [vm_compute; left; reflexivity|]. split; [reflexivity|].
  split; [vm_compute; discriminate|]. split; ltc.
Qed.
