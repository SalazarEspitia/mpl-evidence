(** * [make_entangled]'s walk as a step (gap 3 of README.md), added on 2026-12-03.

    [manage_entangled] ([decheck.c:461-534] with SalazarEspitia/mpl PR 50's cap) calls
    [make_entangled] ([:384-458]) on the object it was given, the root.  When the root is
    immutable, [make_entangled] walks its fields ([:417-421]) with one unpin depth [u] for
    everything it reaches: the capped depth of the root, or less when the root or an
    immutable object on the way was pinned lower ([:420], [:509]).  Each mutable object it
    reaches is pinned at [min(old, u)] ([:412]) and, if it is not a suspect, listed in the
    current thread's chain at depth [u] ([:448-451]).  The cap bounds [u] by the root's
    depth, not by the reached object's: a reached object can be in a shallower heap (an up
    pointer of the root), and its entry is then deeper than the object.

    Depths: 1 is the root heap, larger is deeper.  "An entry deeper than its object" means
    [lL l > cdep (chunk_of s (ea e))].

    This file has the walk in two forms, both on top of Cap.v's steps (the capped write):

    - [W_walk]: the read barriers' walk ([assign.c:28], [:66]).  The root is an object of
      another thread's heap, concurrent for the reader.
    - [W_walkwb]: the walk of the write barrier's entangled branch ([assign.c:217]).  The
      root is the source, ordered for the writer; the destination is concurrent.

    and one premise [sched], on the reader's (writer's) thread at the walk:

    - [sched_any]: none.  Then a run reaches F1 ([F1_walk], [S_fails_walk],
      [P2_fails_walk]): a collection copies an object whose entry is in a grain's output.
    - [sched_sf]: the forks of the thread's path that have a thread on their other side are
      closed downwards (if the fork at depth [F] has one, so has each fork at depths
      [1 .. F-1]).  MaPLe's deque gives this for a thread's own forks: thieves take the
      shallowest first ([abp-deque.c:110-142]).  Then the invariant holds, with entries
      deeper than their objects ([walk_deep_entry]), and P2, lemma S and F hold
      ([P2_entry_walk], [lemma_S_walk], [P2_copySuspect_walk]); in particular no collection
      copies an object whose entry is in a grain's output ([out_not_copied]).

    [DC_step] shows that the premise is an invariant of the model's threads when a fork is
    stolen only if every fork of the forking thread's path already is.

    Not in the step: objects the root reaches through a pointer to a third thread's heap
    (an entangled pointer inside the root); they are pinned ([SPin]) but their entry isn't
    modelled.  WALK-NOTES.md has the code reading. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve Theorems Runs Cap.

(** ** Paths: the common prefix is an ultrametric *)

Lemma lcp_ultra p q r : Nat.min (lcp p q) (lcp q r) <= lcp p r.
Proof.
  revert q r; induction p as [|a p IH]; intros q r; simpl; [lia|].
  destruct q as [|b q]; simpl; [lia|].
  destruct r as [|c r]; simpl; [lia|].
  specialize (IH q r). destruct a, b, c; simpl; lia.
Qed.

Lemma fd_ultra s t x y : Nat.min (fd s t x) (fd s x y) <= fd s t y.
Proof. unfold fd. pose proof (lcp_ultra (path s t) (path s x) (path s y)). lia. Qed.

(** ** The premise on the scheduler *)

(** The forks of [t]'s path with a thread on their other side are closed downwards. *)
Definition DCt (s : state) (t : nat) : Prop :=
  forall F d, stolen s t F -> 1 <= d -> d < F -> stolen s t d.

Definition sched_any : state -> nat -> Prop := fun _ _ => True.
Definition sched_sf : state -> nat -> Prop := DCt.

(** ** The steps *)

(** [in_chain s x a]: the object at [a] is in thread [x]'s chain or in an ancestor heap of
    it: what an object allocated in [x]'s chain can point to without entanglement. *)
Definition in_chain (s : state) (x a : nat) : Prop :=
  cown (chunk_of s a) = x \/ cdep (chunk_of s a) <= fd s x (cown (chunk_of s a)).

Inductive stepw (sched : state -> nat -> Prop) : state -> state -> Prop :=
| W_step s s' : stepc s s' -> stepw sched s s'
| W_walk s t r a o pin u :
    (** the reader [t] and the root [r]: a live object of another thread's heap, deeper
        than the fork that separates the two (the read barrier's failed [decheck]) *)
    active s t -> cst (chunk_of s r) = Live -> cown (chunk_of s r) <> t ->
    fd s t (cown (chunk_of s r)) < cdep (chunk_of s r) ->
    (** the walk's depth: the capped depth of the root, or less *)
    u <= cap s t r (lca (path s t) (clab (chunk_of s r))) ->
    (** the reached object: live, in the chain of the root's owner or an ancestor heap *)
    wd s a = WObj o pin -> cst (chunk_of s a) = Live -> in_chain s (cown (chunk_of s r)) a ->
    sched s t ->
    stepw sched s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                        ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s))
| W_walkwb s t r b a o pin u :
    (** the writer [t], the source [r] (ordered for the writer) and the destination [b]
        (concurrent), as in [C_WBE] *)
    active s t -> cst (chunk_of s r) = Live -> in_chain s t r ->
    cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
    fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
    u <= cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) ->
    wd s a = WObj o pin -> cst (chunk_of s a) = Live -> in_chain s (cown (chunk_of s r)) a ->
    sched s t ->
    stepw sched s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                        ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s)).

Inductive reachablew (sched : state -> nat -> Prop) : state -> Prop :=
| rw_init : reachablew sched s0
| rw_step s s' : reachablew sched s -> stepw sched s s' -> reachablew sched s'.

(** ** The invariant, with the premise *)

Lemma live_chunk_ok s a : Inv s -> cst (chunk_of s a) = Live -> chunk_ok s (chunk_of s a).
Proof. intros HI Hl. apply (i_chunk s HI). unfold chunk_of in Hl. rewrite Hl. discriminate. Qed.

(** The entry the walk makes, given that its depth is at most the depth [F] of a fork of
    the thread's path that has a thread on its other side, and that the object is in the
    thread's chain, or ancestor data for it down to [min u dX]. *)
Lemma inv_walk_entry s t a o pin u F :
  Inv s -> active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  (t = cown (chunk_of s a) \/ Nat.min u (cdep (chunk_of s a)) <= fd s t (cown (chunk_of s a))) ->
  u <= F -> stolen s t F -> DCt s t ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s)).
