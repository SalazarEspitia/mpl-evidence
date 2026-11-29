(** * The invariants J1-J5 of section 1 of the written proof, and their preservation. *)

From Stdlib Require Import Arith Lia Bool PeanoNat.
From D0E Require Import Model.

(** ** Generic facts about the updates *)

Lemma upd_eq {A} (f : nat -> A) x v : upd f x v x = v.
Proof. unfold upd. now rewrite Nat.eqb_refl. Qed.

Lemma upd_neq {A} (f : nat -> A) x v y : y <> x -> upd f x v y = f y.
Proof. intro. unfold upd. destruct (Nat.eqb_spec y x); congruence. Qed.

Lemma upd_slot_other f p n v q m : q <> p \/ m <> n -> upd_slot f p n v q m = f q m.
Proof.
  intro Hne. unfold upd_slot. destruct (Nat.eqb_spec q p), (slot_eqb_spec m n); simpl; auto.
  destruct Hne; congruence.
Qed.

Lemma upd_slot_cases f p n v q m o :
  upd_slot f p n v q m = Some o -> v = Some o \/ f q m = Some o.
Proof. unfold upd_slot. destruct (Nat.eqb q p && slot_eqb m n); auto. Qed.

Lemma upd_slot_None f p n q m o :
  upd_slot f p n None q m = Some o -> f q m = Some o.
Proof. intro E. apply upd_slot_cases in E. destruct E; [discriminate|auto]. Qed.

Lemma thr_live s o t : thr s o = Some t -> live s o.
Proof. unfold thr, live. destruct (objs s o) as [[c k]|]; [|discriminate]. congruence. Qed.

Lemma thr_objs s o t : thr s o = Some t -> exists c, objs s o = Some (mkObj c (KThread t)).
Proof.
  unfold thr. destruct (objs s o) as [[c k]|]; [|discriminate].
  destruct k; try discriminate. intros [= ->]. eauto.
Qed.

Lemma objs_thr s o c t : objs s o = Some (mkObj c (KThread t)) -> thr s o = Some t.
Proof. unfold thr. intros ->. reflexivity. Qed.

Lemma hof_live s o h : hof s o = Some h -> live s o.
Proof. unfold hof, live. destruct (objs s o); congruence. Qed.

Lemma live_dec s o : live s o \/ objs s o = None.
Proof. unfold live. destruct (objs s o); [left; discriminate | right; reflexivity]. Qed.

