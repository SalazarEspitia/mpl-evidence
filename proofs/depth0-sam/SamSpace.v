(** DESIGN S (proofs/depth0-sam).  This file is design E's Space.v (SalazarEspitia/mpl-evidence,
    proofs/depth0-optE-cost, 81e819316) with level 1's step relation replaced by design S's
    ([SamModel.sstep], [sreachable]) and the lemmas that look inside a step re-proved for it;
    made by derive-cost.py.  The text below is E's: where it says "design E", "level 1" or
    "before the boot", read "design S", "S's model" and "in the collecting phase".  The theorem
    names are E's (the S8 and lift theorems), now statements about S's runs. *)

(** * Design E (MPLLang/mpl issue 115): S8's space part, on the cost layer.

    The cost layer ([Cost.v]) with three more ghost numbers and the checks made visible:
    [yS], size(H) just after the last collection (the survivors in whole chunks: packed to-space
    chunks and relinked single-object chunks, depth0-optE-proof.md 7.2 "Space"); [yU], the
    bytes of the chunks added to H since then without being counted (a stack that outgrew its
    chunk, garbage-collection.c:85); [yC], the bytes of the chunks added since the last time the
    trigger was evaluated and said "don't collect".  A chunk counted as allocated raises the
    counter by its size (HM_HH_addRecentBytesAllocated(HM_getChunkSize(chunk)),
    hierarchical-heap.c:664, new-object.c:124-125); a step that adds no counted chunk counts
    nothing.  A check ([YCheck]) is a step of its own that changes nothing: the trigger said
    "don't collect" (when it says "collect", the collection is the next step).

    The theorem: in every state, with r = rn / rd >= 1 (init.c:427),
       size(H) <= (1 + r) S + (4/3) U + m + C,
    and a collection's from-space and to-space together, at its peak, add the new S' to that. *)

From Stdlib Require Import Arith Lia List PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems.
From D0S Require Import SamModel SamSafety SamCost.
Import ListNotations.

Section Space.
Variable P : nat.
Hypothesis HP : 0 < P.
Variables (B m rn rd G c0 cL cG cK : nat).
(** collectionThresholdRatio is at least 1 (init.c:427-428 refuses less). *)
Hypothesis Hr : rd <= rn.

#[local] Abbreviation xstep := (xstep P B m rn rd G c0 cL cG cK).
#[local] Abbreviation xreach := (xreach P B m rn rd G c0 cL cG cK).
#[local] Abbreviation policy := (policy m rn rd).
#[local] Abbreviation sizes_ok := (sizes_ok B).

