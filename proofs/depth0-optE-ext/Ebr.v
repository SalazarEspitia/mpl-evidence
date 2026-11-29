(** * S7, the part that is about design E: before the boot no heap record is retired while a
    chunk can still lead to it (depth0-opt1-proof.md, lemma 4.2, which depth0-optE-proof.md 7.1
    takes over for E).

    A small model of its own (it does not use the level-1 model, whose collection keeps H's one
    record and has no to-space record).  Records ([Rid]) are linked by the union-find parent
    [par] (a dependant points to the record it was zipped into); a chunk's [levelHead] is [lh].
    H is record 0; the other processors' initial heaps Q_p are records [p], 1 <= p < P, which
    nothing retires before the boot (their threads are registered, S3).  A root collection
    (hierarchical-heap-collection.c at 7ecbbee07): a fresh to-space record [t]; every chunk of
    H's heap (its levelHead leads to H, so the dependant's chunks too) is freed (:779-791) or
    relinked into the to-space (a single-object chunk, :1141-1143), and fresh to-space chunks
    are made; the to-space is zipped into H (:876: [t] becomes H's dependant); and the dependant
    the previous collection left is retired (:793).  No chunk of H is kept for a pinned object:
    nothing is pinned before the boot (J3 of the level-1 model).  The mutator's own steps only
    add chunks to H (HM_HH_extend) and don't touch records.

    The theorem: in every reachable state every record a live chunk leads to is live; so when
    the collection retires a record no chunk leads to it, and a processor that reads chunk
    level heads afterwards cannot reach it, whatever the epochs say.  What this leaves to EBR
    (ebr.c, option 1's fix and its TLA model) is only a reader that took a record pointer
    before the retirement and holds it across: before the boot a waiting processor holds none
    (lemma 4.1 there), and processor 0 retires only inside its own collection. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.

Definition Rid := nat.
Definition Cid := nat.

Record St := mkSt {
  lh : Cid -> option Rid;     (** the chunk's levelHead; None: no such chunk *)
  par : Rid -> option Rid;    (** union-find parent *)
  rlive : Rid -> bool;        (** allocated and not retired *)
  used : Rid -> bool;         (** ever allocated (a fresh record has [used = false]) *)
  dep : option Rid            (** the dependant the last root collection left under H *)
}.

Definition HR : Rid := 0.

Section Model.
Variable P : nat.  (** processors: Q_p for 1 <= p < P *)

Definition isQ (r : Rid) : Prop := 1 <= r < P.

(** Following parent links from [a] reaches [b]. *)
Inductive leads (s : St) : Rid -> Rid -> Prop :=
| ld_refl r : leads s r r
| ld_step a b c : par s a = Some b -> leads s b c -> leads s a c.

Definition upd {A} (f : nat -> A) (x : nat) (v : A) : nat -> A :=
  fun y => if Nat.eqb y x then v else f y.

Definition init : St :=
  mkSt (fun c => if c <? P then Some c else None)   (* chunk 0 in H, chunk p in Q_p *)
       (fun _ => None)
       (fun r => r <? P) (fun r => r <? P) None.

(** [kept c]: a chunk of H's heap is relinked into the to-space (otherwise freed); [fresh c]:
    a new to-space chunk. *)
Definition collect (s : St) (t : Rid) (kept fresh : Cid -> bool) : St :=
  mkSt (fun c => match lh s c with
                 | Some r => if Nat.eqb r HR || (match dep s with Some d => Nat.eqb r d | None => false end)
                             then (if kept c then Some t else None)
                             else Some r
                 | None => if fresh c then Some t else None
                 end)
       (upd (par s) t (Some HR))
       (fun r => if Nat.eqb r t then true
                 else match dep s with Some d => if Nat.eqb r d then false else rlive s r
                                     | None => rlive s r end)
       (upd (used s) t true)
       (Some t).

Inductive step : St -> St -> Prop :=
| SExtend s c : lh s c = None -> step s (mkSt (upd (lh s) c (Some HR)) (par s) (rlive s) (used s) (dep s))
| SCollect s t kept fresh : used s t = false -> step s (collect s t kept fresh).

Inductive reachable : St -> Prop :=
| r_init : reachable init
| r_step s s' : reachable s -> step s s' -> reachable s'.

(** The invariant. *)
Record Inv (s : St) : Prop := {
  i_H : rlive s HR = true /\ par s HR = None /\ used s HR = true;
  i_Q : forall q, isQ q -> rlive s q = true /\ par s q = None /\ used s q = true;
  i_dep : forall d, dep s = Some d -> d <> HR /\ ~ isQ d /\ rlive s d = true /\ par s d = Some HR /\ used s d = true;
  i_chunk : forall c r, lh s c = Some r -> r = HR \/ isQ r \/ dep s = Some r;
  i_used : forall r, rlive s r = true -> used s r = true;
  i_par : forall r r', par s r = Some r' -> used s r = true
}.

Lemma inv_init : 0 < P -> Inv init.
Proof.
  intro HP. constructor; simpl.
  - unfold HR. split; [apply Nat.ltb_lt; lia|]. split; [reflexivity|apply Nat.ltb_lt; lia].
  - intros q Hq. unfold isQ in Hq. repeat split; try apply Nat.ltb_lt; lia.
  - intros d D. discriminate.
  - intros c r E. destruct (c <? P) eqn:Hc; [|discriminate]. injection E as <-.
    apply Nat.ltb_lt in Hc. destruct c as [|c]; [left; reflexivity|right; left; unfold isQ; lia].
  - intros r E. exact E.
  - intros r r' E. discriminate.
Qed.

Lemma used_fresh s t : Inv s -> used s t = false -> t <> HR /\ ~ isQ t /\ dep s <> Some t /\ rlive s t = false.
Proof.
  intros I U. split; [|split; [|split]].
  - intros ->. destruct (i_H s I) as (_ & _ & UH). congruence.
  - intros Q. destruct (i_Q s I t Q) as (_ & _ & UQ). congruence.
  - intros D. destruct (i_dep s I t D) as (_ & _ & _ & _ & UD). congruence.
  - destruct (rlive s t) eqn:L; [|reflexivity]. pose proof (i_used s I t L). congruence.
Qed.

Lemma inv_step s s' : Inv s -> step s s' -> Inv s'.
Proof.
  intros I St. destruct St as [s c Hc|s t kept fresh U].
  - (* the mutator adds a chunk to H *)
    destruct I as [IH IQ ID IC IU IP]. constructor; simpl; auto.
    intros c' r E. unfold upd in E. destruct (Nat.eqb c' c).
    + injection E as <-. left. reflexivity.
    + exact (IC c' r E).
  - (* a root collection *)
    destruct (used_fresh s t I U) as (NH & NQ & ND & NL).
    destruct I as [IH IQ ID IC IU IP]. unfold collect. constructor; cbn [lh par rlive used dep].
    + destruct IH as (LH & PH & UH). unfold upd.
      assert (Nat.eqb HR t = false) as -> by (apply Nat.eqb_neq; congruence).
      split; [|split; [exact PH|exact UH]].
      destruct (dep s) as [d|] eqn:Ed; [|exact LH].
      destruct (ID d eq_refl) as (Nd & _).
      assert (Nat.eqb HR d = false) as -> by (apply Nat.eqb_neq; congruence). exact LH.
    + intros q Q. destruct (IQ q Q) as (LQ & PQ & UQ). unfold upd.
      assert (Nat.eqb q t = false) as -> by (apply Nat.eqb_neq; intros ->; exact (NQ Q)).
      split; [|split; [exact PQ|exact UQ]].
      destruct (dep s) as [d|] eqn:Ed; [|exact LQ].
      destruct (ID d eq_refl) as (_ & NQd & _).
      assert (Nat.eqb q d = false) as -> by (apply Nat.eqb_neq; intros ->; exact (NQd Q)). exact LQ.
    + intros d E. injection E as <-. unfold upd. rewrite Nat.eqb_refl.
      split; [exact NH|split; [exact NQ|split; [reflexivity|split; reflexivity]]].
    + intros c r E. destruct (lh s c) as [r0|] eqn:Ec.
      * destruct (Nat.eqb r0 HR || match dep s with Some d => Nat.eqb r0 d | None => false end) eqn:Hin.
        { destruct (kept c); [injection E as <-; right; right; reflexivity|discriminate]. }
        { injection E as <-. apply orb_false_iff in Hin as [N1 N2].
          destruct (IC c r0 Ec) as [->|[Q|D]].
          - rewrite Nat.eqb_refl in N1. discriminate.
          - right. left. exact Q.
          - rewrite D, Nat.eqb_refl in N2. discriminate. }
      * destruct (fresh c); [injection E as <-; right; right; reflexivity|discriminate].
    + intros r L. unfold upd. destruct (Nat.eqb r t) eqn:Ert; [reflexivity|].
      apply IU. destruct (dep s) as [d|]; [destruct (Nat.eqb r d); [discriminate|exact L]|exact L].
    + intros r r' E. unfold upd in *. destruct (Nat.eqb r t); [reflexivity|]. exact (IP r r' E).
Qed.

Theorem inv_reachable s : 0 < P -> reachable s -> Inv s.
Proof.
  intros HP R. induction R as [|s s' R IH St].
  - exact (inv_init HP).
  - exact (inv_step s s' IH St).
Qed.

(** From any record a live chunk's levelHead names, the parent links stay among live records. *)
Lemma leads_live s r0 r : Inv s -> (r0 = HR \/ isQ r0 \/ dep s = Some r0) -> leads s r0 r -> rlive s r = true.
Proof.
  intros I Hr L. induction L as [r|a b c Pab L IHL].
  - destruct Hr as [->|[Q|D]].
    + exact (proj1 (i_H s I)).
    + exact (proj1 (i_Q s I r Q)).
    + exact (proj1 (proj2 (proj2 (i_dep s I r D)))).
  - apply IHL. destruct Hr as [->|[Q|D]].
    + rewrite (proj1 (proj2 (i_H s I))) in Pab. discriminate.
    + rewrite (proj1 (proj2 (i_Q s I a Q))) in Pab. discriminate.
    + destruct (i_dep s I a D) as (_ & _ & _ & PD & _). rewrite PD in Pab.
      injection Pab as <-. left. reflexivity.
Qed.

(** S7, lemma 4.2: in every reachable state (before the boot), every record that a chunk's
    level head leads to is live (not retired). *)
Theorem S7_no_chunk_leads_to_retired s c r0 r :
  0 < P -> reachable s -> lh s c = Some r0 -> leads s r0 r -> rlive s r = true.
Proof.
  intros HP R E L. pose proof (inv_reachable s HP R) as I.
  exact (leads_live s r0 r I (i_chunk s I c r0 E) L).
Qed.

(** The record a collection retires is reachable from no chunk afterwards. *)
Theorem S7_retired_unreachable s t kept fresh d c r0 :
  0 < P -> reachable s -> used s t = false -> dep s = Some d ->
  lh (collect s t kept fresh) c = Some r0 -> ~ leads (collect s t kept fresh) r0 d.
Proof.
  intros HP R U D E L.
  assert (R' : reachable (collect s t kept fresh)) by (eapply r_step; [exact R|constructor; exact U]).
  pose proof (S7_no_chunk_leads_to_retired _ c r0 d HP R' E L) as Ld.
  simpl in Ld. destruct (used_fresh s t (inv_reachable s HP R) U) as (_ & _ & ND & _).
  assert (Nat.eqb d t = false) as Edt by (apply Nat.eqb_neq; intros ->; exact (ND D)).
  rewrite Edt, D, Nat.eqb_refl in Ld. discriminate.
Qed.

(** Non-vacuity: a collection does retire the previous dependant. *)
Lemma collect_retires s t kept fresh d :
  0 < P -> reachable s -> used s t = false -> dep s = Some d ->
  rlive s d = true /\ rlive (collect s t kept fresh) d = false.
Proof.
  intros HP R U D. pose proof (inv_reachable s HP R) as I.
  destruct (used_fresh s t I U) as (_ & _ & ND & _).
  split; [exact (proj1 (proj2 (proj2 (i_dep s I d D))))|].
  simpl. assert (Nat.eqb d t = false) as -> by (apply Nat.eqb_neq; intros ->; exact (ND D)).
  rewrite D, Nat.eqb_refl. reflexivity.
Qed.

End Model.
