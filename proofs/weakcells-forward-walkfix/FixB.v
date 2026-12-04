(** * Change (b): the grain's "not ready" test also compares with the object's own depth.

    Added on 2026-12-03 (FIX-NOTES.md).  The walk is as the code has it (Walk.v: entry at
    [u], possibly deeper than the object).  The change is in [clear_suspect_par_safe]
    ([entanglement-suspects.c:277-303] on [fork/fix-entangled-unpin-depth]): an object
    pinned at [ud] is "not ready" (moved to the grain's output for [ud]) only if
    [ud < min(D, dX)], with [D] the depth being cleared and [dX] the object's own depth;
    otherwise its suspect bit is cleared and the entry dropped.  For an entry no deeper than
    its object this is the code's test; it differs only for an entry deeper than its object,
    whose object is unpinnable ([dX <= ud]): the code moves it to the output for [ud], the
    change clears it.  In the model the grain's step [SGrainOut] then needs [ud < dX]
    ([grain_bad] excludes the others); the clear itself is [SDrop], which the model allows for any entry of a
    taken clear set.

    The model has no reads and no suspect bit, so it cannot see what clearing the bit early
    does to later reads; FIX-NOTES.md has that (the change is wrong for the runtime there).

    Proved here, with no premise on the scheduler, for InvB.v's invariant:
    - [inv_stepb], [inv_reachableb], [depth_b] (the depth facts that replace [L <= dX]: a
      grain's output is strictly above its object; every entry is no deeper than its thread);
    - [lemma_S_b] (in a weaker form: the copied object's entries are in lists the collection
      walks, at the object's depth or deeper), [P2_entry_b], [P2_copySuspect_b],
      [out_not_copied_b];
    - [S_walk_blocked_b], [F1_walk_blocked_b], [P2_walk_blocked_b], [walk_grain_blocked_b]:
      Walk.v's failing runs are blocked (their grain step is not a step any more);
    - [deep_copied_b]: but [deep_not_copied] and the strong lemma S are false: in a
      reachable state a collection copies an object that has an entry deeper than it (in a
      list it walks, so P2 survives). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model InvB PreserveB.
From WCF Require Cap Walk.

Ltac b_act := unfold active; vm_compute; discriminate.
Ltac b_cmp := vm_compute; reflexivity.
Ltac b_ltc := apply Nat.ltb_lt; vm_compute; reflexivity.
Ltac b_lec := apply Nat.leb_le; vm_compute; reflexivity.
Ltac b_no_out := intros ? ? Hin Hk _; vm_compute in Hin;
  repeat (destruct Hin as [Hin|Hin]; [injection Hin as <- <-; simpl in Hk; discriminate|]);
  destruct Hin.
Ltac b_ok := let Hs := fresh "Hs" in let Hin := fresh "Hin" in
  intros (l1 & l2 & t' & D' & e' & o' & ud' & _ & _ & Hs & _);
  apply (f_equal ents) in Hs; cbn [ents set_ents] in Hs;
  assert (Hin : In (mkloc KOut t' ud', e') (l1 ++ (mkloc KOut t' ud', e') :: l2)) by apply in_elt;
  rewrite <- Hs in Hin; vm_compute in Hin;
  repeat (destruct Hin as [Hin|Hin]; [injection Hin; intros; discriminate|]);
  destruct Hin.
Ltac b_not_busy := intros [? [? [Hin [_ Hk]]]]; vm_compute in Hin;
  repeat (destruct Hin as [Hin|Hin]; [injection Hin as <- <-; simpl in Hk; destruct Hk; discriminate|]);
  destruct Hin.

(** ** The steps *)

(** The change, on the grain's step: its output depth [ud] must be above the object.  Stated
    on the pair of states (a [match] on a proof of [step] cannot compute a [Prop]): a step
    that moves a clear-set entry to an output at a depth not above its object is excluded. *)
Definition grain_bad (s s' : state) : Prop :=
  exists l1 l2 t D e o ud,
    ents s = l1 ++ (mkloc KCS t D, e) :: l2 /\ wd s (ea e) = WObj o (Some ud) /\
    s' = set_ents s (l1 ++ (mkloc KOut t ud, e) :: l2) /\ cdep (chunk_of s (ea e)) <= ud.

Inductive stepb : state -> state -> Prop :=
| B_step s s' : step Cap.wb_none s s' -> ~ grain_bad s s' -> stepb s s'
| B_WBE s t a o pin b u L :
    active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
    (cown (chunk_of s a) = t \/ cdep (chunk_of s a) <= fd s t (cown (chunk_of s a))) ->
    cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
    fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
    u = Cap.cap s t a (lca (clab (chunk_of s b)) (clab (chunk_of s a))) ->
    newpin pin u <= L -> L <= u ->
    stepb s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                  ((mkloc KList t L, mkent a o) :: ents s) (gc s) (fresh s))
| B_walk s t r a o pin u :
    active s t -> cst (chunk_of s r) = Live -> cown (chunk_of s r) <> t ->
    fd s t (cown (chunk_of s r)) < cdep (chunk_of s r) ->
    u <= Cap.cap s t r (lca (path s t) (clab (chunk_of s r))) ->
    wd s a = WObj o pin -> cst (chunk_of s a) = Live -> Walk.in_chain s (cown (chunk_of s r)) a ->
    stepb s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                  ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s))
| B_walkwb s t r b a o pin u :
    active s t -> cst (chunk_of s r) = Live -> Walk.in_chain s t r ->
    cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
    fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
    u <= Cap.cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) ->
    wd s a = WObj o pin -> cst (chunk_of s a) = Live -> Walk.in_chain s (cown (chunk_of s r)) a ->
    stepb s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                  ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s)).