(** ** Level 1: only a collection changes the survivors' ghost counter *)

Ltac split_all :=
  repeat match goal with
         | |- context [if ?b then _ else _] => destruct b
         | |- context [match ?x with _ => _ end] => destruct x
         end.

Lemma gSurv_handover s a b : gSurv (handover s a b) = gSurv s.
Proof. unfold handover. split_all; reflexivity. Qed.

Lemma gSurv_switch_to s p t fr : gSurv (switch_to s p t fr) = gSurv s.
Proof. unfold switch_to, lazy_heap. split_all; reflexivity. Qed.

Lemma gSurv_other_E l s s' : step P l s s' -> l <> LCollect -> beforeBoot s -> gSurv s' = gSurv s.
Proof.
  intros St N Bb. destruct St; try congruence.
  all: try (unfold gc_switch, sig_switch; rewrite gSurv_switch_to; split_all;
            rewrite ?gSurv_handover; reflexivity).
  all: try (cbn zeta; split_all; reflexivity).
  all: try (split_all; reflexivity).
  all: destruct Bb as [B1 B2].
  all: match goal with Hb : bootStarted _ = true \/ procInit _ = true |- _ => destruct Hb; congruence end.
Qed.

Lemma gSurv_other l s s' : sstep P l s s' -> l <> LCollect -> beforeBoot s -> gSurv s' = gSurv s.
Proof.
  intros St N Bb. destruct St as [l s s' Sh St| | | | | | | | |];
    [exact (gSurv_other_E l s s' St N Bb)|..]; cbv zeta; split_all; reflexivity.
Qed.

(** ** Sums over lists of chunks *)

Lemma sumsz_app f a b : sumsz f (a ++ b) = sumsz f a + sumsz f b.
Proof. induction a as [|c a IH]; simpl; lia. Qed.

Lemma sumsz_ext f f' l : (forall c, In c l -> f' c = f c) -> sumsz f' l = sumsz f l.
Proof.
  induction l as [|c l IH]; intro E; simpl; [reflexivity|].
  rewrite (E c (or_introl eq_refl)), IH; [reflexivity|]. intros d D. apply E. right. exact D.
Qed.

(** ** The steps *)

Record Y := mkY { yx : X; yS : nat; yU : nat; yC : nat }.

Inductive ystep : Y -> Y -> Prop :=
(** Any step but a collection: the old chunks stay, [nw] are new and counted, [nu] new and not
    counted; the counter rises by the counted chunks' sizes. *)
| YOther x l s' f' nw nu S U C :
    l <> LCollect -> beforeBoot (xs x) -> sstep P l (xs x) s' ->
    hlink s' (nw ++ nu ++ hc x) -> sizes_ok f' (nw ++ nu ++ hc x) ->
    keep_sizes (csz x) f' (hc x) (nw ++ nu ++ hc x) ->
    gAlloc s' = gAlloc (xs x) + sumsz f' nw ->
    ystep (mkY x S U C)
          (mkY (mkX s' f' (nw ++ nu ++ hc x) (xA x + (gAlloc s' - gAlloc (xs x))) (xW x) (xWf x)
                    (xN x) (Nat.succ (xM x)))
               S (U + sumsz f' nu) (C + sumsz f' (nw ++ nu)))
(** The trigger is evaluated (HM_HH_desiredCollectionScope, from
    HM_ensureHierarchicalHeapAssurances, local-heap.c:91-96) and says "don't collect". *)
| YCheck x tr S U C :
    beforeBoot (xs x) -> thr (xs x) (cur (xs x) 0) = Some tr -> ~ policy tr (hsz x) ->
    ystep (mkY x S U C) (mkY x S U 0)
(** A collection, by the policy or forced, as in the cost layer; the survivors fit in the
    chunks H has after it. *)
| YCollect x s' tr f' l' (forced : bool) S U C :
    sstep P LCollect (xs x) s' ->
    thr (xs x) (cur (xs x) 0) = Some tr ->
    (forced = false -> policy tr (hsz x)) ->
    gSurv s' <= hsz x ->
    hlink s' l' -> sizes_ok f' l' -> keep_sizes (csz x) f' (hc x) l' ->
    gSurv s' <= sumsz f' l' ->
    ystep (mkY x S U C)
          (mkY (mkX s' f' l' (xA x)
                    (if forced then xW x else xW x + ccost G c0 cL cG cK (gSurv s') (kc x))
                    (if forced then xWf x + ccost G c0 cL cG cK (gSurv s') (kc x) else xWf x)
                    (if forced then xN x else Nat.succ (xN x)) (xM x))
               (sumsz f' l') 0 0).

Definition yinit (y : Y) : Prop := xinit P B (yx y) /\ yS y = hsz (yx y) /\ yU y = 0 /\ yC y = 0.

Inductive yreach : Y -> Prop :=
| yr_init y : yinit y -> yreach y
| yr_step y y' : yreach y -> ystep y y' -> yreach y'.

(** Every run of this layer is a run of the cost layer (a check is no step there), so the
    work bound holds for it too. *)
Lemma yreach_xreach y : yreach y -> xreach (yx y).
Proof.
  induction 1 as [y I | y y' _ IH St]; [apply xr_init; exact (proj1 I)|].
  destruct St as [x l s' f' nw nu S U C Nl Bb St Lk Sz Ks Ga | x tr S U C Bb T Np
                 | x s' tr f' l' forced S U C St T Pol Le Lk Sz Ks Le']; simpl in *.
  - eapply xr_step; [exact IH|].
    exact (XOther P B m rn rd G c0 cL cG cK x l s' f' (nw ++ nu ++ hc x) Nl Bb St Lk Sz Ks).
  - exact IH.
  - eapply xr_step; [exact IH|].
    exact (XCollect P B m rn rd G c0 cL cG cK x s' tr f' l' forced St T Pol Le Lk Sz Ks).
Qed.

(** ** The invariant *)

Definition y_ok (y : Y) : Prop :=
  let h := hsz (yx y) in let s := xs (yx y) in
  h <= yS y + gAlloc s + yU y /\ gSurv s <= yS y /\
  3 * rd * h <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * yC y.

(** What a check that says "don't collect" gives, by the four tests of the trigger. *)
Lemma check_bound h S U a L :
  h <= S + a + U -> L <= S -> ~ (rn * L <= rd * a /\ m <= 4 * a /\ h <= 4 * a /\ m <= h) ->
  3 * rd * h <= 3 * (rd + rn) * S + 4 * rd * U + 3 * rd * m.
Proof.
  intros Hh HL N.
  assert (Mono : forall k u v, u <= v -> k * u <= k * v) by (intros; apply Nat.mul_le_mono_l; assumption).
  destruct (le_lt_dec (rn * L) (rd * a)) as [T1|T1];
  [destruct (le_lt_dec m (4 * a)) as [T2|T2];
   [destruct (le_lt_dec h (4 * a)) as [T3|T3];
    [destruct (le_lt_dec m h) as [T4|T4]; [exfalso; tauto|] |] |] |].
  - (* size(H) < m *)
    pose proof (Mono rd h m ltac:(lia)). nia.
  - (* size(H) > 4a: 3 size(H) < 4 (S + U) *)
    assert (3 * h <= 4 * S + 4 * U) by lia.
    pose proof (Mono rd (3 * h) (4 * S + 4 * U) H). pose proof (Mono S rd (3 * rn) ltac:(lia)). nia.
  - (* 4a < m *)
    assert (4 * h <= 4 * S + m + 4 * U) by lia.
    pose proof (Mono rd (4 * h) (4 * S + m + 4 * U) H). nia.
  - (* a < r L' <= r S *)
    pose proof (Mono rd h (S + a + U) Hh). pose proof (Mono rn L S HL). nia.
Qed.

Lemma y_ok_step y y' : yreach y -> y_ok y -> ystep y y' -> y_ok y'.
Proof.
  intros R (I1 & I2 & I3) St. pose proof (yreach_xreach y R) as XR.
  destruct St as [x l s' f' nw nu S U C Nl Bb St Lk Sz Ks Ga | x tr S U C Bb T Np
                 | x s' tr f' l' forced S U C St T Pol Le Lk Sz Ks Le'];
    unfold y_ok, hsz in *; simpl in *.
  - rewrite (gSurv_other _ _ _ St Nl Bb).
    rewrite !sumsz_app in *. rewrite (sumsz_ext (csz x) f' (hc x)) by (intros c Hc; apply Ks; [exact Hc|]; apply in_or_app; right; apply in_or_app; right; exact Hc).
    rewrite Ga. split; [lia|]. split; [lia|]. nia.
  - repeat split; try lia.
    pose proof (xreach_reachable P B m rn rd G c0 cL cG cK x XR) as R1.
    destruct (sam_J5 P HP (xs x) R1 Bb) as [(tr' & T' & A & Sv & _) _].
    rewrite T in T'. injection T' as <-.
    pose proof (check_bound (sumsz (csz x) (hc x)) S U (gAlloc (xs x)) (gSurv (xs x)) I1 I2) as Cb.
    unfold policy, SamCost.policy in Np. rewrite A, Sv in Np. specialize (Cb Np). lia.
  - rewrite (collect_zeroes P _ _ St). split; [lia|]. split; [exact Le'|].
    assert (rd * sumsz f' l' <= (rd + rn) * sumsz f' l') by (apply Nat.mul_le_mono_r; lia). nia.
Qed.

Lemma y_ok_reach y : yreach y -> y_ok y.
Proof.
  induction 1 as [y I | y y' R IH St].
  - destruct I as ((I0 & _ & _ & _) & ES & EU & EC). unfold y_ok. rewrite ES, EU, EC.
    rewrite (init_gAlloc P _ I0).
    assert (Hs : gSurv (xs (yx y)) = 0).
    { destruct I0 as (_ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & Sv). exact Sv. }
    rewrite Hs. split; [lia|]. split; [lia|].
    assert (rd * hsz (yx y) <= (rd + rn) * hsz (yx y)) by (apply Nat.mul_le_mono_r; lia). nia.
  - exact (y_ok_step y y' R IH St).
Qed.

(** ** S8, space *)

(** In every state before the boot (and at it): size(H) <= (1 + r) S + (4/3) U + m + C. *)
Theorem S8_space y : yreach y ->
  3 * rd * hsz (yx y) <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * yC y.
Proof. intro R. exact (proj2 (proj2 (y_ok_reach y R))). Qed.

(** Between two collections, size(H) is the last S, plus what was counted, plus what wasn't. *)
Theorem S8_space_accounting y : yreach y -> hsz (yx y) <= yS y + gAlloc (xs (yx y)) + yU y.
Proof. intro R. exact (proj1 (y_ok_reach y R)). Qed.

(** At a collection's peak, its from-space (all of H before it) and its to-space (H after it,
    the new S') are both there: (1 + r) S + (4/3) U + m + C + S'. *)
Theorem S8_space_peak y y' : yreach y -> ystep y y' -> sstep P LCollect (xs (yx y)) (xs (yx y')) ->
  3 * rd * (hsz (yx y) + hsz (yx y')) <=
    3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * yC y + 3 * rd * hsz (yx y').
Proof.
  intros R _ _. pose proof (S8_space y R). rewrite Nat.mul_add_distr_l. lia.
Qed.

End Space.
