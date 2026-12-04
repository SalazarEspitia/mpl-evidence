(** DESIGN S (proofs/depth0-sam).  This file is design E's CostSanity.v (SalazarEspitia/mpl-evidence,
    proofs/depth0-optE-cost, 81e819316) with level 1's step relation replaced by design S's
    ([SamModel.sstep], [sreachable]) and the lemmas that look inside a step re-proved for it;
    made by derive-cost.py.  The text below is E's: where it says "design E", "level 1" or
    "before the boot", read "design S", "S's model" and "in the collecting phase".  The theorem
    names are E's (the S8 and lift theorems), now statements about S's runs. *)

(** * The cost layer is not vacuous.

    Its steps ask for more than level 1's: a finite list of H's chunks after each step, chunk
    sizes, and, for a collection the policy starts, the trigger.  Here, for any constants: an
    initial extended state exists (from level 1's [init_state], one processor), and a run of
    two steps reaches a collection the policy starts, which is charged: the chunk that
    [HM_HH_extend] adds (of [m + B] bytes, counted as allocated), then the collection, which
    keeps the original thread and its stack (relinked, a single-object chunk) and frees the two
    other chunks.  No classical logic: the survivors are given and checked. *)

From Stdlib Require Import Arith Lia List PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems Sanity.
From D0S Require Import SamModel SamSafety SamCost SamSpace.
Import ListNotations.

Section CostSanity.
Variables (B m rn rd G c0 cL cG cK : nat).

#[local] Abbreviation xreach := (xreach 1 B m rn rd G c0 cL cG cK).
#[local] Abbreviation xstep := (xstep 1 B m rn rd G c0 cL cG cK).

Definition s0 : St := init_state 1.
Definition x0 : X := mkX s0 (fun _ => B) [0; 1] 0 0 0 0 0.

Lemma hlink_s0 : hlink s0 [0; 1].
Proof.
  split.
  - constructor; [simpl; intuition discriminate|]. constructor; [simpl; tauto|constructor].
  - intro c. destruct c as [|[|c]]; simpl; split; intuition (try discriminate; try lia).
Qed.

Theorem xinit_exists : xinit 1 B x0.
Proof.
  split; [exact (init_state_init 1 ltac:(lia))|]. split; [exact hlink_s0|].
  split; [intros c _; simpl; lia|]. repeat split.
Qed.

(** The first step: HM_HH_extend adds chunk 2 to H, of [m + B] bytes, and counts them. *)
Definition nA : nat := m + B.
Definition f1 : Cid -> nat := fun c => if Nat.eqb c 2 then m + B else B.
Definition s1 : St :=
  if Nat.ltb (hdepth s0 H) 0 then
    count (map_thr (new_chunk (new_heap s0 1 0) 2 1 false) (cur s0 0) (with_heap_chunk 1 2)) 0 nA
  else count (map_thr (new_chunk s0 2 H false) (cur s0 0) (with_chunk 2)) 0 nA.
Definition x1 : X :=
  mkX s1 f1 [2; 0; 1] (xA x0 + (gAlloc s1 - gAlloc (xs x0))) (xW x0) (xWf x0) (xN x0) (S (xM x0)).

Lemma hlink_s1 : hlink s1 [2; 0; 1].
Proof.
  split.
  + repeat constructor; simpl; intuition discriminate.
  + intro c. destruct c as [|[|[|c]]]; simpl; split; intuition (try discriminate; try lia).
Qed.

Lemma step1 : xstep x0 x1.
Proof.
  apply (XOther 1 B m rn rd G c0 cL cG cK x0 LExtend s1 f1 [2; 0; 1]).
  - discriminate.
  - split; reflexivity.
  - apply MShared; [reflexivity|]. apply (SExtend 1 s0 0 2 nA 1 tr0 H 0); try reflexivity; lia.
  - exact hlink_s1.
  - intros c _. unfold f1. destruct (Nat.eqb c 2); lia.
  - intros c Hc _. simpl in Hc. unfold f1. destruct Hc as [<-|[<-|[]]]; reflexivity.
Qed.

(** The running thread after the first step. *)
Definition tr1 : Thr := mkThr (Some H) (Some 2) (Some 0) S0 nA 0 true false true.

Lemma thr_s1 : thr s1 (cur s1 0) = Some tr1.
Proof. reflexivity. Qed.

Lemma edge_s1 a b : edge s1 a b <-> a = 0 /\ b = 1.
Proof. simpl. split; [intros [E|(R & _)]; [exact E|lia]|intro E; left; exact E]. Qed.

Lemma creach_s1 o : creach 1 s1 H o <-> o < 2.
Proof.
  split.
  - induction 1 as [r Rr _ | a b _ _ Eab _].
    + destruct Rr as [Gl | [(p & n & Pp & Sl) | (p & Pp & Cp)]].
      * destruct Gl.
      * discriminate Sl.
      * assert (p = 0) by lia. subst p. simpl in Cp. lia.
    + apply edge_s1 in Eab. lia.
  - intro Lt. assert (C0 : creach 1 s1 H 0).
    { apply cr_root; [right; right; exists 0; split; [lia|reflexivity] | reflexivity]. }
    destruct o as [|[|o]]; [exact C0| |lia].
    apply (cr_edge 1 s1 H 0 1 C0); [apply edge_s1; auto | reflexivity].
Qed.

(** The second step: the collection the policy starts.  Survivors: objects 0 and 1; to-space:
    chunk 3; chunk 1 (the stack's own) relinked; chunks 0 and 2 freed. *)
Definition Lv : Oid -> bool := fun o => o <? 2.
Definition Kc : Cid -> bool := fun c => c <? 2.
Definition ts : Cid -> bool := fun c => Nat.eqb c 3.
Definition s2 : St := collect s1 0 H Lv Kc ts (fun _ => 3) 3 0.
Definition x2 : X :=
  mkX s2 f1 [3; 1] (xA x1) (xW x1 + ccost G c0 cL cG cK (gSurv s2) (kc x1))
      (xWf x1) (S (xN x1)) (xM x1).

Lemma collect_s1 : sstep 1 LCollect s1 s2.
Proof.
  apply MShared; [reflexivity|].
  apply (SCollect 1 s1 0 false H tr1 Lv Kc ts (fun _ => 3) 3 0); try reflexivity; try lia.
  - split; [intros _; reflexivity | discriminate].
  - intro o. rewrite creach_s1. unfold Lv. apply Nat.ltb_lt.
  - intro c. unfold Kc. rewrite Nat.ltb_lt. split.
    + intro Lt. destruct c as [|[|c]]; [| |lia].
      * exists 0, (mkObj 0 (KThread tr1)). repeat split. apply creach_s1. lia.
      * exists 1, (mkObj 1 KStack). repeat split. apply creach_s1. lia.
    + intros (o & ob & Ob & Ch & Cr). apply creach_s1 in Cr.
      destruct o as [|[|o]]; [| |lia]; simpl in Ob; injection Ob as <-; simpl in Ch; lia.
  - intros c Tc. unfold ts in Tc. apply Nat.eqb_eq in Tc. subst c. reflexivity.
Qed.

(** The trigger holds: size(H) = 3B + m <= 4a = 4 (m + B), m <= size(H), L' = 0. *)
Lemma policy_x1 : policy m rn rd tr1 (hsz x1).
Proof. unfold policy, tr1, hsz, x1. simpl. unfold f1, nA. simpl. lia. Qed.

Lemma hlink_s2 : hlink s2 [3; 1].
Proof.
  split.
  - repeat constructor; simpl; intuition discriminate.
  - intro c. destruct c as [|[|[|[|c]]]]; simpl; split; intuition (try discriminate; try lia).
Qed.

Lemma sizes_s2 : sizes_ok B f1 [3; 1].
Proof. intros c Hc. simpl in Hc. unfold f1. destruct Hc as [<-|[<-|[]]]; simpl; lia. Qed.

Lemma step2 : xstep x1 x2.
Proof.
  apply (XCollect 1 B m rn rd G c0 cL cG cK x1 s2 tr1 f1 [3; 1] false).
  - exact collect_s1.
  - exact thr_s1.
  - intros _. exact policy_x1.
  - simpl. lia.
  - exact hlink_s2.
  - exact sizes_s2.
  - intros c _ _. reflexivity.
Qed.

(** A collection the policy starts is reachable in the cost layer, and charged. *)
Theorem policy_collection_reachable :
  xreach x2 /\ xN x2 = 1 /\ xW x2 = ccost G c0 cL cG cK 0 3 /\ xA x2 = nA.
Proof.
  split.
  - apply (xr_step _ _ _ _ _ _ _ _ _ _ x1 x2); [apply (xr_step _ _ _ _ _ _ _ _ _ _ x0 x1)|].
    + apply xr_init. exact xinit_exists.
    + exact step1.
    + exact step2.
  - split; [reflexivity|]. split; [reflexivity|]. simpl. lia.
Qed.

(** The same run in the space layer ([Space.v]): the chunk counted is chunk 2, of [m + B]
    bytes, and the counter rises by exactly that. *)
Definition y0 : Y := mkY x0 (hsz x0) 0 0.
Definition y1 : Y := mkY x1 (hsz x0) (0 + sumsz f1 []) (0 + sumsz f1 ([2] ++ [])).
Definition y2 : Y := mkY x2 (sumsz f1 [3; 1]) 0 0.

Theorem space_run_reachable :
  yreach 1 B m rn rd G c0 cL cG cK y2 /\ yS y2 = 2 * B /\ yx y2 = x2 /\ xN (yx y2) = 1.
Proof.
  split; [|split; [simpl; unfold f1; simpl; lia | split; reflexivity]].
  apply (yr_step 1 B m rn rd G c0 cL cG cK y1 y2); [apply (yr_step 1 B m rn rd G c0 cL cG cK y0 y1)|].
  - apply yr_init. split; [exact xinit_exists|]. repeat split.
  - refine (YOther 1 B m rn rd G c0 cL cG cK x0 LExtend s1 f1 [2] [] (hsz x0) 0 0 _ _ _ _ _ _ _).
    + discriminate.
    + split; reflexivity.
    + apply MShared; [reflexivity|]. apply (SExtend 1 s0 0 2 nA 1 tr0 H 0); try reflexivity; lia.
    + exact hlink_s1.
    + intros c _. unfold f1. destruct (Nat.eqb c 2); lia.
    + intros c Hc _. simpl in Hc. unfold f1. destruct Hc as [<-|[<-|[]]]; reflexivity.
    + simpl. unfold f1, nA. simpl. lia.
  - refine (YCollect 1 B m rn rd G c0 cL cG cK x1 s2 tr1 f1 [3; 1] false (hsz x0) (0 + sumsz f1 [])
                     (0 + sumsz f1 ([2] ++ [])) collect_s1 thr_s1 (fun _ => policy_x1) _ hlink_s2
                     sizes_s2 (fun _ _ _ => eq_refl) _); simpl; lia.
Qed.

End CostSanity.
