(** * Limit L1 of design E as theorems of the level-1 model: weak pointers are strong.

    The level-1 model ([proofs/depth0-optE-rocq], left unchanged) has one kind of pointer,
    [edge], and its README says weak pointers are counted as strong.  Here a weak pointer is named
    as such: [wk a b], a weak object [a] whose weak field holds [b], is a pointer of the model
    ([weak_ok]).  That is how E's collector treats them before the boot: every scan it makes of
    the root heap traces a weak object's field as a strong pointer (skipWeaks = FALSE;
    hierarchical-heap-collection.c:1898-1903, foreach.c:156-163, at 7ecbbee07).  The theorems
    are the two statements of depth0-optE-proof.md 7.2 L1: what a weak pointer points to stays
    live as long as the weak object does, and [MLton.Weak.get] never finds its target gone
    before the boot. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems.

Section Weak.
Variable P : nat.
Hypothesis HP : 0 < P.

(** Which pointer fields are weak: any subset of the pointers. *)
Definition weak_ok (wk : Oid -> Oid -> Prop) (s : St) : Prop := forall a b, wk a b -> edge s a b.

(** The collection keeps every pointer of a surviving object (its [edge'] is [edge] restricted
    to survivors, Model.v [collect]). *)
Lemma collect_keeps_edge s s' a b : step P LCollect s s' -> edge s a b -> live s' a -> edge s' a b.
Proof. intros St E L. inversion St; subst. exact (conj E L). Qed.

(** A root collection keeps the target of every weak pointer of a reachable object, and the
    weak field still holds it afterwards (the collection clears no weak pointer). *)
Theorem L1_collect_keeps_weak_targets wk s s' a b :
  reachable P s -> step P LCollect s s' -> weak_ok wk s ->
  reachFrom s (root P s) a -> wk a b ->
  live s' a /\ live s' b /\ edge s' a b.
Proof.
  intros R St W Ra Wab.
  destruct (S4_root_set_complete P HP s s' R St) as (K & _ & _ & _).
  assert (Eab : edge s a b) by (apply W; exact Wab).
  assert (La : live s' a) by (apply K; exact Ra).
  assert (Lb : live s' b) by (apply K; eapply rf_edge; eauto).
  split; [exact La|split; [exact Lb|]].
  exact (collect_keeps_edge s s' a b St Eab La).
Qed.

(** Before the boot, in every reachable state, the target of a weak pointer of a live object
    is live: a weak get never returns NONE. *)
Theorem L1_weak_get_never_none wk s a b :
  reachable P s -> beforeBoot s -> weak_ok wk s -> live s a -> wk a b -> live s b.
Proof.
  intros R B W La Wab.
  pose proof (S1_invariant P HP s R B) as I.
  exact (proj1 (i_edge P s I a b (W a b Wab) La)).
Qed.

End Weak.
