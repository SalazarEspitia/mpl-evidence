(** DESIGN S (proofs/depth0-sam).  This file is design E's Cost.v (SalazarEspitia/mpl-evidence,
    proofs/depth0-optE-cost, 81e819316) with level 1's step relation replaced by design S's
    ([SamModel.sstep], [sreachable]) and the lemmas that look inside a step re-proved for it;
    made by derive-cost.py.  The text below is E's: where it says "design E", "level 1" or
    "before the boot", read "design S", "S's model" and "in the collecting phase".  The theorem
    names are E's (the S8 and lift theorems), now statements about S's runs. *)

(** * Design E of MPL's depth-0 change (MPLLang/mpl issue 115): claim S8, the work bound.

    A cost layer on top of the level-1 model ([proofs/depth0-optE-rocq], imported unchanged):
    a run of this layer is a run of level 1 before the boot, each step carrying a cost, plus a
    ghost account of the root heap H's chunks (which chunks, and their sizes in bytes).  The
    collections are split into the two kinds of [HM_ensureHierarchicalHeapAssurances]
    (local-heap.c:91-96 at 7ecbbee07): the ones the policy starts, which must pass the trigger
    of [HM_HH_desiredCollectionScope] (hierarchical-heap.c:1372-1440), and the forced ones
    ([MLton.GC.collect]), which pass nothing.  The theorem is S8's total for the first kind
    (depth0-optE-proof.md 7.2): [B * m * W <= kappa * A], that is
       W <= 4 (cL + cK / B) A  +  4 (c0 + cG G) A / m,
    with A the bytes the allocation counter counted, by a potential function on that counter.
    Forced collections are counted apart and not bounded (limit L3). *)

From Stdlib Require Import Arith Lia List PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems.
From D0S Require Import SamModel SamSafety.
Import ListNotations.

Section Cost.
Variable P : nat.
Hypothesis HP : 0 < P.

(** ** The constants *)

(** [B]: the block size (every chunk is at least one block).  [m]: minCollectionSize
    (init.c:550, 1 MiB).  [rn / rd]: collectionThresholdRatio (init.c:549, 8.0; a double, at
    least 1, init.c:427).  [G]: the root slots the collector reads besides the objects it
    copies: the globals, 5 slots per processor, 4 more (depth0-optE-proof.md 7.2).  The
    cost model's constants: [c0] fixed per collection, [cL] per byte of survivors, [cG] per root
    slot, [cK] per chunk of H; [cS] per step of any other kind. *)
Variables (B m rn rd G c0 cL cG cK cS : nat).

