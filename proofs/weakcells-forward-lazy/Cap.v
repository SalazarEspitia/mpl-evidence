(** * The depth cap: the write barrier's entangled branch with its unpin depth capped.

    Added in the review of 2026-12-01; the other files are the model as it was made on
    2026-11-29, with only comments changed.

    Theorems.v proves P2, F and lemma S for a write barrier whose entangled branch is
    *restricted* ([wbok]): a write whose unpin depth exceeds the source's depth is not a
    step.  The fix proposed for upstream issue 270 (SalazarEspitia/mpl PR 50, upstream PR
    293, commit 358949955, in [manage_entangled], [decheck.c:485-492] there) does not forbid
    such a write: it *caps* the depth,

      unpinDepth = min(lcaHeapDepth(reader, allocator), depth of the source's heap,
                       currentDepth of the thread)

    (the first cap is skipped when the source is at depth 0, the global heap, which the
    model does not have).  This file adds that write as a step and proves the same theorems
    for it, so they hold for the capped rule itself and not only for a rule that never
    writes above the source.  [manage_entangled] is also what the read barriers call; for
    them the cap changes nothing ([cap_read_noop]). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve Theorems Runs.

(** The capped depth, for a thread [t] and a source at address [a]. *)
Definition cap (s : state) (t a u0 : nat) : nat :=
  Nat.min (Nat.min u0 (cdep (chunk_of s a))) (cur s t).

(** No uncapped write at all: every write of the entangled branch is [C_WBE] below. *)
Definition wb_none : state -> nat -> nat -> Prop := fun _ _ _ => False.

Lemma wb_none_sound : wb_sound wb_none.
Proof. intros s a u H. destruct H. Qed.

(** The steps of the model, with the entangled write replaced by the capped one.  [C_WBE]
    is [SWBE] of Model.v with [u = cap ...] in place of [u = lca ...]. *)
Inductive stepc : state -> state -> Prop :=
| C_step s s' : step wb_none s s' -> stepc s s'
| C_WBE s t a o pin b u L :
    active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
    (cown (chunk_of s a) = t \/ cdep (chunk_of s a) <= fd s t (cown (chunk_of s a))) ->
    cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
    fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
    u = cap s t a (lca (clab (chunk_of s b)) (clab (chunk_of s a))) ->
    newpin pin u <= L -> L <= u ->
    stepc s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                  ((mkloc KList t L, mkent a o) :: ents s) (gc s) (fresh s)).

Inductive reachablec : state -> Prop :=
| rc_init : reachablec s0
| rc_step s s' : reachablec s -> stepc s s' -> reachablec s'.

Lemma cap_le_source s t a u0 : cap s t a u0 <= cdep (chunk_of s a).
Proof. unfold cap. lia. Qed.

Theorem inv_stepc s s' : Inv s -> stepc s s' -> Inv s'.
Proof.
  intros HI Hs. destruct Hs.
  - match goal with H : step _ _ _ |- _ => exact (inv_step wb_none _ _ wb_none_sound HI H) end.
  - subst u. eapply inv_wbe; eauto; apply cap_le_source.
Qed.

Theorem inv_reachablec s : reachablec s -> Inv s.
Proof. intros Hr. induction Hr; [apply inv_init | eapply inv_stepc; eauto]. Qed.

Lemma reach_lift s : reachable wb_none s -> reachablec s.
Proof. intros Hr. induction Hr; [apply rc_init | eapply rc_step; [eassumption | apply C_step; assumption]]. Qed.

(** For the read barriers the cap is the identity: the object read is concurrent data,
    strictly deeper than the fork that separates reader and owner, [lcaHeapDepth] is that
    fork's depth (D1), and the reader is at least that deep.  So [SEnt1] is already the
    capped read. *)