Inductive reachableb : state -> Prop :=
| rb_init : reachableb s0
| rb_step s s' : reachableb s -> stepb s s' -> reachableb s'.

(** ** The invariant, with no premise on the scheduler *)

Lemma live_chunk_ok_b s a : Inv s -> cst (chunk_of s a) = Live -> chunk_ok s (chunk_of s a).
Proof. intros HI Hl. apply (i_chunk s HI). unfold chunk_of in Hl. rewrite Hl. discriminate. Qed.

(** Walk.v's [capwb_le_fork], for InvB.v's invariant (same proof). *)
Lemma capwb_le_fork_b s t r b :
  Inv s -> active s t -> cst (chunk_of s r) = Live -> Walk.in_chain s t r ->
  cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
  fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
  Cap.cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) <= fd s t (cown (chunk_of s b)).
Proof.
  intros HI Ht Hlr Hord Hlb Hne Hcon.
  pose proof (live_chunk_ok_b s r HI Hlr) as [Ar [Dr1 [Dr2 [Dr3 Dr4]]]].
  pose proof (live_chunk_ok_b s b HI Hlb) as Hokb.
  pose proof (D1_lca s t _ Hokb Hcon) as ED.
  set (Fb := fd s t (cown (chunk_of s b))) in *.
  unfold Cap.cap.
  destruct (Nat.le_gt_cases (cdep (chunk_of s r)) Fb) as [Hle|Hgt]; [lia|].
  assert (Hfirst : firstn (pred (cdep (chunk_of s r))) (clab (chunk_of s r))
                   = firstn (pred (cdep (chunk_of s r))) (path s t)).
  { destruct Hord as [E|E]; [rewrite <- E; exact Dr4|].
    rewrite Dr4.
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

(** The entry the code's walk makes, at depth [u]: possibly deeper than the object, which
    InvB.v's invariant allows. *)
Lemma inv_walk_entry_b s t a o pin u :
  Inv s -> active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  (t = cown (chunk_of s a) \/ Nat.min u (cdep (chunk_of s a)) <= fd s t (cown (chunk_of s a))) ->
  u <= cur s t ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s)).
Proof.
  intros HI Ht Hw Hl Hown Hcur. apply inv_pin_add; auto.
  unfold good; simpl. split; [exact Ht|]. split; [|split; [|split]].
  - exact Hown.
  - intros Hlt. exists (newpin pin u). split; [reflexivity|]. destruct pin; simpl; lia.
  - exact Hcur.
  - intros H; discriminate.
Qed.

