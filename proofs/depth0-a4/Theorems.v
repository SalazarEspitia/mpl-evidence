(** * The theorems: S1 (J1-J5), S2, S3, S4, S5, S6 of the written proof. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model Invariant Preserve.

Section Theorems.
Variable P : nat.
Hypothesis HP : 0 < P.
#[local] Abbreviation isQ := (isQ P).
#[local] Abbreviation Inv := (Inv P).
#[local] Abbreviation step := (step P).
#[local] Abbreviation reachable := (reachable P).

(** ** The start *)

Lemma inv_init s : init P s -> Inv s.
Proof.
  intros ((c0 & c1 & O0 & O1 & C0 & S0' & C1 & S1') & Hq & Hdyn & E0 & Ee & Hg & Cu0 & Sl & Ru &
          Dq & Is & Ab & Bs & Pi & Rm & Pn & HlH & HdH & Ga & Gs).
  assert (T0n : ~ isQ T0) by apply T0_nonQ.
  assert (S0n : ~ isQ S0) by apply S0_nonQ.
  (* every live object is one of: T0, S0, a Q_p thread or stack, an ordinary object of H *)
  assert (Cls : forall o ob, objs s o = Some ob ->
            (o = T0 /\ ob = mkObj c0 (KThread (mkThr (Some H) (Some c0) (Some 0) S0 0 0 true false true))) \/
            (o = S0 /\ ob = mkObj c1 KStack) \/
            (exists p cq, 1 <= p < P /\ o = qthread p /\
                ob = mkObj cq (KThread (mkThr (Some (Q p)) (Some cq) (Some 0) (qstack p) 0 0 false false true)) /\
                chk s cq = Some (Q p) /\ single s cq = false) \/
            (exists p cqs, 1 <= p < P /\ o = qstack p /\ ob = mkObj cqs KStack /\
                chk s cqs = Some (Q p) /\ single s cqs = true) \/
            (~ isQ o /\ o <> T0 /\ o <> S0 /\ o_kind ob = KNormal /\ chk s (o_chunk ob) = Some H /\
             single s (o_chunk ob) = false)).
  { intros o ob E. destruct (Nat.eq_dec o T0) as [->|N0]; [left; split; congruence|].
    destruct (Nat.eq_dec o S0) as [->|N1]; [right; left; split; congruence|].
    destruct (isQ_dec P o) as [(p & Hp & [-> | ->]) | Qo].
    - destruct (Hq p Hp) as (cq & cqs & Oq & Os & Cq & Sq & Cqs & Sqs & _).
      right; right; left. exists p, cq. split; [exact Hp|]. split; [reflexivity|]. split; [congruence|]. auto.
    - destruct (Hq p Hp) as (cq & cqs & Oq & Os & Cq & Sq & Cqs & Sqs & _).
      right; right; right; left. exists p, cqs. split; [exact Hp|]. split; [reflexivity|]. split; [congruence|]. auto.
    - right; right; right; right. destruct (Hdyn o ob E N0 N1 Qo) as (K & C & S). exact (conj Qo (conj N0 (conj N1 (conj K (conj C S))))). }
  assert (LQ : forall p, 1 <= p < P -> live s (qthread p) /\ live s (qstack p)).
  { intros p Hp. destruct (Hq p Hp) as (cq & cqs & Oq & Os & _). unfold live. split; congruence. }
  assert (LT0 : live s T0) by (unfold live; congruence).
  assert (LS0 : live s S0) by (unfold live; congruence).
  assert (Thr : forall t tr, thr s t = Some tr ->
            (t = T0 /\ tr = mkThr (Some H) (Some c0) (Some 0) S0 0 0 true false true) \/
            (exists p, 1 <= p < P /\ t = qthread p /\
               exists cq, tr = mkThr (Some (Q p)) (Some cq) (Some 0) (qstack p) 0 0 false false true /\
                          objs s (qthread p) = Some (mkObj cq (KThread tr)))).
  { intros t tr T. destruct (thr_objs s t tr T) as (c & E).
    destruct (Cls t _ E) as [[-> Eq] | [[-> Eq] | [(p & cq & Hp & -> & Eq & _) | [(p & cqs & Hp & -> & Eq & _) | (_ & _ & _ & K & _)]]]];
      try (injection Eq; intros; subst; discriminate).
    - left. split; [auto|]. injection Eq. intros; subst. auto.
    - right. exists p. split; [auto|]. split; [auto|]. exists cq. injection Eq. intros; subst. auto.
    - simpl in K. discriminate. }
  constructor.
  - rewrite Ru. reflexivity.
  - intros p Np. rewrite Ru. apply Nat.eqb_neq. exact Np.
  - exact Dq.
  - intros p hh. rewrite Ab. discriminate.
  - split; auto.
  - intros p Hp. destruct (Hq p Hp) as (_ & _ & _ & _ & _ & _ & _ & _ & _ & Hl & Hd & _). auto.
  - intros p Hp. destruct (Hq p Hp) as (cq & cqs & Oq & Os & Cq & Sq & Cqs & Sqs & Cp & _ & _ & Eq & Ns).
    split; [exact Cp|]. split.
    + eexists. split; [apply (objs_thr s _ cq); exact Oq|]. simpl. auto.
    + unfold hof. rewrite Oq, Os. simpl. auto.
  - intros o Lo Qo. unfold live in Lo. destruct (objs s o) as [ob|] eqn:E; [|congruence].
    unfold hof. rewrite E.
    destruct (Cls o ob E) as [[-> ->] | [[-> ->] | [(p & cq & Hp & -> & _) | [(p & cqs & Hp & -> & _) | (_ & _ & _ & _ & C & _)]]]];
      simpl; auto; exfalso; apply Qo; [apply (inv_qthread_isQ P)|apply (inv_qstack_isQ P)]; lia.
  - intros a b Eab La. destruct (isQ_dec P a) as [(p & Hp & [-> | ->]) | Qa].
    + destruct (Hq p Hp) as (_ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & Eq & _).
      apply Eq in Eab. subst. split; [apply LQ; auto | intros _; apply (inv_qthread_isQ P); lia].
    + destruct (Hq p Hp) as (_ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & _ & Ns).
      exfalso. exact (Ns b Eab).
    + destruct (Ee a b Eab La Qa). split; [auto | intro; contradiction].
  - intros t tr T. destruct (Thr t tr T) as [[-> ->] | (p & Hp & -> & cq & -> & Oq)].
    + simpl. split; [exact E0|]. exists (mkObj c1 KStack). auto.
    + simpl. destruct (Hq p Hp) as (_ & cqs & _ & Os & _ & _ & _ & _ & _ & _ & _ & Eq & _).
      split; [exact Eq|]. exists (mkObj cqs KStack). auto.
  - exact Hg.
  - intros p n o _ So. rewrite Sl in So. discriminate.
  - rewrite Cu0. exact T0n.
  - rewrite Cu0. exists (mkThr (Some H) (Some c0) (Some 0) S0 0 0 true false true), c0.
    rewrite (objs_thr s T0 c0 _ O0). simpl. rewrite Ga, Gs. repeat split; auto.
  - intros t tr T Nt Qt. rewrite Cu0 in Nt. destruct (Thr t tr T) as [[-> _] | (p & Hp & -> & _)].
    + congruence.
    + exfalso. apply Qt. apply (inv_qthread_isQ P). lia.
  - exact Rm.
  - exact Pn.
  - intros t tr T Pt. destruct (Thr t tr T) as [[-> ->] | (p & Hp & -> & cq & -> & Oq)].
    + exists (mkObj c1 KStack). simpl. auto.
    + destruct (Hq p Hp) as (_ & cqs & _ & Os & _ & _ & _ & Sqs & _). exists (mkObj cqs KStack). simpl. auto.
  - intros o1 o2 ob1 ob2 E1 E2 Ec Sg.
    assert (Single : forall o ob, objs s o = Some ob -> single s (o_chunk ob) = true ->
              (o = S0 /\ o_chunk ob = c1) \/ (exists p, 1 <= p < P /\ o = qstack p /\ chk s (o_chunk ob) = Some (Q p))).
    { intros o ob E Sgo.
      destruct (Cls o ob E) as [[-> ->] | [[-> ->] | [(p & cq & _ & -> & -> & _ & Sq) | [(p & cqs & Hp & -> & -> & Cq & _) | (_ & _ & _ & _ & _ & Sq)]]]];
        simpl in *; try congruence.
      - left. auto.
      - right. exists p. auto. }
    rewrite Ec in Sg.
    destruct (Single o1 ob1 E1 ltac:(rewrite Ec; exact Sg)) as [(-> & C1') | (p1 & Hp1 & -> & Cq1)];
    destruct (Single o2 ob2 E2 Sg) as [(-> & C2') | (p2 & Hp2 & -> & Cq2)]; auto.
    + exfalso. rewrite <- Ec, C1' in Cq2. rewrite C1 in Cq2. injection Cq2 as Cq2. apply (Q_neq_H p2); [lia|auto].
    + exfalso. rewrite Ec, C2' in Cq1. rewrite C1 in Cq1. injection Cq1 as Cq1. apply (Q_neq_H p1); [lia|auto].
    + rewrite Ec, Cq2 in Cq1. injection Cq1 as Cq1. unfold Q in Cq1. subst. reflexivity.
  - intros t tr T. destruct (Thr t tr T) as [[-> ->] | (p & Hp & -> & cq & -> & Oq)]; reflexivity.
Qed.

(** ** The boot flags and the processors that run *)

Definition F (s : St) := (bootStarted s, procInit s, running s).

Lemma F_handover s a b : F (handover s a b) = F s.
Proof.
  unfold handover. destruct (Nat.eqb a b); [reflexivity|]. destruct (thr s a); reflexivity.
Qed.

Lemma F_switch_to s p t fr : F (switch_to s p t fr) = F s.
Proof.
  unfold switch_to. destruct (thr s t) as [tr|] eqn:T; [|reflexivity].
  destruct (th_heap tr); [reflexivity|]. unfold lazy_heap. rewrite T. reflexivity.
Qed.

Lemma F_gc_switch s p vb t fr : F (gc_switch s p vb t fr) = F s.
Proof.
  unfold gc_switch. rewrite F_switch_to. destruct (bb_view s vb); [apply F_handover|reflexivity].
Qed.

Lemma F_sig_switch s p vb t fr : F (sig_switch s p vb t fr) = F s.
Proof. apply F_gc_switch. Qed.

Lemma step_F l s s' :
  step l s s' -> l <> LSetDepth -> l <> LParallelInit -> l <> LProcStart -> l <> LAfterBoot ->
  F s' = F s.
Proof.
  intros St N1 N2 N3 N4. destruct St; try congruence;
    try (rewrite F_gc_switch; reflexivity); try (rewrite F_sig_switch; reflexivity);
    repeat match goal with
           | |- context [if ?b then _ else _] => destruct b
           | |- context [match ?x with _ => _ end] => destruct x
           end; reflexivity.
Qed.

Lemma step_mono l s s' : step l s s' ->
  (bootStarted s = true -> bootStarted s' = true) /\ (procInit s = true -> procInit s' = true) /\
  (forall p, running s p = true -> running s' p = true).
Proof.
  intro St.
  assert (Gen : F s' = F s -> (bootStarted s = true -> bootStarted s' = true) /\
                (procInit s = true -> procInit s' = true) /\ (forall p, running s p = true -> running s' p = true)).
  { unfold F. intro E. injection E as E1 E2 E3. rewrite E1, E2, E3. auto. }
  destruct l; try (apply Gen; apply (step_F _ _ _ St); discriminate).
  - inversion St; subst. cbn zeta.
    destruct (bb_view s vb && Nat.ltb 0 d && match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end);
      simpl; auto.
  - inversion St; subst. destruct (procInit s) eqn:E; simpl; auto.
  - inversion St; subst. simpl. split; [auto|]. split; [auto|].
    intros q R. unfold upd. destruct (Nat.eqb q p); auto.
  - inversion St; subst. auto.
Qed.

(** S5: "before the boot" is a prefix of every run: no step turns it back on. *)
Theorem beforeBoot_prefix l s s' : step l s s' -> beforeBoot s' -> beforeBoot s.
Proof.
  intros St [B1 B2]. destruct (step_mono l s s' St) as (M1 & M2 & _). split.
  - destruct (bootStarted s) eqn:E; [rewrite M1 in B1; auto|reflexivity].
  - destruct (procInit s) eqn:E; [rewrite M2 in B2; auto|reflexivity].
Qed.

(** A1 as the model has it: processor 0 always runs; any other processor runs only once
    Parallel_init has made Proc_isInitialized true. *)
Theorem reachable_running s : reachable s ->
  running s 0 = true /\ (forall p, p <> 0 -> running s p = true -> procInit s = true).
Proof.
  induction 1 as [s Init | s l s' R IH St].
  - destruct Init as (_ & _ & _ & _ & _ & _ & _ & _ & Ru & _). rewrite !Ru. split; [reflexivity|].
    intros p Np E. rewrite Ru in E. apply Nat.eqb_eq in E. contradiction.
  - destruct IH as [R0 Rp]. destruct (step_mono l s s' St) as (M1 & M2 & M3).
    assert (Gen : F s' = F s -> running s' 0 = true /\ (forall p, p <> 0 -> running s' p = true -> procInit s' = true)).
    { unfold F. intro E. injection E as E1 E2 E3. rewrite E2, E3. auto. }
    destruct l; try (apply Gen; apply (step_F _ _ _ St); discriminate).
    + inversion St; subst. cbn zeta.
      destruct (bb_view s vb && Nat.ltb 0 d && match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end);
        simpl; auto.
    + inversion St; subst. destruct (procInit s) eqn:E; simpl; auto.
    + inversion St; subst. simpl. split; [rewrite upd_neq by lia; exact R0|].
      intros q Nq Rq. auto.
    + inversion St; subst. auto.
Qed.

(** S5: a processor other than 0 that runs evaluates "before the boot" as false, whatever its
    load of bootStarted returns. *)
Theorem others_never_before_boot s p vb :
  reachable s -> p <> 0 -> running s p = true -> bb_view s vb = false.
Proof.
  intros R Np Rp. destruct (reachable_running s R) as [_ Rq].
  unfold bb_view. rewrite (Rq p Np Rp). destruct vb; reflexivity.
Qed.

(** The test of processor [p] that runs is the global "before the boot". *)
Lemma bb_view_running s p vb :
  reachable s -> running s p = true -> view_ok s p vb -> (bb_view s vb = true <-> beforeBoot s).
Proof.
  intros R Rp V. destruct (Nat.eq_dec p 0) as [->|Np].
  - apply bb_view0. exact V.
  - rewrite (others_never_before_boot s p vb R Np Rp).
    destruct (reachable_running s R) as [_ Rq]. pose proof (Rq p Np Rp) as Pi.
    unfold beforeBoot. rewrite Pi. split; [discriminate|intros [_ X]; discriminate].
Qed.

(** ** Every step keeps the invariant before the boot *)

Lemma nol_r s o c k E x : x = o \/ live s x -> live (new_obj s o c k E) x.
Proof. intro X. pose proof (new_obj_live P s o c k E x) as L. tauto. Qed.

Section Steps.
Variable s : St.
Hypothesis I : Inv s.
Hypothesis B : beforeBoot s.

Lemma p0 p : running s p = true -> p = 0.
Proof. intro R. exact (inv_p0 P s I p B R). Qed.

Lemma holder tr : thr s (cur s 0) = Some tr -> holder_ok s (gAlloc s) (gSurv s) tr.
Proof.
  intro T. destruct (inv_holder_ok P s I) as (tr' & T' & Ho). rewrite T in T'. injection T' as <-. exact Ho.
Qed.

Lemma mr o : mreach s 0 o -> live s o /\ ~ isQ o.
Proof. exact (inv_mreach0 P s I o). Qed.

Lemma no_obj_in_fresh_chunk c : chk s c = None -> forall x ob, objs s x = Some ob -> o_chunk ob <> c.
Proof. intros Cn x ob E Ec. apply (inv_chunk_live P s x ob I E). congruence. Qed.

Lemma stack_facts tr : thr s (cur s 0) = Some tr ->
  live s (th_stack tr) /\ thr s (th_stack tr) = None /\ ~ isQ (th_stack tr).
Proof.
  intro T. destruct (inv_stack_of P s _ tr I T) as (Ls & Ts & Qs & _).
  split; [exact Ls|]. split; [exact Ts|]. apply Qs. exact (i_cur0 _ _ I).
Qed.

Lemma st_alloc p o n E tr c :
  running s p = true -> thr s (cur s p) = Some tr -> th_chunk tr = Some c -> single s c = false ->
  objs s o = None -> (forall b, E b -> mreach s p b) ->
  Inv (count (add_edge (new_obj s o c KNormal E) (th_stack tr) o) p n).
Proof.
  intros R T Ch Sc Fo HE. pose proof (p0 p R); subst p.
  destruct (holder tr T) as (Hh & Hd & (c' & Hc & Cc & Sc') & _). rewrite Ch in Hc. injection Hc as <-.
  destruct (stack_facts tr T) as (Ls & Ts & Qs).
  assert (Qo := inv_fresh_nonQ P s I o Fo).
  assert (Nso : th_stack tr <> o) by (intro E'; rewrite E' in Ls; contradiction).
  apply inv_count. apply inv_add_edge.
  - apply inv_new_obj; auto. intro X; congruence. intros b Eb. apply mr. auto.
  - apply nol_r. right. exact Ls.
  - exact Qs.
  - rewrite new_obj_thr. destruct (Nat.eqb_spec (th_stack tr) o); [contradiction|exact Ts].
  - apply nol_r. left. reflexivity.
  - exact Qo.
Qed.

Lemma st_extend p c' n h'' tr h d :
  running s p = true -> thr s (cur s p) = Some tr -> th_heap tr = Some h -> th_depth tr = Some d ->
  chk s c' = None ->
  Inv (if Nat.ltb (hdepth s h) d then
         count (map_thr (new_chunk (new_heap s h'' d) c' h'' false) (cur s p) (with_heap_chunk h'' c')) p n
       else count (map_thr (new_chunk s c' h false) (cur s p) (with_chunk c')) p n).
Proof.
  intros R T Hh' Hd' Cn. pose proof (p0 p R); subst p.
  destruct (holder tr T) as (Hh & Hd & _). rewrite Hh in Hh'. injection Hh' as <-.
  rewrite Hd in Hd'. injection Hd' as <-. rewrite (proj2 (i_hH _ _ I)). simpl.
  apply inv_count. apply (inv_with_chunk P (new_chunk s c' H false) c').
  - apply inv_new_chunk; auto.
  - simpl. apply upd_eq.
  - simpl. apply upd_eq.
Qed.

Lemma st_alloclarge p o c' n E tr h :
  running s p = true -> thr s (cur s p) = Some tr -> th_heap tr = Some h ->
  chk s c' = None -> objs s o = None -> (forall b, E b -> mreach s p b) ->
  Inv (count (add_edge (new_obj (new_chunk s c' h true) o c' KNormal E) (th_stack tr) o) p n).
Proof.
  intros R T Hh' Cn Fo HE. pose proof (p0 p R); subst p.
  destruct (holder tr T) as (Hh & _). rewrite Hh in Hh'. injection Hh' as <-.
  destruct (stack_facts tr T) as (Ls & Ts & Qs).
  assert (Qo := inv_fresh_nonQ P s I o Fo).
  assert (Nso : th_stack tr <> o) by (intro E'; rewrite E' in Ls; contradiction).
  apply inv_count. apply inv_add_edge.
  - apply inv_new_obj; auto.
    + apply inv_new_chunk; auto.
    + simpl. apply upd_eq.
    + intros _ x ob Ex. exact (no_obj_in_fresh_chunk c' Cn x ob Ex).
    + intros b Eb. apply mr. auto.
  - apply nol_r. right. exact Ls.
  - exact Qs.
  - rewrite new_obj_thr. destruct (Nat.eqb_spec (th_stack tr) o); [contradiction|exact Ts].
  - apply nol_r. left. reflexivity.
  - exact Qo.
Qed.

Lemma st_write p src dst (keep : Oid -> Prop) :
  running s p = true -> mreach s p src -> thr s src = None -> mreach s p dst ->
  (forall b, keep b -> edge s src b) ->
  Inv (let s1 := set_out s src (fun b => keep b \/ b = dst) in
       match hof s src, hof s dst with
       | Some hs, Some hd =>
         if Nat.eqb hs hd then s1
         else set_pinned (set_rem s1 (fun h o => rem s h o \/ (h = hd /\ o = dst)))
                         (fun o => pinned s o \/ o = dst)
       | _, _ => s1
       end).
Proof.
  intros R Ms Ts Md Hk. pose proof (p0 p R); subst p.
  rewrite (inv_mreach0_H P s I src Ms), (inv_mreach0_H P s I dst Md). simpl.
  destruct (mr src Ms) as [Ls Qs]. apply inv_set_out; auto.
  intros b [Kb | ->].
  - destruct (i_edge _ _ I src b (Hk b Kb) Ls) as [Lb Qb]. split; [exact Lb|]. intro; auto.
  - apply mr. exact Md.
Qed.

Lemma st_readslot p n o tr :
  running s p = true -> slot s p n = Some o -> thr s (cur s p) = Some tr ->
  Inv (let s1 := add_edge s (th_stack tr) o in
       if slot_eqb n slSaved then set_slot s1 (upd_slot (slot s1) p slSaved None) else s1).
Proof.
  intros R Sl T. pose proof (p0 p R); subst p.
  destruct (stack_facts tr T) as (Ls & Ts & Qs).
  destruct (i_slot _ _ I 0 n o HP Sl) as [Lo Qo].
  assert (I1 : Inv (add_edge s (th_stack tr) o)) by (apply inv_add_edge; auto).
  cbn zeta. destruct (slot_eqb n slSaved); [|exact I1].
  apply (inv_set_slot P (add_edge s (th_stack tr) o) 0 slSaved None I1). discriminate.
Qed.

Lemma st_copyend p vb o so cs ct h' n src trs tr h c :
  running s p = true -> view_ok s p vb ->
  slot s p slSaved = Some src -> thr s src = Some trs ->
  thr s (cur s p) = Some tr -> th_heap tr = Some h -> th_chunk tr = Some c -> single s c = false ->
  objs s o = None -> objs s so = None -> o <> so -> chk s cs = None ->
  Inv (let s0 := set_slot s (upd_slot (slot s) p slSaved None) in
       if bb_view s vb then
         let s1 := new_chunk s0 cs h true in
         let s2 := new_obj s1 so cs KStack (edge s1 (th_stack trs)) in
         let s3 := new_obj s2 o c (KThread (mkThr None None (Some 0) so 0 0 false false true))
                           (fun b => b = so) in
         count (add_edge s3 (th_stack tr) o) p n
       else
         let s1 := new_chunk (new_chunk (new_heap s0 h' 0) cs h' true) ct h' false in
         let s2 := new_obj s1 so cs KStack (edge s1 (th_stack trs)) in
         let s3 := new_obj s2 o ct (KThread (mkThr (Some h') (Some ct) (Some 0) so 0 0 false false false))
                           (fun b => b = so) in
         add_edge s3 (th_stack tr) o).
Proof.
  intros R V Sl Ts T Hh' Ch Sc Fo Fso Noso Cn. pose proof (p0 p R); subst p.
  rewrite (proj2 (bb_view0 s vb V) B). cbn zeta.
  destruct (holder tr T) as (Hh & Hd & (c' & Hc & Cc & Sc') & _).
  rewrite Hh in Hh'. injection Hh' as <-. rewrite Ch in Hc. injection Hc as <-.
  destruct (stack_facts tr T) as (Ls & Tst & Qst).
  destruct (i_slot _ _ I 0 slSaved src HP Sl) as [Lsrc Qsrc].
  destruct (inv_stack_of P s src trs I Ts) as (Lss & _ & Qss & _). specialize (Qss Qsrc).
  assert (Qo := inv_fresh_nonQ P s I o Fo). assert (Qso := inv_fresh_nonQ P s I so Fso).
  assert (Nso : th_stack tr <> o) by (intro E'; rewrite E' in Ls; contradiction).
  assert (Nso' : th_stack tr <> so) by (intro E'; rewrite E' in Ls; contradiction).
  assert (Ncs : c <> cs) by congruence.
  set (s0 := set_slot s (upd_slot (slot s) 0 slSaved None)).
  assert (I0 : Inv s0) by (apply inv_set_slot; [exact I | discriminate]).
  assert (I1 : Inv (new_chunk s0 cs H true)) by (apply inv_new_chunk; auto).
  assert (I2 : Inv (new_obj (new_chunk s0 cs H true) so cs KStack (edge (new_chunk s0 cs H true) (th_stack trs)))).
  { apply inv_new_obj; auto.
    - simpl. apply upd_eq.
    - intros _ x ob Ex. exact (no_obj_in_fresh_chunk cs Cn x ob Ex).
    - intros b Eb. simpl in Eb. destruct (i_edge _ _ I _ b Eb Lss) as [Lb Qb]. split; [exact Lb|]. intro; auto. }
  apply inv_count. apply inv_add_edge.
  - apply (inv_new_thread P _ o c (mkThr None None (Some 0) so 0 0 false false true) so cs I2).
    all: try reflexivity.
    + unfold new_obj, set_out, upd; simpl. destruct (Nat.eqb_spec o so); [contradiction|exact Fo].
    + simpl. rewrite upd_neq by congruence. exact Cc.
    + simpl. rewrite upd_neq by congruence. exact Sc.
    + unfold new_obj, set_out, upd; simpl. rewrite Nat.eqb_refl. reflexivity.
    + intros _. simpl. apply upd_eq.
    + exact Qso.
  - apply nol_r. right. apply nol_r. right. exact Ls.
  - exact Qst.
  - rewrite !new_obj_thr. destruct (Nat.eqb_spec (th_stack tr) o); [contradiction|].
    destruct (Nat.eqb_spec (th_stack tr) so); [contradiction|]. exact Tst.
  - apply nol_r. left. reflexivity.
  - exact Qo.
Qed.

Lemma st_copycurrent p vb o so n tr c :
  running s p = true -> view_ok s p vb ->
  slot s p slSaved = None -> thr s (cur s p) = Some tr -> th_chunk tr = Some c -> single s c = false ->
  objs s o = None -> objs s so = None -> o <> so ->
  Inv (let s1 := new_obj s so c KStack (edge s (th_stack tr)) in
       let s2 := new_obj s1 o c (KThread (mkThr None None None so 0 0 false true (bb_view s vb)))
                         (fun b => b = so) in
       count (set_slot s2 (upd_slot (slot s2) p slSaved (Some o))) p n).
Proof.
  intros R V Sl T Ch Sc Fo Fso Noso. pose proof (p0 p R); subst p.
  rewrite (proj2 (bb_view0 s vb V) B). cbn zeta.
  destruct (holder tr T) as (Hh & Hd & (c' & Hc & Cc & Sc') & _). rewrite Ch in Hc. injection Hc as <-.
  destruct (stack_facts tr T) as (Ls & Tst & Qst).
  assert (Qo := inv_fresh_nonQ P s I o Fo). assert (Qso := inv_fresh_nonQ P s I so Fso).
  assert (I1 : Inv (new_obj s so c KStack (edge s (th_stack tr)))).
  { apply inv_new_obj; auto.
    - intro X; congruence.
    - intros b Eb. destruct (i_edge _ _ I _ b Eb Ls) as [Lb Qb]. split; [exact Lb|]. intro; auto. }
  apply inv_count. apply inv_set_slot.
  - apply (inv_new_thread P _ o c (mkThr None None None so 0 0 false true true) so c I1).
    all: try reflexivity.
    + unfold new_obj, set_out, upd; simpl. destruct (Nat.eqb_spec o so); [contradiction|exact Fo].
    + exact Cc.
    + exact Sc.
    + unfold new_obj, set_out, upd; simpl. rewrite Nat.eqb_refl. reflexivity.
    + discriminate.
    + exact Qso.
  - intros x [= <-]. split; [apply new_obj_live; left; reflexivity | exact Qo].
Qed.

Lemma st_growstack p so cs tr hs :
  running s p = true -> thr s (cur s p) = Some tr -> hof s (th_stack tr) = Some hs ->
  objs s so = None -> chk s cs = None ->
  Inv (let s1 := new_chunk s cs hs true in
       restack (new_obj s1 so cs KStack (edge s1 (th_stack tr))) (cur s p) so).
Proof.
  intros R T Hs Fso Cn. pose proof (p0 p R); subst p.
  destruct (stack_facts tr T) as (Ls & Tst & Qst).
  rewrite (i_inH _ _ I _ Ls Qst) in Hs. injection Hs as <-. cbn zeta.
  assert (Qso := inv_fresh_nonQ P s I so Fso).
  assert (Ncur : cur s 0 <> so) by (intro E'; rewrite <- E' in Fso; apply (inv_cur0_live P s I); exact Fso).
  eapply inv_restack.
  - apply inv_new_obj; auto.
    + apply inv_new_chunk; auto.
    + simpl. apply upd_eq.
    + intros _ x ob Ex. exact (no_obj_in_fresh_chunk cs Cn x ob Ex).
    + intros b Eb. simpl in Eb. destruct (i_edge _ _ I _ b Eb Ls) as [Lb Qb]. split; [exact Lb|]. intro; auto.
  - rewrite new_obj_thr. destruct (Nat.eqb_spec (cur s 0) so); [contradiction|]. exact T.
  - exact (i_cur0 _ _ I).
  - unfold new_obj, set_out, upd. simpl. rewrite Nat.eqb_refl. reflexivity.
  - simpl. apply upd_eq.
  - exact Qso.
Qed.

(** The switches. *)
Lemma st_gc_switch s1 vb t fr :
  Inv s1 -> beforeBoot s1 -> view_ok s1 0 vb -> ok_target s1 t -> ~ isQ t -> Inv (gc_switch s1 0 vb t fr).
Proof.
  intros I1 B1 V1 (tt & Tt & Pt) Qt. rewrite (gc_switch_before_boot P s1 vb t tt fr I1 B1 V1 Tt Qt).
  exact (inv_switch P HP s1 t tt I1 Tt Pt Qt).
Qed.

Lemma st_sig_switch s1 vb t fr :
  Inv s1 -> beforeBoot s1 -> view_ok s1 0 vb -> ok_target s1 t -> ~ isQ t -> Inv (sig_switch s1 0 vb t fr).
Proof. exact (st_gc_switch s1 vb t fr). Qed.

Lemma st_handlerenter p t tt tc :
  running s p = true -> mreach s p t -> thr s t = Some tt -> t <> cur s p -> abandoned s p = None ->
  Inv (match th_heap tt with
       | None => set_abandoned (set_slot s (upd_slot (slot s) p slSavedSig (Some t)))
                               (upd (abandoned s) p (Some None))
       | Some _ =>
         set_abandoned
           (set_slot (map_thr (map_thr s (cur s p) (take tt)) t giveup)
                     (upd_slot (slot s) p slSavedSig (Some t)))
           (upd (abandoned s) p (Some (th_heap tc)))
       end).
Proof.
  intros R Mt Tt Nt Ab. pose proof (p0 p R); subst p.
  destruct (mr t Mt) as [Lt Qt].
  rewrite (proj1 (i_heapless _ _ I t tt Tt Nt Qt)). cbv beta iota.
  apply (inv_set_abandoned P (set_slot s (upd_slot (slot s) 0 slSavedSig (Some t))) 0 (Some None)); [|discriminate].
  apply inv_set_slot; [exact I|].
  intros x [= <-]. auto.
Qed.

Lemma st_handlerleave p t a hc :
  running s p = true -> slot s p slSavedSig = Some t -> abandoned s p = Some a ->
  Inv (let s0 := set_abandoned (set_slot s (upd_slot (slot s) p slSavedSig None))
                               (upd (abandoned s) p None) in
       match a, thr s (cur s p) with
       | Some hh, Some tc =>
         map_thr (map_thr s0 t (take tc)) (cur s p)
           (fun tr => mkThr (Some hh) (Some hc) (Some 0) (th_stack tr) 0 0 false (th_proto tr) (th_pre tr))
       | _, _ => s0
       end).
Proof.
  intros R Sl Ab. pose proof (p0 p R); subst p.
  destruct a as [hh|]; [exfalso; exact (i_abandoned _ _ I 0 hh Ab)|].
  cbn zeta. apply (inv_set_abandoned P (set_slot s (upd_slot (slot s) 0 slSavedSig None)) 0 None); [|discriminate].
  apply inv_set_slot; [exact I|discriminate].
Qed.

Lemma st_setdepth p vb t d tt :
  running s p = true -> view_ok s p vb -> mreach s p t -> thr s t = Some tt ->
  beforeBoot (let boot := bb_view s vb && Nat.ltb 0 d &&
                   match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end in
              map_thr (if boot then set_bootStarted s true else s) t (with_depth d)) ->
  Inv (let boot := bb_view s vb && Nat.ltb 0 d &&
                   match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end in
       map_thr (if boot then set_bootStarted s true else s) t (with_depth d)).
Proof.
  intros R V Mt Tt B'. pose proof (p0 p R); subst p. cbn zeta in *.
  destruct (mr t Mt) as [Lt Qt].
  destruct (bb_view s vb && Nat.ltb 0 d &&
            match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end) eqn:Boot.
  - destruct B' as [B1 _]. simpl in B1. discriminate.
  - apply (inv_with_depth P s t d tt I Tt Qt). intro E. subst t.
    destruct (holder tt Tt) as (Hh & _). rewrite Hh, (proj2 (i_hH _ _ I)) in Boot.
    rewrite (proj2 (bb_view0 s vb V) B) in Boot. simpl in Boot.
    destruct d; [reflexivity|discriminate].
Qed.

Lemma st_collect p h tr Lv Kc ts mv tc n :
  running s p = true -> thr s (cur s p) = Some tr -> th_heap tr = Some h ->
  (forall o, Lv o = true <-> creach P s h o) ->
  (forall c, Kc c = true <-> exists o ob, objs s o = Some ob /\ o_chunk ob = c /\ creach P s h o) ->
  (forall c, ts c = true -> chk s c = None) -> (forall o, ts (mv o) = true) -> ts tc = true ->
  Inv (collect s p h Lv Kc ts mv tc n).
Proof.
  intros R T Hh' HLv HKc Hts Hmv Htc. pose proof (p0 p R); subst p.
  destruct (holder tr T) as (Hh & _). rewrite Hh in Hh'. injection Hh' as <-.
  exact (inv_collect P HP s I tr Lv Kc ts mv tc n T HLv HKc Hts Hmv Htc).
Qed.

End Steps.

Theorem inv_step l s s' : Inv s -> beforeBoot s -> beforeBoot s' -> step l s s' -> Inv s'.
Proof.
  intros I B B' St.
  assert (Slot0 : forall n o, slot s 0 n = Some o -> live s o /\ ~ isQ o) by (intros n o; exact (i_slot _ _ I 0 n o HP)).
  assert (Cur0 : live s (cur s 0) /\ ~ isQ (cur s 0)) by exact (conj (inv_cur0_live P s I) (i_cur0 _ _ I)).
  Local Ltac get_p0 s I B :=
    match goal with R : running s ?p = true |- _ => pose proof (p0 s I B p R); subst p end.
  Local Ltac nonQ s I Slot0 :=
    match goal with
    | Sl : slot s 0 _ = Some ?x |- ~ Model.isQ _ ?x => exact (proj2 (Slot0 _ _ Sl))
    | M : mreach s 0 ?x |- ~ Model.isQ _ ?x => exact (proj2 (mr s I x M))
    end.
  destruct St.
  - eapply st_alloc; eauto.
  - eapply st_extend; eauto.
  - eapply st_alloclarge; eauto.
  - eapply st_write; eauto.
  - get_p0 s I B. apply inv_set_globals; [exact I|].
    intros g [Kg | ->]; [apply (i_glob _ _ I); auto | apply (mr s I); auto].
  - get_p0 s I B. apply inv_set_slot; [exact I|].
    intros x [= <-]. apply (mr s I); auto.
  - eapply st_readslot; eauto.
  - get_p0 s I B. apply inv_set_slot; [exact I|].
    intros x [= <-]. apply (mr s I); auto.
  - eapply st_copyend; eauto.
  - eapply st_copycurrent; eauto.
  - eapply st_growstack; eauto.
  - (* Prim.switchTo *)
    get_p0 s I B. apply st_gc_switch; auto. nonQ s I Slot0.
  - (* MLton_callFromC, on the way in *)
    get_p0 s I B. apply st_gc_switch; auto; [|nonQ s I Slot0].
    apply inv_set_slot; [exact I|]. intros x [= <-]. exact Cur0.
  - (* MLton_callFromC, on the way out *)
    get_p0 s I B. apply st_gc_switch; auto; [|nonQ s I Slot0].
    apply inv_set_slot; [exact I|]. discriminate.
  - (* a signal *)
    get_p0 s I B. apply st_sig_switch; auto; [|nonQ s I Slot0].
    apply inv_set_inSig. apply inv_set_slot; [exact I|]. intros x [= <-]. exact Cur0.
  - (* MLton.Thread.switchToSignalHandler *)
    get_p0 s I B. apply st_gc_switch; auto; [|nonQ s I Slot0].
    apply inv_set_inSig. apply inv_set_slot; [exact I|]. intros x [= <-]. exact Cur0.
  - (* the handler's end *)
    get_p0 s I B. apply st_gc_switch; auto; [|nonQ s I Slot0].
    apply inv_set_inSig. exact I.
  - eapply st_handlerenter; eauto.
  - eapply st_handlerleave; eauto.
  - eapply st_setdepth; eauto.
  - (* Parallel_init ends the phase *)
    exfalso. destruct B as [_ Pi]. rewrite Pi in B'. destruct B' as [_ X]. simpl in X. discriminate.
  - exfalso. destruct B as [_ Pi]. congruence.
  - exfalso. get_p0 s I B.
    match goal with V : view_ok s 0 ?vb, F' : bb_view s ?vb = false |- _ =>
      rewrite (proj2 (bb_view0 s vb V) B) in F'; discriminate end.
  - eapply st_collect; eauto.
  - exfalso. destruct B as [B1 B2].
    match goal with X : bootStarted s = true \/ procInit s = true |- _ => destruct X; congruence end.
Qed.

(** * The main results *)

(** ** S1: J1-J5 hold at every point before the boot *)

Theorem S1_invariant s : reachable s -> beforeBoot s -> Inv s.
Proof.
  induction 1 as [s Init | s l s' R IH St]; intro B'.
  - apply inv_init. exact Init.
  - pose proof (beforeBoot_prefix l s s' St B') as B.
    exact (inv_step l s s' (IH B) B B' St).
Qed.

(** J1: one heap, one holder.  The running thread of processor 0 holds H, at depth 0, with its
    current chunk in H; the initial thread of each processor p >= 1 holds Q_p; every other
    thread object has no heap and no chunk. *)
Theorem J1 s : reachable s -> beforeBoot s ->
  (exists tr c, thr s (cur s 0) = Some tr /\ th_heap tr = Some H /\ th_depth tr = Some 0 /\
                th_chunk tr = Some c /\ chk s c = Some H) /\
  (forall p, 1 <= p < P -> cur s p = qthread p /\
     exists tq, thr s (qthread p) = Some tq /\ th_heap tq = Some (Q p)) /\
  (forall t tr, thr s t = Some tr -> t <> cur s 0 -> ~ isQ t -> th_heap tr = None /\ th_chunk tr = None).
Proof.
  intros R B. pose proof (S1_invariant s R B) as I. split; [|split].
  - destruct (i_holder _ _ I) as (tr & c & T & Hh & Hd & Hc & Cc & _). exists tr, c. auto.
  - intros p Hp. destruct (i_q _ _ I p Hp) as (Cp & (tq & Tq & Hq & _) & _). split; [auto|]. eauto.
  - intros t tr T N Q'. destruct (i_heapless _ _ I t tr T N Q') as (A & B' & _). auto.
Qed.

(** J1, as "exactly one holder of H". *)
Theorem J1_unique_holder s t tr : reachable s -> beforeBoot s ->
  thr s t = Some tr -> th_heap tr = Some H -> t = cur s 0.
Proof.
  intros R B T Hh. pose proof (S1_invariant s R B) as I.
  destruct (isQ_dec P t) as [(p & Hp & [-> | ->]) | Qt].
  - destruct (i_q _ _ I p Hp) as (_ & (tq & Tq & Hq & _) & _). rewrite T in Tq. injection Tq as <-.
    rewrite Hh in Hq. injection Hq as Hq. exfalso. apply (Q_neq_H p); [lia|auto].
  - exfalso. destruct (i_q _ _ I p Hp) as (_ & (tq & Tq & _ & Sq & _) & _).
    destruct (i_thr_edge _ _ I _ _ Tq) as [_ (ob & Ob & Kob)]. rewrite Sq in Ob.
    unfold thr in T. rewrite Ob in T. destruct ob as [c k]. simpl in Kob. subst k. discriminate.
  - exact (inv_heap_is_cur P s I t tr H T Hh Qt).
Qed.

(** J2: every object is in H, except the other processors' initial threads and stacks, which are
    in the Q_p; everything reachable from the roots is one of those. *)
Theorem J2 s : reachable s -> beforeBoot s ->
  forall o, reachFrom s (root P s) o ->
    hof s o = Some H \/
    (exists p, 1 <= p < P /\ (o = qthread p \/ o = qstack p) /\ hof s o = Some (Q p)).
Proof.
  intros R B o Ro. pose proof (S1_invariant s R B) as I.
  assert (L : live s o).
  { induction Ro as [r Rr | a b Ra IH Eab].
    - destruct Rr as [G | [(p & m & Pp & Sl) | (p & Pp & Cp)]].
      + now apply (i_glob _ _ I).
      + now apply (i_slot _ _ I p m).
      + subst r. destruct (Nat.eq_dec p 0) as [->|Np]; [exact (inv_cur0_live P s I)|].
        destruct (i_q _ _ I p ltac:(lia)) as (-> & _). apply (inv_Q_live P s I). apply (inv_qthread_isQ P). lia.
    - exact (proj1 (i_edge _ _ I a b Eab IH)). }
  destruct (isQ_dec P o) as [(p & Hp & Eo) | Qo].
  - right. exists p. split; [auto|]. split; [auto|].
    destruct Eo as [-> | ->]; apply (i_q _ _ I p Hp).
  - left. exact (i_inH _ _ I o L Qo).
Qed.

(** J2: the Q_p objects are reached only through procStates[p].currentThread: from every other
    root, only objects of H are reached. *)
Theorem J2_only_through_current s : reachable s -> beforeBoot s ->
  forall o, reachFrom s (fun r => root P s r /\ forall p, 1 <= p < P -> r <> cur s p) o -> hof s o = Some H.
Proof.
  intros R B o Ro. pose proof (S1_invariant s R B) as I.
  assert (LQ : live s o /\ ~ isQ o).
  { induction Ro as [r [Rr Nr] | a b Ra IH Eab].
    - destruct Rr as [G | [(p & m & Pp & Sl) | (p & Pp & Cp)]].
      + now apply (i_glob _ _ I).
      + now apply (i_slot _ _ I p m).
      + subst r. destruct (Nat.eq_dec p 0) as [->|Np].
        * exact (conj (inv_cur0_live P s I) (i_cur0 _ _ I)).
        * exfalso. exact (Nr p ltac:(lia) eq_refl).
    - destruct IH as [La Qa]. destruct (i_edge _ _ I a b Eab La) as [Lb Qb]. auto. }
  exact (i_inH _ _ I o (proj1 LQ) (proj2 LQ)).
Qed.

(** J3: nothing remembered, nothing pinned. *)
Theorem J3 s : reachable s -> beforeBoot s -> forall h o, ~ rem s h o /\ ~ pinned s o.
Proof. intros R B h o. pose proof (S1_invariant s R B) as I. split; [apply (i_rem _ _ I) | apply (i_pin _ _ I)]. Qed.

(** J4: the stack of every thread that can be switched to is the only object of its chunk. *)
Theorem J4 s : reachable s -> beforeBoot s ->
  forall t tr, thr s t = Some tr -> th_proto tr = false ->
  exists ob, objs s (th_stack tr) = Some ob /\ single s (o_chunk ob) = true /\
             forall o' ob', objs s o' = Some ob' -> o_chunk ob' = o_chunk ob -> o' = th_stack tr.
Proof.
  intros R B t tr T Pt. pose proof (S1_invariant s R B) as I.
  destruct (i_stack _ _ I t tr T Pt) as (ob & Ob & Sob). exists ob. split; [auto|]. split; [auto|].
  intros o' ob' E' C'. apply (i_single _ _ I o' (th_stack tr) ob' ob E' Ob C'). rewrite C'. exact Sob.
Qed.

(** J5: the holder has the allocation counters (the bytes allocated since the last collection of
    the root heap, by whichever thread ran) and the checker's state; every other thread object
    has zero counters and no checker state. *)
Theorem J5 s : reachable s -> beforeBoot s ->
  (exists tr, thr s (cur s 0) = Some tr /\ th_alloc tr = gAlloc s /\ th_surv tr = gSurv s /\ th_dck tr = true) /\
  (forall t tr, thr s t = Some tr -> t <> cur s 0 -> ~ isQ t -> th_alloc tr = 0 /\ th_surv tr = 0 /\ th_dck tr = false).
Proof.
  intros R B. pose proof (S1_invariant s R B) as I. split.
  - destruct (i_holder _ _ I) as (tr & c & T & _ & _ & _ & _ & _ & _ & Dk & Al & Su). exists tr. auto.
  - intros t tr T N Q'. destruct (i_heapless _ _ I t tr T N Q') as (_ & _ & A & S' & D). auto.
Qed.

(** ** S2: every switch before the boot hands the heap over *)

Definition is_switch (l : Label) : bool :=
  match l with
  | LSwitch | LCallFromC | LReturnToC | LSigSwitch | LSwitchToSigSML | LSigReturn | LAfterBoot => true
  | _ => false
  end.

(** Only the callers of switchToThread change [currentThread] (section 2.1). *)
Theorem cur_changes_only_by_switch l s s' : step l s s' -> is_switch l = false -> cur s' = cur s.
Proof.
  intros St Ns. destruct St; try discriminate; cbn zeta;
    repeat match goal with
           | |- context [if ?b then _ else _] => destruct b
           | |- context [match ?x with _ => _ end] => destruct x
           end; reflexivity.
Qed.

Lemma sig_is_gc : sig_switch = gc_switch.
Proof. reflexivity. Qed.

Lemma switch_post s1 vb t tt fr :
  Inv s1 -> beforeBoot s1 -> view_ok s1 0 vb -> thr s1 t = Some tt -> ~ isQ t -> t <> cur s1 0 ->
  cur (gc_switch s1 0 vb t fr) 0 = t /\
  exists ta, thr s1 (cur s1 0) = Some ta /\ th_heap ta = Some H /\
             thr (gc_switch s1 0 vb t fr) t = Some (take ta tt) /\
             thr (gc_switch s1 0 vb t fr) (cur s1 0) = Some (giveup ta).
Proof.
  intros I1 B1 V1 Tt Qt Nt. rewrite (gc_switch_before_boot P s1 vb t tt fr I1 B1 V1 Tt Qt).
  split; [simpl; apply upd_eq|].
  destruct (i_holder _ _ I1) as (ta & c & Ta & Hh & _). exists ta. split; [exact Ta|]. split; [exact Hh|].
  change (thr (set_cur (handover s1 (cur s1 0) t) (upd (cur s1) 0 t)) t) with (thr (handover s1 (cur s1 0) t) t).
  change (thr (set_cur (handover s1 (cur s1 0) t) (upd (cur s1) 0 t)) (cur s1 0)) with (thr (handover s1 (cur s1 0) t) (cur s1 0)).
  rewrite !(handover_thr s1 (cur s1 0) t ta tt) by auto.
  rewrite Nat.eqb_refl. destruct (Nat.eqb_spec t (cur s1 0)); [congruence|]. rewrite Nat.eqb_refl. auto.
Qed.

(** S2: a step before the boot that changes processor 0's current thread is one of the switches,
    and it has moved the heap, the current chunk, the depth, the two counters and the checker's
    state from the thread that stops to the one that runs, which leaves the first with none. *)
Theorem S2_switch_hands_over l s s' :
  reachable s -> step l s s' -> beforeBoot s' -> cur s' 0 <> cur s 0 ->
  is_switch l = true /\
  exists ta tb, thr s (cur s 0) = Some ta /\ thr s' (cur s' 0) = Some tb /\
    th_heap ta = Some H /\
    th_heap tb = th_heap ta /\ th_chunk tb = th_chunk ta /\ th_depth tb = th_depth ta /\
    th_alloc tb = th_alloc ta /\ th_surv tb = th_surv ta /\ th_dck tb = th_dck ta /\
    thr s' (cur s 0) = Some (giveup ta).
Proof.
  intros R St B' Nc. pose proof (beforeBoot_prefix l s s' St B') as B. pose proof (S1_invariant s R B) as I.
  destruct (is_switch l) eqn:Sw; [|exfalso; apply Nc; rewrite (cur_changes_only_by_switch l s s' St Sw); reflexivity].
  split; [reflexivity|].
  assert (Slot0 : forall n o, slot s 0 n = Some o -> live s o /\ ~ isQ o) by (intros n o; exact (i_slot _ _ I 0 n o HP)).
  assert (G : forall s1 vb t tt fr, Inv s1 -> beforeBoot s1 -> view_ok s1 0 vb -> thr s1 t = Some tt -> ~ isQ t ->
              cur s1 = cur s -> (forall x, thr s1 x = thr s x) ->
              cur (gc_switch s1 0 vb t fr) 0 <> cur s 0 ->
              exists ta tb, thr s (cur s 0) = Some ta /\ thr (gc_switch s1 0 vb t fr) (cur (gc_switch s1 0 vb t fr) 0) = Some tb /\
                th_heap ta = Some H /\
                th_heap tb = th_heap ta /\ th_chunk tb = th_chunk ta /\ th_depth tb = th_depth ta /\
                th_alloc tb = th_alloc ta /\ th_surv tb = th_surv ta /\ th_dck tb = th_dck ta /\
                thr (gc_switch s1 0 vb t fr) (cur s 0) = Some (giveup ta)).
  { intros s1 vb t tt fr I1 B1 V1 Tt Qt Ec Et Nc'.
    assert (Nt : t <> cur s1 0).
    { intro E. apply Nc'. rewrite (gc_switch_before_boot P s1 vb t tt fr I1 B1 V1 Tt Qt). simpl.
      rewrite upd_eq. rewrite <- Ec. exact E. }
    destruct (switch_post s1 vb t tt fr I1 B1 V1 Tt Qt Nt) as (Ct & ta & Ta & Hh & Tb & Tg).
    rewrite Ec in Ta, Tg. rewrite Et in Ta. exists ta, (take ta tt). rewrite Ct. unfold take; simpl.
    repeat split; auto. }
  assert (Cur0 : live s (cur s 0) /\ ~ isQ (cur s 0)) by exact (conj (inv_cur0_live P s I) (i_cur0 _ _ I)).
  Local Ltac get_p0' s I B :=
    match goal with Rr : running s ?p = true |- _ => pose proof (p0 s I B p Rr); subst p end.
  Local Ltac finishG G I1 Q1 B Nc :=
    match goal with O : ok_target _ _ |- _ => destruct O as [? [? ?]] end;
    eapply G; [exact I1 | exact B | eassumption | eassumption | exact Q1 | reflexivity | intro; reflexivity | exact Nc].
  destruct St; try discriminate.
  - get_p0' s I B.
    match goal with M : mreach s 0 ?t |- _ => finishG G I (proj2 (mr s I t M)) B Nc end.
  - get_p0' s I B.
    match goal with Sl : slot s 0 slCallFromC = Some ?h |- _ =>
      finishG G (inv_set_slot P s 0 slSaved (Some (cur s 0)) I ltac:(intros x [= <-]; exact Cur0))
              (proj2 (Slot0 _ _ Sl)) B Nc end.
  - get_p0' s I B.
    match goal with Sl : slot s 0 slSaved = Some ?h |- _ =>
      finishG G (inv_set_slot P s 0 slSaved None I ltac:(discriminate)) (proj2 (Slot0 _ _ Sl)) B Nc end.
  - get_p0' s I B. rewrite sig_is_gc in *.
    match goal with Sl : slot s 0 slSigHandler = Some ?h |- _ =>
      finishG G (inv_set_inSig P _ (upd (inSig s) 0 true)
                   (inv_set_slot P s 0 slSaved (Some (cur s 0)) I ltac:(intros x [= <-]; exact Cur0)))
              (proj2 (Slot0 _ _ Sl)) B Nc end.
  - get_p0' s I B.
    match goal with Sl : slot s 0 slSigHandler = Some ?h |- _ =>
      finishG G (inv_set_inSig P _ (upd (inSig s) 0 true)
                   (inv_set_slot P s 0 slSaved (Some (cur s 0)) I ltac:(intros x [= <-]; exact Cur0)))
              (proj2 (Slot0 _ _ Sl)) B Nc end.
  - get_p0' s I B.
    match goal with M : mreach s 0 ?t |- _ =>
      finishG G (inv_set_inSig P s (upd (inSig s) 0 false) I) (proj2 (mr s I t M)) B Nc end.
  - exfalso. destruct B as [B1 B2].
    match goal with X : bootStarted s = true \/ procInit s = true |- _ => destruct X; congruence end.
Qed.

(** ** S3: threads made before the boot *)

Theorem S3_copy_before_boot s s' : reachable s -> beforeBoot s -> step LCopyEnd s s' ->
  exists o so cs tr, objs s o = None /\ thr s' o = Some tr /\ heapless_ok tr /\
    th_depth tr = Some 0 /\ th_pre tr = true /\ th_proto tr = false /\ th_stack tr = so /\
    chk s cs = None /\ objs s' so = Some (mkObj cs KStack) /\ chk s' cs = Some H /\ single s' cs = true /\
    (exists n, gAlloc s' = gAlloc s + n) /\ slot s' 0 slSaved = None.
Proof.
  intros R B St. pose proof (S1_invariant s R B) as I.
  inversion St; subst.
  match goal with Rr : running s ?p = true |- _ => pose proof (p0 s I B p Rr); subst p end.
  match goal with V : view_ok s 0 vb |- _ => rewrite (proj2 (bb_view0 s vb V) B) end. cbn zeta.
  match goal with T : thr s (cur s 0) = Some tr, Hh0 : th_heap tr = Some h |- _ =>
    destruct (holder s I tr T) as (Hh & _); rewrite Hh in Hh0; injection Hh0 as <- end.
  assert (Lc : live s (cur s 0)) by exact (inv_cur0_live P s I).
  assert (Nco : cur s 0 <> o) by (intro E; rewrite E in Lc; contradiction).
  assert (Ncs : cur s 0 <> so) by (intro E; rewrite E in Lc; contradiction).
  exists o, so, cs, (mkThr None None (Some 0) so 0 0 false false true).
  split; [assumption|]. split.
  { unfold count. change (thr (set_gAlloc ?X _) o) with (thr X o).
    rewrite map_thr_thr_neq by (exact (not_eq_sym Nco)). unfold thr. simpl. unfold upd. rewrite Nat.eqb_refl. reflexivity. }
  split; [unfold heapless_ok; simpl; auto|]. split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
  split; [reflexivity|]. split; [assumption|].
  split.
  { unfold count. simpl. apply map_thr_objs_stack. simpl. unfold upd.
    destruct (Nat.eqb_spec so o); [subst; contradiction|]. rewrite Nat.eqb_refl. reflexivity. }
  split; [simpl; apply upd_eq|]. split; [simpl; apply upd_eq|].
  split; [exists n; reflexivity|].
  simpl. unfold upd_slot. simpl. reflexivity.
Qed.

(** ** S4: the collection of H *)

Theorem S4_collect_only_before_boot s s' : reachable s -> step LCollect s s' -> beforeBoot s.
Proof.
  intros R St. inversion St; subst.
  match goal with Rr : running s ?p = true, V : view_ok s ?p ?vb, Bb : bb_view s ?vb = true |- _ =>
    exact (proj1 (bb_view_running s p vb R Rr V) Bb) end.
Qed.

(** HM_HH_canCollectRootHeap holds in every state before the boot (section 4.4). *)
Theorem S4_root_heap_collectable s : reachable s -> beforeBoot s ->
  deque s 0 = false /\
  exists tr, thr s (cur s 0) = Some tr /\ th_depth tr = Some 0 /\ th_heap tr = Some H /\ hdepth s H = 0.
Proof.
  intros R B. pose proof (S1_invariant s R B) as I. split; [apply (i_deque _ _ I)|].
  destruct (i_holder _ _ I) as (tr & c & T & Hh & Hd & _). exists tr. split; [auto|]. split; [auto|].
  split; [auto|]. exact (proj2 (i_hH _ _ I)).
Qed.

(** The root set is complete (section 4.1): nothing reachable is freed, only unreachable objects
    of H are, the other processors' initial objects are not touched, and no pointer is left to a
    freed object. *)
Theorem S4_root_set_complete s s' : reachable s -> step LCollect s s' ->
  (forall o, reachFrom s (root P s) o -> live s' o) /\
  (forall o, live s o -> ~ live s' o -> ~ isQ o /\ ~ reachFrom s (root P s) o) /\
  (forall o, isQ o -> objs s' o = objs s o) /\
  (forall a b, edge s' a b -> live s' a -> live s' b).
Proof.
  intros R St. pose proof (S4_collect_only_before_boot s s' R St) as B.
  pose proof (S1_invariant s R B) as I.
  assert (B' : beforeBoot s').
  { pose proof (step_F _ _ _ St ltac:(discriminate) ltac:(discriminate) ltac:(discriminate) ltac:(discriminate)) as E.
    unfold F in E. injection E as E1 E2 _. unfold beforeBoot. rewrite E1, E2. exact B. }
  pose proof (inv_step _ _ _ I B B' St) as I'.
  inversion St; subst.
  match goal with Rr : running s ?p = true |- _ => pose proof (p0 s I B p Rr); subst p end.
  match goal with T : thr s (cur s 0) = Some tr, Hh0 : th_heap tr = Some h |- _ =>
    destruct (holder s I tr T) as (Hh & _); rewrite Hh in Hh0; injection Hh0 as <- end.
  split; [|split; [|split]].
  - intros o Ro. eapply collect_keeps_reachable; eauto.
  - intros o Lo Lo'. eapply collect_frees; eauto.
  - intros o Qo. eapply col_objs_Q; eauto.
  - intros a b Eab La. exact (proj1 (i_edge _ _ I' a b Eab La)).
Qed.

(** A collection inside GC_copyThread (between its two halves) keeps the source: it is parked in
    savedThread, a root (section 3). *)
Theorem S3_collection_inside_copy s s' src : reachable s -> slot s 0 slSaved = Some src ->
  step LCollect s s' -> live s' src /\ slot s' 0 slSaved = Some src.
Proof.
  intros R Sl St. destruct (S4_root_set_complete s s' R St) as (K & _).
  split.
  - apply K. apply rf_root. right. left. exists 0, slSaved. split; [exact HP|exact Sl].
  - inversion St; subst. exact Sl.
Qed.

(** ** S5: the boot *)

(** The step that ends "before the boot" is GC_HH_setDepth moving the thread that holds H (the
    running one) off depth 0, or Parallel_init; J1-J5 hold just before it. *)
Theorem S5_boot_moment l s s' : reachable s -> beforeBoot s -> step l s s' -> ~ beforeBoot s' ->
  Inv s /\
  ((l = LSetDepth /\ bootStarted s' = true /\
    exists d tr, 0 < d /\ thr s (cur s 0) = Some tr /\ th_heap tr = Some H /\
                 thr s' (cur s 0) = Some (with_depth d tr)) \/
   (l = LParallelInit /\ procInit s' = true)).
Proof.
  intros R B St NB'. pose proof (S1_invariant s R B) as I. split; [exact I|].
  assert (Gen : F s' = F s -> False).
  { unfold F. intro E. injection E as E1 E2 _. apply NB'. unfold beforeBoot. rewrite E1, E2. exact B. }
  destruct l; try (exfalso; apply Gen; apply (step_F _ _ _ St); discriminate).
  - left. split; [reflexivity|]. inversion St; subst.
    match goal with Rr : running s ?p = true |- _ => pose proof (p0 s I B p Rr); subst p end.
    match goal with M : mreach s 0 t |- _ => destruct (mr s I t M) as [Lt Qt] end.
    match goal with T : thr s t = Some tt |- _ => rename T into Tt end.
    cbn zeta in *.
    destruct (bb_view s vb && Nat.ltb 0 d &&
              match th_heap tt with Some h => Nat.eqb (hdepth s h) 0 | None => false end) eqn:Boot.
    + split; [reflexivity|].
      apply andb_prop in Boot as [Boot Hz]. apply andb_prop in Boot as [_ Dd]. apply Nat.ltb_lt in Dd.
      destruct (th_heap tt) as [h|] eqn:Hh; [|discriminate].
      pose proof (inv_heap_is_cur P s I t tt h Tt Hh Qt) as Et. subst t.
      destruct (holder s I tt Tt) as (Hh' & _). rewrite Hh' in Hh. injection Hh as <-.
      exists d, tt. split; [exact Dd|]. split; [exact Tt|]. split; [exact Hh'|].
      rewrite map_thr_thr_eq. change (thr (set_bootStarted s true) (cur s 0)) with (thr s (cur s 0)).
      rewrite Tt. reflexivity.
    + exfalso. apply NB'. unfold beforeBoot. simpl. exact B.
  - right. split; [reflexivity|]. inversion St; subst. destruct B as [_ Pi]. rewrite Pi. reflexivity.
  - exfalso. inversion St; subst. destruct B as [_ Pi]. congruence.
  - exfalso. inversion St; subst. destruct B as [B1 B2].
    match goal with X : bootStarted s = true \/ procInit s = true |- _ => destruct X; congruence end.
Qed.

(** After the boot the switches don't hand the heap over (one predicate gates both), ... *)
Theorem S5_no_handover_after_boot s p vb t fr :
  reachable s -> running s p = true -> view_ok s p vb -> ~ beforeBoot s ->
  gc_switch s p vb t fr = switch_to s p t fr /\ sig_switch s p vb t fr = switch_to s p t fr.
Proof.
  intros R Rp V NB.
  assert (E : bb_view s vb = false).
  { destruct (bb_view s vb) eqn:X; [|reflexivity]. exfalso. apply NB. exact (proj1 (bb_view_running s p vb R Rp V) X). }
  unfold gc_switch, sig_switch. rewrite E. split; reflexivity.
Qed.

(** ... the root heap is not collected, ... *)
Theorem S5_no_root_collection_after_boot s s' : reachable s -> ~ beforeBoot s -> ~ step LCollect s s'.
Proof. intros R NB St. apply NB. exact (S4_collect_only_before_boot s s' R St). Qed.

(** ... and a copied thread gets a heap of its own (newThreadWithHeap). *)
Theorem S5_copy_after_boot_has_heap s s' : reachable s -> ~ beforeBoot s -> step LCopyEnd s s' ->
  exists o tr, objs s o = None /\ thr s' o = Some tr /\ th_heap tr <> None.
Proof.
  intros R NB St. inversion St; subst.
  assert (E : bb_view s vb = false).
  { destruct (bb_view s vb) eqn:X; [|reflexivity]. exfalso. apply NB.
    match goal with Rr : running s ?p = true, V : view_ok s ?p vb |- _ =>
      exact (proj1 (bb_view_running s p vb R Rr V) X) end. }
  rewrite E. cbn zeta. exists o. eexists. split; [assumption|].
  split; [unfold thr; simpl; unfold upd; rewrite Nat.eqb_refl; reflexivity | simpl; discriminate].
Qed.

(** ** S6: the lazy heap *)

(** Before the boot the lazy-heap branch of switchToThread is never taken: GC_switchToThread (and
    the signal switch) is exactly the hand-over and the assignment of currentThread. *)
Theorem S6_no_lazy_heap_before_boot s vb t tt fr :
  reachable s -> beforeBoot s -> view_ok s 0 vb -> thr s t = Some tt -> ~ isQ t ->
  gc_switch s 0 vb t fr = set_cur (handover s (cur s 0) t) (upd (cur s) 0 t).
Proof. intros R B V T Q'. exact (gc_switch_before_boot P s vb t tt fr (S1_invariant s R B) B V T Q'). Qed.

(** What the lazy heap touches: a fresh heap record, two fresh chunks of it, a fresh stack (a copy
    of the old one's contents), and the thread's own fields.  No chunk, object or pointer of
    anything else changes; no [GC_state] slot changes. *)
Theorem S6_lazy_frame s t tr fr : thr s t = Some tr -> fresh_ok s fr ->
  let s' := lazy_heap s t fr in
  (forall c, chk s c <> None -> chk s' c = chk s c) /\
  (forall o, o <> t -> o <> f_stack fr -> objs s' o = objs s o) /\
  (forall a b, a <> t -> a <> f_stack fr -> (edge s' a b <-> edge s a b)) /\
  (forall h, hlive s h = true -> hlive s' h = true /\ hdepth s' h = hdepth s h) /\
  thr s' t = Some (mkThr (Some (f_heap fr)) (Some (f_ca fr)) (th_depth tr) (f_stack fr) 0 0
                         (th_dck tr) (th_proto tr) (th_pre tr)) /\
  objs s' (f_stack fr) = Some (mkObj (f_cs fr) KStack) /\
  chk s' (f_cs fr) = Some (f_heap fr) /\ chk s' (f_ca fr) = Some (f_heap fr) /\
  single s' (f_cs fr) = true /\ single s' (f_ca fr) = false /\
  (forall b, edge s' (f_stack fr) b <-> edge s (th_stack tr) b) /\
  cur s' = cur s /\ slot s' = slot s /\ globals s' = globals s /\ rem s' = rem s /\ pinned s' = pinned s /\
  hlive s (f_heap fr) = false.
Proof.
  intros T (Fh & Fs & Fcs & Fca & Ncs). destruct fr as [h' so cs ca]. simpl in *. cbn zeta.
  assert (Nts : t <> so) by (intro E; subst; unfold thr in T; rewrite Fs in T; discriminate).
  unfold lazy_heap. rewrite T. cbn zeta.
  repeat split.
  - intros c Cc. simpl. unfold upd. destruct (Nat.eqb_spec c ca); [subst; contradiction|].
    destruct (Nat.eqb_spec c cs); [subst; contradiction|]. reflexivity.
  - intros o N1 N2. unfold restack. rewrite map_thr_objs. unfold set_thr_obj.
    destruct (Nat.eqb_spec o t); [contradiction|]. rewrite map_thr_objs. unfold set_thr_obj.
    destruct (Nat.eqb_spec o t); [contradiction|]. simpl. unfold upd.
    destruct (Nat.eqb_spec o so); [contradiction|]. reflexivity.
  - intros E. simpl in E. destruct (Nat.eqb_spec a t); [contradiction|].
    destruct (Nat.eqb_spec a so); [contradiction|]. exact E.
  - intros E. simpl. destruct (Nat.eqb_spec a t); [contradiction|].
    destruct (Nat.eqb_spec a so); [contradiction|]. exact E.
  - simpl. unfold upd. destruct (Nat.eqb_spec h h'); [subst; congruence|]. auto.
  - simpl. unfold upd. destruct (Nat.eqb_spec h h'); [subst; congruence|]. reflexivity.
  - destruct (thr_objs s t tr T) as (c & Ot). unfold thr. rewrite map_thr_objs. unfold set_thr_obj.
    rewrite Nat.eqb_refl. unfold restack. rewrite map_thr_objs. unfold set_thr_obj. rewrite Nat.eqb_refl.
    simpl. unfold upd. destruct (Nat.eqb_spec t so); [contradiction|]. rewrite Ot. reflexivity.
  - unfold restack. rewrite map_thr_objs. unfold set_thr_obj.
    destruct (Nat.eqb_spec so t); [congruence|]. rewrite map_thr_objs. unfold set_thr_obj.
    destruct (Nat.eqb_spec so t); [congruence|]. simpl. unfold upd. rewrite Nat.eqb_refl. reflexivity.
  - simpl. unfold upd. destruct (Nat.eqb_spec cs ca); [contradiction|]. rewrite Nat.eqb_refl. reflexivity.
  - simpl. unfold upd. rewrite Nat.eqb_refl. reflexivity.
  - simpl. unfold upd. destruct (Nat.eqb_spec cs ca); [contradiction|]. rewrite Nat.eqb_refl. reflexivity.
  - simpl. unfold upd. rewrite Nat.eqb_refl. reflexivity.
  - intros E. simpl in E. destruct (Nat.eqb_spec so t); [congruence|]. rewrite Nat.eqb_refl in E. exact E.
  - intros E. simpl. destruct (Nat.eqb_spec so t); [congruence|]. rewrite Nat.eqb_refl. exact E.
  - exact Fh.
Qed.

End Theorems.
