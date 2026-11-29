(** * Design E (MPLLang/mpl issue 115): the IntInf chunk free, as a step.

    After an IntInf primitive whose result bound opened a chunk larger than a block, the
    primitive's epilogue ([leaveOversizedChunk], runtime/gc/int-inf.c:174-254 at 7ecbbee07) leaves
    that chunk.  When it is empty, or holds only a result small enough to move (:199-202), the
    thread goes on in the chunk before it (:207-209) or in a fresh one ([HM_HH_extend], :210), the
    result is moved there (:212-218), the counter is lowered by the chunk's size, at most to zero
    (:219-223: [bytesAllocatedSinceLastCollection -= min(chunkSize, it)]), and the chunk is
    unlinked from H's list and freed (:224-225).  Nothing in it runs a collection (:160-161).

    Level 1 has no such step.  Here it is a change of the level-1 state ([ifree]): the running
    thread's current chunk becomes [c2] (a chunk of H that can hold several objects: the chunk
    before, or the fresh one, which a level-1 [SExtend] made just before), every object of the
    freed chunk [c] moves to [c2] (identities kept, as level 1's relocation), [c] leaves H, and the
    counter (the holder's and the ghost one) is lowered by [d].  J1-J5 hold after it
    ([inv_ifree]).  The keep branch (:226-234: the chunk stays, possibly marked single-object, the
    thread goes back to the chunk before) is not modelled: it changes neither the counter nor
    size(H).

    On top of it, the cost layer and the space layer with the free ([ixstep], [iystep]): the work
    bound holds with A taken net of the frees (each free takes off A what it took off the
    counter), which is stronger than with A gross; the space bound holds as before.  The equality
    size(H) = S + a + U, which the space layer without frees satisfies ([S8_space_equality]),
    fails once a free may take a chunk that wasn't counted since the last collection
    ([free_breaks_equality]); it holds again under the call structure ([Calls.v]). *)

From Stdlib Require Import Arith Lia List PeanoNat.
From D0E Require Import Model Invariant Preserve Theorems Sanity.
From D0C Require Import Cost Space CostSanity Complete.
Import ListNotations.

(** ** The free, on level 1's state *)

Definition mv1 (c c2 : Cid) (ob : Obj) : Obj :=
  if Nat.eqb (o_chunk ob) c then mkObj c2 (o_kind ob) else ob.

(** The objects of [c] move to [c2]; [c] is no longer a chunk (HM_unlinkChunk, HM_freeChunk). *)
Definition move_out (s : St) (c c2 : Cid) : St :=
  set_chk (set_objs s (fun o => option_map (mv1 c c2) (objs s o))) (upd (chk s) c None).

Definition sub_alloc (d : nat) (t : Thr) : Thr :=
  mkThr (th_heap t) (th_chunk t) (th_depth t) (th_stack t) (th_alloc t - d) (th_surv t)
        (th_dck t) (th_proto t) (th_pre t).

(** int-inf.c:207-225: the thread goes on in [c2]; [c]'s objects move there; [c] is freed; the
    counter is lowered by [d]. *)
Definition ifree (s : St) (c c2 : Cid) (d : nat) : St :=
  set_gAlloc (map_thr (move_out (map_thr s (cur s 0) (with_chunk c2)) c c2) (cur s 0) (sub_alloc d))
             (gAlloc s - d).

(** The chunk freed is H's and could hold several objects (the oversized chunk the result was
    built in, :191-197); the one the thread goes on in is another such chunk of H. *)
Definition free_ok (s : St) (c c2 : Cid) : Prop :=
  chk s c = Some H /\ single s c = false /\ chk s c2 = Some H /\ single s c2 = false /\ c <> c2.

Lemma mv1_kind c c2 ob : o_kind (mv1 c c2 ob) = o_kind ob.
Proof. unfold mv1. destruct (Nat.eqb _ _); reflexivity. Qed.

Lemma mo_live s c c2 o : live (move_out s c c2) o <-> live s o.
Proof. unfold live. simpl. destruct (objs s o); simpl; split; congruence. Qed.

Lemma mo_thr s c c2 o : thr (move_out s c c2) o = thr s o.
Proof.
  unfold thr. simpl. destruct (objs s o) as [[ch k]|]; simpl; [|reflexivity].
  unfold mv1. simpl. destruct (Nat.eqb ch c); destruct k; reflexivity.
Qed.

Lemma mo_hof s c c2 o : chk s c2 = chk s c -> c <> c2 -> hof (move_out s c c2) o = hof s o.
Proof.
  intros E N. unfold hof. simpl. destruct (objs s o) as [[ch k]|]; simpl; [|reflexivity].
  unfold mv1. simpl. unfold upd. destruct (Nat.eqb_spec ch c) as [->|Nc]; simpl.
  - rewrite (proj2 (Nat.eqb_neq c2 c) (not_eq_sym N)). exact E.
  - rewrite (proj2 (Nat.eqb_neq ch c) Nc). reflexivity.
Qed.

Section Free.
Variable P : nat.

Lemma inv_move_out s c c2 :
  Inv P s -> free_ok s c c2 ->
  (forall tr, thr s (cur s 0) = Some tr -> th_chunk tr <> Some c) ->
  Inv P (move_out s c c2).
Proof.
  intros I (Cc & Sc & Cc2 & Sc2 & Ne) Hcur.
  assert (Lv : forall o, live (move_out s c c2) o <-> live s o) by (intro; apply mo_live).
  assert (Th : forall o, thr (move_out s c c2) o = thr s o) by (intro; apply mo_thr).
  assert (Hf : forall o, hof (move_out s c c2) o = hof s o) by (intro; apply mo_hof; [congruence|exact Ne]).
  assert (Ob : forall o ob', objs (move_out s c c2) o = Some ob' -> exists ob, objs s o = Some ob /\ ob' = mv1 c c2 ob).
  { intros o ob' E. simpl in E. destruct (objs s o) as [ob|]; [|discriminate]. injection E as <-. eauto. }
  assert (ObS : forall o ob, objs s o = Some ob -> objs (move_out s c c2) o = Some (mv1 c c2 ob)).
  { intros o ob E. simpl. rewrite E. reflexivity. }
  constructor.
  - exact (i_run0 _ _ I).
  - exact (i_runp _ _ I).
  - exact (i_deque _ _ I).
  - exact (i_abandoned _ _ I).
  - exact (i_hH _ _ I).
  - exact (i_hQ _ _ I).
  - intros p Hp. destruct (i_q _ _ I p Hp) as (Cp & (tq & Tq & Hq & Sq & Pq) & Hf1 & Hf2 & Ne').
    split; [exact Cp|]. split; [exists tq; rewrite Th; tauto|]. rewrite !Hf. tauto.
  - intros o Lo Qo. rewrite Hf. apply (i_inH _ _ I); [apply Lv|]; auto.
  - intros a b E La. apply Lv in La. destruct (i_edge _ _ I a b E La) as [Lb Qb].
    split; [apply Lv; exact Lb|exact Qb].
  - intros t tr T. rewrite Th in T. destruct (i_thr_edge _ _ I t tr T) as [Et (ob & O & K)].
    split; [exact Et|]. exists (mv1 c c2 ob). split; [apply ObS; exact O|rewrite mv1_kind; exact K].
  - intros g Gg. destruct (i_glob _ _ I g Gg). split; [apply Lv|]; auto.
  - intros p n o Pp So. destruct (i_slot _ _ I p n o Pp So). split; [apply Lv|]; auto.
  - exact (i_cur0 _ _ I).
  - destruct (i_holder _ _ I) as (tr & c0' & T & Hh & Hd & Hc & Cc0 & Sc0 & Pr & Dk & Al & Su).
    assert (N0 : c0' <> c) by (intro E; apply (Hcur tr T); congruence).
    exists tr, c0'. rewrite Th. split; [exact T|]. split; [exact Hh|]. split; [exact Hd|].
    split; [exact Hc|]. split; [simpl; unfold upd; rewrite (proj2 (Nat.eqb_neq c0' c) N0); exact Cc0|].
    repeat split; assumption.
  - intros t tr T N Qt. rewrite Th in T. exact (i_heapless _ _ I t tr T N Qt).
  - exact (i_rem _ _ I).
  - exact (i_pin _ _ I).
  - intros t tr T Pr. rewrite Th in T. destruct (i_stack _ _ I t tr T Pr) as (ob & O & S1).
    exists ob. split; [|exact S1]. rewrite (ObS _ _ O). unfold mv1.
    destruct (Nat.eqb_spec (o_chunk ob) c) as [E|]; [rewrite E in S1; congruence|reflexivity].
  - intros o1 o2 ob1 ob2 E1 E2 Ec S1.
    destruct (Ob _ _ E1) as (ob1' & O1 & ->). destruct (Ob _ _ E2) as (ob2' & O2 & ->).
    change (single (move_out s c c2)) with (single s) in S1.
    unfold mv1 in *.
    destruct (Nat.eqb_spec (o_chunk ob1') c) as [C1|C1]; destruct (Nat.eqb_spec (o_chunk ob2') c) as [C2|C2];
      simpl in Ec, S1; try congruence.
    exact (i_single _ _ I o1 o2 ob1' ob2' O1 O2 Ec S1).
  - intros t tr T. rewrite Th in T. exact (i_pre _ _ I t tr T).
Qed.

(** J1-J5 hold after the free. *)
Theorem inv_ifree s c c2 d : Inv P s -> free_ok s c c2 -> Inv P (ifree s c c2 d).
Proof.
  intros I F. pose proof F as (Cc & Sc & Cc2 & Sc2 & Ne).
  assert (I1 : Inv P (map_thr s (cur s 0) (with_chunk c2))) by (apply inv_with_chunk; auto).
  assert (I2 : Inv P (move_out (map_thr s (cur s 0) (with_chunk c2)) c c2)).
  { apply inv_move_out; [exact I1|exact F|]. intros tr T.
    change (cur (map_thr s (cur s 0) (with_chunk c2)) 0) with (cur s 0) in T.
    rewrite map_thr_thr_eq in T. destruct (thr s (cur s 0)) as [tr0|]; simpl in T; [|discriminate].
    injection T as <-. simpl. intro E. injection E as E. exact (Ne (eq_sym E)). }
  destruct (inv_holder_ok P _ I2) as (tr & T & Hh & Hd & Hc & Pr & Dk & Al & Su).
  eapply (inv_map_thr_ext P _ _ (cur s 0) (sub_alloc d) tr I2 T (i_cur0 _ _ I2)); try reflexivity.
  1: { intros _. unfold holder_ok, sub_alloc; simpl. simpl in Al.
       split; [exact Hh|]. split; [exact Hd|]. split; [exact Hc|]. repeat split; auto; lia. }
  1: { intro N. exfalso. apply N. reflexivity. }
  all: unfold sub_alloc; simpl; first [exact (i_pre _ _ I2 _ _ T) | auto].
Qed.

Lemma hlink_ifree s c c2 d l1 l2 : hlink s (l1 ++ c :: l2) -> hlink (ifree s c c2 d) (l1 ++ l2).
Proof.
  intros [N E]. split; [exact (NoDup_remove_1 _ _ _ N)|].
  pose proof (NoDup_remove_2 _ _ _ N) as Nc.
  intro c'. change (chk (ifree s c c2 d) c') with (upd (chk s) c None c'). unfold upd.
  destruct (Nat.eqb_spec c' c) as [->|Ne].
  - split; [intro X; contradiction|discriminate].
  - rewrite <- E. rewrite !in_app_iff. simpl. split; [tauto|]. intros [X|[X|X]]; auto. congruence.
Qed.

End Free.

(** ** The cost and space layers with the free *)

Section Layers.
Variable P : nat.
Hypothesis HP : 0 < P.
Variables (B m rn rd G c0 cL cG cK : nat).
Hypothesis Hr : rd <= rn.

#[local] Abbreviation policy := (policy m rn rd).
#[local] Abbreviation sizes_ok := (sizes_ok B).
#[local] Abbreviation ccost := (ccost G c0 cL cG cK).
#[local] Abbreviation kappa := (kappa B m G c0 cL cG cK).
#[local] Abbreviation xreach := (xreach P B m rn rd G c0 cL cG cK).
#[local] Abbreviation yreach := (yreach P B m rn rd G c0 cL cG cK).
#[local] Abbreviation ystep := (ystep P B m rn rd G c0 cL cG cK).

(** What the free takes off the counter: min(chunkSize, counter) (int-inf.c:222-223). *)
Definition fdec (x : X) (c : Cid) : nat := Nat.min (csz x c) (gAlloc (xs x)).

(** The cost layer's steps, a collection's state before the boot made explicit (level 1 proves
    it, [S4_collect_only_before_boot]), and the free.  [xA] is now net of the frees: a free takes
    off it what it takes off the counter.  The free costs [cS] (an unlink, a free, a copy of at
    most a block). *)
Inductive ixstep : X -> X -> Prop :=
| IXOther x l s' f' l' :
    l <> LCollect -> beforeBoot (xs x) -> step P l (xs x) s' ->
    hlink s' l' -> sizes_ok f' l' -> keep_sizes (csz x) f' (hc x) l' ->
    ixstep x (mkX s' f' l' (xA x + (gAlloc s' - gAlloc (xs x))) (xW x) (xWf x) (xN x) (S (xM x)))
| IXCollect x s' tr f' l' (forced : bool) :
    beforeBoot (xs x) -> step P LCollect (xs x) s' ->
    thr (xs x) (cur (xs x) 0) = Some tr ->
    (forced = false -> policy tr (hsz x)) ->
    gSurv s' <= hsz x ->
    hlink s' l' -> sizes_ok f' l' -> keep_sizes (csz x) f' (hc x) l' ->
    ixstep x (mkX s' f' l' (xA x)
                 (if forced then xW x else xW x + ccost (gSurv s') (kc x))
                 (if forced then xWf x + ccost (gSurv s') (kc x) else xWf x)
                 (if forced then xN x else S (xN x)) (xM x))
| IXFree x c c2 l1 l2 :
    beforeBoot (xs x) -> free_ok (xs x) c c2 -> hc x = l1 ++ c :: l2 ->
    ixstep x (mkX (ifree (xs x) c c2 (fdec x c)) (csz x) (l1 ++ l2) (xA x - fdec x c)
                  (xW x) (xWf x) (xN x) (S (xM x))).

Inductive ixreach : X -> Prop :=
| ixr_init x : xinit P B x -> ixreach x
| ixr_step x x' : ixreach x -> ixstep x x' -> ixreach x'.

Lemma ixreach_inv x : ixreach x -> beforeBoot (xs x) -> Inv P (xs x).
Proof.
  induction 1 as [x I | x x' R IH St]; intro Bb'.
  - apply inv_init; [exact HP|]. exact (proj1 I).
  - destruct St as [x l s' f' l' Nl Bb St Lk Sz Ks | x s' tr f' l' forced Bb St T Pol Le Lk Sz Ks
                   | x c c2 l1 l2 Bb F E]; simpl in *.
    + exact (inv_step P HP l (xs x) s' (IH Bb) Bb Bb' St).
    + exact (inv_step P HP LCollect (xs x) s' (IH Bb) Bb Bb' St).
    + exact (inv_ifree P (xs x) c c2 _ (IH Bb) F).
Qed.

Lemma ixreach_account x : ixreach x -> hlink (xs x) (hc x) /\ sizes_ok (csz x) (hc x).
Proof.
  induction 1 as [x I | x x' _ IH St].
  - destruct I as (_ & L & Sz & _). auto.
  - destruct St as [| | x c c2 l1 l2 Bb F E]; simpl; auto. destruct IH as [Lk Sz]. rewrite E in Lk, Sz.
    split; [exact (hlink_ifree _ _ _ _ _ _ Lk)|]. intros d D. apply Sz. apply in_app_or in D as [D|D];
    apply in_or_app; [left; exact D|right; simpl; right; exact D].
Qed.

Lemma hsz_free x c l1 l2 : hc x = l1 ++ c :: l2 -> sumsz (csz x) (l1 ++ l2) + csz x c = hsz x.
Proof. intro E. unfold hsz. rewrite E, !sumsz_app'. simpl. lia. Qed.

(** Every run of the cost layer is a run of this one (no free taken). *)
Theorem xreach_ixreach x : xreach x -> ixreach x.
Proof.
  induction 1 as [x I | x x' R IH St]; [apply ixr_init; exact I|].
  apply (ixr_step x x' IH). destruct St as [x l s' f' l' Nl Bb St Lk Sz Ks | x s' tr f' l' forced St T Pol Le Lk Sz Ks].
  - apply (IXOther x l s' f' l'); auto.
  - apply IXCollect with (tr := tr); auto.
    exact (S4_collect_only_before_boot P HP _ _ (xreach_reachable _ _ _ _ _ _ _ _ _ _ x R) St).
Qed.

Definition ipot_ok (x : X) : Prop :=
  B * m * xW x + kappa * gAlloc (xs x) <= kappa * xA x /\
  m * xN x + 4 * gAlloc (xs x) <= 4 * xA x.

Lemma ipot_step x x' : ixreach x -> ipot_ok x -> ixstep x x' -> ipot_ok x'.
Proof.
  intros R [W N] St.
  destruct St as [x l s' f' l' Nl Bb St Lk Sz Ks | x s' tr f' l' forced Bb St T Pol Le Lk Sz Ks
                 | x c c2 l1 l2 Bb F E]; unfold ipot_ok; simpl.
  - set (g := gAlloc (xs x)) in *. set (g' := gAlloc s').
    assert (Hg : g' <= g + (g' - g)) by lia.
    assert (kappa * g' <= kappa * g + kappa * (g' - g)).
    { rewrite <- Nat.mul_add_distr_l. apply Nat.mul_le_mono_l. exact Hg. }
    rewrite !Nat.mul_add_distr_l. lia.
  - rewrite (collect_zeroes P _ _ St). destruct forced; [lia|].
    destruct (Pol eq_refl) as (_ & Hma & HS & _).
    destruct (i_holder _ _ (ixreach_inv x R Bb)) as (tr' & c' & T' & _ & _ & _ & _ & _ & _ & _ & A & _).
    rewrite T in T'. injection T' as <-. rewrite A in Hma, HS.
    destruct (ixreach_account x R) as [_ Sz0].
    pose proof (sumsz_lower P HP B (csz x) (hc x) Sz0) as Kb.
    pose proof (paid P HP B m G c0 cL cG cK (gSurv s') (kc x) (hsz x) (gAlloc (xs x)) Le Kb HS Hma) as Pd.
    rewrite Nat.mul_add_distr_l. lia.
  - unfold fdec. set (g := gAlloc (xs x)) in *. set (d := Nat.min (csz x c) g).
    assert (Dg : d <= g) by apply Nat.le_min_r.
    assert (GA : g <= xA x) by lia.
    assert (kappa * d <= kappa * g) by (apply Nat.mul_le_mono_l; exact Dg).
    rewrite !Nat.mul_sub_distr_l. lia.
Qed.

Lemma ipot_reach x : ixreach x -> ipot_ok x.
Proof.
  induction 1 as [x I | x x' R IH St].
  - destruct I as (I0 & _ & _ & A & Wz & _ & Nz & _). unfold ipot_ok.
    rewrite (init_gAlloc P _ I0), A, Wz, Nz. lia.
  - exact (ipot_step x x' R IH St).
Qed.

(** S8 with the IntInf frees: B m W <= kappa A, A net of the frees. *)
Theorem S8F_total_work x : ixreach x -> B * m * xW x <= kappa * xA x.
Proof. intro R. destruct (ipot_reach x R) as [W _]. lia. Qed.

Theorem S8F_collection_count x : ixreach x -> m * xN x <= 4 * xA x.
Proof. intro R. destruct (ipot_reach x R) as [_ N]. lia. Qed.

Theorem S8F_counter_le_allocated x : ixreach x -> gAlloc (xs x) <= xA x.
Proof. intro R. destruct (ipot_reach x R) as [_ N]. lia. Qed.

(** The space layer with the free: S, U, C as in [Space.v]; a free changes none of them. *)
Inductive iystep : Y -> Y -> Prop :=
| IYOther x l s' f' nw nu S U C :
    l <> LCollect -> beforeBoot (xs x) -> step P l (xs x) s' ->
    hlink s' (nw ++ nu ++ hc x) -> sizes_ok f' (nw ++ nu ++ hc x) ->
    keep_sizes (csz x) f' (hc x) (nw ++ nu ++ hc x) ->
    gAlloc s' = gAlloc (xs x) + sumsz f' nw ->
    iystep (mkY x S U C)
           (mkY (mkX s' f' (nw ++ nu ++ hc x) (xA x + (gAlloc s' - gAlloc (xs x))) (xW x) (xWf x)
                     (xN x) (Nat.succ (xM x)))
                S (U + sumsz f' nu) (C + sumsz f' (nw ++ nu)))
| IYCheck x tr S U C :
    beforeBoot (xs x) -> thr (xs x) (cur (xs x) 0) = Some tr -> ~ policy tr (hsz x) ->
    iystep (mkY x S U C) (mkY x S U 0)
| IYCollect x s' tr f' l' (forced : bool) S U C :
    beforeBoot (xs x) -> step P LCollect (xs x) s' ->
    thr (xs x) (cur (xs x) 0) = Some tr ->
    (forced = false -> policy tr (hsz x)) ->
    gSurv s' <= hsz x ->
    hlink s' l' -> sizes_ok f' l' -> keep_sizes (csz x) f' (hc x) l' ->
    gSurv s' <= sumsz f' l' ->
    iystep (mkY x S U C)
           (mkY (mkX s' f' l' (xA x)
                     (if forced then xW x else xW x + ccost (gSurv s') (kc x))
                     (if forced then xWf x + ccost (gSurv s') (kc x) else xWf x)
                     (if forced then xN x else Nat.succ (xN x)) (xM x))
                (sumsz f' l') 0 0)
| IYFree x c c2 l1 l2 S U C :
    beforeBoot (xs x) -> free_ok (xs x) c c2 -> hc x = l1 ++ c :: l2 ->
    iystep (mkY x S U C)
           (mkY (mkX (ifree (xs x) c c2 (fdec x c)) (csz x) (l1 ++ l2) (xA x - fdec x c)
                     (xW x) (xWf x) (xN x) (Nat.succ (xM x))) S U C).

Inductive iyreach : Y -> Prop :=
| iyr_init y : yinit P B y -> iyreach y
| iyr_step y y' : iyreach y -> iystep y y' -> iyreach y'.

Lemma iyreach_ixreach y : iyreach y -> ixreach (yx y).
Proof.
  induction 1 as [y I | y y' _ IH St]; [apply ixr_init; exact (proj1 I)|].
  destruct St as [x l s' f' nw nu S U C Nl Bb St Lk Sz Ks Ga | x tr S U C Bb T Np
                 | x s' tr f' l' forced S U C Bb St T Pol Le Lk Sz Ks Le' | x c c2 l1 l2 S U C Bb F E];
    simpl in *.
  - eapply ixr_step; [exact IH|]. apply (IXOther x l s' f' (nw ++ nu ++ hc x)); auto.
  - exact IH.
  - eapply ixr_step; [exact IH|]. apply IXCollect with (tr := tr); auto.
  - eapply ixr_step; [exact IH|]. apply IXFree; auto.
Qed.

(** Every run of the space layer is a run of this one. *)
Theorem yreach_iyreach y : yreach y -> iyreach y.
Proof.
  induction 1 as [y I | y y' R IH St]; [apply iyr_init; exact I|].
  apply (iyr_step y y' IH).
  pose proof (yreach_xreach _ _ _ _ _ _ _ _ _ _ _ R) as XR.
  destruct St as [x l s' f' nw nu S U C Nl Bb St Lk Sz Ks Ga | x tr S U C Bb T Np
                 | x s' tr f' l' forced S U C St T Pol Le Lk Sz Ks Le']; simpl in XR.
  - apply (IYOther x l s' f' nw nu S U C); auto.
  - apply IYCheck with (tr := tr); auto.
  - apply IYCollect with (tr := tr); auto.
    exact (S4_collect_only_before_boot P HP _ _ (xreach_reachable _ _ _ _ _ _ _ _ _ _ x XR) St).
Qed.

Definition iy_ok (y : Y) : Prop :=
  let h := hsz (yx y) in let s := xs (yx y) in
  h <= yS y + gAlloc s + yU y /\ gSurv s <= yS y /\
  3 * rd * h <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * yC y.

Lemma gAlloc_ifree s c c2 d : gAlloc (ifree s c c2 d) = gAlloc s - d.
Proof. reflexivity. Qed.
Lemma gSurv_ifree s c c2 d : gSurv (ifree s c c2 d) = gSurv s.
Proof. reflexivity. Qed.

Lemma iy_ok_step y y' : iyreach y -> iy_ok y -> iystep y y' -> iy_ok y'.
Proof.
  intros R (I1 & I2 & I3) St. pose proof (iyreach_ixreach y R) as XR.
  destruct St as [x l s' f' nw nu S U C Nl Bb St Lk Sz Ks Ga | x tr S U C Bb T Np
                 | x s' tr f' l' forced S U C Bb St T Pol Le Lk Sz Ks Le' | x c c2 l1 l2 S U C Bb F E];
    unfold iy_ok; cbn [yx yS yU yC xs] in *.
  - unfold hsz in *; simpl in *. rewrite (gSurv_other P _ _ _ St Nl Bb).
    rewrite !sumsz_app' in *. rewrite (sumsz_ext' (csz x) f' (hc x)) by (intros c Hc; apply Ks; [exact Hc|]; apply in_or_app; right; apply in_or_app; right; exact Hc).
    rewrite Ga. split; [lia|]. split; [lia|]. nia.
  - split; [exact I1|]. split; [exact I2|].
    destruct (i_holder _ _ (ixreach_inv _ XR Bb)) as (tr' & c' & T' & _ & _ & _ & _ & _ & _ & _ & A & Sv).
    rewrite T in T'. injection T' as <-.
    pose proof (check_bound P HP m rn rd Hr (hsz x) S U (gAlloc (xs x)) (gSurv (xs x)) I1 I2) as Cb.
    unfold Cost.policy in Np. rewrite A, Sv in Np. specialize (Cb Np). lia.
  - unfold hsz in *; simpl in *. rewrite (collect_zeroes P _ _ St). split; [lia|]. split; [exact Le'|].
    assert (rd * sumsz f' l' <= (rd + rn) * sumsz f' l') by (apply Nat.mul_le_mono_r; lia). nia.
  - pose proof (hsz_free x c l1 l2 E) as Hs. rewrite gSurv_ifree, gAlloc_ifree. unfold fdec.
    change (hsz (mkX (ifree (xs x) c c2 (Nat.min (csz x c) (gAlloc (xs x)))) (csz x) (l1 ++ l2)
                     (xA x - Nat.min (csz x c) (gAlloc (xs x))) (xW x) (xWf x) (xN x) (Nat.succ (xM x))))
      with (sumsz (csz x) (l1 ++ l2)).
    split; [|split; [exact I2|]].
    + destruct (Nat.le_ge_cases (csz x c) (gAlloc (xs x))) as [Le|Ge];
        [rewrite Nat.min_l by exact Le | rewrite Nat.min_r by exact Ge]; lia.
    + assert (3 * rd * sumsz (csz x) (l1 ++ l2) <= 3 * rd * hsz x)
        by (apply Nat.mul_le_mono_l; lia). lia.
Qed.

Lemma iy_ok_reach y : iyreach y -> iy_ok y.
Proof.
  induction 1 as [y I | y y' R IH St].
  - destruct I as ((I0 & _ & _ & _) & ES & EU & EC). unfold iy_ok. rewrite ES, EU, EC.
    rewrite (init_gAlloc P _ I0).
    assert (Hs : gSurv (xs (yx y)) = 0).
    { destruct I0 as (_ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & Sv). exact Sv. }
    rewrite Hs. split; [lia|]. split; [lia|].
    assert (rd * hsz (yx y) <= (rd + rn) * hsz (yx y)) by (apply Nat.mul_le_mono_r; lia). nia.
  - exact (iy_ok_step y y' R IH St).
Qed.

(** S8's space bound with the frees: size(H) <= (1 + r) S + (4/3) U + m + C. *)
Theorem S8F_space y : iyreach y ->
  3 * rd * hsz (yx y) <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * yC y.
Proof. intro R. exact (proj2 (proj2 (iy_ok_reach y R))). Qed.

Theorem S8F_space_accounting y : iyreach y -> hsz (yx y) <= yS y + gAlloc (xs (yx y)) + yU y.
Proof. intro R. exact (proj1 (iy_ok_reach y R)). Qed.

(** Without frees, the accounting is an equality: size(H) = S + a + U in every state of the
    space layer of [Space.v]. *)
Theorem S8_space_equality y : yreach y -> hsz (yx y) = yS y + gAlloc (xs (yx y)) + yU y.
Proof.
  induction 1 as [y I | y y' R IH St].
  - destruct I as ((I0 & _ & _ & _) & ES & EU & _). rewrite ES, EU, (init_gAlloc P _ I0). lia.
  - destruct St as [x l s' f' nw nu S U C Nl Bb St Lk Sz Ks Ga | x tr S U C Bb T Np
                   | x s' tr f' l' forced S U C St T Pol Le Lk Sz Ks Le']; simpl in *.
    + unfold hsz in *; simpl in *. rewrite !sumsz_app'.
      rewrite (sumsz_ext' (csz x) f' (hc x)) by (intros c Hc; apply Ks; [exact Hc|]; apply in_or_app; right; apply in_or_app; right; exact Hc).
      rewrite Ga. lia.
    + exact IH.
    + unfold hsz. simpl. rewrite (collect_zeroes P _ _ St). lia.
Qed.

End Layers.

(** ** The equality fails with a free of a chunk not counted since the last collection

    One processor, any constants.  H starts with chunk 0 (the original thread's, of [m + B + 1]
    bytes) and chunk 1 (its stack, a block); [HM_HH_extend] adds chunk 2, of [m + B] bytes,
    counted; then the free of chunk 0, the thread going on in chunk 2.  The counter held [m + B]
    only, so it drops by [m + B], and size(H) by [m + B + 1]: size(H) + 1 = S + a + U.  In the
    code the chunk freed is always one the same runtime call counted after its check
    ([Calls.v]), and the equality holds there. *)
Section Counterexample.
Variables (B m rn rd G c0 cL cG cK : nat).

Definition fe : Cid -> nat := fun c => if Nat.eqb c 0 then m + B + 1 else if Nat.eqb c 2 then m + B else B.
Definition xe0 : X := mkX s0 fe [0; 1] 0 0 0 0 0.
Definition ye0 : Y := mkY xe0 (hsz xe0) 0 0.
Definition xe1 : X := mkX (s1 B m) fe ([2] ++ [] ++ [0; 1]) (xA xe0 + (gAlloc (s1 B m) - gAlloc s0)) 0 0 0 1.
Definition ye1 : Y := mkY xe1 (hsz xe0) (0 + sumsz fe []) (0 + sumsz fe ([2] ++ [])).
Definition ye2 : Y :=
  mkY (mkX (ifree (s1 B m) 0 2 (fdec xe1 0)) fe ([2] ++ [1]) (xA xe1 - fdec xe1 0) 0 0 0 2)
      (hsz xe0) (0 + sumsz fe []) (0 + sumsz fe ([2] ++ [])).

Theorem free_breaks_equality :
  iyreach 1 B m rn rd G c0 cL cG cK ye2 /\
  hsz (yx ye2) + 1 = yS ye2 + gAlloc (xs (yx ye2)) + yU ye2.
Proof.
  split.
  - apply (iyr_step 1 B m rn rd G c0 cL cG cK ye1 ye2); [apply (iyr_step 1 B m rn rd G c0 cL cG cK ye0 ye1)|].
    + apply iyr_init. split; [|repeat split]. split; [exact (init_state_init 1 ltac:(lia))|].
      split; [exact hlink_s0|]. split; [|repeat split]. intros c _. change (csz (yx ye0) c) with (fe c). unfold fe.
      destruct (Nat.eqb c 0); [|destruct (Nat.eqb c 2)]; simpl; lia.
    + refine (IYOther 1 B m rn rd G c0 cL cG cK xe0 LExtend (s1 B m) fe [2] [] (hsz xe0) 0 0 _ _ _ _ _ _ _).
      * discriminate.
      * split; reflexivity.
      * apply (SExtend 1 s0 0 2 (nA B m) 1 tr0 H 0); try reflexivity; lia.
      * exact (hlink_s1 B m).
      * intros c _. change (fe c) with (fe c). unfold fe. destruct (Nat.eqb c 0); [|destruct (Nat.eqb c 2)]; simpl; lia.
      * intros c _ _. reflexivity.
      * change (gAlloc (s1 B m)) with (m + B). change (sumsz fe [2]) with (fe 2 + 0).
        change (fe 2) with (m + B). change (gAlloc (xs xe0)) with 0. lia.
    + refine (IYFree 1 B m rn rd G c0 cL cG cK xe1 0 2 [2] [1] _ _ _ _ _ _).
      * split; reflexivity.
      * repeat split; discriminate.
      * reflexivity.
  - assert (G1 : gAlloc (s1 B m) = m + B) by reflexivity.
    assert (F0 : fdec xe1 0 = m + B).
    { unfold fdec. change (csz xe1 0) with (m + B + 1). change (gAlloc (xs xe1)) with (gAlloc (s1 B m)).
      rewrite G1. apply Nat.min_r. lia. }
    change (hsz (yx ye2)) with (fe 2 + (fe 1 + 0)).
    change (yS ye2) with (fe 0 + (fe 1 + 0)).
    change (gAlloc (xs (yx ye2))) with (gAlloc (s1 B m) - fdec xe1 0).
    change (yU ye2) with (0 + 0).
    rewrite G1, F0. change (fe 2) with (m + B). change (fe 1) with B. change (fe 0) with (m + B + 1). lia.
Qed.

End Counterexample.