Lemma walk_own_b s t r a u :
  Inv s -> cst (chunk_of s r) = Live -> cown (chunk_of s r) <> t ->
  fd s t (cown (chunk_of s r)) < cdep (chunk_of s r) ->
  u <= Cap.cap s t r (lca (path s t) (clab (chunk_of s r))) -> Walk.in_chain s (cown (chunk_of s r)) a ->
  t = cown (chunk_of s a) \/ Nat.min u (cdep (chunk_of s a)) <= fd s t (cown (chunk_of s a)).
Proof.
  intros HI Hlr Hne Hcon Hu Hch.
  pose proof (live_chunk_ok_b s r HI Hlr) as Hokr.
  assert (HuF : u <= fd s t (cown (chunk_of s r))).
  { rewrite (D1_lca s t _ Hokr Hcon) in Hu. unfold Cap.cap in Hu. lia. }
  destruct (Nat.eq_dec t (cown (chunk_of s a))) as [E|E]; [left; exact E | right].
  destruct Hch as [E'|E'].
  - rewrite E'. lia.
  - pose proof (Walk.fd_ultra s t (cown (chunk_of s r)) (cown (chunk_of s a))). lia.
Qed.

Lemma walkwb_own_b s t r b a u :
  Inv s -> active s t -> cst (chunk_of s r) = Live -> Walk.in_chain s t r ->
  cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
  fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
  u <= Cap.cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) ->
  Walk.in_chain s (cown (chunk_of s r)) a ->
  t = cown (chunk_of s a) \/ Nat.min u (cdep (chunk_of s a)) <= fd s t (cown (chunk_of s a)).
Proof.
  intros HI Ht Hlr Hord Hlb Hne Hcon Hu Hch.
  pose proof (capwb_le_fork_b s t r b HI Ht Hlr Hord Hlb Hne Hcon) as Hcap.
  assert (Hur : u <= cdep (chunk_of s r)) by (unfold Cap.cap in Hu; lia).
  destruct (Nat.eq_dec t (cown (chunk_of s a))) as [E|E]; [left; exact E | right].
  destruct Hord as [Er|Er]; destruct Hch as [E'|E'].
  - exfalso. apply E. rewrite E'. symmetry. exact Er.
  - rewrite Er in E'. lia.
  - rewrite E'. lia.
  - pose proof (Walk.fd_ultra s t (cown (chunk_of s r)) (cown (chunk_of s a))). lia.
Qed.

Theorem inv_stepb s s' : Inv s -> stepb s s' -> Inv s'.
Proof.
  intros HI Hs. destruct Hs as [s s' H Hg | s t a o pin b u L Ht Hw Hl Hord Hlb Hne Hcon Hu H1 H2
                                | s t r a o pin u Ht Hlr Hne Hcon Hu Hw Hl Hch
                                | s t r b a o pin u Ht Hlr Hord Hlb Hne Hcon Hu Hw Hl Hch].
  - destruct H.
    + apply inv_alloc; auto.
    + eapply inv_alloc_in; eauto.
    + eapply inv_fork_local; eauto.
    + eapply inv_fork_steal; eauto.
    + eapply inv_join_local; eauto.
    + eapply inv_join_steal; eauto.
    + eapply inv_wb; eauto.
    + eapply inv_pin; eauto.
    + eapply inv_ent1; eauto.
    + eapply inv_rekind; eauto; discriminate.
    + match goal with H : Cap.wb_none _ _ _ |- _ => destruct H end.
    + eapply inv_drop; eauto.
    + eapply inv_clear_move; eauto.
    + eapply inv_rekind; eauto; discriminate.
    + eapply inv_rekind; eauto; discriminate.
    + apply inv_take; auto.
    + eapply inv_grain_out; [exact HI | eassumption | eassumption | eassumption |].
      match goal with |- ?u < ?c =>
        destruct (Nat.lt_ge_cases u c) as [Hlt|Hge]; [exact Hlt|] end.
      exfalso. apply Hg. do 7 eexists.
      split; [eassumption|]. split; [eassumption|]. split; [reflexivity | exact Hge].
    + eapply inv_rekind; eauto; discriminate.
    + apply inv_collect; auto.
    + apply inv_free; auto.
  - subst u. eapply inv_wbe; eauto. apply Cap.cap_le_source.
  - apply inv_walk_entry_b; auto.
    + exact (walk_own_b s t r a u HI Hlr Hne Hcon Hu Hch).
    + unfold Cap.cap in Hu. lia.
  - apply inv_walk_entry_b; auto.
    + exact (walkwb_own_b s t r b a u HI Ht Hlr Hord Hlb Hne Hcon Hu Hch).
    + unfold Cap.cap in Hu. lia.