(** ** The ghost account of H's chunks *)

Fixpoint sumsz (f : Cid -> nat) (l : list Cid) : nat :=
  match l with [] => 0 | c :: l' => f c + sumsz f l' end.

(** [l] lists the chunks of H, once each: H's chunk list (the chunks whose level head is H). *)
Definition hlink (s : St) (l : list Cid) : Prop :=
  NoDup l /\ forall c, In c l <-> chk s c = Some H.

(** Every chunk is at least a block. *)
Definition sizes_ok (f : Cid -> nat) (l : list Cid) : Prop := forall c, In c l -> B <= f c.

(** A chunk keeps its size while it stays in H. *)
Definition keep_sizes (f f' : Cid -> nat) (l l' : list Cid) : Prop :=
  forall c, In c l -> In c l' -> f' c = f c.

(** The extended state: a level-1 state, the chunk sizes and the list of H's chunks, and the
    accumulators of the run: [xA] the bytes counted as allocated, [xW] the work of the
    collections the policy started, [xWf] that of the forced ones, [xN] how many the policy
    started, [xM] how many steps of any other kind were taken. *)
Record X := mkX {
  xs : St; csz : Cid -> nat; hc : list Cid;
  xA : nat; xW : nat; xWf : nat; xN : nat; xM : nat
}.

(** size(H): HM_getChunkListSize of H's chunk list (chunk.c:472-475, the bytes of its
    chunks), and K, the number of its chunks. *)
Definition hsz (x : X) : nat := sumsz (csz x) (hc x).
Definition kc (x : X) : nat := length (hc x).

(** ** The trigger (hierarchical-heap.c:1383-1420, before the boot) *)

(** Before the boot the scope is 0 and H has no ancestor, so [HM_HH_desiredCollectionScope]
    collects exactly when: not [a < ratio * L'] (:1383-1384), not [4a < m] and not
    [size(H) > 4a] (:1395-1403), not [size(H) < m] (:1419-1420); [a], [L'] the running thread's
    [bytesAllocatedSinceLastCollection] and [bytesSurvivedLastCollection]. *)
Definition policy (tr : Thr) (size : nat) : Prop :=
  rn * th_surv tr <= rd * th_alloc tr /\ m <= 4 * th_alloc tr /\
  size <= 4 * th_alloc tr /\ m <= size.

(** ** The cost model *)

(** One collection of H (Lemma 1 of 7.2): a fixed part (the set-up for one depth, the
    zip, the statistics, one record retired), one unit per byte of survivors (copied, or relinked
    and scanned), one per root slot, one per chunk of H (freed one by one, :779-791). *)
Definition ccost (L K : nat) : nat := c0 + cL * L + cG * G + cK * K.

(** [kappa]: what each byte the counter counts pays, times [B * m]. *)
Definition kappa : nat := 4 * (B * c0 + B * m * cL + B * cG * G + m * cK).

(** The steps.  [XOther]: any level-1 step but the collection, from a state before the boot,
    at cost [cS]; the bytes it counts are the rise of the counter.  [XCollect]: a level-1
    collection, by the policy ([forced = false], the trigger holds for the running thread of
    processor 0, the only one that runs before the boot) or forced; its survivors are the
    collection's [n] (level 1 puts it in [gSurv]: bytesMoved + bytesCopied,
    hierarchical-heap-collection.c:972-973), and they were in H's chunks.  In both, the
    account follows the new state. *)
Inductive xstep : X -> X -> Prop :=
| XOther x l s' f' l' :
    l <> LCollect -> beforeBoot (xs x) -> sstep P l (xs x) s' ->
    hlink s' l' -> sizes_ok f' l' -> keep_sizes (csz x) f' (hc x) l' ->
    xstep x (mkX s' f' l' (xA x + (gAlloc s' - gAlloc (xs x))) (xW x) (xWf x) (xN x) (S (xM x)))