Theorem cap_read_noop s t a :
  Inv s -> cst (chunk_of s a) <> Dead -> fd s t (cown (chunk_of s a)) < cdep (chunk_of s a) ->
  cap s t a (lca (path s t) (clab (chunk_of s a))) = lca (path s t) (clab (chunk_of s a)).
Proof.
  intros HI Hd Hlt.
  assert (E : lca (path s t) (clab (chunk_of s a)) = fd s t (cown (chunk_of s a))).
  { apply D1_lca; auto. apply (i_chunk s HI). exact Hd. }
  rewrite E. unfold cap. pose proof (fd_le_cur s t (cown (chunk_of s a))). lia.
Qed.

(** ** P2, lemma S and F from the invariant alone

    The proofs of Theorems.v, with [Inv s] in place of [reachable wbok s]. *)

Lemma P2_entry_inv s l e :
  Inv s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin /\
              (forall a2 p2, wd s a2 = WObj (eo e) p2 -> a2 = ea e).
Proof.
  intros HI Hin Hk Hd.
  destruct (i_ents s HI l e Hin) as [_ [_ [H|[[H _]|[pin [Hw _]]]]]]; [contradiction | contradiction |].
  exists pin. split; auto. intros a2 p2 H2. exact (i_uniq s HI a2 (ea e) (eo e) p2 pin H2 Hw).
Qed.

Lemma lemma_S_inv s T m cp up a l e :
  Inv s -> collect_pre s T m cp up -> In a cp -> In (l, e) (ents s) -> ea e = a ->
  lk l = KCS \/
  (lk l = KList /\ lt l = T /\ lL l = cdep (chunk_of s a) /\ walkedb T m l = true).
Proof.
  intros HI Hpre Ha Hin Hea.
  destruct (collect_entry_at_copy s T m cp up HI (pre_weak _ _ _ _ _ Hpre) a l e Ha Hin Hea) as [H|[Hw [Ht HL]]]; auto.
  right. repeat split; auto.
  unfold walkedb in Hw. rewrite !andb_true_iff in Hw. destruct Hw as [[Hk _] _].
  apply kind_eqb_true; auto.
Qed.

Lemma P2_copySuspect_inv s T m cp up fate l e a' g :
  Inv s -> collect_pre s T m cp up -> In (l, e) (ents s) -> walkedb T m l = true ->
  cst (chunk_of s (ea e)) <> Dead -> cwd s (gc s) cp up (ea e) = WFwd a' g ->
  g = gc s /\ scope_test s T m (chunk_of s (ea e)) = true /\
  wd (collect_post s T m cp up fate) a' = WObj (eo e) None /\
  cst (chunk_of (collect_post s T m cp up fate) a') = Live /\
  cown (chunk_of (collect_post s T m cp up fate) a') = T /\
  (forall a2 p2, wd (collect_post s T m cp up fate) a2 = WObj (eo e) p2 -> a2 = a').