Qed.

Theorem inv_reachableb s : reachableb s -> Inv s.
Proof. intros Hr. induction Hr; [apply inv_init | eapply inv_stepb; eauto]. Qed.

(** The depth facts that replace [L <= dX] under change (b): a grain's output is strictly
    above its object, and an entry is no deeper than its thread. *)
Theorem depth_b s l e pin :
  reachableb s -> In (l, e) (ents s) -> cst (chunk_of s (ea e)) <> Dead ->
  wd s (ea e) = WObj (eo e) pin ->
  (lk l = KOut -> lL l < cdep (chunk_of s (ea e))) /\ lL l <= cur s (lt l).
Proof.
  intros Hr Hin Hd Hw. pose proof (inv_reachableb s Hr) as HI.
  destruct (i_ents s HI l e Hin) as [_ [_ [H|[[_ [a' [g Hf]]]|[pin' [Hw' Hg]]]]]].
  - contradiction.
  - rewrite Hw in Hf. discriminate.
  - destruct Hg as [_ [_ [_ [G4 G5]]]]. split; [exact G5 | exact G4].
Qed.

(** ** P2, lemma S and F, with no premise on the scheduler *)

Lemma P2_entry_invb s l e :
  Inv s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin /\
              (forall a2 p2, wd s a2 = WObj (eo e) p2 -> a2 = ea e).
Proof.
  intros HI Hin Hk Hd.
  destruct (i_ents s HI l e Hin) as [_ [_ [H|[[H _]|[pin [Hw _]]]]]]; [contradiction | contradiction |].
  exists pin. split; auto. intros a2 p2 H2. exact (i_uniq s HI a2 (ea e) (eo e) p2 pin H2 Hw).
Qed.

Theorem P2_entry_b s l e :
  reachableb s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin /\
              (forall a2 p2, wd s a2 = WObj (eo e) p2 -> a2 = ea e).
Proof. intros Hr. apply P2_entry_invb. exact (inv_reachableb s Hr). Qed.

(** Lemma S as change (b) gives it: at the object's depth or deeper (not "at its depth"). *)
Theorem lemma_S_b s T m cp up a l e :
  reachableb s -> collect_pre s T m cp up -> In a cp -> In (l, e) (ents s) -> ea e = a ->
  lk l = KCS \/
  (lk l = KList /\ lt l = T /\ cdep (chunk_of s a) <= lL l /\ walkedb T m l = true).
Proof.
  intros Hr Hpre Ha Hin Hea. pose proof (inv_reachableb s Hr) as HI.
  destruct (collect_entry_at_copy s T m cp up HI Hpre a l e Ha Hin Hea) as [H|[Hw [Ht HL]]]; auto.
  right. repeat split; auto.
  unfold walkedb in Hw. rewrite !andb_true_iff in Hw. destruct Hw as [[Hk _] _].
  apply kind_eqb_true; auto.
Qed.

Theorem P2_copySuspect_b s T m cp up fate l e a' g :
  reachableb s -> collect_pre s T m cp up -> In (l, e) (ents s) -> walkedb T m l = true ->
  cst (chunk_of s (ea e)) <> Dead -> cwd s (gc s) cp up (ea e) = WFwd a' g ->
  g = gc s /\ scope_test s T m (chunk_of s (ea e)) = true /\
  wd (collect_post s T m cp up fate) a' = WObj (eo e) None /\
  cst (chunk_of (collect_post s T m cp up fate) a') = Live /\
  cown (chunk_of (collect_post s T m cp up fate) a') = T /\
  (forall a2 p2, wd (collect_post s T m cp up fate) a2 = WObj (eo e) p2 -> a2 = a').
Proof.
  intros Hr Hpre Hin Hw Hd Hf. pose proof (inv_reachableb s Hr) as HI.
  destruct (collect_follow s T m cp up HI Hpre l e a' g Hin Hw Hd Hf) as [Hcp [Ea [Eg [Elt EL]]]].
  subst a' g.
  destruct (cp_copyable s T m cp up Hpre _ Hcp) as [Hl [Ho [Hm [Hc [o [pin [Hwo Hu]]]]]]].
  assert (Hlk : lk l <> KCS).
  { unfold walkedb in Hw. intro E. rewrite E in Hw. discriminate. }
  destruct (P2_entry_invb s l e HI Hin Hlk Hd) as [pin' [Hw' _]].
  rewrite Hwo in Hw'. injection Hw' as Eo Ep. subst o pin'.
  assert (Hw2 : wd (collect_post s T m cp up fate) (fresh s + ea e) = WObj (eo e) None).
  { cbn [wd collect_post]. rewrite (cwd_new s T m cp up) by auto. rewrite Hwo. reflexivity. }
  pose proof (inv_collect s T m cp up fate HI Hpre) as HI'.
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

Theorem out_not_copied_b s T m cp up l e :
  reachableb s -> collect_pre s T m cp up -> In (l, e) (ents s) -> lk l = KOut ->
  ~ In (ea e) cp.
Proof.
  intros Hr Hpre Hin Hk Hcp.
  destruct (lemma_S_b s T m cp up (ea e) l e Hr Hpre Hcp Hin eq_refl) as [H|[H _]];
    rewrite Hk in H; discriminate.
Qed.

(** ** Walk.v's failing runs are blocked *)

Theorem S_walk_blocked_b : ~ exists s T m cp up a l e,
  reachableb s /\ collect_pre s T m cp up /\ In a cp /\ In (l, e) (ents s) /\ ea e = a /\
  lk l = KOut.
Proof.
  intros (s & T & m & cp & up & a & l & e & Hr & Hpre & Ha & Hin & Hea & Hk). subst a.
  exact (out_not_copied_b s T m cp up l e Hr Hpre Hin Hk Ha).
Qed.

Theorem F1_walk_blocked_b : ~ exists s T m cp up l e a' g,
  reachableb s /\ collect_pre s T m cp up /\ In (l, e) (ents s) /\ walkedb T m l = true /\
  cst (chunk_of s (ea e)) = Retired /\ cwd s (gc s) cp up (ea e) = WFwd a' g /\ g <> gc s.
Proof.
  intros (s & T & m & cp & up & l & e & a' & g & Hr & Hpre & Hin & Hw & Hret & Hf & Hg).
  assert (Hd : cst (chunk_of s (ea e)) <> Dead) by (rewrite Hret; discriminate).
  destruct (P2_copySuspect_b s T m cp up (fun _ => Live) l e a' g Hr Hpre Hin Hw Hd Hf) as [E _].
  contradiction.
Qed.

Theorem P2_walk_blocked_b : ~ exists s l e a' g,
  reachableb s /\ In (l, e) (ents s) /\ lk l = KList /\
  cst (chunk_of s (ea e)) = Live /\ wd s (ea e) = WFwd a' g.
Proof.
  intros (s & l & e & a' & g & Hr & Hin & Hk & Hl & Hw).
  assert (Hd : cst (chunk_of s (ea e)) <> Dead) by (rewrite Hl; discriminate).
  assert (Hk' : lk l <> KCS) by (rewrite Hk; discriminate).
  destruct (P2_entry_b s l e Hr Hin Hk' Hd) as [pin [Hw' _]]. rewrite Hw in Hw'. discriminate.
Qed.

(** A step of the changed model is never one of the excluded grain steps (the other
    constructors add an entry, so the list of entries grows). *)
Lemma stepb_not_bad s s' : stepb s s' -> ~ grain_bad s s'.
Proof.
  intros Hs. destruct Hs as [s s' H Hg | s t a o pin b u L _ _ _ _ _ _ _ _ _ _
                            | s t r a o pin u _ _ _ _ _ _ _ _
                            | s t r b a o pin u _ _ _ _ _ _ _ _ _ _]; [exact Hg| | |];
    intros (l1 & l2 & t' & D' & e' & o' & ud' & He & _ & Hs' & _);
    apply (f_equal (fun z => length (ents z))) in Hs'; cbn [ents set_ents] in Hs';
    rewrite He in Hs'; cbn [length] in Hs'; rewrite !length_app in Hs'; cbn [length] in Hs'; lia.
Qed.

(** The step that broke Walk.v's run ([w9] to [w10]: X, at depth 1 and pinned at 1, has its
    entry from depth 2 moved to the output for depth 1) is not a step under the change. *)
Theorem walk_grain_blocked_b : grain_bad Walk.w9 Walk.w10 /\ ~ stepb Walk.w9 Walk.w10.
Proof.
  assert (Hb : grain_bad Walk.w9 Walk.w10).
  { exists [], [], 0, 2, (mkent 0 0), 0, 1.
    split; [b_cmp|]. split; [b_cmp|]. split; [reflexivity | b_lec]. }
  split; [exact Hb|]. intros Hs. exact (stepb_not_bad _ _ Hs Hb).
Qed.

(** ** What the change does not give: an entry deeper than its object, copied

    Walk.v's run up to the walk ([w6]: X at depth 1 pinned at 2, its entry in W's list at
    depth 2), then E joins: W, at depth 2, collects depths 1..2 and copies X, whose entry is
    at depth 2.  The collection walks that list, so P2 survives ([P2_copySuspect_b]), but
    [deep_not_copied] and the strong lemma S ("at the object's depth") are false.  In the
    code [copySuspect] keeps such an entry at depth 2 ([toSpaceHH(toDepth)]): it stays
    deeper than its object. *)

Definition y7 := join_post Walk.w6 (fun x => Nat.eqb 0 x || Nat.eqb 1 x) 0 [false] (S (length [false])).

Lemma ry7 : reachableb y7.
Proof.
  assert (H1 : reachableb Walk.w1).
  { eapply rb_step; [apply rb_init | apply B_step; [apply (SAlloc _ s0 0); b_act | b_ok]]. }
  assert (H2 : reachableb Walk.w2).
  { eapply rb_step; [exact H1 | apply B_step; [apply (SForkLocal _ Walk.w1 0 [] false); b_cmp | b_ok]]. }
  assert (H3 : reachableb Walk.w3).
  { eapply rb_step; [exact H2 | apply B_step; [apply (SForkSteal _ Walk.w2 0 1 [false]); b_cmp | b_ok]]. }
  assert (H4 : reachableb Walk.w4).
  { eapply rb_step; [exact H3 | apply B_step; [apply (SAlloc _ Walk.w3 1); b_act | b_ok]]. }
  assert (H5 : reachableb Walk.w5).
  { eapply rb_step; [exact H4|]. apply (B_walk Walk.w4 0 1 0 0 None 2).
    - b_act. - b_cmp. - vm_compute; discriminate. - b_ltc. - b_lec. - b_cmp. - b_cmp.
    - right. b_lec. }
  assert (H6 : reachableb Walk.w6).
  { eapply rb_step; [exact H5 | apply B_step; [apply (SEnt2 _ Walk.w5 [] [] 0 2 (mkent 0 0)); b_cmp | b_ok]]. }
  eapply rb_step; [exact H6 | apply B_step; [apply (SJoinSteal _ Walk.w6 0 1 [false]) | b_ok]];
    [b_cmp | b_cmp | b_no_out].
Qed.

Lemma y_only_thread_0 : forall x, x <> 0 -> thr y7 x = None.
Proof. intros [|[|x]] H; [contradiction | b_cmp | b_cmp]. Qed.

Lemma ypre7 : collect_pre y7 0 1 [0] [].
Proof.
  split; [b_act|]. split; [b_not_busy|]. split.
  - split; [lia|]. split; [b_lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply y_only_thread_0. exact Hx.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [b_cmp|]. split; [b_cmp|]. split; [b_lec|]. split; [b_lec|].
    exists 0, (Some 2). split; [b_cmp | cbn [unpinnable]; b_lec].
Qed.

Theorem deep_copied_b : exists s T m cp up l e,
  reachableb s /\ collect_pre s T m cp up /\ In (l, e) (ents s) /\ lk l = KList /\
  walkedb T m l = true /\ cdep (chunk_of s (ea e)) < lL l /\ In (ea e) cp.
Proof.
  exists y7, 0, 1, [0], [], (mkloc KList 0 2), (mkent 0 0).
  split; [exact ry7|]. split; [exact ypre7|]. split; [vm_compute; left; reflexivity|].
  split; [reflexivity|]. split; [b_cmp|]. split; [b_ltc | left; reflexivity].
Qed.