(** [map_thr] changes only one thread object's fields. *)
Lemma map_thr_objs s t f o :
  objs (map_thr s t f) o = set_thr_obj s t f o.
Proof. reflexivity. Qed.

Lemma map_thr_chunk s t f o ob :
  objs (map_thr s t f) o = Some ob ->
  exists ob0, objs s o = Some ob0 /\ o_chunk ob = o_chunk ob0 /\
              ((exists tr, o_kind ob0 = KThread tr) <-> (exists tr, o_kind ob = KThread tr)) /\
              (o_kind ob0 = KStack <-> o_kind ob = KStack).
Proof.
  rewrite map_thr_objs. unfold set_thr_obj.
  destruct (Nat.eqb_spec o t).
  - destruct (objs s o) as [[c k]|] eqn:E; [|discriminate].
    destruct k; intros Eob; inversion Eob; subst; eexists; (split; [reflexivity|]); simpl;
      (split; [reflexivity|]); split; split; intros X;
      try (eexists; reflexivity); try discriminate; try (destruct X as [? X]; discriminate X); auto.
  - intros E. exists ob. split; auto. split; auto. split; split; auto.
Qed.

Lemma map_thr_live s t f o : live (map_thr s t f) o <-> live s o.
Proof.
  unfold live. rewrite map_thr_objs. unfold set_thr_obj.
  destruct (Nat.eqb_spec o t); [|tauto].
  destruct (objs s o) as [[c k]|]; [destruct k|]; split; congruence.
Qed.

Lemma map_thr_hof s t f o : hof (map_thr s t f) o = hof s o.
Proof.
  unfold hof. rewrite map_thr_objs. unfold set_thr_obj. simpl.
  destruct (Nat.eqb_spec o t); [|reflexivity].
  destruct (objs s o) as [[c k]|]; [destruct k|]; reflexivity.
Qed.

Lemma map_thr_thr s t f o :
  thr (map_thr s t f) o = if Nat.eqb o t then option_map f (thr s o) else thr s o.
Proof.
  unfold thr. rewrite map_thr_objs. unfold set_thr_obj.
  destruct (Nat.eqb_spec o t); [|reflexivity].
  destruct (objs s o) as [[c k]|]; [destruct k|]; reflexivity.
Qed.

Lemma map_thr_thr_eq s t f : thr (map_thr s t f) t = option_map f (thr s t).
Proof. rewrite map_thr_thr, Nat.eqb_refl. reflexivity. Qed.

Lemma map_thr_thr_neq s t f o : o <> t -> thr (map_thr s t f) o = thr s o.
Proof. intro. rewrite map_thr_thr. destruct (Nat.eqb_spec o t); congruence. Qed.

Lemma map_thr_objs_None s t f o : objs (map_thr s t f) o = None <-> objs s o = None.
Proof. pose proof (map_thr_live s t f o). unfold live in *. destruct (objs s o), (objs (map_thr s t f) o); intuition congruence. Qed.

Lemma map_thr_objs_stack s t f o c :
  objs s o = Some (mkObj c KStack) -> objs (map_thr s t f) o = Some (mkObj c KStack).
Proof.
  intro E. rewrite map_thr_objs. unfold set_thr_obj. rewrite E.
  destruct (Nat.eqb o t); reflexivity.
Qed.

(** The hand-over. *)
Lemma handover_same s a : handover s a a = s.
Proof. unfold handover. now rewrite Nat.eqb_refl. Qed.

Lemma handover_thr s a b ta tb o :
  a <> b -> thr s a = Some ta -> thr s b = Some tb ->
  thr (handover s a b) o =
    if Nat.eqb o a then Some (giveup ta) else if Nat.eqb o b then Some (take ta tb) else thr s o.
Proof.
  intros Hne Ha Hb. unfold handover. destruct (Nat.eqb_spec a b); [congruence|]. rewrite Ha.
  rewrite map_thr_thr. destruct (Nat.eqb_spec o a).
  - subst. rewrite map_thr_thr_neq by congruence. rewrite Ha. reflexivity.
  - rewrite map_thr_thr. destruct (Nat.eqb_spec o b); [subst; rewrite Hb|]; reflexivity.
Qed.

Lemma handover_objs_eq s a b : exists f g, handover s a b = s \/ handover s a b = map_thr (map_thr s b f) a g.
Proof.
  unfold handover. destruct (Nat.eqb a b); [exists id, id; left; reflexivity|].
  destruct (thr s a) as [ta|]; [exists (take ta), giveup; right; reflexivity | exists id, id; left; reflexivity].
Qed.

Lemma handover_live s a b o : live (handover s a b) o <-> live s o.
Proof.
  destruct (handover_objs_eq s a b) as (f & g & [E|E]); rewrite E; [tauto|].
  rewrite !map_thr_live. tauto.
Qed.

Lemma handover_hof s a b o : hof (handover s a b) o = hof s o.
Proof.
  destruct (handover_objs_eq s a b) as (f & g & [E|E]); rewrite E; [reflexivity|].
  rewrite !map_thr_hof. reflexivity.
Qed.

Lemma handover_chunk s a b o ob :
  objs (handover s a b) o = Some ob ->
  exists ob0, objs s o = Some ob0 /\ o_chunk ob = o_chunk ob0 /\
              ((exists tr, o_kind ob0 = KThread tr) <-> (exists tr, o_kind ob = KThread tr)) /\
              (o_kind ob0 = KStack <-> o_kind ob = KStack).
Proof.
  destruct (handover_objs_eq s a b) as (f & g & [E|E]); rewrite E.
  - intros. exists ob. intuition.
  - intros E1. apply map_thr_chunk in E1 as (ob1 & E1 & C1 & K1 & S1).
    apply map_thr_chunk in E1 as (ob0 & E0 & C0 & K0 & S0').
    exists ob0. split; auto. split; [congruence|]. split; [tauto|tauto].
Qed.

Lemma handover_fields s a b :
  edge (handover s a b) = edge s /\ chk (handover s a b) = chk s /\
  single (handover s a b) = single s /\ cur (handover s a b) = cur s /\
  slot (handover s a b) = slot s /\ globals (handover s a b) = globals s /\
  rem (handover s a b) = rem s /\ pinned (handover s a b) = pinned s /\
  running (handover s a b) = running s /\ deque (handover s a b) = deque s /\
  inSig (handover s a b) = inSig s /\ abandoned (handover s a b) = abandoned s /\
  bootStarted (handover s a b) = bootStarted s /\ procInit (handover s a b) = procInit s /\
  hlive (handover s a b) = hlive s /\ hdepth (handover s a b) = hdepth s /\
  gAlloc (handover s a b) = gAlloc s /\ gSurv (handover s a b) = gSurv s.
Proof.
  destruct (handover_objs_eq s a b) as (f & g & [E|E]); rewrite E; repeat split.
Qed.

(** The [beforeBoot] test of processor 0, which reads its own write of [bootStarted]. *)
Lemma bb_view0 s vb : view_ok s 0 vb -> (bb_view s vb = true <-> beforeBoot s).
Proof.
  intros [V _]. specialize (V eq_refl). subst. unfold bb_view, beforeBoot.
  destruct (bootStarted s), (procInit s); simpl; intuition congruence.
Qed.

(** ** The invariant *)

Section Inv.
Variable P : nat.

#[local] Abbreviation isQ := (isQ P).

Lemma isQ_iff o : isQ o <-> 2 <= o < 2 * P.
Proof.
  unfold isQ, qthread, qstack. split.
  - intros (p & Hp & [-> | ->]); lia.
  - intros Ho. destruct (Nat.Even_or_Odd o) as [[k ->] | [k ->]].
    + exists k. split; [lia|auto].
    + exists k. split; [lia|auto].
Qed.

Lemma isQ_dec o : isQ o \/ ~ isQ o.
Proof. rewrite isQ_iff. lia. Qed.

Lemma T0_nonQ : ~ isQ T0.
Proof. rewrite isQ_iff. unfold T0. lia. Qed.

Lemma S0_nonQ : ~ isQ S0.
Proof. rewrite isQ_iff. unfold S0. lia. Qed.

Lemma Q_neq_H p : 1 <= p -> Q p <> H.
Proof. unfold Q, H. lia. Qed.

Lemma Q_inj p q : Q p = Q q -> p = q.
Proof. unfold Q. auto. Qed.

Lemma qthread_qstack p q : qthread p <> qstack q.
Proof. unfold qthread, qstack. lia. Qed.

(** J1 to J5 of section 1.2, with what their proof needs (the strong form of J2: every object
    but the other processors' initial threads and stacks is in H; the pointer structure; the
    roots).  It holds at every point before the boot (theorem [S1] in Theorems.v). *)
Record Inv (s : St) : Prop := {
  (* A1: before the boot only processor 0 runs; no deque is registered (A5) *)
  i_run0 : running s 0 = true;
  i_runp : forall p, p <> 0 -> running s p = false;
  i_deque : forall p, deque s p = false;
  i_abandoned : forall p hh, abandoned s p <> Some (Some hh);
  (* the heap records H and Q_p *)
  i_hH : hlive s H = true /\ hdepth s H = 0;
  i_hQ : forall p, 1 <= p < P -> hlive s (Q p) = true /\ hdepth s (Q p) = 0;
  (* J1, J2: the other processors' initial threads hold Q_p, and are reached only from
     procStates[p].currentThread; their stacks are empty *)
  i_q : forall p, 1 <= p < P ->
          cur s p = qthread p /\
          (exists tq, thr s (qthread p) = Some tq /\ th_heap tq = Some (Q p) /\
                      th_stack tq = qstack p /\ th_proto tq = false) /\
          hof s (qthread p) = Some (Q p) /\ hof s (qstack p) = Some (Q p) /\
          (forall b, ~ edge s (qstack p) b);
  (* J2: every other object is in H *)
  i_inH : forall o, live s o -> ~ isQ o -> hof s o = Some H;
  (* pointers: none dangling; none into the Q_p objects from outside them *)
  i_edge : forall a b, edge s a b -> live s a -> live s b /\ (isQ b -> isQ a);
  i_thr_edge : forall t tr, thr s t = Some tr ->
                 (forall b, edge s t b <-> b = th_stack tr) /\
                 (exists ob, objs s (th_stack tr) = Some ob /\ o_kind ob = KStack);
  (* the roots: the globals and every slot hold objects of H *)
  i_glob : forall g, globals s g -> live s g /\ ~ isQ g;
  i_slot : forall p n o, p < P -> slot s p n = Some o -> live s o /\ ~ isQ o;
  i_cur0 : ~ isQ (cur s 0);
  (* J1 + J5: the running thread holds H, at depth 0, its current chunk in H; it has the
     counters (the ghost counters of everything allocated since the last collection) and the
     checker state *)
  i_holder : exists tr c, thr s (cur s 0) = Some tr /\ th_heap tr = Some H /\
               th_depth tr = Some 0 /\ th_chunk tr = Some c /\ chk s c = Some H /\
               single s c = false /\ th_proto tr = false /\ th_dck tr = true /\
               th_alloc tr = gAlloc s /\ th_surv tr = gSurv s;
  (* J1 + J5: every other thread object has no heap, no chunk, zero counters, no checker state *)
  i_heapless : forall t tr, thr s t = Some tr -> t <> cur s 0 -> ~ isQ t ->
                 th_heap tr = None /\ th_chunk tr = None /\ th_alloc tr = 0 /\
                 th_surv tr = 0 /\ th_dck tr = false;
  (* J3: nothing remembered, nothing pinned *)
  i_rem : forall h o, ~ rem s h o;
  i_pin : forall o, ~ pinned s o;
  (* J4: the stack of every thread that can be switched to is the only object of its chunk *)
  i_stack : forall t tr, thr s t = Some tr -> th_proto tr = false ->
              exists ob, objs s (th_stack tr) = Some ob /\ single s (o_chunk ob) = true;
  i_single : forall o1 o2 ob1 ob2, objs s o1 = Some ob1 -> objs s o2 = Some ob2 ->
               o_chunk ob1 = o_chunk ob2 -> single s (o_chunk ob1) = true -> o1 = o2;
  (* every thread was made before the boot *)
  i_pre : forall t tr, thr s t = Some tr -> th_pre tr = true
}.

Section Facts.
Variable s : St.
Hypothesis I : Inv s.

Lemma inv_qthread_isQ p : 1 <= p < P -> isQ (qthread p).
Proof. intro. exists p. auto. Qed.

Lemma inv_qstack_isQ p : 1 <= p < P -> isQ (qstack p).
Proof. intro. exists p. auto. Qed.

Lemma inv_Q_hof o : isQ o -> exists p, 1 <= p < P /\ hof s o = Some (Q p).
Proof.
  intros (p & Hp & [-> | ->]); exists p; split; auto; apply (i_q _ I p Hp).
Qed.

Lemma inv_Q_live o : isQ o -> live s o.
Proof. intro Hq. destruct (inv_Q_hof o Hq) as (p & _ & E). eapply hof_live; eauto. Qed.

Lemma inv_Q_notH o : isQ o -> hof s o <> Some H.
Proof.
  intro Hq. destruct (inv_Q_hof o Hq) as (p & Hp & E). rewrite E.
  intro E'. injection E' as E'. apply (Q_neq_H p); [lia | auto].
Qed.

Lemma inv_hofH_nonQ o : hof s o = Some H -> ~ isQ o.
Proof. intros E Hq. apply (inv_Q_notH o Hq E). Qed.

Lemma inv_Q_edge a b : isQ a -> edge s a b -> isQ b.
Proof.
  intros (p & Hp & [-> | ->]) Hab.
  - destruct (i_q _ I p Hp) as (_ & (tq & Tq & _ & Sq & _) & _).
    apply (proj1 (i_thr_edge _ I _ _ Tq) b) in Hab. subst. rewrite Sq. now apply inv_qstack_isQ.
  - destruct (i_q _ I p Hp) as (_ & _ & _ & _ & No). exfalso. eapply No; eauto.
Qed.

Lemma inv_fresh_nonQ o : objs s o = None -> ~ isQ o.
Proof. intros E Hq. apply (inv_Q_live o Hq E). Qed.

Lemma inv_cur0_live : live s (cur s 0).
Proof. destruct (i_holder _ I) as (tr & _ & T & _). eapply thr_live; eauto. Qed.

Lemma inv_mreach0 o : mreach s 0 o -> live s o /\ ~ isQ o.
Proof.
  induction 1.
  - now apply (i_glob _ I).
  - split; [apply inv_cur0_live | apply (i_cur0 _ I)].
  - destruct IHmreach as [La Qa]. destruct (i_edge _ I a b H0 La) as [Lb Qb].
    split; auto.
Qed.

Lemma inv_mreach0_H o : mreach s 0 o -> hof s o = Some H.
Proof. intro M. destruct (inv_mreach0 o M). now apply (i_inH _ I). Qed.

Lemma inv_p0 p : beforeBoot s -> running s p = true -> p = 0.
Proof.
  intros _ R. destruct (Nat.eq_dec p 0); auto. rewrite (i_runp _ I p n) in R. discriminate.
Qed.

Lemma inv_nonQ_thr_heapless t tr : thr s t = Some tr -> t <> cur s 0 -> ~ isQ t -> th_heap tr = None.
Proof. intros. now apply (i_heapless _ I t tr). Qed.

Lemma inv_holder_heap tr : thr s (cur s 0) = Some tr -> th_heap tr = Some H.
Proof.
  intro T. destruct (i_holder _ I) as (tr' & c & T' & Hh & _). congruence.
Qed.

(** A thread object that has a heap and isn't one of the Q_p threads is the running one. *)
Lemma inv_heap_is_cur t tr h : thr s t = Some tr -> th_heap tr = Some h -> ~ isQ t -> t = cur s 0.
Proof.
  intros T Hh Qt. destruct (Nat.eq_dec t (cur s 0)); auto.
  rewrite (inv_nonQ_thr_heapless t tr T n Qt) in Hh. discriminate.
Qed.

End Facts.

(** ** The primitive changes keep the invariant *)

Ltac eqb_cases :=
  repeat match goal with
  | |- context [Nat.eqb ?a ?b] => destruct (Nat.eqb_spec a b)
  | H : context [Nat.eqb ?a ?b] |- _ => destruct (Nat.eqb_spec a b)
  end.

Ltac inv_same I :=
  first [ exact (i_run0 _ I) | exact (i_runp _ I) | exact (i_deque _ I)
        | exact (i_abandoned _ I) | exact (i_hH _ I) | exact (i_hQ _ I)
        | exact (i_cur0 _ I) | exact (i_rem _ I) | exact (i_pin _ I) ].

Lemma new_obj_thr s o c k E x :
  thr (new_obj s o c k E) x =
    if Nat.eqb x o then match k with KThread t => Some t | _ => None end else thr s x.
Proof. unfold thr, new_obj, set_out, upd. simpl. destruct (Nat.eqb x o); auto. Qed.

Lemma new_obj_hof s o c k E x :
  hof (new_obj s o c k E) x = if Nat.eqb x o then chk s c else hof s x.
Proof. unfold hof, new_obj, set_out, upd. simpl. destruct (Nat.eqb x o); auto. Qed.

Lemma new_obj_live s o c k E x : live (new_obj s o c k E) x <-> x = o \/ live s x.
Proof.
  unfold live, new_obj, set_out, upd. simpl. destruct (Nat.eqb_spec x o); intuition congruence.
Qed.

Lemma new_obj_objs s o c k E x :
  objs (new_obj s o c k E) x = if Nat.eqb x o then Some (mkObj c k) else objs s x.
Proof. reflexivity. Qed.

Lemma new_obj_edge s o c k E a b :
  edge (new_obj s o c k E) a b <-> (if Nat.eqb a o then E b else edge s a b).
Proof. reflexivity. Qed.

(** A new object, not a thread (a record, a sequence, a stack), in a chunk of H. *)
Lemma inv_new_obj s o c k E :
  Inv s -> objs s o = None -> chk s c = Some H ->
  (single s c = true -> forall x ob, objs s x = Some ob -> o_chunk ob <> c) ->
  (k = KNormal \/ k = KStack) -> (forall b, E b -> live s b /\ ~ isQ b) ->
  Inv (new_obj s o c k E).
Proof.
  intros I Fo Cc Sc Kk HE.
  assert (Qo : ~ isQ o) by (eapply inv_fresh_nonQ; eauto).
  assert (Tk : match k with KThread t => Some t | _ => None end = None) by (destruct Kk; subst; auto).
  assert (Lo : forall x, live s x -> x <> o) by (intros x Lx ->; contradiction).
  constructor; try inv_same I.
  - intros p Hp. destruct (i_q _ I p Hp) as (Cp & (tq & Tq & Hq & Sq & Pq) & Hf1 & Hf2 & Ne).
    assert (L1 : live s (qthread p)) by (eapply hof_live; eauto).
    assert (L2 : live s (qstack p)) by (eapply hof_live; eauto).
    split; [exact Cp|]. split.
    + exists tq. rewrite new_obj_thr. destruct (Nat.eqb_spec (qthread p) o); [exfalso; exact (Lo _ L1 e)|].
      tauto.
    + rewrite !new_obj_hof. pose proof (Lo _ L1). pose proof (Lo _ L2). eqb_cases; try congruence.
      split; [auto|]. split; [auto|]. intros b Eb. apply new_obj_edge in Eb. eqb_cases; try congruence.
      eapply Ne; eauto.
  - intros x Lx Qx. apply new_obj_live in Lx. rewrite new_obj_hof. eqb_cases; auto.
    destruct Lx; [congruence|]. apply (i_inH _ I); auto.
  - intros a b Eab La. apply new_obj_live in La. apply new_obj_edge in Eab. eqb_cases.
    + destruct (HE b Eab) as [Lb Qb]. split; [apply new_obj_live; auto | tauto].
    + destruct La as [La|La]; [congruence|]. destruct (i_edge _ I a b Eab La) as [Lb Qb].
      split; [apply new_obj_live; auto | auto].
  - intros t tr Tt. rewrite new_obj_thr in Tt. eqb_cases; [congruence|].
    destruct (i_thr_edge _ I t tr Tt) as [Et (ob & Ob & Kob)]. split.
    + intro b. rewrite new_obj_edge. eqb_cases; [congruence|]. apply Et.
    + exists ob. rewrite new_obj_objs. eqb_cases; [|auto].
      exfalso. rewrite e in Ob. congruence.
  - intros g Gg. destruct (i_glob _ I g Gg). split; [apply new_obj_live; auto|auto].
  - intros p n x Pp Sx. destruct (i_slot _ I p n x Pp Sx). split; [apply new_obj_live; auto|auto].
  - destruct (i_holder _ I) as (tr & c' & T & R). exists tr, c'. split; [|exact R].
    rewrite new_obj_thr. eqb_cases; [|auto]. exfalso. eapply Lo; [eapply thr_live; eauto | auto].
  - intros t tr Tt. rewrite new_obj_thr in Tt. eqb_cases; [congruence|]. apply (i_heapless _ I); auto.
  - intros t tr Tt Pt. rewrite new_obj_thr in Tt. eqb_cases; [congruence|].
    destruct (i_stack _ I t tr Tt Pt) as (ob & Ob & Sob). exists ob. rewrite new_obj_objs.
    eqb_cases; [rewrite e in Ob; congruence|]. auto.
  - intros o1 o2 ob1 ob2 E1 E2 Ec Sc1. rewrite !new_obj_objs in E1, E2. simpl in Sc1.
    destruct (Nat.eqb_spec o1 o) as [->|N1], (Nat.eqb_spec o2 o) as [->|N2]; auto.
    + inversion E1; subst ob1; simpl in Ec, Sc1. exfalso. exact (Sc Sc1 o2 ob2 E2 (eq_sym Ec)).
    + inversion E2; subst ob2; simpl in Ec. rewrite Ec in Sc1. exfalso. exact (Sc Sc1 o1 ob1 E1 Ec).
    + apply (i_single _ I o1 o2 ob1 ob2); auto.
  - intros t tr Tt. rewrite new_obj_thr in Tt. eqb_cases; [congruence|]. apply (i_pre _ I t tr Tt).
Qed.

Lemma inv_live_hof s x : Inv s -> live s x -> exists h, hof s x = Some h.
Proof.
  intros I Lx. destruct (isQ_dec x) as [Qx|Qx].
  - destruct (inv_Q_hof s I x Qx) as (p & _ & E). eauto.
  - exists H. now apply (i_inH _ I).
Qed.

Lemma inv_chunk_live s x ob : Inv s -> objs s x = Some ob -> chk s (o_chunk ob) <> None.
Proof.
  intros I E. destruct (inv_live_hof s x I) as (h & Hh); [unfold live; congruence|].
  unfold hof in Hh. rewrite E in Hh. congruence.
Qed.

Lemma inv_stack_of s t tr : Inv s -> thr s t = Some tr ->
  live s (th_stack tr) /\ thr s (th_stack tr) = None /\ (~ isQ t -> ~ isQ (th_stack tr)) /\
  edge s t (th_stack tr).
Proof.
  intros I T. destruct (i_thr_edge _ I t tr T) as [Et (ob & Ob & Kob)].
  assert (Ets : edge s t (th_stack tr)) by (apply Et; reflexivity).
  split; [unfold live; congruence|]. split.
  - unfold thr. rewrite Ob. destruct ob as [c k]. simpl in Kob. now subst.
  - split; [|exact Ets]. intros Qt Qs.
    destruct (i_edge _ I t (th_stack tr) Ets ltac:(eapply thr_live; eauto)) as [_ Q'].
    auto.
Qed.

(** A new thread object (no heap) in a chunk of H, with its stack [so]. *)
Lemma inv_new_thread s o c tr so cs :
  Inv s -> objs s o = None -> chk s c = Some H -> single s c = false ->
  th_heap tr = None -> th_chunk tr = None -> th_alloc tr = 0 -> th_surv tr = 0 ->
  th_dck tr = false -> th_pre tr = true -> th_stack tr = so ->
  objs s so = Some (mkObj cs KStack) -> (th_proto tr = false -> single s cs = true) -> ~ isQ so ->
  Inv (new_obj s o c (KThread tr) (fun b => b = so)).
Proof.
  intros I Fo Cc Sc Hh Hc Ha Hs Hd Hp Hst Os Ss Qso.
  assert (Qo : ~ isQ o) by (eapply inv_fresh_nonQ; eauto).
  assert (Lo : forall x, live s x -> x <> o) by (intros x Lx ->; contradiction).
  assert (Lso : live s so) by (unfold live; congruence).
  constructor; try inv_same I.
  - intros p Hp'. destruct (i_q _ I p Hp') as (Cp & (tq & Tq & Hq & Sq & Pq) & Hf1 & Hf2 & Ne).
    assert (L1 : live s (qthread p)) by (eapply hof_live; eauto).
    assert (L2 : live s (qstack p)) by (eapply hof_live; eauto).
    pose proof (Lo _ L1). pose proof (Lo _ L2).
    split; [exact Cp|]. split.
    + exists tq. rewrite new_obj_thr. eqb_cases; [congruence|]. tauto.
    + rewrite !new_obj_hof. eqb_cases; try congruence.
      split; [auto|]. split; [auto|]. intros b Eb. apply new_obj_edge in Eb. eqb_cases; try congruence.
      eapply Ne; eauto.
  - intros x Lx Qx. apply new_obj_live in Lx. rewrite new_obj_hof. eqb_cases; auto.
    destruct Lx; [congruence|]. apply (i_inH _ I); auto.
  - intros a b Eab La. apply new_obj_live in La. apply new_obj_edge in Eab. eqb_cases.
    + subst. split; [apply new_obj_live; auto | intros Qb; contradiction].
    + destruct La as [La|La]; [congruence|]. destruct (i_edge _ I a b Eab La) as [Lb Qb].
      split; [apply new_obj_live; auto | auto].
  - intros t tr' Tt. rewrite new_obj_thr in Tt. eqb_cases.
    + injection Tt as <-. subst t. split.
      * intro b. rewrite new_obj_edge, Nat.eqb_refl. subst. tauto.
      * exists (mkObj cs KStack). rewrite new_obj_objs. rewrite Hst.
        destruct (Nat.eqb_spec so o) as [Eso|]; [exfalso; exact (Lo _ Lso Eso)|]. split; auto.
    + destruct (i_thr_edge _ I t tr' Tt) as [Et (ob & Ob & Kob)]. split.
      * intro b. rewrite new_obj_edge. eqb_cases; [congruence|]. apply Et.
      * exists ob. rewrite new_obj_objs. eqb_cases; [rewrite e in Ob; congruence|]. auto.
  - intros g Gg. destruct (i_glob _ I g Gg). split; [apply new_obj_live; auto|auto].
  - intros p n x Pp Sx. destruct (i_slot _ I p n x Pp Sx). split; [apply new_obj_live; auto|auto].
  - destruct (i_holder _ I) as (tr0 & c' & T & R). exists tr0, c'. split; [|exact R].
    rewrite new_obj_thr. eqb_cases; [|auto]. exfalso. exact (Lo _ (thr_live _ _ _ T) e).
  - intros t tr' Tt. rewrite new_obj_thr in Tt. eqb_cases.
    + injection Tt as <-. auto.
    + apply (i_heapless _ I); auto.
  - intros t tr' Tt Pt. rewrite new_obj_thr in Tt. eqb_cases.
    + injection Tt as <-. exists (mkObj cs KStack). rewrite new_obj_objs, Hst.
      destruct (Nat.eqb_spec so o) as [Eso|]; [exfalso; exact (Lo _ Lso Eso)|]. split; auto.
    + destruct (i_stack _ I t tr' Tt Pt) as (ob & Ob & Sob). exists ob. rewrite new_obj_objs.
      eqb_cases; [rewrite e in Ob; congruence|]. auto.
  - intros o1 o2 ob1 ob2 E1 E2 Ec Sc1. rewrite !new_obj_objs in E1, E2. simpl in Sc1.
    destruct (Nat.eqb_spec o1 o) as [->|N1], (Nat.eqb_spec o2 o) as [->|N2]; auto.
    + inversion E1; subst ob1; simpl in Sc1. congruence.
    + inversion E2; subst ob2; simpl in Ec. rewrite Ec in Sc1. congruence.
    + apply (i_single _ I o1 o2 ob1 ob2); auto.
  - intros t tr' Tt. rewrite new_obj_thr in Tt. eqb_cases.
    + injection Tt as <-. auto.
    + apply (i_pre _ I t tr' Tt).
Qed.

(** A new, empty chunk of H. *)
Lemma inv_new_chunk s c b : Inv s -> chk s c = None -> Inv (new_chunk s c H b).
Proof.
  intros I Cc.
  assert (Nc : forall x ob, objs s x = Some ob -> o_chunk ob <> c).
  { intros x ob E Ec. apply (inv_chunk_live s x ob I E). congruence. }
  assert (Hof : forall x, live s x -> hof (new_chunk s c H b) x = hof s x).
  { intros x Lx. unfold hof, new_chunk, upd. simpl. destruct (objs s x) as [ob|] eqn:E; [|reflexivity].
    destruct (Nat.eqb_spec (o_chunk ob) c); [exfalso; exact (Nc x ob E e)|reflexivity]. }
  assert (Sg : forall x ob, objs s x = Some ob -> single (new_chunk s c H b) (o_chunk ob) = single s (o_chunk ob)).
  { intros x ob E. unfold new_chunk, upd. simpl. destruct (Nat.eqb_spec (o_chunk ob) c); [exfalso; exact (Nc x ob E e)|reflexivity]. }
  constructor; try inv_same I.
  - intros p Hp. destruct (i_q _ I p Hp) as (Cp & Tq & Hf1 & Hf2 & Ne).
    split; [exact Cp|]. split; [exact Tq|].
    rewrite !Hof by (eapply hof_live; eauto). auto.
  - intros x Lx Qx. rewrite Hof by exact Lx. now apply (i_inH _ I).
  - exact (i_edge _ I).
  - exact (i_thr_edge _ I).
  - exact (i_glob _ I).
  - exact (i_slot _ I).
  - destruct (i_holder _ I) as (tr & c' & T & Hh & Hd & Hc & Cc' & Sc' & R).
    exists tr, c'. assert (c' <> c) by congruence.
    unfold new_chunk, upd; simpl. repeat (split; [eauto; fail|]).
    destruct (Nat.eqb_spec c' c); [congruence|]. split; [auto|]. split; [auto|]. exact R.
  - exact (i_heapless _ I).
  - intros t tr T Pt. destruct (i_stack _ I t tr T Pt) as (ob & Ob & Sob). exists ob.
    split; [exact Ob|]. rewrite (Sg _ _ Ob). exact Sob.
  - intros o1 o2 ob1 ob2 E1 E2 Ec S1. rewrite (Sg _ _ E1) in S1.
    exact (i_single _ I o1 o2 ob1 ob2 E1 E2 Ec S1).
  - exact (i_pre _ I).
Qed.

(** One more pointer, from an object that isn't a thread object. *)
Lemma inv_add_edge s a b :
  Inv s -> live s a -> ~ isQ a -> thr s a = None -> live s b -> ~ isQ b -> Inv (add_edge s a b).
Proof.
  intros I La Qa Ta Lb Qb. constructor; try inv_same I.
  - intros p Hp. destruct (i_q _ I p Hp) as (Cp & Tq & Hf1 & Hf2 & Ne).
    repeat (split; [assumption|]). intros x [Ex | [Ex _]]; [eapply Ne; eauto|].
    apply Qa. rewrite <- Ex. now apply inv_qstack_isQ.
  - exact (i_inH _ I).
  - intros x y [Exy | [-> ->]] Lx; [now apply (i_edge _ I) | split; [exact Lb | intro; contradiction]].
  - intros t tr T. change (thr s t = Some tr) in T. destruct (i_thr_edge _ I t tr T) as [Et Ost]. split; [|exact Ost].
    intro y. simpl. rewrite <- Et. split; [intros [E | [Eq _]]; [exact E | subst; exfalso; congruence] | auto].
  - exact (i_glob _ I).
  - exact (i_slot _ I).
  - exact (i_holder _ I).
  - exact (i_heapless _ I).
  - exact (i_stack _ I).
  - exact (i_single _ I).
  - exact (i_pre _ I).
Qed.

(** The pointer fields of an object that isn't a thread object are overwritten. *)
Lemma inv_set_out s a E :
  Inv s -> live s a -> ~ isQ a -> thr s a = None -> (forall b, E b -> live s b /\ ~ isQ b) ->
  Inv (set_out s a E).
Proof.
  intros I La Qa Ta HE. constructor; try inv_same I.
  - intros p Hp. destruct (i_q _ I p Hp) as (Cp & Tq & Hf1 & Hf2 & Ne).
    repeat (split; [assumption|]). intros x Ex. simpl in Ex.
    destruct (Nat.eqb_spec (qstack p) a); [apply Qa; rewrite <- e; now apply inv_qstack_isQ|].
    eapply Ne; eauto.
  - exact (i_inH _ I).
  - intros x y Exy Lx. simpl in Exy. destruct (Nat.eqb_spec x a).
    + destruct (HE y Exy). split; auto. intro; contradiction.
    + now apply (i_edge _ I).
  - intros t tr T. change (thr s t = Some tr) in T. destruct (i_thr_edge _ I t tr T) as [Et Ost]. split; [|exact Ost].
    intro y. simpl. destruct (Nat.eqb_spec t a); [congruence|]. apply Et.
  - exact (i_glob _ I).
  - exact (i_slot _ I).
  - exact (i_holder _ I).
  - exact (i_heapless _ I).
  - exact (i_stack _ I).
  - exact (i_single _ I).
  - exact (i_pre _ I).
Qed.

Lemma inv_set_slot s q n v :
  Inv s -> (forall x, v = Some x -> live s x /\ ~ isQ x) -> Inv (set_slot s (upd_slot (slot s) q n v)).
Proof.
  intros I Hv. constructor; try inv_same I.
  - exact (i_q _ I).
  - exact (i_inH _ I).
  - exact (i_edge _ I).
  - exact (i_thr_edge _ I).
  - exact (i_glob _ I).
  - intros p m x Pp Sx. simpl in Sx. apply upd_slot_cases in Sx as [Sx|Sx]; [now apply Hv|].
    now apply (i_slot _ I p m).
  - exact (i_holder _ I).
  - exact (i_heapless _ I).
  - exact (i_stack _ I).
  - exact (i_single _ I).
  - exact (i_pre _ I).
Qed.

Lemma inv_set_globals s G :
  Inv s -> (forall g, G g -> live s g /\ ~ isQ g) -> Inv (set_globals s G).
Proof.
  intros I HG. constructor; try inv_same I.
  all: first [ exact (i_q _ I) | exact (i_inH _ I) | exact (i_edge _ I) | exact (i_thr_edge _ I)
             | exact HG | exact (i_slot _ I) | exact (i_holder _ I) | exact (i_heapless _ I)
             | exact (i_stack _ I) | exact (i_single _ I) | exact (i_pre _ I) ].
Qed.

Lemma inv_set_inSig s f : Inv s -> Inv (set_inSig s f).
Proof.
  intros I. constructor; try inv_same I.
  all: first [ exact (i_q _ I) | exact (i_inH _ I) | exact (i_edge _ I) | exact (i_thr_edge _ I)
             | exact (i_glob _ I) | exact (i_slot _ I) | exact (i_holder _ I) | exact (i_heapless _ I)
             | exact (i_stack _ I) | exact (i_single _ I) | exact (i_pre _ I) ].
Qed.

Lemma inv_set_abandoned s p v :
  Inv s -> (forall hh, v <> Some (Some hh)) -> Inv (set_abandoned s (upd (abandoned s) p v)).
Proof.
  intros I Hv. constructor; try inv_same I.
  1: intros q hh; simpl; unfold upd; destruct (Nat.eqb q p); [apply Hv | apply (i_abandoned _ I)].
  all: first [ exact (i_q _ I) | exact (i_inH _ I) | exact (i_edge _ I) | exact (i_thr_edge _ I)
             | exact (i_glob _ I) | exact (i_slot _ I) | exact (i_holder _ I) | exact (i_heapless _ I)
             | exact (i_stack _ I) | exact (i_single _ I) | exact (i_pre _ I) ].
Qed.

(** One thread object's fields change: the running thread keeps the holder's properties, any
    other keeps the heapless ones. *)
Definition holder_ok (s : St) (ga gs : nat) (tr : Thr) : Prop :=
  th_heap tr = Some H /\ th_depth tr = Some 0 /\
  (exists c, th_chunk tr = Some c /\ chk s c = Some H /\ single s c = false) /\
  th_proto tr = false /\ th_dck tr = true /\ th_alloc tr = ga /\ th_surv tr = gs.

Definition heapless_ok (tr : Thr) : Prop :=
  th_heap tr = None /\ th_chunk tr = None /\ th_alloc tr = 0 /\ th_surv tr = 0 /\ th_dck tr = false.

Lemma inv_holder_ok s : Inv s -> exists tr, thr s (cur s 0) = Some tr /\ holder_ok s (gAlloc s) (gSurv s) tr.
Proof.
  intro I. destruct (i_holder _ I) as (tr & c & T & Hh & Hd & Hc & Cc & Sc & Pr & Dk & Al & Su).
  exists tr. split; [exact T|]. unfold holder_ok. repeat split; eauto.
Qed.

Lemma inv_map_thr_ext s s'' t f tr :
  Inv s -> thr s t = Some tr -> ~ isQ t ->
  objs s'' = set_thr_obj s t f -> edge s'' = edge s -> chk s'' = chk s -> single s'' = single s ->
  hlive s'' = hlive s -> hdepth s'' = hdepth s -> rem s'' = rem s -> pinned s'' = pinned s ->
  globals s'' = globals s -> cur s'' = cur s -> slot s'' = slot s -> running s'' = running s ->
  deque s'' = deque s -> abandoned s'' = abandoned s ->
  (t = cur s 0 -> holder_ok s (gAlloc s'') (gSurv s'') (f tr)) ->
  (t <> cur s 0 -> heapless_ok (f tr) /\ gAlloc s'' = gAlloc s /\ gSurv s'' = gSurv s) ->
  th_stack (f tr) = th_stack tr -> (th_proto (f tr) = false -> th_proto tr = false) ->
  th_pre (f tr) = true ->
  Inv s''.
Proof.
  intros I T Qt Eo Ee Ec Es Ehl Ehd Er Ep Eg Ecu Esl Eru Ede Eab Hcur Hoth Hst Hpr Hpre.
  assert (Thr : forall x, thr s'' x = if Nat.eqb x t then option_map f (thr s x) else thr s x).
  { intro x. unfold thr. rewrite Eo. unfold set_thr_obj. destruct (Nat.eqb_spec x t); [|reflexivity].
    destruct (objs s x) as [[c k]|]; [destruct k|]; reflexivity. }
  assert (Lv : forall x, live s'' x <-> live s x).
  { intro x. unfold live. rewrite Eo. unfold set_thr_obj. destruct (Nat.eqb_spec x t); [|tauto].
    destruct (objs s x) as [[c k]|]; [destruct k|]; split; congruence. }
  assert (Hf : forall x, hof s'' x = hof s x).
  { intro x. unfold hof. rewrite Eo, Ec. unfold set_thr_obj. destruct (Nat.eqb_spec x t); [|reflexivity].
    destruct (objs s x) as [[c k]|]; [destruct k|]; reflexivity. }
  assert (Obs : forall x c, objs s x = Some (mkObj c KStack) -> objs s'' x = Some (mkObj c KStack)).
  { intros x c E. rewrite Eo. unfold set_thr_obj. rewrite E. destruct (Nat.eqb x t); reflexivity. }
  assert (Ch : forall x ob, objs s'' x = Some ob -> exists ob0, objs s x = Some ob0 /\ o_chunk ob = o_chunk ob0).
  { intros x ob E. rewrite Eo in E. unfold set_thr_obj in E. destruct (Nat.eqb_spec x t).
    - destruct (objs s x) as [[c k]|]; [|discriminate]. destruct k; injection E as <-; eexists; split; eauto.
    - eauto. }
  constructor.
  - rewrite Eru. exact (i_run0 _ I).
  - rewrite Eru. exact (i_runp _ I).
  - rewrite Ede. exact (i_deque _ I).
  - rewrite Eab. exact (i_abandoned _ I).
  - rewrite Ehl, Ehd. exact (i_hH _ I).
  - rewrite Ehl, Ehd. exact (i_hQ _ I).
  - intros p Hp. destruct (i_q _ I p Hp) as (Cp & (tq & Tq & Hq & Sq & Pq) & Hf1 & Hf2 & Ne).
    assert (qthread p <> t) by (intro E; apply Qt; rewrite <- E; now apply inv_qthread_isQ).
    rewrite Ecu, !Hf, Ee. split; [exact Cp|]. split; [|auto].
    exists tq. rewrite Thr. destruct (Nat.eqb_spec (qthread p) t); [congruence|]. tauto.
  - intros x Lx Qx. rewrite Hf. apply (i_inH _ I); [apply Lv|]; auto.
  - intros a b Eab' La. rewrite Ee in Eab'. apply Lv in La. destruct (i_edge _ I a b Eab' La).
    split; [apply Lv|]; auto.
  - intros x tr' Tx. rewrite Thr in Tx. rewrite Ee.
    destruct (Nat.eqb_spec x t).
    + subst x. rewrite T in Tx. injection Tx as <-. rewrite Hst.
      destruct (i_thr_edge _ I t tr T) as [Et (ob & Ob & Kob)]. split; [exact Et|].
      destruct ob as [c k]. simpl in Kob. subst k. exists (mkObj c KStack). split; [apply Obs; auto | reflexivity].
    + destruct (i_thr_edge _ I x tr' Tx) as [Et (ob & Ob & Kob)]. split; [exact Et|].
      destruct ob as [c k]. simpl in Kob. subst k. exists (mkObj c KStack). split; [apply Obs; auto | reflexivity].
  - intros g Gg. rewrite Eg in Gg. destruct (i_glob _ I g Gg). split; [apply Lv|]; auto.
  - intros p n x Pp Sx. rewrite Esl in Sx. destruct (i_slot _ I p n x Pp Sx). split; [apply Lv|]; auto.
  - rewrite Ecu. exact (i_cur0 _ I).
  - rewrite Ecu, Ec, Es. destruct (Nat.eqb_spec t (cur s 0)).
    + destruct (Hcur e) as (Hh & Hd & (c & Hc & Cc & Sc) & Pr & Dk & Al & Su).
      exists (f tr), c. rewrite Thr, <- e, Nat.eqb_refl, T. simpl. repeat split; auto.
    + destruct (Hoth n) as (_ & Ga & Gs). destruct (i_holder _ I) as (tr0 & c & T0' & R).
      exists tr0, c. rewrite Thr. destruct (Nat.eqb_spec (cur s 0) t); [congruence|].
      rewrite Ga, Gs. split; [exact T0'|exact R].
  - intros x tr' Tx Nx Qx. rewrite Ecu in Nx. rewrite Thr in Tx. destruct (Nat.eqb_spec x t).
    + subst x. rewrite T in Tx. injection Tx as <-. destruct (Hoth Nx) as (Hl & _). exact Hl.
    + now apply (i_heapless _ I x).
  - rewrite Er. exact (i_rem _ I).
  - rewrite Ep. exact (i_pin _ I).
  - intros x tr' Tx Px. rewrite Es. rewrite Thr in Tx. destruct (Nat.eqb_spec x t).
    + subst x. rewrite T in Tx. injection Tx as <-. rewrite Hst.
      destruct (i_stack _ I t tr T (Hpr Px)) as (ob & Ob & Sob).
      destruct (i_thr_edge _ I t tr T) as [_ (ob' & Ob' & Kob)]. rewrite Ob in Ob'. injection Ob' as <-.
      destruct ob as [c k]. simpl in *. subst k. exists (mkObj c KStack). split; [apply Obs; auto|exact Sob].
    + destruct (i_stack _ I x tr' Tx Px) as (ob & Ob & Sob).
      destruct (i_thr_edge _ I x tr' Tx) as [_ (ob' & Ob' & Kob)]. rewrite Ob in Ob'. injection Ob' as <-.
      destruct ob as [c k]. simpl in *. subst k. exists (mkObj c KStack). split; [apply Obs; auto|exact Sob].
  - intros o1 o2 ob1 ob2 E1 E2 Ec' S1. rewrite Es in S1.
    destruct (Ch _ _ E1) as (ob1' & E1' & C1). destruct (Ch _ _ E2) as (ob2' & E2' & C2).
    apply (i_single _ I o1 o2 ob1' ob2'); auto; congruence.
  - intros x tr' Tx. rewrite Thr in Tx. destruct (Nat.eqb_spec x t).
    + subst x. rewrite T in Tx. injection Tx as <-. exact Hpre.
    + exact (i_pre _ I x tr' Tx).
Qed.

Lemma inv_count s n : Inv s -> Inv (count s 0 n).
Proof.
  intro I. destruct (inv_holder_ok s I) as (tr & T & Hh & Hd & Hc & Pr & Dk & Al & Su).
  eapply (inv_map_thr_ext s _ (cur s 0) (add_alloc n) tr I T (i_cur0 _ I)); try reflexivity.
  1: { intros _. unfold holder_ok, add_alloc; simpl. repeat split; auto; try lia. }
  1: { intro N; congruence. }
  all: unfold add_alloc; simpl; first [exact (i_pre _ I _ _ T) | auto].
Qed.

Lemma inv_with_chunk s c : Inv s -> chk s c = Some H -> single s c = false ->
  Inv (map_thr s (cur s 0) (with_chunk c)).
Proof.
  intros I Cc Sc. destruct (inv_holder_ok s I) as (tr & T & Hh & Hd & Hc & Pr & Dk & Al & Su).
  eapply (inv_map_thr_ext s _ (cur s 0) (with_chunk c) tr I T (i_cur0 _ I)); try reflexivity.
  1: { intros _. unfold holder_ok, with_chunk; simpl. repeat split; eauto. }
  1: { intro N; congruence. }
  all: unfold with_chunk; simpl; first [exact (i_pre _ I _ _ T) | auto].
Qed.

Lemma inv_with_depth s t d tr : Inv s -> thr s t = Some tr -> ~ isQ t -> (t = cur s 0 -> d = 0) ->
  Inv (map_thr s t (with_depth d)).
Proof.
  intros I T Qt Hd0.
  eapply (inv_map_thr_ext s _ t (with_depth d) tr I T Qt); try reflexivity.
  1: { intros E. subst t. rewrite (Hd0 eq_refl). destruct (inv_holder_ok s I) as (tr' & T' & Hh & Hd & Hc & Pr & Dk & Al & Su). rewrite T in T'. injection T' as <-. unfold holder_ok, with_depth; simpl. repeat split; eauto. }
  1: { intros N. destruct (i_heapless _ I t tr T N Qt) as (Hh & Hc & Ha & Hs & Hk). unfold heapless_ok, with_depth; simpl. repeat split; auto. }
  all: unfold with_depth; simpl; first [exact (i_pre _ I _ _ T) | auto].
Qed.

(** A thread gets a new stack: a stack object in a single-object chunk. *)
Lemma inv_restack s t so tr cs :
  Inv s -> thr s t = Some tr -> ~ isQ t -> objs s so = Some (mkObj cs KStack) ->
  single s cs = true -> ~ isQ so -> Inv (restack s t so).
Proof.
  intros I T Qt Os Ss Qso.
  assert (Lso : live s so) by (unfold live; congruence).
  assert (Nst : so <> t) by (intro E; subst; unfold thr in T; rewrite Os in T; discriminate).
  set (s1 := set_out s t (fun b => b = so)).
  assert (Thr : forall x, thr (restack s t so) x = if Nat.eqb x t then option_map (with_stack so) (thr s x) else thr s x).
  { intro x. unfold restack. rewrite map_thr_thr. reflexivity. }
  assert (Lv : forall x, live (restack s t so) x <-> live s x) by (intro; unfold restack; rewrite map_thr_live; tauto).
  assert (Hf : forall x, hof (restack s t so) x = hof s x) by (intro; unfold restack; rewrite map_thr_hof; reflexivity).
  assert (Ed : forall a b, edge (restack s t so) a b <-> (if Nat.eqb a t then b = so else edge s a b)) by reflexivity.
  assert (Obs : forall x c, objs s x = Some (mkObj c KStack) -> objs (restack s t so) x = Some (mkObj c KStack)).
  { intros x c E. unfold restack. apply map_thr_objs_stack. exact E. }
  assert (Ch : forall x ob, objs (restack s t so) x = Some ob -> exists ob0, objs s x = Some ob0 /\ o_chunk ob = o_chunk ob0).
  { intros x ob E. unfold restack in E. apply map_thr_chunk in E as (ob0 & E0 & C0 & _). eauto. }
  constructor; try inv_same I.
  - intros p Hp. destruct (i_q _ I p Hp) as (Cp & (tq & Tq & Hq & Sq & Pq) & Hf1 & Hf2 & Ne).
    assert (Nq1 : qthread p <> t) by (intro E; apply Qt; rewrite <- E; now apply inv_qthread_isQ).
    assert (Nq2 : qstack p <> t) by (intro E; apply Qt; rewrite <- E; now apply inv_qstack_isQ).
    rewrite !Hf. split; [exact Cp|]. split.
    + exists tq. rewrite Thr. destruct (Nat.eqb_spec (qthread p) t); [congruence|]. tauto.
    + split; [auto|]. split; [auto|]. intros b Eb. apply (proj1 (Ed _ _)) in Eb.
      rewrite (proj2 (Nat.eqb_neq (qstack p) t) Nq2) in Eb. exact (Ne b Eb).
  - intros x Lx Qx. rewrite Hf. apply (i_inH _ I); [apply Lv|]; auto.
  - intros a b Eab La. apply (proj1 (Ed _ _)) in Eab. apply Lv in La. destruct (Nat.eqb_spec a t).
    + subst b. split; [apply Lv; auto| intro; contradiction].
    + destruct (i_edge _ I a b Eab La). split; [apply Lv|]; auto.
  - intros x tr' Tx. rewrite Thr in Tx. destruct (Nat.eqb_spec x t) as [Ex|Nx].
    + subst x. rewrite T in Tx. injection Tx as <-. split.
      * intro b. simpl. split; intro X.
        -- apply (proj1 (Ed _ _)) in X. rewrite Nat.eqb_refl in X. exact X.
        -- apply (proj2 (Ed _ _)). rewrite Nat.eqb_refl. exact X.
      * exists (mkObj cs KStack). split; [apply Obs; auto|reflexivity].
    + destruct (i_thr_edge _ I x tr' Tx) as [Et (ob & Ob & Kob)]. split.
      * intro b. split; intro X.
        -- apply (proj1 (Ed _ _)) in X. rewrite (proj2 (Nat.eqb_neq _ _) Nx) in X. apply Et. exact X.
        -- apply (proj2 (Ed _ _)). rewrite (proj2 (Nat.eqb_neq _ _) Nx). apply Et. exact X.
      * destruct ob as [c k]. simpl in Kob. subst k. exists (mkObj c KStack). split; [apply Obs; auto|reflexivity].
  - intros g Gg. destruct (i_glob _ I g Gg). split; [apply Lv|]; auto.
  - intros p n x Pp Sx. destruct (i_slot _ I p n x Pp Sx). split; [apply Lv|]; auto.
  - destruct (i_holder _ I) as (tr0 & c & T0' & Hh & Hd & Hc & Cc & Sc & Pr & Dk & Al & Su).
    change (cur (restack s t so) 0) with (cur s 0).
    exists (if Nat.eqb (cur s 0) t then with_stack so tr0 else tr0), c.
    rewrite Thr, T0'. destruct (Nat.eqb_spec (cur s 0) t); simpl; repeat split; auto.
  - intros x tr' Tx Nx Qx. rewrite Thr in Tx. destruct (Nat.eqb_spec x t).
    + subst x. rewrite T in Tx. injection Tx as <-. simpl.
      destruct (i_heapless _ I t tr T Nx Qx) as (A & B & C & D & E). repeat split; auto.
    + now apply (i_heapless _ I x).
  - intros x tr' Tx Px. rewrite Thr in Tx. destruct (Nat.eqb_spec x t).
    + subst x. rewrite T in Tx. injection Tx as <-. simpl. exists (mkObj cs KStack). split; [apply Obs; auto|exact Ss].
    + destruct (i_stack _ I x tr' Tx Px) as (ob & Ob & Sob).
      destruct (i_thr_edge _ I x tr' Tx) as [_ (ob' & Ob' & Kob)]. rewrite Ob in Ob'. injection Ob' as <-.
      destruct ob as [c k]. simpl in *. subst k. exists (mkObj c KStack). split; [apply Obs; auto|exact Sob].
  - intros o1 o2 ob1 ob2 E1 E2 Ec' S1. simpl in S1.
    destruct (Ch _ _ E1) as (ob1' & E1' & C1). destruct (Ch _ _ E2) as (ob2' & E2' & C2).
    apply (i_single _ I o1 o2 ob1' ob2'); auto; congruence.
  - intros x tr' Tx. rewrite Thr in Tx. destruct (Nat.eqb_spec x t).
    + subst x. rewrite T in Tx. injection Tx as <-. simpl. exact (i_pre _ I _ _ T).
    + exact (i_pre _ I x tr' Tx).
Qed.

End Inv.