Proof.
  intros HI Ht Hw Hl Hown HuF HF Hdc. apply inv_pin_add; auto.
  destruct (Nat.eq_dec (cdep (chunk_of s a)) 0) as [E0|E0]; [left; exact E0|].
  right; left. unfold goodA; simpl. split; [exact Ht|]. split; [exact Hown|]. split; [|split].
  - intros _. exists (newpin pin u). split; [reflexivity|]. destruct pin; simpl; lia.
  - intros d H1 H2. apply (Hdc F d HF); lia.
  - intros H; discriminate.
Qed.

(** The write barrier's capped depth is at most the depth of the fork that separates the
    writer from the destination's owner: the source's label agrees with the writer's path
    down to the source's depth, and the destination's label leaves that path at the fork. *)
Lemma capwb_le_fork s t r b :
  Inv s -> active s t -> cst (chunk_of s r) = Live -> in_chain s t r ->
  cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
  fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
  cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) <= fd s t (cown (chunk_of s b)).
Proof.
  intros HI Ht Hlr Hord Hlb Hne Hcon.
  pose proof (live_chunk_ok s r HI Hlr) as [Ar [Dr1 [Dr2 [Dr3 Dr4]]]].
  pose proof (live_chunk_ok s b HI Hlb) as Hokb.
  pose proof (D1_lca s t _ Hokb Hcon) as ED.
  set (Fb := fd s t (cown (chunk_of s b))) in *.
  unfold cap.
  destruct (Nat.le_gt_cases (cdep (chunk_of s r)) Fb) as [Hle|Hgt]; [lia|].
  (* the source is deeper than the fork: its label agrees with the writer's path on the
     first [cdep r - 1] bits, more than the destination's label does *)
  assert (Hfirst : firstn (pred (cdep (chunk_of s r))) (clab (chunk_of s r))
                   = firstn (pred (cdep (chunk_of s r))) (path s t)).
  { destruct Hord as [E|E]; [rewrite <- E; exact Dr4|].
    rewrite Dr4.
    (* the owner's path and the writer's agree on the first [fd - 1] bits *)
    assert (Hagree : forall (p q : list bool) k, k <= lcp p q -> firstn k p = firstn k q).
    { induction p as [|x p IH]; intros q k Hk; simpl in Hk.
      - replace k with 0 by lia. reflexivity.
      - destruct q as [|y q]; [replace k with 0 by lia; reflexivity|].
        destruct (Bool.eqb x y) eqn:Exy; [|replace k with 0 by lia; reflexivity].
        apply Bool.eqb_prop in Exy. subst y. destruct k as [|k]; [reflexivity|].
        simpl. f_equal. apply IH. lia. }
    apply Hagree. unfold fd in E. rewrite lcp_sym. lia. }
  assert (El : lcp (clab (chunk_of s b)) (clab (chunk_of s r)) = lcp (clab (chunk_of s b)) (path s t)).
  { apply (lcp_firstn (pred (cdep (chunk_of s r)))); [exact Hfirst|].
    unfold lca in ED. rewrite lcp_sym in ED. lia. }
  unfold lca. rewrite El. unfold lca in ED. rewrite lcp_sym in ED. lia.
Qed.

Theorem inv_stepw s s' : Inv s -> stepw sched_sf s s' -> Inv s'.
Proof.
  intros HI Hs. destruct Hs as [s s' Hc | s t r a o pin u Ht Hlr Hne Hcon Hu Hw Hl Hch Hsc
                                | s t r b a o pin u Ht Hlr Hord Hlb Hne Hcon Hu Hw Hl Hch Hsc].
  - exact (inv_stepc s s' HI Hc).
  - (* the read barriers' walk *)
    pose proof (live_chunk_ok s r HI Hlr) as Hokr.
    assert (HuF : u <= fd s t (cown (chunk_of s r))).
    { rewrite (D1_lca s t _ Hokr Hcon) in Hu. unfold cap in Hu. lia. }
    apply (inv_walk_entry s t a o pin u (fd s t (cown (chunk_of s r)))); auto.
    + destruct (Nat.eq_dec t (cown (chunk_of s a))) as [E|E]; [left; exact E | right].
      destruct Hch as [E'|E'].
      * rewrite E'. lia.
      * pose proof (fd_ultra s t (cown (chunk_of s r)) (cown (chunk_of s a))). lia.
    + exists (cown (chunk_of s r)). split; [exact Hne|]. split; [|reflexivity].
      destruct Hokr as [A _]. exact A.
  - (* the write barrier's walk *)
    pose proof (live_chunk_ok s r HI Hlr) as Hokr.
    pose proof (live_chunk_ok s b HI Hlb) as Hokb.
    pose proof (capwb_le_fork s t r b HI Ht Hlr Hord Hlb Hne Hcon) as Hcap.
    assert (Hur : u <= cdep (chunk_of s r)) by (unfold cap in Hu; lia).
    apply (inv_walk_entry s t a o pin u (fd s t (cown (chunk_of s b)))); auto.
    + destruct (Nat.eq_dec t (cown (chunk_of s a))) as [E|E]; [left; exact E | right].
      destruct Hord as [Er|Er]; destruct Hch as [E'|E'].
      * exfalso. apply E. rewrite E'. symmetry. exact Er.
      * rewrite Er in E'. lia.
      * rewrite E'. lia.
      * pose proof (fd_ultra s t (cown (chunk_of s r)) (cown (chunk_of s a))). lia.
    + lia.
    + exists (cown (chunk_of s b)). split; [exact Hne|]. split; [|reflexivity].
      destruct Hokb as [A _]. exact A.
Qed.

Theorem inv_reachablew s : reachablew sched_sf s -> Inv s.
Proof. intros Hr. induction Hr; [apply inv_init | eapply inv_stepw; eauto]. Qed.

(** ** P2, lemma S and F with the walk, under the premise *)

Theorem P2_entry_walk s l e :
  reachablew sched_sf s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin /\
              (forall a2 p2, wd s a2 = WObj (eo e) p2 -> a2 = ea e).
Proof. intros Hr. apply P2_entry_inv. exact (inv_reachablew s Hr). Qed.

Theorem lemma_S_walk s T m cp up a l e :
  reachablew sched_sf s -> collect_pre s T m cp up -> In a cp -> In (l, e) (ents s) -> ea e = a ->
  lk l = KCS \/
  (lk l = KList /\ lt l = T /\ lL l = cdep (chunk_of s a) /\ walkedb T m l = true).
Proof. intros Hr. apply lemma_S_inv. exact (inv_reachablew s Hr). Qed.

Theorem P2_copySuspect_walk s T m cp up fate l e a' g :
  reachablew sched_sf s -> collect_pre s T m cp up -> In (l, e) (ents s) -> walkedb T m l = true ->
  cst (chunk_of s (ea e)) <> Dead -> cwd s (gc s) cp up (ea e) = WFwd a' g ->
  g = gc s /\ scope_test s T m (chunk_of s (ea e)) = true /\
  wd (collect_post s T m cp up fate) a' = WObj (eo e) None /\
  cst (chunk_of (collect_post s T m cp up fate) a') = Live /\
  cown (chunk_of (collect_post s T m cp up fate) a') = T /\
  (forall a2 p2, wd (collect_post s T m cp up fate) a2 = WObj (eo e) p2 -> a2 = a').
Proof. intros Hr. apply P2_copySuspect_inv. exact (inv_reachablew s Hr). Qed.

(** The early restore's question: between the grains and the commit, with entries in the
    grains' outputs, no local collection copies an object that has an entry there (or in a
    list of a depth other than the object's).  Nothing in the model stops a collection
    between the take and the commit except its scope. *)
Theorem out_not_copied s T m cp up l e :
  reachablew sched_sf s -> collect_pre s T m cp up -> In (l, e) (ents s) -> lk l = KOut ->
  ~ In (ea e) cp.
Proof.
  intros Hr Hpre Hin Hk Hcp.
  destruct (lemma_S_walk s T m cp up (ea e) l e Hr Hpre Hcp Hin eq_refl) as [H|[H _]];
    rewrite Hk in H; discriminate.
Qed.

Theorem deep_not_copied s T m cp up l e :
  reachablew sched_sf s -> collect_pre s T m cp up -> In (l, e) (ents s) -> lk l <> KCS ->
  cdep (chunk_of s (ea e)) < lL l -> ~ In (ea e) cp.
Proof.
  intros Hr Hpre Hin Hk Hdeep Hcp.
  destruct (lemma_S_walk s T m cp up (ea e) l e Hr Hpre Hcp Hin eq_refl) as [H|[_ [_ [H _]]]];
    [contradiction | lia].
Qed.

(** ** The premise as an invariant of the threads

    [DC s]: [DCt] for every active thread.  It depends on the threads' paths only.  It is
    kept by every step if a stolen fork ([SForkSteal]: a new thread on the right side of
    [t]'s fork) happens only when every fork of [t]'s path already has a thread on its other
    side ([sf_steal]): thieves take the shallowest fork first. *)
Definition DC (s : state) : Prop := forall t, active s t -> DCt s t.

Definition sf_steal (s s' : state) : Prop :=
  forall t t' p, thr s t = Some p -> thr s t' = None -> thr s' t' = Some (p ++ [true]) ->
  forall d, 1 <= d -> d < S (length p) -> stolen s t d.

Lemma DC_thr s s' : (forall x, thr s' x = thr s x) -> DC s -> DC s'.
Proof.
  intros H Hd t Ht F d HF H1 H2.
  assert (Hback : forall t d, stolen s' t d -> stolen s t d).
  { intros t0 d0 [x [Hx [Ha E]]]. exists x. unfold active, fd, path in *. rewrite !H in *. auto. }
  apply (stolen_thr s); auto. apply (Hd t) with (F := F); auto.
  unfold active in *. rewrite H in Ht. exact Ht.
Qed.

(** A step that only extends paths and keeps the forks between old threads. *)
Lemma fd_fork_old s t p ext x y :
  Inv s -> thr s t = Some p -> x <> y -> active s x -> active s y ->
  lcp (if Nat.eqb x t then p ++ ext else path s x) (if Nat.eqb y t then p ++ ext else path s y)
  = lcp (path s x) (path s y).
Proof.
  intros HI Ht Hne Hx Hy.
  destruct (active_some s x Hx) as [px Ex]. destruct (active_some s y Hy) as [py Ey].
  rewrite (path_some _ _ _ Ex), (path_some _ _ _ Ey).
  destruct (Nat.eqb_spec x t), (Nat.eqb_spec y t); subst; try congruence.
  - rewrite Ht in Ex. inversion Ex; subst px.
    rewrite lcp_app_notprefix; auto. apply (i_pf s HI t y); auto.
  - rewrite Ht in Ey. inversion Ey; subst py.
    rewrite (lcp_sym px), (lcp_sym px). rewrite lcp_app_notprefix; auto. apply (i_pf s HI t x); auto.
Qed.

Lemma DC_fork_local s t p b :
  Inv s -> thr s t = Some p -> DC s -> DC (set_thr s (upd (thr s) t (Some (p ++ [b])))).
Proof.
  intros HI Ht Hd.
  set (s' := set_thr s (upd (thr s) t (Some (p ++ [b])))).
  assert (Hact : forall x, active s' x <-> active s x).
  { intros x. unfold s', active; simpl; unfold upd. destruct (Nat.eqb_spec x t); [subst; rewrite Ht|]; split; auto; discriminate. }
  assert (Hpath : forall x, path s' x = if Nat.eqb x t then p ++ [b] else path s x).
  { intros x. unfold s', path; simpl; unfold upd. destruct (Nat.eqb x t); reflexivity. }
  assert (Hfd : forall x y, x <> y -> active s x -> active s y -> fd s' x y = fd s x y).
  { intros x y Hne Hx Hy. unfold fd. rewrite !Hpath. f_equal. apply (fd_fork_old s t p [b]); auto. }
  assert (Hst : forall z d, active s z -> (stolen s' z d <-> stolen s z d)).
  { intros z d Hz. split; intros [x [Hx [Ha E]]]; exists x; (split; [exact Hx|]).
    - apply Hact in Ha. split; [exact Ha|]. rewrite <- Hfd; auto.
    - split; [apply Hact; exact Ha|]. rewrite Hfd; auto. }
  intros z Hz F d HF H1 H2. apply Hact in Hz. apply Hst; auto.
  apply (Hd z Hz F d); auto. apply Hst; auto.
Qed.

Lemma DC_fork_steal s t t' p :
  Inv s -> thr s t = Some p -> thr s t' = None -> DC s ->
  (forall d, 1 <= d -> d < S (length p) -> stolen s t d) ->
  DC (set_thr s (upd (upd (thr s) t (Some (p ++ [false]))) t' (Some (p ++ [true])))).
Proof.
  intros HI Ht Ht' Hd Hsf.
  set (s' := set_thr s (upd (upd (thr s) t (Some (p ++ [false]))) t' (Some (p ++ [true])))).
  assert (Htt : t <> t') by (intro; subst; congruence).
  assert (At : active s t) by (unfold active; rewrite Ht; discriminate).
  assert (Hold : forall x, active s x -> x <> t').
  { intros x Hx E. subst. unfold active in Hx. congruence. }
  assert (Hact : forall x, active s' x <-> (x = t' \/ active s x)).
  { intros x. unfold s', active; simpl; unfold upd.
    destruct (Nat.eqb_spec x t'); [subst; split; [auto | discriminate]|].
    destruct (Nat.eqb_spec x t); [subst; rewrite Ht; split; [right|]; discriminate|].
    split; [auto | intros [E|E]; [contradiction | exact E]]. }
  assert (Hpath : forall x, x <> t' -> path s' x = if Nat.eqb x t then p ++ [false] else path s x).
  { intros x Hx. unfold s', path; simpl; unfold upd.
    destruct (Nat.eqb_spec x t'); [contradiction|]. destruct (Nat.eqb x t); reflexivity. }
  assert (Hpt' : path s' t' = p ++ [true]).
  { unfold s', path; simpl; unfold upd. rewrite Nat.eqb_refl. reflexivity. }
  assert (Hfd : forall x y, x <> y -> active s x -> active s y -> fd s' x y = fd s x y).
  { intros x y Hne Hx Hy. unfold fd. rewrite !Hpath by auto. f_equal.
    apply (fd_fork_old s t p [false]); auto. }
  (* the new thread sees every old thread other than [t] where [t] saw it *)
  assert (Hfd' : forall x, x <> t -> active s x -> fd s' t' x = fd s t x).
  { intros x Hx Ax. unfold fd. rewrite Hpt', Hpath by auto.
    destruct (Nat.eqb_spec x t); [contradiction|].
    rewrite (path_some _ _ _ Ht). f_equal. apply lcp_app_notprefix.
    destruct (active_some s x Ax) as [px Ex]. rewrite (path_some _ _ _ Ex).
    apply (i_pf s HI t x); auto. }
  assert (Hfdtt : fd s' t t' = S (length p)).
  { unfold fd. rewrite Hpt', Hpath by auto. rewrite Nat.eqb_refl.
    pose proof (lcp_sides p false) as E. simpl in E. rewrite E. reflexivity. }
  assert (Hup : forall z d, active s z -> stolen s z d -> stolen s' z d).
  { intros z d Hz [x [Hx [Ha E]]]. exists x. split; [exact Hx|]. split; [apply Hact; auto|].
    rewrite Hfd; auto. }
  assert (Hup' : forall d, stolen s t d -> stolen s' t' d).
  { intros d [x [Hx [Ha E]]]. exists x. split; [exact (Hold x Ha)|]. split; [apply Hact; auto|].
    rewrite Hfd'; auto. }
  intros z Hz F d [x [Hx [Ax E]]] H1 H2. apply Hact in Hz. apply Hact in Ax.
  destruct Hz as [Hz|Hz].
  - (* the new thread *)
    subst z. apply Hup'. destruct Ax as [Ax|Ax]; [congruence|].
    destruct (Nat.eq_dec x t) as [Ext|Ext].
    + subst x. rewrite fd_sym, Hfdtt in E. apply Hsf; lia.
    + rewrite Hfd' in E by auto. apply (Hd t At F d); auto. exists x. auto.
  - pose proof (Hold z Hz) as Hzt'. destruct Ax as [Ax|Ax].
    + (* the witness is the new thread *)
      subst x. destruct (Nat.eq_dec z t) as [Ezt|Ezt].
      * subst z. rewrite Hfdtt in E. apply Hup; auto. apply Hsf; lia.
      * rewrite fd_sym, Hfd' in E by auto. apply Hup; auto.
        apply (Hd z Hz F d); auto. exists t. split; [auto|]. split; [exact At|].
        rewrite fd_sym. exact E.
    + apply Hup; auto. apply (Hd z Hz F d); auto. exists x. split; [exact Hx|]. split; [exact Ax|].
      rewrite <- Hfd; auto.
Qed.

Section JoinDC.
Variables (s : state) (J : nat -> bool) (p : nat) (q : list bool) (bp : bool).
Hypothesis HJp : J p = true.
Hypothesis Hp : thr s p = Some (q ++ [bp]).
Hypothesis HJ : forall y py, J y = true -> thr s y = Some py -> exists b, py = q ++ [b].
Hypothesis HnJ : forall x px, J x = false -> thr s x = Some px -> ~ prefix q px.

Let F := S (length q).
Let s' := join_post s J p q F.

Lemma jd_active x : active s' x -> (x = p \/ J x = false) /\ (x <> p -> active s x).
Proof.
  unfold s', active; simpl. destruct (J x) eqn:E.
  - destruct (Nat.eqb_spec x p); [intros _; split; [left; auto | contradiction] | intros H; contradiction].
  - intros H. split; [right; reflexivity | intros _; exact H].
Qed.

Lemma DC_join : DC s -> DC s'.
Proof.
  intros Hd.
  assert (Ap : active s p) by (unfold active; rewrite Hp; discriminate).
  intros z Hz Fz d [x [Hx [Ax E]]] H1 H2.
  destruct (jd_active z Hz) as [Hz1 Hz2]. destruct (jd_active x Ax) as [Hx1 Hx2].
  destruct (Nat.eq_dec z p) as [Ezp|Ezp].
  - (* the joined thread *)
    subst z. assert (Hxp : x <> p) by auto.
    destruct Hx1 as [Hx1|Hx1]; [contradiction|]. specialize (Hx2 Hxp).
    destruct (j_fd_mixed s J p q HJp HJ HnJ p x HJp Ap Hx1 Hx2) as [Ef Hlt].
    fold F in Hlt. fold F s' in Ef. rewrite <- Ef in E.
    apply (j_stolen_J s J p q HJp HJ HnJ p d HJp Ap); [|fold F; lia].
    apply (Hd p Ap Fz d); auto. exists x. auto.
  - destruct Hz1 as [Hz1|Hz1]; [contradiction|]. specialize (Hz2 Ezp).
    apply (j_stolen_nJ s J p q bp HJp Hp HJ HnJ z d Hz1 Hz2).
    apply (Hd z Hz2 Fz d); auto.
    destruct (Nat.eq_dec x p) as [Exp|Exp].
    + subst x. destruct (j_fd_mixed s J p q HJp HJ HnJ p z HJp Ap Hz1 Hz2) as [Ef _].
      fold F s' in Ef. exists p. split; [auto|]. split; [exact Ap|].
      rewrite fd_sym, Ef, fd_sym. exact E.
    + destruct Hx1 as [Hx1|Hx1]; [contradiction|]. specialize (Hx2 Exp).
      exists x. split; [exact Hx|]. split; [exact Hx2|].
      rewrite <- (j_fd_nJ s J p q z x Hz1 Hx1). exact E.
Qed.

End JoinDC.

Lemma DC_join_local s t p b :
  Inv s -> thr s t = Some (p ++ [b]) ->
  (forall x px, x <> t -> thr s x = Some px -> ~ prefix p px) ->
  DC s -> DC (join_post s (Nat.eqb t) t p (S (length p))).
Proof.
  intros HI Ht Hn Hd. apply (DC_join s (Nat.eqb t) t p b); auto.
  - apply Nat.eqb_refl.
  - intros y py Hy Ey. apply Nat.eqb_eq in Hy. subst. rewrite Ht in Ey. inversion Ey; eauto.
  - intros x px Hx Ex. apply Nat.eqb_neq in Hx. apply (Hn x); auto.
Qed.

Lemma DC_join_steal s p c q :
  Inv s -> thr s p = Some (q ++ [false]) -> thr s c = Some (q ++ [true]) ->
  DC s -> DC (join_post s (fun x => Nat.eqb p x || Nat.eqb c x) p q (S (length q))).
Proof.
  intros HI Hp Hc Hd. apply (DC_join s _ p q false); auto.
  - rewrite Nat.eqb_refl. reflexivity.
  - intros y py Hy Ey. apply orb_true_iff in Hy as [Hy|Hy]; apply Nat.eqb_eq in Hy; subst.
    + rewrite Hp in Ey. inversion Ey; eauto.
    + rewrite Hc in Ey. inversion Ey; eauto.
  - intros x px Hx Ex. apply orb_false_iff in Hx as [Hx1 Hx2].
    apply Nat.eqb_neq in Hx1. apply Nat.eqb_neq in Hx2.
    intros [r Er]. subst px. destruct r as [|b r].
    + rewrite app_nil_r in Ex. apply (i_pf s HI x p q (q ++ [false])); auto. apply prefix_app.
    + destruct b.
      * apply (i_pf s HI c x (q ++ [true]) (q ++ true :: r)); auto. exists r. rewrite <- app_assoc. reflexivity.
      * apply (i_pf s HI p x (q ++ [false]) (q ++ false :: r)); auto. exists r. rewrite <- app_assoc. reflexivity.
Qed.

Theorem DC_step sched s s' : Inv s -> DC s -> stepw sched s s' -> sf_steal s s' -> DC s'.
Proof.
  intros HI Hd Hs Hsf.
  destruct Hs as [s s' Hc | |]; [|apply (DC_thr s); auto|apply (DC_thr s); auto].
  destruct Hc as [s s' Hb|]; [|apply (DC_thr s); auto].
  destruct Hb; try (apply (DC_thr s); [reflexivity | exact Hd]).
  - (* SForkLocal *) apply DC_fork_local; auto.
  - (* SForkSteal *)
    apply DC_fork_steal; auto. eapply Hsf; eauto.
    simpl. unfold upd. rewrite Nat.eqb_refl. reflexivity.
  - (* SJoinLocal *) eapply DC_join_local; eauto.
  - (* SJoinSteal *) eapply DC_join_steal; eauto.
Qed.

Lemma DC_init : DC s0.
Proof.
  intros t Ht F d [x [Hx [Ax _]]] _ _. exfalso.
  unfold active, s0 in Ht, Ax; simpl in Ht, Ax.
  destruct (Nat.eqb_spec t 0), (Nat.eqb_spec x 0); subst; congruence.
Qed.

(** Runs in which thieves take the shallowest fork first. *)
Inductive reachablesf : state -> Prop :=
| rsf_init : reachablesf s0
| rsf_step s s' : reachablesf s -> stepw sched_any s s' -> sf_steal s s' -> reachablesf s'.

(** In such runs the premise holds at every walk, so the walk needs no premise of its own:
    every such run is a run of [stepw sched_sf], and the theorems above apply. *)
Theorem sf_runs s : reachablesf s -> reachablew sched_sf s /\ DC s.
Proof.
  intros Hr. induction Hr as [|s s' Hr [IH1 IH2] Hs Hsf]; [split; [apply rw_init | apply DC_init]|].
  pose proof (inv_reachablew s IH1) as HI.
  split; [|exact (DC_step sched_any s s' HI IH2 Hs Hsf)].
  eapply rw_step; [exact IH1|].
  destruct Hs as [s s' Hc | s t r a o pin u Ht | s t r b a o pin u Ht].
  - apply W_step; exact Hc.
  - apply W_walk with (r := r); auto. exact (IH2 t Ht).
  - apply W_walkwb with (r := r) (b := b); auto. exact (IH2 t Ht).
Qed.

Corollary out_not_copied_sf s T m cp up l e :
  reachablesf s -> collect_pre s T m cp up -> In (l, e) (ents s) -> lk l = KOut -> ~ In (ea e) cp.
Proof. intros Hr. apply out_not_copied. exact (proj1 (sf_runs s Hr)). Qed.

(** ** The run without the premise: F1 by the walk alone

    No entangled write ([SWBE], [C_WBE]) in it.  Thread 0 is W, thread 1 the thief E.

    1. W allocates X in the root heap (depth 1).
    2. W forks; the right side is not stolen (W at depth 2).
    3. W forks again; E steals the right side (W and E at depth 3).  This is the step
       MaPLe's deque does not allow: the fork at depth 1 is still in W's deque.
    4. E allocates R (depth 3), an immutable object that points up to X.
    5. W reads R through entanglement.  [lcaHeapDepth] = 2 (the fork), the cap is
       min(2, 3, 3) = 2.  The walk reaches X, pins it at 2 and lists it at depth 2 of W's
       chain: an entry at depth 2 for an object at depth 1.
    6. A second walk, from a root that was pinned at 1 (a down pointer from the root
       heap), reaches X again: its unpin depth becomes 1 and it gets no new entry, it is a
       suspect already ([SPin]).
    7. E joins.  W, at depth 2, clears depth 2 in parallel: the take; the grain finds X
       PIN_ANY at 1 < 2, "not ready", and puts the entry in its output for depth 1.
    8. With the output out (an early restore of the floor to 1), W collects depths 1..2
       (its fork at depth 1 is not stolen): X is unpinnable (1 >= its depth 1) and is
       copied; its chunk is retired.  Lemma S fails.
    9. The commit puts the entry in W's list at depth 1, at the old forwarding pointer.
       The next collection copies the copy again, and its [copySuspect] follows the old
       pointer: F1. *)

Definition w1 := alloc_post s0 0.
Definition w2 := set_thr w1 (upd (thr w1) 0 (Some ([] ++ [false]))).
Definition w3 := set_thr w2 (upd (upd (thr w2) 0 (Some ([false] ++ [false]))) 1 (Some ([false] ++ [true]))).
Definition w4 := alloc_post w3 1.
Definition w5 := mkst (thr w4) (chk w4) (ach w4) (upd (wd w4) 0 (WObj 0 (Some (newpin None 2))))
                      ((mkloc KHeldE 0 2, mkent 0 0) :: ents w4) (gc w4) (fresh w4).
Definition w6 := set_ents w5 ([] ++ (mkloc KList 0 2, mkent 0 0) :: []).
Definition w7 := set_wd w6 (upd (wd w6) 0 (WObj 0 (Some (newpin (Some 2) 1)))).
Definition w8 := join_post w7 (fun x => Nat.eqb 0 x || Nat.eqb 1 x) 0 [false] (S (length [false])).
Definition w9 := set_ents w8 (map (take_ent 0 2) (ents w8)).
Definition w10 := set_ents w9 ([] ++ (mkloc KOut 0 1, mkent 0 0) :: []).
Definition w11 := collect_post w10 0 1 [0] [] fate1.
Definition w12 := set_ents w11 ([] ++ (mkloc KList 0 1, mkent 0 0) :: []).
Definition w13 := collect_post w12 0 1 [2] [] (fun _ => Live).

Lemma base sched s s' : step wb_none s s' -> stepw sched s s'.
Proof. intros H. apply W_step, C_step, H. Qed.

(** The walk of step 5: the root R (address 1) is at depth 3 in E's heap, the fork is at
    depth 2, the capped depth is 2, and X (address 0) is at depth 1. *)
Lemma walk_depths :
  cdep (chunk_of w4 1) = 3 /\ fd w4 0 (cown (chunk_of w4 1)) = 2 /\
  cap w4 0 1 (lca (path w4 0) (clab (chunk_of w4 1))) = 2 /\ cdep (chunk_of w4 0) = 1.
Proof. vm_compute. auto. Qed.

(** The premise fails there: W's fork at depth 2 has E on its other side, its fork at depth
    1 has nobody. *)
Lemma walk_not_sf : ~ sched_sf w4 0.
Proof.
  intros H. destruct (H 2 1) as [x [Hx [Ha E]]]; [|lia|lia|].
  - exists 1. split; [discriminate|]. split; [act | cmp].
  - destruct x as [|[|x]]; [contradiction | vm_compute in E; discriminate|].
    apply Ha. reflexivity.
Qed.

Lemma rw6 : reachablew sched_any w6.
Proof.
  assert (H1 : reachablew sched_any w1) by (eapply rw_step; [apply rw_init | apply base, (SAlloc _ s0 0); act]).
  assert (H2 : reachablew sched_any w2) by (eapply rw_step; [exact H1 | apply base, (SForkLocal _ w1 0 [] false); cmp]).
  assert (H3 : reachablew sched_any w3) by (eapply rw_step; [exact H2 | apply base, (SForkSteal _ w2 0 1 [false]); cmp]).
  assert (H4 : reachablew sched_any w4) by (eapply rw_step; [exact H3 | apply base, (SAlloc _ w3 1); act]).
  assert (H5 : reachablew sched_any w5).
  { eapply rw_step; [exact H4|]. apply (W_walk sched_any w4 0 1 0 0 None 2).
    - act. - cmp. - vm_compute; discriminate. - ltc. - lec. - cmp. - cmp.
    - right. lec. - exact I. }
  eapply rw_step; [exact H5 | apply base, (SEnt2 _ w5 [] [] 0 2 (mkent 0 0)); cmp].
Qed.

(** After the walk, an entry in a list is deeper than its object. *)
Theorem walk_deep_any : exists s l e,
  reachablew sched_any s /\ In (l, e) (ents s) /\ lk l = KList /\ cdep (chunk_of s (ea e)) < lL l.
Proof.
  exists w6, (mkloc KList 0 2), (mkent 0 0).
  split; [exact rw6|]. split; [vm_compute; left; reflexivity|]. split; [reflexivity | ltc].
Qed.

Lemma rw10 : reachablew sched_any w10.
Proof.
  assert (H7 : reachablew sched_any w7).
  { eapply rw_step; [exact rw6|]. apply base, (SPin _ w6 0 0 0 (Some 2) 1); [act | cmp | cmp]. }
  assert (H8 : reachablew sched_any w8).
  { eapply rw_step; [exact H7|]. apply base, (SJoinSteal _ w7 0 1 [false]); [cmp | cmp | no_out]. }
  assert (H9 : reachablew sched_any w9) by (eapply rw_step; [exact H8 | apply base, STake]).
  eapply rw_step; [exact H9|]. apply base, (SGrainOut _ w9 [] [] 0 2 (mkent 0 0) 0 1); [cmp | cmp | ltc].
Qed.

Lemma w_only_thread_0 : forall x, x <> 0 -> thr w10 x = None.
Proof. intros [|[|x]] H; [contradiction | cmp | cmp]. Qed.

Lemma wpre10 : collect_pre w10 0 1 [0] [].
Proof.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply w_only_thread_0. exact Hx.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 0, (Some 1). split; [cmp | cbn [unpinnable]; lec].
Qed.

Lemma rw12 : reachablew sched_any w12.
Proof.
  assert (H11 : reachablew sched_any w11) by (eapply rw_step; [exact rw10 | apply base, SCollect; exact wpre10]).
  eapply rw_step; [exact H11|]. apply base, (SCommit _ w11 [] [] 0 1 (mkent 0 0)). cmp.
Qed.

Lemma wpre12 : collect_pre w12 0 1 [2] [].
Proof.
  assert (Ho : forall x, x <> 0 -> thr w12 x = None) by exact w_only_thread_0.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply Ho. exact Hx.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 0, None. split; [cmp | exact I].
Qed.

(** Lemma S fails: the collection of [w10] copies X while X's entry is in a grain's output. *)
Theorem S_fails_walk : exists s T m cp up a l e,
  reachablew sched_any s /\ collect_pre s T m cp up /\ In a cp /\ In (l, e) (ents s) /\ ea e = a /\
  lk l = KOut /\ walkedb T m l = false.
Proof.
  exists w10, 0, 1, [0], [], 0, (mkloc KOut 0 1), (mkent 0 0).
  split; [exact rw10|]. split; [exact wpre10|]. split; [left; reflexivity|].
  split; [vm_compute; left; reflexivity|]. split; [reflexivity|]. split; reflexivity.
Qed.

(** F1: [copySuspect] in the collection of [w12] meets a forwarding pointer that an
    earlier collection wrote, and its target is not the object's header any more. *)
Theorem F1_walk : exists s T m cp up l e a' g,
  reachablew sched_any s /\ collect_pre s T m cp up /\ In (l, e) (ents s) /\ walkedb T m l = true /\
  cst (chunk_of s (ea e)) = Retired /\ cwd s (gc s) cp up (ea e) = WFwd a' g /\
  scope_test s T m (chunk_of s (ea e)) = true /\ g <> gc s /\
  (forall pin, cwd s (gc s) cp up a' <> WObj (eo e) pin).
Proof.
  exists w12, 0, 1, [2], [], (mkloc KList 0 1), (mkent 0 0), 2, 0.
  split; [exact rw12|]. split; [exact wpre12|]. split; [vm_compute; left; reflexivity|].
  split; [cmp|]. split; [cmp|]. split; [cmp|]. split; [cmp|].
  split; [vm_compute; intro H; discriminate H|]. intros pin. vm_compute. intro H; discriminate H.
Qed.

Theorem P2_fails_walk : exists s l e a' g,
  reachablew sched_any s /\ In (l, e) (ents s) /\ lk l = KList /\
  cst (chunk_of s (ea e)) = Live /\ wd s (ea e) = WFwd a' g.
Proof.
  exists w13, (mkloc KList 0 1), (mkent 2 0), 6, 1.
  split; [eapply rw_step; [exact rw12 | apply base, SCollect; exact wpre12]|].
  split; [vm_compute; left; reflexivity|]. split; [reflexivity|]. split; cmp.
Qed.

(** ** With the premise: the same walk when the fork at depth 1 is stolen too

    Thread 2 (Y) steals W's first fork.  The walk is then a step of [sched_sf], the run is
    one where thieves take the shallowest fork first, and it leaves an entry at depth 2 for
    an object at depth 1: the old invariant ([L <= dX]) fails in runs MaPLe's scheduler
    allows, and the theorems above are not vacuous. *)

Definition v2 := set_thr w1 (upd (upd (thr w1) 0 (Some ([] ++ [false]))) 2 (Some ([] ++ [true]))).
Definition v3 := set_thr v2 (upd (upd (thr v2) 0 (Some ([false] ++ [false]))) 1 (Some ([false] ++ [true]))).
Definition v4 := alloc_post v3 1.
Definition v5 := mkst (thr v4) (chk v4) (ach v4) (upd (wd v4) 0 (WObj 0 (Some (newpin None 2))))
                      ((mkloc KHeldE 0 2, mkent 0 0) :: ents v4) (gc v4) (fresh v4).
Definition v6 := set_ents v5 ([] ++ (mkloc KList 0 2, mkent 0 0) :: []).

Lemma no_steal s s' : (forall x, thr s' x = thr s x) -> sf_steal s s'.
Proof. intros H t t' p _ Hn Hs. rewrite H in Hs. congruence. Qed.

Lemma rv6 : reachablesf v6.
Proof.
  assert (H1 : reachablesf w1).
  { eapply rsf_step; [apply rsf_init | apply base, (SAlloc _ s0 0); act | apply no_steal; reflexivity]. }
  assert (H2 : reachablesf v2).
  { eapply rsf_step; [exact H1 | apply base, (SForkSteal _ w1 0 2 []); cmp|].
    intros t t' p Ht Ht' Hs d Hd1 Hd2.
    destruct t as [|t]; [|vm_compute in Ht; discriminate]. vm_compute in Ht. inversion Ht; subst p.
    simpl in Hd2. lia. }
  assert (H3 : reachablesf v3).
  { eapply rsf_step; [exact H2 | apply base, (SForkSteal _ v2 0 1 [false]); cmp|].
    intros t t' p Ht Ht' Hs d Hd1 Hd2.
    destruct t as [|[|[|t]]]; try (vm_compute in Ht; discriminate).
    - vm_compute in Ht. inversion Ht; subst p. simpl in Hd2.
      assert (d = 1) by lia. subst d.
      exists 2. split; [discriminate|]. split; [act | cmp].
    - vm_compute in Ht. inversion Ht; subst p.
      destruct t' as [|[|[|t']]]; vm_compute in Ht', Hs; discriminate. }
  assert (H4 : reachablesf v4).
  { eapply rsf_step; [exact H3 | apply base, (SAlloc _ v3 1); act | apply no_steal; reflexivity]. }
  assert (H5 : reachablesf v5).
  { eapply rsf_step; [exact H4| |apply no_steal; reflexivity].
    apply (W_walk sched_any v4 0 1 0 0 None 2).
    - act. - cmp. - vm_compute; discriminate. - ltc. - lec. - cmp. - cmp.
    - right. lec. - exact I. }
  eapply rsf_step; [exact H5 | apply base, (SEnt2 _ v5 [] [] 0 2 (mkent 0 0)); cmp | apply no_steal; reflexivity].
Qed.

Theorem walk_deep_entry : exists s l e,
  reachablesf s /\ reachablew sched_sf s /\ In (l, e) (ents s) /\ lk l = KList /\
  cdep (chunk_of s (ea e)) < lL l.
Proof.
  exists v6, (mkloc KList 0 2), (mkent 0 0).
  split; [exact rv6|]. split; [exact (proj1 (sf_runs v6 rv6))|].
  split; [vm_compute; left; reflexivity|]. split; [reflexivity | ltc].
Qed.
