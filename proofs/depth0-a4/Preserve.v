(** * The switches and the collection keep the invariant. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model Invariant.

Section Preserve.
Variable P : nat.
Hypothesis HP : 0 < P.
#[local] Abbreviation isQ := (isQ P).
#[local] Abbreviation Inv := (Inv P).

Ltac inv_same I :=
  first [ exact (i_run0 _ _ I) | exact (i_runp _ _ I) | exact (i_deque _ _ I)
        | exact (i_abandoned _ _ I) | exact (i_hH _ _ I) | exact (i_hQ _ _ I)
        | exact (i_cur0 _ _ I) | exact (i_rem _ _ I) | exact (i_pin _ _ I) ].

(** ** The switch: the hand-over, then the receiver becomes current *)

Lemma switch_to_heap s p t fr tr h :
  thr s t = Some tr -> th_heap tr = Some h -> switch_to s p t fr = set_cur s (upd (cur s) p t).
Proof. intros T Hh. unfold switch_to. rewrite T, Hh. reflexivity. Qed.

Lemma inv_cur_same s f : Inv s -> (forall p, f p = cur s p) -> Inv (set_cur s f).
Proof.
  intros I Hf. constructor; try inv_same I.
  - intros p Hp. simpl. rewrite Hf. exact (i_q _ _ I p Hp).
  - exact (i_inH _ _ I).
  - exact (i_edge _ _ I).
  - exact (i_thr_edge _ _ I).
  - exact (i_glob _ _ I).
  - exact (i_slot _ _ I).
  - simpl. rewrite Hf. exact (i_cur0 _ _ I).
  - simpl. rewrite Hf. exact (i_holder _ _ I).
  - intros t tr T N. simpl in N. rewrite Hf in N. exact (i_heapless _ _ I t tr T N).
  - exact (i_stack _ _ I).
  - exact (i_single _ _ I).
  - exact (i_pre _ _ I).
Qed.

(** The hand-over followed by the receiver becoming current keeps J1-J5. *)
Lemma inv_switch s t tt :
  Inv s -> thr s t = Some tt -> th_proto tt = false -> ~ isQ t ->
  Inv (set_cur (handover s (cur s 0) t) (upd (cur s) 0 t)).
Proof.
  intros I Tt Pt Qt.
  destruct (Nat.eq_dec t (cur s 0)) as [E|N].
  { rewrite <- E, handover_same. apply inv_cur_same; [exact I|].
    intro p. unfold upd. destruct (Nat.eqb_spec p 0); subst; congruence. }
  destruct (i_holder _ _ I) as (ta & c & Ta & Hh & Hd & Hc & Cc & Sc & Pa & Dk & Al & Su).
  destruct (handover_fields s (cur s 0) t) as (Fe & Fc & Fs & Fcu & Fsl & Fg & Fr & Fp & Fru & Fd & Fi & Fa & Fb & Fpi & Fhl & Fhd & Fga & Fgs).
  set (s1 := handover s (cur s 0) t) in *.
  assert (Thr : forall x, thr (set_cur s1 (upd (cur s) 0 t)) x = if Nat.eqb x (cur s 0) then Some (giveup ta)
                                      else if Nat.eqb x t then Some (take ta tt) else thr s x).
  { intro x. apply handover_thr; auto. }
  assert (Lv : forall x, live (set_cur s1 (upd (cur s) 0 t)) x <-> live s x) by (intro; apply handover_live).
  assert (Hf : forall x, hof (set_cur s1 (upd (cur s) 0 t)) x = hof s x) by (intro; apply handover_hof).
  assert (Obs : forall x c', objs s x = Some (mkObj c' KStack) -> objs (set_cur s1 (upd (cur s) 0 t)) x = Some (mkObj c' KStack)).
  { intros x c' E. unfold s1, handover. destruct (Nat.eqb (cur s 0) t); [exact E|].
    rewrite Ta. apply map_thr_objs_stack, map_thr_objs_stack, E. }
  assert (Q0 : ~ isQ (cur s 0)) by exact (i_cur0 _ _ I).
  assert (Cur : forall p, upd (cur s) 0 t p = if Nat.eqb p 0 then t else cur s p) by reflexivity.
  constructor; unfold set_cur;
    cbn [running deque abandoned hlive hdepth cur objs edge chk single globals slot rem pinned gAlloc gSurv].
  - rewrite Fru. exact (i_run0 _ _ I).
  - rewrite Fru. exact (i_runp _ _ I).
  - rewrite Fd. exact (i_deque _ _ I).
  - rewrite Fa. exact (i_abandoned _ _ I).
  - rewrite Fhl, Fhd. exact (i_hH _ _ I).
  - rewrite Fhl, Fhd. exact (i_hQ _ _ I).
  - intros p Hp. destruct (i_q _ _ I p Hp) as (Cp & (tq & Tq & Hq & Sq & Pq) & Hf1 & Hf2 & Ne).
    assert (qthread p <> cur s 0) by (intro E; apply Q0; rewrite <- E; now apply inv_qthread_isQ).
    assert (qthread p <> t) by (intro E; apply Qt; rewrite <- E; now apply inv_qthread_isQ).
    rewrite Cur, (proj2 (Nat.eqb_neq p 0) ltac:(lia)). split; [exact Cp|].
    split; [exists tq; rewrite Thr; destruct (Nat.eqb_spec (qthread p) (cur s 0)); [congruence|];
            destruct (Nat.eqb_spec (qthread p) t); [congruence|]; tauto|].
    rewrite !Hf, Fe. auto.
  - intros x Lx Qx. rewrite Hf. apply (i_inH _ _ I); [apply Lv|]; auto.
  - intros a b Eab La. rewrite Fe in Eab. apply Lv in La. destruct (i_edge _ _ I a b Eab La).
    split; [apply Lv|]; auto.
  - intros x tr Tx. rewrite Fe. rewrite Thr in Tx.
    destruct (Nat.eqb_spec x (cur s 0)).
    + subst x. injection Tx as <-. destruct (i_thr_edge _ _ I _ _ Ta) as [Et (ob & Ob & Kob)].
      split; [exact Et|]. destruct ob as [c' k]. simpl in Kob. subst k.
      exists (mkObj c' KStack). split; [apply Obs; auto|reflexivity].
    + destruct (Nat.eqb_spec x t).
      * subst x. injection Tx as <-. destruct (i_thr_edge _ _ I _ _ Tt) as [Et (ob & Ob & Kob)].
        split; [exact Et|]. destruct ob as [c' k]. simpl in Kob. subst k.
        exists (mkObj c' KStack). split; [apply Obs; auto|reflexivity].
      * destruct (i_thr_edge _ _ I _ _ Tx) as [Et (ob & Ob & Kob)].
        split; [exact Et|]. destruct ob as [c' k]. simpl in Kob. subst k.
        exists (mkObj c' KStack). split; [apply Obs; auto|reflexivity].
  - intros g Gg. rewrite Fg in Gg. destruct (i_glob _ _ I g Gg). split; [apply Lv|]; auto.
  - intros p n x Pp Sx. rewrite Fsl in Sx. destruct (i_slot _ _ I p n x Pp Sx). split; [apply Lv|]; auto.
  - rewrite Cur. simpl. exact Qt.
  - rewrite Cur. simpl. exists (take ta tt), c.
    rewrite Thr. destruct (Nat.eqb_spec t (cur s 0)); [congruence|]. rewrite Nat.eqb_refl.
    rewrite Fc, Fs, Fga, Fgs. unfold take; simpl. repeat split; auto.
  - intros x tr Tx Nx Qx. rewrite Cur in Nx. simpl in Nx.
    rewrite Thr in Tx. destruct (Nat.eqb_spec x (cur s 0)).
    + injection Tx as <-. unfold giveup. simpl. auto.
    + destruct (Nat.eqb_spec x t); [congruence|]. now apply (i_heapless _ _ I x).
  - rewrite Fr. exact (i_rem _ _ I).
  - rewrite Fp. exact (i_pin _ _ I).
  - intros x tr Tx Px. rewrite Fs. rewrite Thr in Tx.
    assert (Stk : forall y ty, thr s y = Some ty -> th_proto ty = false ->
                  exists ob, objs s1 (th_stack ty) = Some ob /\ single s (o_chunk ob) = true).
    { intros y ty Ty Py. destruct (i_stack _ _ I y ty Ty Py) as (ob & Ob & Sob).
      destruct (i_thr_edge _ _ I y ty Ty) as [_ (ob' & Ob' & Kob)]. rewrite Ob in Ob'. injection Ob' as <-.
      destruct ob as [c' k]. simpl in *. subst k. exists (mkObj c' KStack). split; [apply Obs; auto|exact Sob]. }
    destruct (Nat.eqb_spec x (cur s 0)).
    + injection Tx as <-. apply (Stk _ _ Ta). exact Pa.
    + destruct (Nat.eqb_spec x t).
      * injection Tx as <-. apply (Stk _ _ Tt). exact Pt.
      * apply (Stk _ _ Tx Px).
  - intros o1 o2 ob1 ob2 E1 E2 Ec S1. rewrite Fs in S1.
    destruct (handover_chunk s (cur s 0) t o1 ob1 E1) as (ob1' & E1' & C1 & _).
    destruct (handover_chunk s (cur s 0) t o2 ob2 E2) as (ob2' & E2' & C2 & _).
    apply (i_single _ _ I o1 o2 ob1' ob2'); auto; congruence.
  - intros x tr Tx. rewrite Thr in Tx.
    destruct (Nat.eqb_spec x (cur s 0)).
    + injection Tx as <-. exact (i_pre _ _ I _ _ Ta).
    + destruct (Nat.eqb_spec x t).
      * injection Tx as <-. exact (i_pre _ _ I _ _ Tt).
      * exact (i_pre _ _ I _ _ Tx).
Qed.

(** Before the boot, [GC_switchToThread] hands the heap over and the lazy-heap branch of
    switchToThread is not taken: the receiver has the heap by then. *)
Lemma handover_receiver_has_heap s t tt :
  Inv s -> thr s t = Some tt -> ~ isQ t ->
  exists tr', thr (handover s (cur s 0) t) t = Some tr' /\ th_heap tr' = Some H.
Proof.
  intros I Tt Qt.
  destruct (i_holder _ _ I) as (ta & c & Ta & Hh & _).
  destruct (Nat.eq_dec t (cur s 0)) as [E|N].
  - rewrite <- E, handover_same. exists tt. split; [auto|]. rewrite E in Tt. congruence.
  - exists (take ta tt). rewrite (handover_thr s (cur s 0) t ta tt t) by auto.
    destruct (Nat.eqb_spec t (cur s 0)); [congruence|]. rewrite Nat.eqb_refl. split; auto.
Qed.

Lemma gc_switch_before_boot s vb t tt fr :
  Inv s -> beforeBoot s -> view_ok s 0 vb -> thr s t = Some tt -> ~ isQ t ->
  gc_switch s 0 vb t fr = set_cur (handover s (cur s 0) t) (upd (cur s) 0 t).
Proof.
  intros I B V Tt Qt. unfold gc_switch.
  rewrite (proj2 (bb_view0 s vb V) B).
  destruct (handover_receiver_has_heap s t tt I Tt Qt) as (tr' & T' & H').
  rewrite (switch_to_heap _ 0 t fr tr' H T' H').
  destruct (handover_fields s (cur s 0) t) as (_ & _ & _ & Fcu & _). rewrite Fcu. reflexivity.
Qed.

Lemma sig_switch_before_boot s vb t tt fr :
  Inv s -> beforeBoot s -> view_ok s 0 vb -> thr s t = Some tt -> ~ isQ t ->
  sig_switch s 0 vb t fr = set_cur (handover s (cur s 0) t) (upd (cur s) 0 t).
Proof. exact (gc_switch_before_boot s vb t tt fr). Qed.

(** ** The collection of the root heap *)

Section Collect.
Variable s : St.
Hypothesis I : Inv s.
Variables (tr : Thr) (Lv : Oid -> bool) (Kc ts : Cid -> bool) (mv : Oid -> Cid) (tc : Cid) (n : nat).
Hypothesis Tr : thr s (cur s 0) = Some tr.
Hypothesis HLv : forall o, Lv o = true <-> creach P s H o.
Hypothesis HKc : forall c, Kc c = true <-> exists o ob, objs s o = Some ob /\ o_chunk ob = c /\ creach P s H o.
Hypothesis Hts : forall c, ts c = true -> chk s c = None.
Hypothesis Hmv : forall o, ts (mv o) = true.
Hypothesis Htc : ts tc = true.

Let s' := collect s 0 H Lv Kc ts mv tc n.

Lemma cr_facts o : creach P s H o -> live s o /\ ~ isQ o /\ hof s o = Some H.
Proof.
  induction 1 as [r Rr Hr | a b _ IH Eab Hb]; repeat split; eauto using hof_live;
    apply (inv_hofH_nonQ P s I); auto.
Qed.

Lemma cr_closed a b : creach P s H a -> edge s a b -> creach P s H b.
Proof.
  intros Ca Eab. destruct (cr_facts a Ca) as (La & Qa & _).
  destruct (i_edge _ _ I a b Eab La) as [Lb Qb].
  apply (cr_edge P s H a b Ca Eab). apply (i_inH _ _ I); auto.
Qed.

Lemma cr_root_nonQ r : root P s r -> ~ isQ r -> creach P s H r.
Proof.
  intros Rr Qr. apply (cr_root P s H r Rr). apply (i_inH _ _ I); [|exact Qr].
  destruct Rr as [G | [(p & m & Pp & Sl) | (p & Pp & Cp)]].
  - now apply (i_glob _ _ I).
  - now apply (i_slot _ _ I p m).
  - destruct (Nat.eq_dec p 0) as [->|Np].
    + rewrite <- Cp. exact (inv_cur0_live P s I).
    + exfalso. apply Qr. rewrite <- Cp. destruct (i_q _ _ I p ltac:(lia)) as (-> & _).
      apply (inv_qthread_isQ P). lia.
Qed.

Lemma inHb_iff c : inHb s H c = true <-> chk s c = Some H.
Proof.
  unfold inHb. destruct (chk s c) as [h|]; [|split; discriminate].
  rewrite Nat.eqb_eq. split; congruence.
Qed.

Lemma col_objs_Q o : isQ o -> objs s' o = objs s o.
Proof.
  intro Qo. destruct (inv_Q_hof P s I o Qo) as (p & Hp & Ho). unfold hof in Ho.
  unfold s', collect. simpl. destruct (objs s o) as [ob|] eqn:E; [|reflexivity].
  destruct (inHb s H (o_chunk ob)) eqn:B; [|reflexivity].
  apply inHb_iff in B. rewrite B in Ho. injection Ho as Ho. exfalso. apply (Q_neq_H p); [lia|auto].
Qed.

Lemma col_objs_None o : objs s o = None -> objs s' o = None.
Proof. intro E. unfold s', collect. simpl. rewrite E. reflexivity. Qed.

Lemma col_live o : live s' o <-> isQ o \/ creach P s H o.
Proof.
  destruct (isQ_dec P o) as [Qo|Qo].
  - unfold live. rewrite col_objs_Q by auto. split; [auto|]. intros _. apply (inv_Q_live P s I o Qo).
  - unfold live, s', collect. simpl. destruct (objs s o) as [ob|] eqn:E.
    + assert (B : inHb s H (o_chunk ob) = true).
      { apply inHb_iff. pose proof (i_inH _ _ I o ltac:(unfold live; congruence) Qo) as Hh.
        unfold hof in Hh. rewrite E in Hh. exact Hh. }
      rewrite B. destruct (Lv o) eqn:L.
      * split; [intros _; right; apply HLv; auto | discriminate].
      * split; [congruence|]. intros [Q'|C]; [contradiction|]. apply HLv in C. congruence.
    + split; [congruence|]. intros [Q'|C]; [contradiction|]. destruct (cr_facts o C) as (Lo & _). contradiction.
Qed.

Lemma col_chunk o ob' : objs s' o = Some ob' ->
  exists ob, objs s o = Some ob /\
    (o_chunk ob' = o_chunk ob \/ ts (o_chunk ob') = true) /\
    (single s (o_chunk ob) = true -> o_chunk ob' = o_chunk ob) /\
    (o_kind ob = KStack -> o_kind ob' = KStack) /\
    (o <> cur s 0 -> o_kind ob' = o_kind ob).
Proof.
  unfold s', collect. simpl. destruct (objs s o) as [ob|] eqn:E; [|discriminate].
  intro E'. exists ob. split; [reflexivity|].
  destruct (inHb s H (o_chunk ob)).
  - destruct (Lv o); [|discriminate]. inversion E'; subst ob'. simpl.
    destruct (single s (o_chunk ob)) eqn:Sg; destruct (Nat.eqb_spec o (cur s 0)); simpl;
      repeat split; auto; try discriminate; try congruence; try (right; apply Hmv);
      intros K; rewrite K; reflexivity.
  - inversion E'; subst ob'. repeat split; auto.
Qed.

Lemma col_thr_other o : o <> cur s 0 -> live s' o -> thr s' o = thr s o.
Proof.
  intros N L. destruct (objs s' o) as [ob'|] eqn:E'; [|exfalso; apply L; exact E'].
  destruct (col_chunk o ob' E') as (ob & E & _ & _ & _ & K).
  unfold thr. rewrite E, E'. destruct ob' as [c' k'], ob as [c k]. simpl in K. rewrite (K N). reflexivity.
Qed.

Definition col_cur_thr : Thr :=
  mkThr (th_heap tr) (Some tc) (th_depth tr) (th_stack tr) 0 n (th_dck tr) (th_proto tr) (th_pre tr).

Lemma col_thr_cur : thr s' (cur s 0) = Some col_cur_thr.
Proof.
  destruct (thr_objs s _ _ Tr) as (c & E).
  assert (C : creach P s H (cur s 0)).
  { apply cr_root_nonQ; [right; right; exists 0; split; [lia|reflexivity] | exact (i_cur0 _ _ I)]. }
  assert (B : inHb s H c = true).
  { apply inHb_iff. pose proof (i_inH _ _ I (cur s 0) (inv_cur0_live P s I) (i_cur0 _ _ I)) as Hh.
    unfold hof in Hh. rewrite E in Hh. exact Hh. }
  unfold thr, s', collect. simpl. rewrite E. simpl. rewrite B. rewrite (proj2 (HLv _) C).
  rewrite Nat.eqb_refl. destruct (single s c); reflexivity.
Qed.

Lemma col_thr_some o t' : thr s' o = Some t' ->
  exists t0, thr s o = Some t0 /\ th_stack t' = th_stack t0 /\ th_proto t' = th_proto t0 /\
             th_pre t' = th_pre t0 /\ (o <> cur s 0 -> t' = t0).
Proof.
  intro T'. destruct (Nat.eq_dec o (cur s 0)) as [->|N].
  - rewrite col_thr_cur in T'. injection T' as <-. exists tr. unfold col_cur_thr. simpl.
    repeat split; auto. intro; congruence.
  - rewrite col_thr_other in T' by (auto; eapply thr_live; eauto). exists t'. repeat split; auto.
Qed.

Lemma col_hof o : live s' o -> hof s' o = hof s o.
Proof.
  intro L. destruct (objs s' o) as [ob'|] eqn:E'; [|exfalso; apply L; exact E'].
  destruct (col_chunk o ob' E') as (ob & E & Cs & Ss & _).
  unfold hof. rewrite E, E'. unfold s', collect at 1. simpl.
  assert (Lo : live s o) by (unfold live; congruence).
  destruct (isQ_dec P o) as [Qo|Qo].
  - rewrite col_objs_Q in E' by auto. rewrite E in E'. injection E' as <-.
    pose proof (inv_chunk_live P s o ob I E) as Cn.
    destruct (ts (o_chunk ob)) eqn:T; [exfalso; apply Cn; apply Hts; auto|].
    destruct (inv_Q_hof P s I o Qo) as (p & Hp & Ho). unfold hof in Ho. rewrite E in Ho.
    destruct (inHb s H (o_chunk ob)) eqn:B; [|reflexivity].
    apply inHb_iff in B. rewrite B in Ho. injection Ho as Ho. exfalso. apply (Q_neq_H p); [lia|auto].
  - assert (Ho : chk s (o_chunk ob) = Some H).
    { pose proof (i_inH _ _ I o Lo Qo) as Hh. unfold hof in Hh. rewrite E in Hh. exact Hh. }
    rewrite Ho. assert (C : creach P s H o) by (apply col_live in L as [Q'|C]; [contradiction|exact C]).
    destruct Cs as [Ce | Ct].
    + rewrite Ce. destruct (ts (o_chunk ob)) eqn:T; [reflexivity|].
      rewrite (proj2 (inHb_iff _) Ho).
      destruct (single s (o_chunk ob)) eqn:Sg.
      * simpl. rewrite (proj2 (HKc (o_chunk ob))) by (exists o, ob; auto). reflexivity.
      * (* a copied object is in a to-space chunk *)
        exfalso. unfold s', collect in E'. simpl in E'. rewrite E in E'.
        rewrite (proj2 (inHb_iff _) Ho) in E'. rewrite (proj2 (HLv o) C) in E'. rewrite Sg in E'.
        injection E' as <-. simpl in Ce. rewrite <- Ce in T. rewrite Hmv in T. discriminate.
    + rewrite Ct. reflexivity.
Qed.

Lemma inv_collect : Inv s'.
Proof.
  assert (Q0 : ~ isQ (cur s 0)) by exact (i_cur0 _ _ I).
  assert (Lstack : forall t t0, thr s t = Some t0 -> live s' t -> live s' (th_stack t0)).
  { intros t t0 T Lt. destruct (inv_stack_of P s t t0 I T) as (Ls & _ & Qs & Es).
    apply col_live. apply col_live in Lt as [Qt|Ct].
    - left. apply (inv_Q_edge P s I t); auto.
    - right. apply (cr_closed t); auto. }
  constructor; try inv_same I.
  - intros p Hp. destruct (i_q _ _ I p Hp) as (Cp & (tq & Tq & Hq & Sq & Pq) & Hf1 & Hf2 & Ne).
    assert (L1 : live s' (qthread p)) by (apply col_live; left; apply inv_qthread_isQ; auto).
    assert (L2 : live s' (qstack p)) by (apply col_live; left; apply inv_qstack_isQ; auto).
    assert (qthread p <> cur s 0) by (intro E; apply Q0; rewrite <- E; now apply inv_qthread_isQ).
    split; [exact Cp|]. split.
    + exists tq. rewrite col_thr_other by auto. tauto.
    + rewrite !col_hof by auto. split; [auto|]. split; [auto|].
      intros b [Eb _]. exact (Ne b Eb).
  - intros x Lx Qx. rewrite col_hof by auto. apply col_live in Lx as [Q'|C]; [contradiction|].
    apply cr_facts; auto.
  - intros a b [Eab La'] La. assert (La0 : live s a) by (apply col_live in La as [Qa|Ca]; [apply (inv_Q_live P s I); auto | apply cr_facts; auto]).
    destruct (i_edge _ _ I a b Eab La0) as [Lb Qb]. split; [|exact Qb].
    apply col_live. apply col_live in La as [Qa|Ca].
    + left. apply (inv_Q_edge P s I a); auto.
    + right. apply (cr_closed a); auto.
  - intros x t' Tx. destruct (col_thr_some x t' Tx) as (t0 & T0 & Hs & Hpr & Hpe & _).
    assert (Lx : live s' x) by (eapply thr_live; eauto).
    destruct (i_thr_edge _ _ I x t0 T0) as [Et (ob & Ob & Kob)]. split.
    + intro b. rewrite Hs. split; [intros [E _]; apply Et; exact E | intro E; split; [apply Et; exact E | exact Lx]].
    + rewrite Hs. pose proof (Lstack x t0 T0 Lx) as Ls.
      destruct (objs s' (th_stack t0)) as [ob'|] eqn:E'; [|exfalso; apply Ls; exact E'].
      destruct (col_chunk _ ob' E') as (ob0 & E0 & _ & _ & Kk & _). rewrite Ob in E0. injection E0 as <-.
      exists ob'. split; [reflexivity|]. apply Kk. exact Kob.
  - intros g Gg. destruct (i_glob _ _ I g Gg) as [_ Qg]. split; [|exact Qg].
    apply col_live. right. apply cr_root_nonQ; [left; exact Gg | exact Qg].
  - intros p m x Pp Sx. destruct (i_slot _ _ I p m x Pp Sx) as [_ Qx]. split; [|exact Qx].
    apply col_live. right. apply cr_root_nonQ; [right; left; exists p, m; auto | exact Qx].
  - destruct (i_holder _ _ I) as (tr0 & c & T0 & Hh & Hd & Hc & Cc & Sc & Pr & Dk & Al & Su).
    rewrite Tr in T0. injection T0 as <-.
    exists col_cur_thr, tc. split; [exact col_thr_cur|]. unfold col_cur_thr. simpl.
    rewrite Htc. repeat split; auto.
  - intros x t' Tx Nx Qx. destruct (col_thr_some x t' Tx) as (t0 & T0 & _ & _ & _ & Eq).
    rewrite (Eq Nx). exact (i_heapless _ _ I x t0 T0 Nx Qx).
  - intros x t' Tx Px. destruct (col_thr_some x t' Tx) as (t0 & T0 & Hs & Hpr & _ & _).
    rewrite Hpr in Px. destruct (i_stack _ _ I x t0 T0 Px) as (ob & Ob & Sob).
    assert (Lx : live s' x) by (eapply thr_live; eauto).
    pose proof (Lstack x t0 T0 Lx) as Ls. rewrite Hs.
    destruct (objs s' (th_stack t0)) as [ob'|] eqn:E'; [|exfalso; apply Ls; exact E'].
    destruct (col_chunk _ ob' E') as (ob0 & E0 & _ & Same & _ & _). rewrite Ob in E0. injection E0 as <-.
    exists ob'. split; [reflexivity|]. rewrite (Same Sob). simpl.
    destruct (ts (o_chunk ob)) eqn:T; [|exact Sob].
    exfalso. apply (inv_chunk_live P s _ ob I Ob). apply Hts; auto.
  - intros o1 o2 ob1 ob2 E1 E2 Ec S1. simpl in S1.
    destruct (ts (o_chunk ob1)) eqn:T1; [discriminate|].
    destruct (col_chunk o1 ob1 E1) as (ob1' & E1' & [C1|C1] & _); [|congruence].
    destruct (col_chunk o2 ob2 E2) as (ob2' & E2' & [C2|C2] & _); [|congruence].
    apply (i_single _ _ I o1 o2 ob1' ob2' E1' E2'); congruence.
  - intros x t' Tx. destruct (col_thr_some x t' Tx) as (t0 & T0 & _ & _ & Hpe & _).
    rewrite Hpe. exact (i_pre _ _ I x t0 T0).
Qed.

(** The root set is complete (section 4.1): nothing reachable from the roots, through any
    pointer, is freed; and nothing is left pointing to a freed object (the [i_edge] part of
    [inv_collect]). *)
Lemma collect_keeps_reachable o : reachFrom s (root P s) o -> live s' o.
Proof.
  induction 1 as [r Rr | a b _ IH Eab].
  - apply col_live. destruct (isQ_dec P r) as [Qr|Qr]; [left; exact Qr|].
    right. apply cr_root_nonQ; auto.
  - apply col_live in IH. apply col_live. destruct IH as [Qa|Ca].
    + left. apply (inv_Q_edge P s I a); auto.
    + right. apply (cr_closed a); auto.
Qed.

(** What it frees is exactly the objects of H that are not reachable. *)
Lemma collect_frees o : live s o -> ~ live s' o -> ~ isQ o /\ ~ reachFrom s (root P s) o.
Proof.
  intros L L'. split.
  - intro Qo. apply L'. apply col_live. left. exact Qo.
  - intro R. apply L'. apply collect_keeps_reachable. exact R.
Qed.

End Collect.

End Preserve.