Proof.
  intros HI Hpre Hin Hw Hd Hf.
  destruct (collect_follow s T m cp up HI (pre_weak _ _ _ _ _ Hpre) l e a' g Hin Hw Hd Hf) as [Hcp [Ea [Eg [Elt EL]]]].
  subst a' g.
  destruct (cp_copyable s T m cp up (pre_weak _ _ _ _ _ Hpre) _ Hcp) as [Hl [Ho [Hm [Hc [o [pin [Hwo Hu]]]]]]].
  assert (Hlk : lk l <> KCS).
  { unfold walkedb in Hw. intro E. rewrite E in Hw. discriminate. }
  destruct (P2_entry_inv s l e HI Hin Hlk Hd) as [pin' [Hw' _]].
  rewrite Hwo in Hw'. injection Hw' as Eo Ep. subst o pin'.
  assert (Hw2 : wd (collect_post s T m cp up fate) (fresh s + ea e) = WObj (eo e) None).
  { cbn [wd collect_post]. rewrite (cwd_new s T m cp up) by (auto using pre_weak). rewrite Hwo. reflexivity. }
  pose proof (inv_collect s T m cp up fate HI (pre_weak _ _ _ _ _ Hpre)) as HI'.
  split; [reflexivity|]. split.
  { unfold scope_test. rewrite Ho, Nat.eqb_refl. simpl.
    apply andb_true_iff; split; [apply andb_true_iff; split; apply Nat.leb_le; lia|].
    rewrite Hl. reflexivity. }
  split; [exact Hw2|].
  unfold chunk_of at 1 2. cbn [chk ach collect_post].
  rewrite cach_new by auto. rewrite cchk_new by auto.
  split; [reflexivity|]. split; [reflexivity|].
  intros a2 p2 H2. exact (i_uniq _ HI' a2 (fresh s + ea e) (eo e) p2 None H2 Hw2).
Qed.

(** ** The theorems for the capped rule *)

Theorem P2_entry_cap s l e :
  reachablec s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin /\
              (forall a2 p2, wd s a2 = WObj (eo e) p2 -> a2 = ea e).
Proof. intros Hr. apply P2_entry_inv. exact (inv_reachablec s Hr). Qed.

Theorem lemma_S_cap s T m cp up a l e :
  reachablec s -> collect_pre s T m cp up -> In a cp -> In (l, e) (ents s) -> ea e = a ->
  lk l = KCS \/
  (lk l = KList /\ lt l = T /\ lL l = cdep (chunk_of s a) /\ walkedb T m l = true).
Proof. intros Hr. apply lemma_S_inv. exact (inv_reachablec s Hr). Qed.

Theorem P2_copySuspect_cap s T m cp up fate l e a' g :
  reachablec s -> collect_pre s T m cp up -> In (l, e) (ents s) -> walkedb T m l = true ->
  cst (chunk_of s (ea e)) <> Dead -> cwd s (gc s) cp up (ea e) = WFwd a' g ->
  g = gc s /\ scope_test s T m (chunk_of s (ea e)) = true /\
  wd (collect_post s T m cp up fate) a' = WObj (eo e) None /\
  cst (chunk_of (collect_post s T m cp up fate) a') = Live /\
  cown (chunk_of (collect_post s T m cp up fate) a') = T /\
  (forall a2 p2, wd (collect_post s T m cp up fate) a2 = WObj (eo e) p2 -> a2 = a').
Proof. intros Hr. apply P2_copySuspect_inv. exact (inv_reachablec s Hr). Qed.

(** ** The run's write, capped

    The write of Runs.v's step 5 (state [c11]: W at depth 4 stores X, at depth 2 and pinned
    at 2, into Y's D; the labels give 3) is a step of the capped rule with depth
    min(3, 2, 4) = 2: the entry goes to depth 2, X's own depth, where W's collections walk
    it.  So the capped write is taken in a reachable state (the rule is not vacuous), and
    the entry it makes is not above its object. *)
Definition c12c := mkst (thr c11) (chk c11) (ach c11) (upd (wd c11) 0 (WObj 0 (Some (newpin (Some 2) 2))))
                        ((mkloc KList 0 2, mkent 0 0) :: ents c11) (gc c11) (fresh c11).

Theorem cap_run :
  cap c11 0 0 (lca (clab (chunk_of c11 1)) (clab (chunk_of c11 0))) = 2 /\
  cdep (chunk_of c11 0) = 2 /\ reachablec c12c /\
  In (mkloc KList 0 2, mkent 0 0) (ents c12c).
Proof.
  split; [vm_compute; reflexivity|]. split; [vm_compute; reflexivity|]. split.
  - eapply rc_step; [exact (reach_lift c11 (r11 wb_none))|].
    apply (C_WBE c11 0 0 0 (Some 2) 1 2 2).
    + act. + cmp. + cmp. + left; cmp. + cmp. + vm_compute; discriminate. + ltc. + cmp. + lec. + lec.
  - vm_compute. left. reflexivity.
Qed.