| XCollect x s' tr f' l' (forced : bool) :
    sstep P LCollect (xs x) s' ->
    thr (xs x) (cur (xs x) 0) = Some tr ->
    (forced = false -> policy tr (hsz x)) ->
    gSurv s' <= hsz x ->
    hlink s' l' -> sizes_ok f' l' -> keep_sizes (csz x) f' (hc x) l' ->
    xstep x (mkX s' f' l' (xA x)
                 (if forced then xW x else xW x + ccost (gSurv s') (kc x))
                 (if forced then xWf x + ccost (gSurv s') (kc x) else xWf x)
                 (if forced then xN x else S (xN x)) (xM x)).

Definition xinit (x : X) : Prop :=
  init P (xs x) /\ hlink (xs x) (hc x) /\ sizes_ok (csz x) (hc x) /\
  xA x = 0 /\ xW x = 0 /\ xWf x = 0 /\ xN x = 0 /\ xM x = 0.

Inductive xreach : X -> Prop :=
| xr_init x : xinit x -> xreach x
| xr_step x x' : xreach x -> xstep x x' -> xreach x'.

(** The work of the run: the other steps, the policy's collections, the forced ones. *)
Definition work (x : X) : nat := cS * xM x + xW x + xWf x.

(** ** The account follows level 1 *)

Lemma xreach_reachable x : xreach x -> sreachable P (xs x).
Proof.
  induction 1 as [x I | x x' _ IH St].
  - apply sreach_init. exact (proj1 I).
  - destruct St; simpl; eapply sreach_step; eauto.
Qed.

Lemma xreach_account x : xreach x -> hlink (xs x) (hc x) /\ sizes_ok (csz x) (hc x).
Proof.
  induction 1 as [x I | x x' _ IH St].
  - destruct I as (_ & L & Sz & _). auto.
  - destruct St; simpl; auto.
Qed.

Lemma sumsz_lower f l : sizes_ok f l -> B * length l <= sumsz f l.
Proof.
  induction l as [|c l IH]; intro Sz; simpl; [lia|].
  assert (B <= f c) by (apply Sz; left; reflexivity).
  assert (B * length l <= sumsz f l) by (apply IH; intros d D; apply Sz; right; exact D).
  lia.
Qed.

(** K * B <= size(H): every chunk is at least a block. *)
Lemma chunks_le_size x : xreach x -> B * kc x <= hsz x.
Proof. intro R. apply sumsz_lower. exact (proj2 (xreach_account x R)). Qed.

Lemma collect_zeroes s s' : sstep P LCollect s s' -> gAlloc s' = 0.
Proof. intro St. apply scollect_E in St. inversion St; subst. reflexivity. Qed.

Lemma init_gAlloc s : init P s -> gAlloc s = 0.
Proof. unfold init. intros (_ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & A & _). exact A. Qed.

(** The policy reads the running thread's counter, which is the ghost counter (J5). *)
Lemma policy_reads_counter x s' tr :
  xreach x -> sstep P LCollect (xs x) s' -> thr (xs x) (cur (xs x) 0) = Some tr ->
  th_alloc tr = gAlloc (xs x).
Proof.
  intros R St T. pose proof (xreach_reachable x R) as R1.
  pose proof (sam_collect_only_in_phase P HP (xs x) s' R1 St) as Bb.
  destruct (sam_J5 P HP (xs x) R1 Bb) as [(tr' & T' & A & _) _].
  rewrite T in T'. injection T' as ->. exact A.
Qed.

(** ** Lemma 1 and Lemma 2 of 7.2 *)

(** Lemma 1, in the model: a collection's cost is linear in its survivors, the root slots and
    H's chunks, and survivors and chunks are bounded by size(H). *)
Theorem S8_collection_cost x L :
  xreach x -> L <= hsz x ->
  B * ccost L (kc x) <= B * (c0 + cG * G) + (B * cL + cK) * hsz x.
Proof.
  intros R Le. pose proof (chunks_le_size x R) as Kb. unfold ccost.
  assert (B * (cL * L) <= B * cL * hsz x).
  { rewrite Nat.mul_assoc. apply Nat.mul_le_mono_l. exact Le. }
  assert (B * (cK * kc x) <= cK * hsz x).
  { rewrite Nat.mul_comm, <- Nat.mul_assoc. apply Nat.mul_le_mono_l.
    rewrite Nat.mul_comm. exact Kb. }
  rewrite !Nat.mul_add_distr_l, !Nat.mul_add_distr_r. lia.
Qed.

(** The arithmetic of Lemma 2: survivors and chunks within size(H), size(H) <= 4a, m <= 4a. *)
Lemma paid L K S a :
  L <= S -> B * K <= S -> S <= 4 * a -> m <= 4 * a ->
  B * m * ccost L K <= kappa * a.
Proof.
  intros HL HK HS Hma. unfold ccost, kappa.
  assert (E1 : B * m * c0 <= B * c0 * (4 * a)).
  { replace (B * m * c0) with (B * c0 * m) by ring. apply Nat.mul_le_mono_l. exact Hma. }
  assert (E2 : B * m * (cL * L) <= B * m * cL * (4 * a)).
  { replace (B * m * (cL * L)) with (B * m * cL * L) by ring. apply Nat.mul_le_mono_l. lia. }
  assert (E3 : B * m * (cG * G) <= B * cG * G * (4 * a)).
  { replace (B * m * (cG * G)) with (B * cG * G * m) by ring. apply Nat.mul_le_mono_l. exact Hma. }
  assert (E4 : B * m * (cK * K) <= m * cK * (4 * a)).
  { replace (B * m * (cK * K)) with (m * cK * (B * K)) by ring. apply Nat.mul_le_mono_l. lia. }
  replace ((4 * (B * c0 + B * m * cL + B * cG * G + m * cK)) * a)
    with (B * c0 * (4 * a) + B * m * cL * (4 * a) + B * cG * G * (4 * a) + m * cK * (4 * a)) by ring.
  rewrite !Nat.mul_add_distr_l. lia.
Qed.

(** Lemma 2: a collection the policy starts costs at most [kappa / (B m)] per byte the
    counter holds, and that counter is at least [m / 4]. *)
Theorem S8_policy_collection_paid x s' tr :
  xreach x -> sstep P LCollect (xs x) s' -> thr (xs x) (cur (xs x) 0) = Some tr ->
  policy tr (hsz x) -> gSurv s' <= hsz x ->
  B * m * ccost (gSurv s') (kc x) <= kappa * gAlloc (xs x) /\ m <= 4 * gAlloc (xs x).
Proof.
  intros R St T (_ & Hma & HS & _) Le.
  rewrite (policy_reads_counter x s' tr R St T) in Hma, HS.
  split; [|exact Hma].
  apply (paid _ _ (hsz x)); auto. apply chunks_le_size. exact R.
Qed.

(** ** The potential: each byte counted carries [kappa] (times [1 / (B m)]) and [4 / m] of a
    collection, which the next collection the policy starts spends. *)

Definition pot_ok (x : X) : Prop :=
  B * m * xW x + kappa * gAlloc (xs x) <= kappa * xA x /\
  m * xN x + 4 * gAlloc (xs x) <= 4 * xA x.

Lemma pot_step x x' : xreach x -> pot_ok x -> xstep x x' -> pot_ok x'.
Proof.
  intros R [W N] St. destruct St as [x l s' f' l' Nl Bb St Lk Sz Ks | x s' tr f' l' forced St T Pol Le Lk Sz Ks];
    unfold pot_ok; simpl.
  - set (g := gAlloc (xs x)) in *. set (g' := gAlloc s').
    assert (Hg : g' <= g + (g' - g)) by lia.
    assert (kappa * g' <= kappa * g + kappa * (g' - g)).
    { rewrite <- Nat.mul_add_distr_l. apply Nat.mul_le_mono_l. exact Hg. }
    rewrite !Nat.mul_add_distr_l. lia.
  - rewrite (collect_zeroes _ _ St). destruct forced.
    + lia.
    + destruct (S8_policy_collection_paid x s' tr R St T (Pol eq_refl) Le) as [Pd Hma].
      rewrite Nat.mul_add_distr_l. lia.
Qed.

Lemma pot_reach x : xreach x -> pot_ok x.
Proof.
  induction 1 as [x I | x x' R IH St].
  - destruct I as (I0 & _ & _ & A & Wz & _ & Nz & _). unfold pot_ok.
    rewrite (init_gAlloc _ I0), A, Wz, Nz. lia.
  - exact (pot_step x x' R IH St).
Qed.

(** ** S8: the total *)

(** The collections the policy starts before the boot cost, together,
    [W <= kappa * A / (B * m)] = 4 (cL + cK/B) A + 4 (c0 + cG G) A / m: O(A + G A / m).
    Forced collections ([xWf]) are not in [W] (L3); they may happen anywhere in the run. *)
Theorem S8_total_work x : xreach x -> B * m * xW x <= kappa * xA x.
Proof. intro R. destruct (pot_reach x R) as [W _]. lia. Qed.

(** At most 4A/m of them. *)
Theorem S8_collection_count x : xreach x -> m * xN x <= 4 * xA x.
Proof. intro R. destruct (pot_reach x R) as [_ N]. lia. Qed.

(** The counter never holds more than was counted. *)
Theorem S8_counter_le_allocated x : xreach x -> gAlloc (xs x) <= xA x.
Proof. intro R. destruct (pot_reach x R) as [_ N]. lia. Qed.

(** The work of the whole run but the forced collections: the other steps at [cS] each, plus
    the total above. *)
Theorem S8_run_work x : xreach x ->
  B * m * (work x - xWf x) <= B * m * cS * xM x + kappa * xA x.
Proof.
  intro R. pose proof (S8_total_work x R). unfold work.
  replace (cS * xM x + xW x + xWf x - xWf x) with (cS * xM x + xW x) by lia.
  rewrite Nat.mul_add_distr_l. replace (B * m * (cS * xM x)) with (B * m * cS * xM x) by ring. lia.
Qed.

(** A forced collection costs what any collection costs (Lemma 1), and nothing pays for it:
    in the account it only empties the counter. *)
Theorem L3_forced_unbounded x x' s' tr f' l' :
  xreach x -> sstep P LCollect (xs x) s' -> thr (xs x) (cur (xs x) 0) = Some tr ->
  gSurv s' <= hsz x -> hlink s' l' -> sizes_ok f' l' -> keep_sizes (csz x) f' (hc x) l' ->
  x' = mkX s' f' l' (xA x) (xW x) (xWf x + ccost (gSurv s') (kc x)) (xN x) (xM x) ->
  xstep x x' /\ xA x' = xA x /\ xW x' = xW x /\ gAlloc (xs x') = 0.
Proof.
  intros R St T Le Lk Sz Ks ->. split.
  - exact (XCollect x s' tr f' l' true St T ltac:(discriminate) Le Lk Sz Ks).
  - simpl. repeat split. exact (collect_zeroes _ _ St).
Qed.

End Cost.
