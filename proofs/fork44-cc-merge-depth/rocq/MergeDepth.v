(** * Merging finished concurrent collections only at the leaf's depth (MPLLang/mpl issue 281, PR 292)

    An abstract model of one thread T, its open pars and its heaps, with any number of heaps, any depth and
    any number of nested pars.  The link to the C code (upstream main ad125186b) is the table in ../README.md.

    - [cur]: T's [currentDepth].
    - [live h]: h is a heap of T (a heap of its chain, or a heap in the CC chains hanging off one) whose
      root list has not been freed.  [dep h] is its depth.
    - [kids]: T's open pars, innermost first.  Each has the depth T forked at and the set of heaps the right
      side could reach when it was forked: T's heaps of that moment, all at that depth or above
      (disentanglement: hypothesis H-dis in ../README.md).  While a par is open its right side, or
      a descendant of it, may be anywhere inside a write barrier, holding the root list of any of those heaps.

    Steps:
    - [s_new]: a heap appears (HM_HH_extend, splitHeapForCC, the heaps a joined child brings), at any depth.
    - [s_free]: T frees the root list of one of its heaps.  With the fix every such free is at T's current
      depth (mergeCompletedCCs' three callers and HM_HH_promoteChunks :403); on main HM_HH_maybeRequestCC
      also frees while T is deeper than the heap.
    - [s_spawn]: the push of the right side and T's depth going up by one, as one step (H-order).
    - [s_join]: the innermost par closes (its right side has finished: H-fj); the heaps at T's depth move
      up one level; T's depth goes down by one.

    Safety ([safe]): no root list that the right side of an open par can reach has been freed. *)

From Stdlib Require Import Arith Lia Bool List PeanoNat.
Import ListNotations.

Definition Hid := nat.
Definition Kid : Type := (nat * (Hid -> Prop))%type.

Record St := mkSt {
  cur : nat;
  live : Hid -> bool;
  dep : Hid -> nat;
  kids : list Kid
}.

Definition upd {A : Type} (f : Hid -> A) (h : Hid) (a : A) : Hid -> A :=
  fun x => if Nat.eqb x h then a else f x.

Definition reachable_now (s : St) : Hid -> Prop := fun h => live s h = true /\ dep s h <= cur s.

(** [fixed = true]: the fix (787f69564); [false]: main. *)
Inductive step (fixed : bool) : St -> St -> Prop :=
| s_new : forall s h d, live s h = false ->
    step fixed s (mkSt (cur s) (upd (live s) h true) (upd (dep s) h d) (kids s))
| s_free : forall s h, live s h = true ->
    (if fixed then dep s h = cur s else dep s h <= cur s) ->
    step fixed s (mkSt (cur s) (upd (live s) h false) (dep s) (kids s))
| s_spawn : forall s,
    step fixed s (mkSt (S (cur s)) (live s) (dep s) ((cur s, reachable_now s) :: kids s))
| s_join : forall s c v rest, kids s = (c, v) :: rest ->
    step fixed s (mkSt (pred (cur s)) (live s)
                       (fun h => if Nat.eqb (dep s h) (cur s) then pred (cur s) else dep s h) rest).

Definition init : St := mkSt 1 (fun _ => false) (fun _ => 0) [].

Inductive reach (fixed : bool) : St -> Prop :=
| r_init : reach fixed init
| r_step : forall s t, reach fixed s -> step fixed s t -> reach fixed t.

Definition safe (s : St) : Prop :=
  forall c v h, In (c, v) (kids s) -> v h -> live s h = true.

(** ** The invariant *)

Fixpoint fds_ok (d : nat) (l : list Kid) : Prop :=
  match l with
  | [] => True
  | (c, _) :: r => S c = d /\ fds_ok c r
  end.

Definition Inv (s : St) : Prop :=
  fds_ok (cur s) (kids s) /\
  forall c v h, In (c, v) (kids s) -> v h -> live s h = true /\ dep s h <= c.

Lemma fds_lt : forall l d c v, fds_ok d l -> In (c, v) l -> c < d.
Proof.
  induction l as [|[c0 v0] r IH]; simpl; intros d c v Hf Hin; [contradiction|].
  destruct Hf as [Hd Hr]. destruct Hin as [Heq|Hin].
  - inversion Heq; subst. lia.
  - specialize (IH _ _ _ Hr Hin). lia.
Qed.

Theorem inv_init : Inv init.
Proof. split; simpl; [exact I | intros; contradiction]. Qed.

(** What the fix frees, no open par's right side can reach. *)
Theorem fix_free_not_reachable :
  forall s h c v, Inv s -> dep s h = cur s -> In (c, v) (kids s) -> ~ v h.
Proof.
  intros s h c v [Hf Hv] Hd Hin Hvh.
  destruct (Hv _ _ _ Hin Hvh) as [_ Hle].
  pose proof (fds_lt _ _ _ _ Hf Hin). lia.
Qed.

Theorem inv_step : forall s t, Inv s -> step true s t -> Inv t.
Proof.
  intros s t HI Hs. pose proof HI as [Hf Hv]. inversion Hs; subst; clear Hs.
  - (* new *)
    split; simpl; [exact Hf|]. intros c v h0 Hin Hvh.
    destruct (Hv _ _ _ Hin Hvh) as [Hl Hd]. unfold upd.
    destruct (Nat.eqb h0 h) eqn:E.
    + apply Nat.eqb_eq in E; subst. congruence.
    + split; assumption.
  - (* free, at the current depth *)
    split; simpl; [exact Hf|]. intros c v h0 Hin Hvh.
    destruct (Hv _ _ _ Hin Hvh) as [Hl Hd]. unfold upd.
    destruct (Nat.eqb h0 h) eqn:E.
    + apply Nat.eqb_eq in E; subst. exfalso.
      exact (fix_free_not_reachable s h c v HI H0 Hin Hvh).
    + split; assumption.
  - (* spawn *)
    split; simpl.
    + split; [reflexivity | exact Hf].
    + intros c v h [Heq|Hin] Hvh.
      * inversion Heq; subst. exact Hvh.
      * exact (Hv _ _ _ Hin Hvh).
  - (* join *)
    rewrite H in Hf, Hv. simpl in Hf. destruct Hf as [Hc Hr].
    split; simpl.
    + rewrite <- Hc. simpl. exact Hr.
    + intros c' v' h Hin Hvh.
      destruct (Hv c' v' h (or_intror Hin) Hvh) as [Hl Hd].
      pose proof (fds_lt _ _ _ _ Hr Hin) as Hlt.
      split; [exact Hl|].
      destruct (Nat.eqb (dep s h) (cur s)) eqn:E.
      * apply Nat.eqb_eq in E. lia.
      * exact Hd.
Qed.

Theorem inv_reach : forall s, reach true s -> Inv s.
Proof. induction 1; [exact inv_init | eauto using inv_step]. Qed.

(** With the fix, in every reachable state, no root list that the right side of an open par can reach
    has been freed: its write barrier never holds a freed list. *)
Theorem fix_safe : forall s, reach true s -> safe s.
Proof.
  intros s Hr c v h Hin Hvh. destruct (inv_reach s Hr) as [_ Hv].
  exact (proj1 (Hv _ _ _ Hin Hvh)).
Qed.

(** ** Main: a three-step run (a heap, a spawn, a free) of issue 281 *)

Definition m1 : St := mkSt 1 (upd (fun _ => false) 0 true) (upd (fun _ => 0) 0 1) [].
Definition m2 : St := mkSt 2 (live m1) (dep m1) [(1, reachable_now m1)].
Definition m3 : St := mkSt 2 (upd (live m1) 0 false) (dep m1) [(1, reachable_now m1)].

Theorem main_unsafe : exists s, reach false s /\ ~ safe s.
Proof.
  exists m3. split.
  - apply r_step with (s := m2).
    + apply r_step with (s := m1).
      * apply r_step with (s := init); [apply r_init|].
        exact (s_new false init 0 1 eq_refl).
      * exact (s_spawn false m1).
    + apply (s_free false m2 0); simpl; [reflexivity | unfold upd; simpl; lia].
  - intro Hs. specialize (Hs 1 (reachable_now m1) 0 (or_introl eq_refl)).
    assert (reachable_now m1 0) as Hr by (unfold reachable_now, m1, upd; simpl; split; [reflexivity | lia]).
    specialize (Hs Hr). discriminate Hs.
Qed.

(** ** The order the fix relies on (H-order)

    If the right side can be taken before T's depth has gone up (a GC_collect between the deque push and
    setDepth), the fix's own condition lets T free a list the right side can reach. *)

Definition push_only (s : St) : St :=
  mkSt (cur s) (live s) (dep s) ((cur s, reachable_now s) :: kids s).

Theorem gap_unsafe :
  exists s h, reach true s /\ live (push_only s) h = true /\ dep (push_only s) h = cur (push_only s) /\
    ~ safe (mkSt (cur (push_only s)) (upd (live (push_only s)) h false) (dep (push_only s)) (kids (push_only s))).
Proof.
  exists m1, 0. split; [|split; [|split]].
  - apply r_step with (s := init); [apply r_init|]. exact (s_new true init 0 1 eq_refl).
  - reflexivity.
  - reflexivity.
  - intro Hs. specialize (Hs 1 (reachable_now m1) 0 (or_introl eq_refl)).
    assert (reachable_now m1 0) as Hr by (unfold reachable_now, m1, upd; simpl; split; [reflexivity | lia]).
    specialize (Hs Hr). discriminate Hs.
Qed.

(** ** Liveness of the merge (for the space argument)

    A free the fix postpones is enabled again as soon as T is back at the heap's depth: from any state with
    no open par, a live heap at T's depth can be freed at once. And each join brings T one level closer. *)

Theorem free_enabled_at_depth :
  forall s h, live s h = true -> dep s h = cur s ->
    step true s (mkSt (cur s) (upd (live s) h false) (dep s) (kids s)).
Proof. intros s h Hl Hd. apply s_free; assumption. Qed.

Theorem join_brings_depth :
  forall s t c v rest, Inv s -> kids s = (c, v) :: rest ->
    t = mkSt (pred (cur s)) (live s)
             (fun h => if Nat.eqb (dep s h) (cur s) then pred (cur s) else dep s h) rest ->
    cur t = c /\ forall h, dep s h = cur s -> dep t h = cur t.
Proof.
  intros s t c v rest [Hf _] Hk ->. rewrite Hk in Hf. simpl in Hf. destruct Hf as [Hc _].
  simpl. split; [lia|]. intros h Hd. rewrite Hd, Nat.eqb_refl. reflexivity.
Qed.
