(** * Remembered sets, both pin kinds, and assumption G (added on 2026-12-03).

    A refinement of Walk.v's system ([stepw sched_sf]): a state of this file is a state of
    Walk.v plus

    - [rs]: the remembered sets.  An entry is an object's address and where it came from:
      [Some f], a down pointer from a source at depth [f] ([assign.c:190-201]), or [None],
      an entangled entry ([decheck.c:425-429], [hierarchical-heap-collection.c:1410-1415]).
      An entry sits in the remembered set of its object's heap ([assign.c:198-201],
      [hierarchical-heap.c:1399-1420]) and moves with it at joins ([hierarchical-heap.c],
      [HM_appendRemSet]); so the model keeps no heap in the entry: its heap is its object's.
    - [pk]: the pin kind of each object, [true] for [PIN_ANY], [false] for [PIN_DOWN]
      (meaningful only while the object is pinned; [pin.c:96-103] for how it changes).
    - [ed]: the edges [make_entangled]'s walk went through: [(p, y)] when the walk reached
      [y] through a field of the immutable object [p] ([decheck.c:416-421]).  A ghost: the
      model has no pointers, but an immutable object's fields don't change, so the edge
      stays true while [p] is at that address.

    Every step of this file projects to a step of Walk.v ([xstep_base]), so every theorem of
    Walk.v holds of the [bs] part of a reachable state ([xreach_base]).

    The local collection's treatment of pinned objects ([hierarchical-heap-collection.c] at
    8fc581924):
    - phase 1 walks the remembered sets of the heaps in scope ([:412-422]); an entry whose
      object can be unpinned (unpin depth >= its depth) is dropped ([:1569], [:1602-1606]);
      a down-pointer entry from deeper than the unpin depth is dropped ([:1615]); every
      other entry keeps its object's chunk ([LGC_markAndScan], [:1431-1463]: the chunk goes
      to the pinned list, [:1445-1457]), and a kept [PIN_ANY] object gets a new entangled
      entry ([:1443], [:1402-1427]);
    - the scan of a kept object ([markAndAdd], [:1232-1331]) keeps every [PIN_ANY] object
      in scope it reaches, the same way ([:1300-1328]); [PIN_DOWN] objects are left to
      their own entries ([:1282-1288]);
    - a pinned object is never copied ([relocateObject], [:1062-1069];
      [forwardHHObjptr], [:1818-1824]); the chunks not in the pinned list are freed or
      retired ([:736-745]).
    Fork PR 45 (SalazarEspitia/mpl, [fork/fix-lgc-drop-pin-any] 929cfa14d) changes one
    thing: where [:1615] drops a down-pointer entry of a [PIN_ANY] object, it keeps the
    object ([LGC_markAndScan]) and so gives it an entangled entry.  [frule] picks the rule.

    The root of [make_entangled]'s walk gets an entangled entry when its pin kind changes,
    unless it was [PIN_DOWN] at 1 ([decheck.c:410], [:425], [:505]).  A [PIN_ANY] root whose
    unpin depth is lowered gets none.  [rrule] picks that rule ([RCode]), one that adds the
    entry whenever the root is managed ([RFixed], the first commit of the fork branch
    [fix-root-entry-rfixed]), or [RCode]'s entry and also one whenever the walk leaves the
    root pinned below its depth ([RGuard], that branch after its review of 2026-12-04).
    The walk's other objects get no entry ([decheck.c:410], [:416]).

    G, as proved here ([G_collect], [G_pinned_live]): with PR 45's rule and [RFixed] or
    [RGuard] (any root rule but [RCode]), a
    local collection never moves, unpins or frees an object in its scope that is pinned
    below its depth (unpin depth < the depth of its heap); and no free of any kind frees
    such an object's chunk.  G's other half ([G_other_half], [kp_kept]): every object pinned
    below its depth is reached from the remembered set, by an entry or through a chain of
    walk edges from one ([kp]); a collection whose scope holds the object keeps it
    ([kept]).  PinsRuns.v has the runs where it fails with [FMain] (issue 282) and with
    [RCode]. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve Theorems Runs Cap Walk.

(** ** The state *)

(** [FMain]: [hierarchical-heap-collection.c:1615] on main 8fc581924.  [FPR45]: fork PR 45. *)
Inductive frule := FMain | FPR45.
(** [RCode]: the root's entry as at [decheck.c:425].  [RFixed]: an entry whenever the root
    is managed and isn't [PIN_DOWN] at 1.  [RGuard] (added 2026-12-04): [RCode]'s entry, and
    also one when the root's new unpin depth is below its depth, unless it was [PIN_DOWN]
    at 1 (fix-root-entry-rfixed 076b8f6c2: [pinChange || unpinDepth < depth]). *)
Inductive rrule := RCode | RFixed | RGuard.

Record xst := mkx {
  bs : state;
  rs : list (nat * option nat);
  pk : nat -> bool;
  ed : list (nat * nat)
}.

Definition dep (s : state) (a : nat) : nat := cdep (chunk_of s a).
Definition own (s : state) (a : nat) : nat := cown (chunk_of s a).
Definition pinof (s : state) (a : nat) : option nat :=
  match wd s a with WObj _ p => p | _ => None end.

(** Pinned below its depth: [unpinDepthOf(op) < opDepth] ([:1818]). *)
Definition pb (s : state) (a : nat) : Prop := exists ud, pinof s a = Some ud /\ ud < dep s a.

(** The walk's edge [(p, y)] through an up or internal pointer: [y] is no deeper than [p],
    and in [p]'s chain or ancestor data for it ([in_chain] of Walk.v, for [p]'s owner). *)
Definition AC (s : state) (p y : nat) : Prop :=
  dep s y <= dep s p /\ (own s p = own s y \/ dep s y <= fd s (own s p) (own s y)).

(** A down-pointer entry from depth [f] keeps an object pinned at [ud] when [f <= ud]
    ([:1615]); with PR 45 it keeps a [PIN_ANY] object in any case. *)
Definition keepf (rl : frule) (K : nat -> bool) (y f ud : nat) : Prop :=
  f <= ud \/ (rl = FPR45 /\ K y = true).

(** G's other half, as it holds: the object is reached from the remembered set. *)
Inductive kp (rl : frule) (x : xst) : nat -> Prop :=
| kp_ent y : In (y, None) (rs x) -> pk x y = true -> kp rl x y
| kp_down y f ud :
    In (y, Some f) (rs x) -> pinof (bs x) y = Some ud -> keepf rl (pk x) y f ud -> kp rl x y
| kp_anc p y udp udy :
    In (p, y) (ed x) -> pinof (bs x) p = Some udp -> pinof (bs x) y = Some udy -> udp <= udy ->
    AC (bs x) p y -> pk x y = true -> kp rl x p -> kp rl x y.

Definition infrom (s : state) (T m y : nat) : bool := in_from s T m (chunk_of s y).

(** What a local collection of [T] at depths [m .. cur T] keeps, at least: phase 1's entries
    and the scan of what they keep. *)
Inductive kept (rl : frule) (x : xst) (T m : nat) : nat -> Prop :=
| ke_ent y :
    In (y, None) (rs x) -> infrom (bs x) T m y = true -> pb (bs x) y -> kept rl x T m y
| ke_down y f ud :
    In (y, Some f) (rs x) -> infrom (bs x) T m y = true ->
    pinof (bs x) y = Some ud -> ud < dep (bs x) y -> keepf rl (pk x) y f ud -> kept rl x T m y
| ke_mark p y :
    kept rl x T m p -> In (p, y) (ed x) -> (exists o q, wd (bs x) p = WObj o q) ->
    infrom (bs x) T m y = true -> pb (bs x) y -> pk x y = true -> kept rl x T m y.

(** The remembered sets after the collection: untouched outside its scope; in it, the
    down-pointer entries that pass [:1615] for objects still pinned below their depth
    ([:1640]), and one entangled entry for each kept [PIN_ANY] object ([:1410-1415]). *)
Definition rs_after (rl : frule) (x : xst) (T m : nat) (R' : list (nat * option nat)) : Prop :=
  forall y f, In (y, f) R' <->
    (In (y, f) (rs x) /\ infrom (bs x) T m y = false) \/
    (exists f' ud, f = Some f' /\ In (y, Some f') (rs x) /\ infrom (bs x) T m y = true /\
                   pinof (bs x) y = Some ud /\ ud < dep (bs x) y /\ f' <= ud) \/
    (f = None /\ kept rl x T m y /\ pk x y = true).

(** ** The steps *)

Definition pin_post (s : state) (a o : nat) (np : option nat) (E : list (loc * entry)) : state :=
  mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o np)) E (gc s) (fresh s).

Definition kupd (K : nat -> bool) (a : nat) (b : bool) : nat -> bool :=
  fun z => if Nat.eqb z a then b else K z.

(** [pinObjectInfo] with [PIN_DOWN] ([pin.c:96-103]): the new kind is [PIN_DOWN] if the
    unpin depth goes down or the object was unpinned, else the larger of the two. *)
Definition kind_down (K : nat -> bool) (a : nat) (pin : option nat) (f : nat) : bool :=
  match pin with None => false | Some ud => if f <? ud then false else K a end.

(** [assign.c:192]: an entry if the header changed or [dd] is the unpin depth. *)
Definition down_adds (pin : option nat) (f : nat) : bool :=
  match pin with None => true | Some ud => f <=? ud end.

(** [decheck.c:408], [:490-492]: the walk handles an object unless it is [PIN_ANY] at or
    below the depth. *)
Definition managed (K : nat -> bool) (a : nat) (pin : option nat) (u : nat) : Prop :=
  match pin with None => True | Some ud => K a = false \/ u < ud end.

(** [decheck.c:505] *)
Definition first_call (K : nat -> bool) (a : nat) (pin : option nat) : bool :=
  match pin with Some 1 => K a | _ => true end.

(** [pin.c:118-119]: the kind changes (to [PIN_ANY]). *)
Definition pin_change (K : nat -> bool) (a : nat) (pin : option nat) : bool :=
  match pin with None => true | Some _ => negb (K a) end.

(** [nu]: the root's new unpin depth; [d]: the depth of its heap. *)
Definition root_adds (rr : rrule) (K : nat -> bool) (a : nat) (pin : option nat) (nu d : nat) : bool :=
  first_call K a pin &&
  match rr with
  | RCode => pin_change K a pin
  | RFixed => true
  | RGuard => pin_change K a pin || (nu <? d)
  end.

Definition free_post (s : state) (c : nat) : state :=
  set_chk s (upd (chk s) c (mkchunk (cown (chk s c)) (cdep (chk s c)) Dead (clab (chk s c)))).

Inductive xstep (rl : frule) (rr : rrule) : xst -> xst -> Prop :=
| X_ents x L :
    (** every step of Walk.v that changes only the suspect entries *)
    stepw sched_sf (bs x) (set_ents (bs x) L) ->
    xstep rl rr x (mkx (set_ents (bs x) L) (rs x) (pk x) (ed x))
| X_alloc x t :
    active (bs x) t -> xstep rl rr x (mkx (alloc_post (bs x) t) (rs x) (pk x) (ed x))
| X_alloc_in x t c :
    active (bs x) t -> cst (chk (bs x) c) = Live -> cown (chk (bs x) c) = t ->
    xstep rl rr x (mkx (alloc_in_post (bs x) c) (rs x) (pk x) (ed x))
| X_fork_local x t p b :
    thr (bs x) t = Some p ->
    xstep rl rr x (mkx (set_thr (bs x) (upd (thr (bs x)) t (Some (p ++ [b])))) (rs x) (pk x) (ed x))
| X_fork_steal x t t' p :
    thr (bs x) t = Some p -> thr (bs x) t' = None ->
    xstep rl rr x (mkx (set_thr (bs x) (upd (upd (thr (bs x)) t (Some (p ++ [false]))) t' (Some (p ++ [true]))))
                       (rs x) (pk x) (ed x))
| X_join_local x t p b :
    thr (bs x) t = Some (p ++ [b]) ->
    (forall y py, y <> t -> thr (bs x) y = Some py -> ~ prefix p py) ->
    out_ok (bs x) (Nat.eqb t) (S (length p)) ->
    xstep rl rr x (mkx (join_post (bs x) (Nat.eqb t) t p (S (length p))) (rs x) (pk x) (ed x))
| X_join_steal x p c q :
    thr (bs x) p = Some (q ++ [false]) -> thr (bs x) c = Some (q ++ [true]) ->
    out_ok (bs x) (fun y => Nat.eqb p y || Nat.eqb c y) (S (length q)) ->
    xstep rl rr x (mkx (join_post (bs x) (fun y => Nat.eqb p y || Nat.eqb c y) p q (S (length q)))
                       (rs x) (pk x) (ed x))
| X_pindown x a o pin f E :
    (** the write barrier's down pointer: the source at depth [f] ([assign.c:182-201]) *)
    stepw sched_sf (bs x) (pin_post (bs x) a o (Some (newpin pin f)) E) ->
    wd (bs x) a = WObj o pin -> cst (chunk_of (bs x) a) = Live ->
    xstep rl rr x (mkx (pin_post (bs x) a o (Some (newpin pin f)) E)
                       (if down_adds pin f then (a, Some f) :: rs x else rs x)
                       (kupd (pk x) a (kind_down (pk x) a pin f)) (ed x))
| X_root x a o pin u E :
    (** the root of [make_entangled]'s walk, pinned [PIN_ANY] at [min(old, u)] *)
    stepw sched_sf (bs x) (pin_post (bs x) a o (Some (newpin pin u)) E) ->
    wd (bs x) a = WObj o pin -> cst (chunk_of (bs x) a) = Live -> 1 <= u -> managed (pk x) a pin u ->
    xstep rl rr x (mkx (pin_post (bs x) a o (Some (newpin pin u)) E)
                       (if root_adds rr (pk x) a pin (newpin pin u) (dep (bs x) a)
                        then (a, None) :: rs x else rs x)
                       (kupd (pk x) a true) (ed x))
| X_child x p y o pin v E :
    (** an object the walk at depth [v] reaches through a field of [p], which the walk
        handled: [p] is [PIN_ANY] at [min(old, v) <= v] ([decheck.c:416-421] passes the same
        depth to the fields); through an up or internal pointer ([AC]), or through a down
        pointer, whose object then has an entry (premise D, G-NOTES.md) *)
    stepw sched_sf (bs x) (pin_post (bs x) y o (Some (newpin pin v)) E) ->
    wd (bs x) y = WObj o pin -> cst (chunk_of (bs x) y) = Live ->
    p <> y -> (exists vp, pinof (bs x) p = Some vp /\ vp <= v) -> pk x p = true -> managed (pk x) y pin v ->
    (AC (bs x) p y \/ (dep (bs x) p < dep (bs x) y /\ exists f, In (y, f) (rs x))) ->
    xstep rl rr x (mkx (pin_post (bs x) y o (Some (newpin pin v)) E) (rs x) (kupd (pk x) y true)
                       ((p, y) :: ed x))
| X_collect x T m cp up fate R' :
    (** a local collection: every chunk with an object it keeps stays ([:1445-1457], [:805]) *)
    collect_pre (bs x) T m cp up ->
    (forall y, kept rl x T m y -> fate (ach (bs x) y) = Live) ->
    rs_after rl x T m R' ->
    xstep rl rr x (mkx (collect_post (bs x) T m cp up fate) R' (pk x) (ed x))
| X_free x c :
    (** any other free (EBR, the concurrent collection's sweep): premise C, below *)
    cst (chk (bs x) c) <> Dead -> (forall y, ach (bs x) y = c -> ~ pb (bs x) y) ->
    xstep rl rr x (mkx (free_post (bs x) c) (rs x) (pk x) (ed x)).

Definition x0 : xst := mkx s0 [] (fun _ => false) [].

Inductive xreachable (rl : frule) (rr : rrule) : xst -> Prop :=
| xr_init : xreachable rl rr x0
| xr_step x x' : xreachable rl rr x -> xstep rl rr x x' -> xreachable rl rr x'.

(** ** Every step is a step of Walk.v *)

Theorem xstep_base rl rr x x' : xstep rl rr x x' -> stepw sched_sf (bs x) (bs x').
Proof.
  intros H; destruct H; simpl; auto.
  - apply W_step, C_step, SAlloc; auto.
  - apply W_step, C_step. eapply SAllocIn; eauto.
  - apply W_step, C_step. eapply SForkLocal; eauto.
  - apply W_step, C_step. eapply SForkSteal; eauto.
  - apply W_step, C_step. eapply SJoinLocal; eauto.
  - apply W_step, C_step. eapply SJoinSteal; eauto.
  - apply W_step, C_step. eapply SCollect; eauto.
  - apply W_step, C_step. apply SFree; auto.
Qed.

Theorem xreach_base rl rr x : xreachable rl rr x -> reachablew sched_sf (bs x).
Proof.
  intros H. induction H; [apply rw_init | eapply rw_step; [exact IHxreachable | eapply xstep_base; eauto]].
Qed.

(** ** The invariant *)

Record XInv (rl : frule) (x : xst) : Prop := {
  x_inv : Inv (bs x);
  x_ach : forall a o p, wd (bs x) a = WObj o p -> ach (bs x) a < fresh (bs x);
  x_G : forall y, pb (bs x) y -> cst (chunk_of (bs x) y) = Live /\ kp rl x y
}.

Lemma xinv_init rl : XInv rl x0.
Proof.
  constructor; simpl.
  - apply inv_init.
  - intros a o p H; discriminate.
  - intros y [ud [H _]]. unfold pinof in H; simpl in H. discriminate.
Qed.

(** ** Small facts *)

Lemma pinof_obj s a ud : pinof s a = Some ud -> exists o, wd s a = WObj o (Some ud).
Proof. unfold pinof. destruct (wd s a); try discriminate. intros ->. eauto. Qed.

Lemma pb_obj s a : pb s a -> exists o ud, wd s a = WObj o (Some ud) /\ ud < dep s a.
Proof. intros [ud [H1 H2]]. destruct (pinof_obj s a ud H1) as [o Ho]. eauto. Qed.

Lemma nopb_fresh s : Inv s -> ~ pb s (fresh s).
Proof.
  intros HI Hp. destruct (pb_obj s _ Hp) as [o [ud [Hw _]]].
  pose proof (wobj_lt_fresh s _ _ _ HI Hw). lia.
Qed.

Lemma pb_ach rl x a : XInv rl x -> pb (bs x) a -> ach (bs x) a < fresh (bs x).
Proof. intros HX Hp. destruct (pb_obj _ _ Hp) as [o [ud [Hw _]]]. exact (x_ach rl x HX _ _ _ Hw). Qed.

Lemma pb_lt rl x a : XInv rl x -> pb (bs x) a -> a < fresh (bs x).
Proof. intros HX Hp. destruct (pb_obj _ _ Hp) as [o [ud [Hw _]]]. exact (wobj_lt_fresh _ _ _ _ (x_inv rl x HX) Hw). Qed.

Lemma pb_active rl x a : XInv rl x -> pb (bs x) a -> active (bs x) (own (bs x) a).
Proof.
  intros HX Hp. destruct (x_G rl x HX a Hp) as [Hl _].
  destruct (i_chunk _ (x_inv rl x HX) (ach (bs x) a)) as [A _].
  - unfold chunk_of in Hl. rewrite Hl. discriminate.
  - exact A.
Qed.

(** An anchor is pinned below its depth when its object is. *)
Lemma anchor_pb s p y udp udy :
  pinof s p = Some udp -> pinof s y = Some udy -> udp <= udy -> AC s p y -> pb s y -> pb s p.
Proof.
  intros Hp Hy Hle [Hd _] [ud [E Hlt]]. rewrite Hy in E. injection E as <-.
  exists udp. split; [exact Hp | lia].
Qed.

(** A [PIN_DOWN] object is reached from the remembered set only by a down-pointer entry
    from no deeper than its unpin depth. *)
Lemma kp_down_kind rl x y :
  kp rl x y -> pk x y = false -> exists f ud, In (y, Some f) (rs x) /\ pinof (bs x) y = Some ud /\ f <= ud.
Proof.
  intros H Hk. destruct H as [y Hin E | y f ud Hin Hp Hkf | p y udp udy _ _ _ _ _ E _];
    try congruence.
  exists f, ud. split; [exact Hin|]. split; [exact Hp|].
  destruct Hkf as [H|[_ E]]; [exact H | congruence].
Qed.

(** ** The frame lemma: what [kp] rests on, kept but for one object [z0] *)

Section Frame.
Variables (rl : frule) (x x' : xst) (z0 B : nat).
Hypothesis Hrs : forall y f, In (y, f) (rs x) -> In (y, f) (rs x').
Hypothesis Hed : forall e, In e (ed x) -> In e (ed x').
Hypothesis Hpk : forall z, z <> z0 -> pk x z = true -> pk x' z = true.
Hypothesis Hpin : forall z ud, z <> z0 -> pinof (bs x) z = Some ud -> ud < dep (bs x) z ->
                  pinof (bs x') z = Some ud.
Hypothesis Hac : forall p y, pb (bs x) p -> pb (bs x) y -> AC (bs x) p y -> AC (bs x') p y.
(** [z0] is either above every object of the derivation ([B]), or already done in [x']. *)
Hypothesis Hz0 : pb (bs x) z0 ->
  (forall ud, pinof (bs x) z0 = Some ud -> B <= ud) \/
  (kp rl x' z0 /\ forall ud, pinof (bs x) z0 = Some ud -> exists ud', pinof (bs x') z0 = Some ud' /\ ud' <= ud).

Lemma kp_frame y :
  kp rl x y -> y <> z0 -> pb (bs x) y -> (forall ud, pinof (bs x) y = Some ud -> ud < B) -> kp rl x' y.
Proof.
  intros H. induction H as [y Hin Hk | y f ud Hin Hp Hkf | p y udp udy Hin Hp Hy Hle Hac0 Hk Hkp IH];
    intros Hne Hpb HB.
  - apply kp_ent; auto.
  - destruct Hpb as [ud0 [E0 Hlt]]. rewrite Hp in E0. injection E0 as <-.
    apply (kp_down rl x' y f ud); auto.
    destruct Hkf as [H|[H1 H2]]; [left; exact H | right; split; auto].
  - assert (Hpp : pb (bs x) p) by exact (anchor_pb _ p y udp udy Hp Hy Hle Hac0 Hpb).
    destruct Hpb as [ud0 [E0 Hlt]]. rewrite Hy in E0. injection E0 as <-.
    assert (Hy' : pinof (bs x') y = Some udy) by (apply Hpin; auto).
    assert (Hac' : AC (bs x') p y) by (apply Hac; auto; exists udy; auto).
    destruct (Nat.eq_dec p z0) as [Ep|Ep].
    + subst p. destruct (Hz0 Hpp) as [HL|[Hk' Hud]].
      * specialize (HL udp Hp). specialize (HB udy Hy). lia.
      * destruct (Hud udp Hp) as [ud' [E' Hle']].
        apply (kp_anc rl x' z0 y ud' udy); auto. lia.
    + apply (kp_anc rl x' p y udp udy); auto.
      * apply Hpin; auto. destruct Hpp as [u0 [E1 H1]]. rewrite Hp in E1. injection E1 as <-. exact H1.
      * apply IH; auto. intros ud E. rewrite Hp in E. injection E as <-. specialize (HB udy Hy). lia.
Qed.

End Frame.

(** The frame lemma with nothing excepted. *)
Lemma kp_frame0 rl x x' y :
  Inv (bs x) ->
  (forall y f, In (y, f) (rs x) -> In (y, f) (rs x')) ->
  (forall e, In e (ed x) -> In e (ed x')) ->
  (forall z, pk x z = true -> pk x' z = true) ->
  (forall z ud, pinof (bs x) z = Some ud -> ud < dep (bs x) z -> pinof (bs x') z = Some ud) ->
  (forall p y, pb (bs x) p -> pb (bs x) y -> AC (bs x) p y -> AC (bs x') p y) ->
  kp rl x y -> pb (bs x) y -> kp rl x' y.
Proof.
  intros HI Hrs Hed Hpk Hpin Hac Hk Hpb.
  destruct Hpb as [ud [E Hlt]].
  apply (kp_frame rl x x' (fresh (bs x)) (S ud)); auto.
  - intros Hp. exfalso. exact (nopb_fresh _ HI Hp).
  - intro Ey. subst y. apply (nopb_fresh _ HI). exists ud. auto.
  - exists ud. auto.
  - intros ud' E'. rewrite E in E'. injection E' as <-. lia.
Qed.

(** ** Steps that change no pin and no remembered set *)

(** A step that keeps every object, chunk depth and owner, and changes the threads only so
    that the forks between owners of live chunks stay where they are. *)
Lemma xinv_frame rl x x' :
  XInv rl x -> Inv (bs x') ->
  (forall a o p, wd (bs x') a = WObj o p -> ach (bs x') a < fresh (bs x')) ->
  (forall y, pb (bs x') y -> pb (bs x) y) ->
  (forall y, pb (bs x) y -> cst (chunk_of (bs x) y) = Live -> cst (chunk_of (bs x') y) = Live) ->
  (forall z ud, pinof (bs x) z = Some ud -> ud < dep (bs x) z -> pinof (bs x') z = Some ud) ->
  (forall p y, pb (bs x) p -> pb (bs x) y -> AC (bs x) p y -> AC (bs x') p y) ->
  (forall y f, In (y, f) (rs x) -> In (y, f) (rs x')) ->
  (forall z, pk x z = true -> pk x' z = true) ->
  (forall e, In e (ed x) -> In e (ed x')) ->
  XInv rl x'.
Proof.
  intros HX HI' Hach Hpb Hlive Hpin Hac Er Ek Ee.
  constructor; auto.
  intros y Hy. pose proof (Hpb y Hy) as Hy0. destruct (x_G rl x HX y Hy0) as [Hl Hk].
  split; [exact (Hlive y Hy0 Hl)|].
  exact (kp_frame0 rl x x' y (x_inv rl x HX) Er Ee Ek Hpin Hac Hk Hy0).
Qed.

Lemma xinv_ents rl x L :
  XInv rl x -> stepw sched_sf (bs x) (set_ents (bs x) L) ->
  XInv rl (mkx (set_ents (bs x) L) (rs x) (pk x) (ed x)).
Proof.
  intros HX Hs. apply (xinv_frame rl x); cbn [bs rs pk ed]; auto.
  - exact (inv_stepw _ _ (x_inv rl x HX) Hs).
  - exact (x_ach rl x HX).
Qed.

Lemma xinv_alloc rl x t :
  XInv rl x -> active (bs x) t -> XInv rl (mkx (alloc_post (bs x) t) (rs x) (pk x) (ed x)).
Proof.
  intros HX Ht. pose proof (x_inv rl x HX) as HI.
  assert (Hobj : forall a o p, wd (bs x) a = WObj o p -> a <> fresh (bs x) /\ ach (bs x) a <> fresh (bs x)).
  { intros a o p Hw. pose proof (wobj_lt_fresh _ _ _ _ HI Hw). pose proof (x_ach rl x HX _ _ _ Hw). lia. }
  assert (Hpin : forall z, pinof (bs x) z <> None ->
            pinof (alloc_post (bs x) t) z = pinof (bs x) z /\ chunk_of (alloc_post (bs x) t) z = chunk_of (bs x) z).
  { intros z Hz. unfold pinof in Hz. destruct (wd (bs x) z) as [|o p|a g] eqn:Ew; try congruence.
    destruct (Hobj z o p Ew) as [H1 H2].
    unfold pinof, chunk_of, alloc_post; simpl; unfold upd.
    apply Nat.eqb_neq in H1. rewrite H1, Ew. split; [reflexivity|].
    apply Nat.eqb_neq in H2. rewrite H2. reflexivity. }
  apply (xinv_frame rl x); cbn [bs rs pk ed]; auto.
  - apply (inv_stepw _ _ HI). apply W_step, C_step, SAlloc. exact Ht.
  - intros a o p. unfold alloc_post; simpl; unfold upd.
    destruct (Nat.eqb a (fresh (bs x))) eqn:Ea; [intros _; apply Nat.eqb_eq in Ea; subst; lia|].
    intros Hw. pose proof (x_ach rl x HX _ _ _ Hw). lia.
  - intros y [ud [E Hlt]].
    assert (Hn : pinof (bs x) y <> None).
    { intros En. unfold pinof, alloc_post in E; simpl in E; unfold upd in E.
      destruct (Nat.eqb y (fresh (bs x))); simpl in E; [discriminate|]. unfold pinof in En. rewrite En in E. discriminate. }
    destruct (Hpin y Hn) as [E1 E2]. exists ud. unfold dep in *. rewrite E1 in E. rewrite E2 in Hlt. auto.
  - intros y Hy Hl. destruct Hy as [ud [E _]].
    destruct (Hpin y ltac:(rewrite E; discriminate)) as [_ E2]. rewrite E2. exact Hl.
  - intros z ud E _. destruct (Hpin z ltac:(rewrite E; discriminate)) as [E1 _]. rewrite E1. exact E.
  - intros p y Hp Hy [H1 H2].
    destruct Hp as [up [Ep _]], Hy as [uy [Ey _]].
    destruct (Hpin p ltac:(rewrite Ep; discriminate)) as [_ Cp].
    destruct (Hpin y ltac:(rewrite Ey; discriminate)) as [_ Cy].
    unfold AC, dep, own. rewrite Cp, Cy. exact (conj H1 H2).
Qed.

Lemma xinv_alloc_in rl x t c :
  XInv rl x -> active (bs x) t -> cst (chk (bs x) c) = Live -> cown (chk (bs x) c) = t ->
  XInv rl (mkx (alloc_in_post (bs x) c) (rs x) (pk x) (ed x)).
Proof.
  intros HX Ht Hc Ho. pose proof (x_inv rl x HX) as HI.
  assert (Hcn : c < fresh (bs x)) by (apply (live_lt_fresh _ _ HI); rewrite Hc; discriminate).
  assert (Hobj : forall a o p, wd (bs x) a = WObj o p -> a <> fresh (bs x)).
  { intros a o p Hw. pose proof (wobj_lt_fresh _ _ _ _ HI Hw). lia. }
  assert (Hpin : forall z, pinof (bs x) z <> None ->
            pinof (alloc_in_post (bs x) c) z = pinof (bs x) z /\
            chunk_of (alloc_in_post (bs x) c) z = chunk_of (bs x) z).
  { intros z Hz. unfold pinof in Hz. destruct (wd (bs x) z) as [|o p|a g] eqn:Ew; try congruence.
    pose proof (Hobj z o p Ew) as H1.
    unfold pinof, chunk_of, alloc_in_post; simpl; unfold upd.
    apply Nat.eqb_neq in H1. rewrite H1, Ew. split; reflexivity. }
  apply (xinv_frame rl x); cbn [bs rs pk ed]; auto.
  - apply (inv_stepw _ _ HI). apply W_step, C_step. eapply SAllocIn; eauto.
  - intros a o p. unfold alloc_in_post; simpl; unfold upd.
    destruct (Nat.eqb a (fresh (bs x))) eqn:Ea; [intros _; lia|].
    intros Hw. pose proof (x_ach rl x HX _ _ _ Hw). lia.
  - intros y [ud [E Hlt]].
    assert (Hn : pinof (bs x) y <> None).
    { intros En. unfold pinof, alloc_in_post in E; simpl in E; unfold upd in E.
      destruct (Nat.eqb y (fresh (bs x))); simpl in E; [discriminate|]. unfold pinof in En. rewrite En in E. discriminate. }
    destruct (Hpin y Hn) as [E1 E2]. exists ud. unfold dep in *. rewrite E1 in E. rewrite E2 in Hlt. auto.
  - intros y Hy Hl. destruct Hy as [ud [E _]].
    destruct (Hpin y ltac:(rewrite E; discriminate)) as [_ E2]. rewrite E2. exact Hl.
  - intros z ud E _. destruct (Hpin z ltac:(rewrite E; discriminate)) as [E1 _]. rewrite E1. exact E.
  - intros p y Hp Hy [H1 H2].
    destruct Hp as [up [Ep _]], Hy as [uy [Ey _]].
    destruct (Hpin p ltac:(rewrite Ep; discriminate)) as [_ Cp].
    destruct (Hpin y ltac:(rewrite Ey; discriminate)) as [_ Cy].
    unfold AC, dep, own. rewrite Cp, Cy. exact (conj H1 H2).
Qed.

(** Forks: the forks between old threads stay where they are. *)
Lemma xinv_fork rl x f :
  XInv rl x -> Inv (set_thr (bs x) f) ->
  (forall a b, a <> b -> active (bs x) a -> active (bs x) b -> fd (set_thr (bs x) f) a b = fd (bs x) a b) ->
  XInv rl (mkx (set_thr (bs x) f) (rs x) (pk x) (ed x)).
Proof.
  intros HX HI' Hfd. apply (xinv_frame rl x); cbn [bs rs pk ed]; auto.
  - exact (x_ach rl x HX).
  - intros p y Hp Hy [H1 H2]. split; [exact H1|].
    destruct H2 as [E|E]; [left; exact E|].
    destruct (Nat.eq_dec (own (bs x) p) (own (bs x) y)) as [Eo|Eo]; [left; exact Eo|].
    right. unfold own, dep in *. simpl.
    change (chunk_of (set_thr (bs x) f) p) with (chunk_of (bs x) p).
    change (chunk_of (set_thr (bs x) f) y) with (chunk_of (bs x) y).
    rewrite Hfd; auto; [exact (pb_active rl x p HX Hp) | exact (pb_active rl x y HX Hy)].
Qed.

Lemma xinv_fork_local rl x t p b :
  XInv rl x -> thr (bs x) t = Some p ->
  XInv rl (mkx (set_thr (bs x) (upd (thr (bs x)) t (Some (p ++ [b])))) (rs x) (pk x) (ed x)).
Proof.
  intros HX Ht. pose proof (x_inv rl x HX) as HI. apply xinv_fork; auto.
  - exact (inv_fork_local _ t p b HI Ht).
  - intros a c Hne Ha Hc. unfold fd. f_equal.
    assert (Hpath : forall z, path (set_thr (bs x) (upd (thr (bs x)) t (Some (p ++ [b])))) z =
                              if Nat.eqb z t then p ++ [b] else path (bs x) z).
    { intros z. unfold path; simpl; unfold upd. destruct (Nat.eqb z t); reflexivity. }
    rewrite !Hpath. exact (fd_fork_old _ t p [b] a c HI Ht Hne Ha Hc).
Qed.

Lemma xinv_fork_steal rl x t t' p :
  XInv rl x -> thr (bs x) t = Some p -> thr (bs x) t' = None ->
  XInv rl (mkx (set_thr (bs x) (upd (upd (thr (bs x)) t (Some (p ++ [false]))) t' (Some (p ++ [true]))))
               (rs x) (pk x) (ed x)).
Proof.
  intros HX Ht Ht'. pose proof (x_inv rl x HX) as HI. apply xinv_fork; auto.
  - exact (inv_fork_steal _ t t' p HI Ht Ht').
  - intros a c Hne Ha Hc.
    assert (Hold : forall z, active (bs x) z -> z <> t').
    { intros z Hz E. subst. unfold active in Hz. congruence. }
    assert (Hpath : forall z, z <> t' ->
              path (set_thr (bs x) (upd (upd (thr (bs x)) t (Some (p ++ [false]))) t' (Some (p ++ [true])))) z =
              if Nat.eqb z t then p ++ [false] else path (bs x) z).
    { intros z Hz. unfold path; simpl; unfold upd.
      destruct (Nat.eqb_spec z t'); [contradiction|]. destruct (Nat.eqb z t); reflexivity. }
    unfold fd. rewrite !Hpath by auto. f_equal. exact (fd_fork_old _ t p [false] a c HI Ht Hne Ha Hc).
Qed.

(** Joins: depths only go down, and a chain that joins goes with its anchors. *)
Lemma promote_mono F d1 d2 : d1 <= d2 -> promote F d1 <= promote F d2.
Proof.
  intros H. unfold promote.
  destruct (Nat.eqb_spec d1 (S F)), (Nat.eqb_spec d2 (S F)); lia.
Qed.

Lemma ac_join s J p0 q a y :
  J p0 = true ->
  (forall z pz, J z = true -> thr s z = Some pz -> exists b, pz = q ++ [b]) ->
  (forall z pz, J z = false -> thr s z = Some pz -> ~ prefix q pz) ->
  active s (own s a) -> active s (own s y) ->
  AC s a y -> AC (join_post s J p0 q (S (length q))) a y.
Proof.
  intros HJp HJ HnJ Aa Ay [Hd Ho].
  unfold AC, dep, own in *.
  change (chunk_of (join_post s J p0 q (S (length q))) a) with (mvchunk J p0 (S (length q)) (chunk_of s a)).
  change (chunk_of (join_post s J p0 q (S (length q))) y) with (mvchunk J p0 (S (length q)) (chunk_of s y)).
  unfold mvchunk.
  destruct (J (cown (chunk_of s a))) eqn:Ea, (J (cown (chunk_of s y))) eqn:Ey; simpl.
  - split; [apply promote_mono; exact Hd | left; reflexivity].
  - assert (Ho' : cdep (chunk_of s y) <= fd s (cown (chunk_of s a)) (cown (chunk_of s y))).
    { destruct Ho as [E|E]; [rewrite E in Ea; congruence | exact E]. }
    destruct (j_fd_mixed s J p0 q HJp HJ HnJ _ _ Ea Aa Ey Ay) as [Ef Hf].
    split.
    + unfold promote. destruct (Nat.eqb_spec (cdep (chunk_of s a)) (S (S (length q)))); lia.
    + right. rewrite <- Ef. exact Ho'.
  - assert (Ho' : cdep (chunk_of s y) <= fd s (cown (chunk_of s a)) (cown (chunk_of s y))).
    { destruct Ho as [E|E]; [rewrite E in Ea; congruence | exact E]. }
    destruct (j_fd_mixed s J p0 q HJp HJ HnJ _ _ Ey Ay Ea Aa) as [Ef Hf].
    pose proof (promote_le_self (S (length q)) (cdep (chunk_of s y))).
    split; [lia|]. right. rewrite fd_sym, <- Ef, fd_sym. lia.
  - split; [exact Hd|]. destruct Ho as [E|E]; [left; exact E|].
    right. rewrite j_fd_nJ; auto.
Qed.

Lemma xinv_join rl x J p0 q bp :
  XInv rl x -> J p0 = true -> thr (bs x) p0 = Some (q ++ [bp]) ->
  (forall z pz, J z = true -> thr (bs x) z = Some pz -> exists b, pz = q ++ [b]) ->
  (forall z pz, J z = false -> thr (bs x) z = Some pz -> ~ prefix q pz) ->
  out_ok (bs x) J (S (length q)) ->
  XInv rl (mkx (join_post (bs x) J p0 q (S (length q))) (rs x) (pk x) (ed x)).
Proof.
  intros HX HJp Hp HJ HnJ Hout. pose proof (x_inv rl x HX) as HI.
  set (F := S (length q)).
  assert (Hch : forall z, chunk_of (join_post (bs x) J p0 q F) z = mvchunk J p0 F (chunk_of (bs x) z))
    by reflexivity.
  assert (Hdep : forall z, dep (join_post (bs x) J p0 q F) z <= dep (bs x) z).
  { intros z. unfold dep. rewrite Hch. unfold mvchunk.
    destruct (J (cown (chunk_of (bs x) z))); simpl; [apply promote_le_self | lia]. }
  apply (xinv_frame rl x); cbn [bs rs pk ed]; auto.
  - exact (inv_join (bs x) J p0 q bp HI HJp Hp HJ HnJ Hout).
  - exact (x_ach rl x HX).
  - intros y [ud [E Hlt]]. exists ud. split; [exact E|]. specialize (Hdep y). lia.
  - intros y _ Hl. rewrite Hch. unfold mvchunk. destruct (J (cown (chunk_of (bs x) y))); simpl; exact Hl.
  - intros a y Ha Hy Hac. apply ac_join; auto; [exact (pb_active rl x a HX Ha) | exact (pb_active rl x y HX Hy)].
Qed.

Lemma xinv_join_local rl x t p b :
  XInv rl x -> thr (bs x) t = Some (p ++ [b]) ->
  (forall y py, y <> t -> thr (bs x) y = Some py -> ~ prefix p py) ->
  out_ok (bs x) (Nat.eqb t) (S (length p)) ->
  XInv rl (mkx (join_post (bs x) (Nat.eqb t) t p (S (length p))) (rs x) (pk x) (ed x)).
Proof.
  intros HX Ht Hn Hout. apply (xinv_join rl x (Nat.eqb t) t p b); auto.
  - apply Nat.eqb_refl.
  - intros y py Hy Ey. apply Nat.eqb_eq in Hy. subst. rewrite Ht in Ey. inversion Ey; eauto.
  - intros z pz Hz Ez. apply Nat.eqb_neq in Hz. apply (Hn z); auto.
Qed.

Lemma xinv_join_steal rl x p c q :
  XInv rl x -> thr (bs x) p = Some (q ++ [false]) -> thr (bs x) c = Some (q ++ [true]) ->
  out_ok (bs x) (fun y => Nat.eqb p y || Nat.eqb c y) (S (length q)) ->
  XInv rl (mkx (join_post (bs x) (fun y => Nat.eqb p y || Nat.eqb c y) p q (S (length q))) (rs x) (pk x) (ed x)).
Proof.
  intros HX Hp Hc Hout. pose proof (x_inv rl x HX) as HI.
  apply (xinv_join rl x _ p q false); auto.
  - rewrite Nat.eqb_refl. reflexivity.
  - intros y py Hy Ey. apply orb_true_iff in Hy as [Hy|Hy]; apply Nat.eqb_eq in Hy; subst.
    + rewrite Hp in Ey. inversion Ey; eauto.
    + rewrite Hc in Ey. inversion Ey; eauto.
  - intros z pz Hz Ez. apply orb_false_iff in Hz as [Hz1 Hz2].
    apply Nat.eqb_neq in Hz1. apply Nat.eqb_neq in Hz2.
    intros [r Er]. subst pz. destruct r as [|b r].
    + rewrite app_nil_r in Ez. apply (i_pf _ HI z p q (q ++ [false])); auto. apply prefix_app.
    + destruct b.
      * apply (i_pf _ HI c z (q ++ [true]) (q ++ true :: r)); auto. exists r. rewrite <- app_assoc. reflexivity.
      * apply (i_pf _ HI p z (q ++ [false]) (q ++ false :: r)); auto. exists r. rewrite <- app_assoc. reflexivity.
Qed.

(** Frees: premise C keeps every chunk with an object pinned below its depth. *)
Lemma xinv_free rl x c :
  XInv rl x -> cst (chk (bs x) c) <> Dead -> (forall y, ach (bs x) y = c -> ~ pb (bs x) y) ->
  XInv rl (mkx (free_post (bs x) c) (rs x) (pk x) (ed x)).
Proof.
  intros HX Hc Hnot. pose proof (x_inv rl x HX) as HI.
  assert (Hch : forall z, chunk_of (free_post (bs x) c) z =
            if Nat.eqb (ach (bs x) z) c
            then mkchunk (cown (chk (bs x) c)) (cdep (chk (bs x) c)) Dead (clab (chk (bs x) c))
            else chunk_of (bs x) z).
  { intros z. unfold chunk_of, free_post; simpl; unfold upd. reflexivity. }
  assert (Hdo : forall z, dep (free_post (bs x) c) z = dep (bs x) z /\ own (free_post (bs x) c) z = own (bs x) z).
  { intros z. unfold dep, own. rewrite Hch. destruct (Nat.eqb_spec (ach (bs x) z) c) as [E|E]; simpl; [|auto].
    unfold chunk_of. rewrite E. auto. }
  apply (xinv_frame rl x); cbn [bs rs pk ed]; auto.
  - apply (inv_stepw _ _ HI). apply W_step, C_step, SFree. exact Hc.
  - exact (x_ach rl x HX).
  - intros y [ud [E Hlt]]. exists ud. split; [exact E|]. destruct (Hdo y) as [D _]. rewrite <- D. exact Hlt.
  - intros y Hy Hl. rewrite Hch. destruct (Nat.eqb_spec (ach (bs x) y) c) as [E|E]; [|exact Hl].
    exfalso. exact (Hnot y E Hy).
  - intros p y _ _ [H1 H2]. unfold AC. rewrite !(proj1 (Hdo _)), !(proj2 (Hdo _)). exact (conj H1 H2).
Qed.

(** ** Pins *)

Lemma pin_pinof s a o np E z :
  pinof (pin_post s a o np E) z = if Nat.eqb z a then np else pinof s z.
Proof. unfold pinof, pin_post; simpl; unfold upd. destruct (Nat.eqb z a); reflexivity. Qed.

(** A pin step: one object's unpin depth goes down (or it gets one), nothing else of the
    base changes but suspect entries; the remembered set and the edges only grow; only that
    object's kind may go from [PIN_ANY] to [PIN_DOWN]. *)
Lemma xinv_pin rl x a o pin np E R' K' D' :
  XInv rl x -> Inv (pin_post (bs x) a o np E) -> wd (bs x) a = WObj o pin ->
  cst (chunk_of (bs x) a) = Live ->
  (forall ud, pin = Some ud -> exists ud', np = Some ud' /\ ud' <= ud) ->
  (forall y f, In (y, f) (rs x) -> In (y, f) R') ->
  (forall e, In e (ed x) -> In e D') ->
  (forall z, z <> a -> pk x z = true -> K' z = true) ->
  (pb (pin_post (bs x) a o np E) a -> kp rl (mkx (pin_post (bs x) a o np E) R' K' D') a) ->
  XInv rl (mkx (pin_post (bs x) a o np E) R' K' D').
Proof.
  intros HX HI' Hw Hl Hdown Hrs Hed Hpk Ha.
  set (x' := mkx (pin_post (bs x) a o np E) R' K' D').
  assert (Hpin : forall z, z <> a -> pinof (bs x') z = pinof (bs x) z).
  { intros z Hz. simpl. rewrite pin_pinof. apply Nat.eqb_neq in Hz. rewrite Hz. reflexivity. }
  constructor.
  - exact HI'.
  - intros z o' p'. simpl. unfold upd.
    destruct (Nat.eqb_spec z a) as [->|Hne]; [intros _; exact (x_ach rl x HX _ _ _ Hw)|].
    exact (x_ach rl x HX z o' p').
  - intros y Hy. destruct (Nat.eq_dec y a) as [->|Hne].
    + split; [exact Hl | exact (Ha Hy)].
    + assert (Hy0 : pb (bs x) y).
      { destruct Hy as [ud [E1 H1]]. exists ud. rewrite <- (Hpin y Hne). auto. }
      destruct (x_G rl x HX y Hy0) as [Hly Hk]. split; [exact Hly|].
      destruct Hy0 as [udy [Ey Hlty]].
      apply (kp_frame rl x x' a (S udy)); auto.
      * intros z ud Hz E1 _. rewrite (Hpin z Hz). exact E1.
      * intros Hpa. right. destruct Hpa as [ua [Ea Hla]]. split.
        -- apply Ha. unfold pinof in Ea. rewrite Hw in Ea. subst pin.
           destruct (Hdown ua eq_refl) as [ud' [En Hle]]. exists ud'. simpl.
           rewrite pin_pinof, Nat.eqb_refl. split; [exact En|]. unfold dep, chunk_of in *. simpl. lia.
        -- intros ud Eu. unfold pinof in Eu. rewrite Hw in Eu. subst pin.
           destruct (Hdown ud eq_refl) as [ud' [En Hle]]. exists ud'. simpl.
           rewrite pin_pinof, Nat.eqb_refl. auto.
      * exists udy. auto.
      * intros ud E1. rewrite Ey in E1. injection E1 as <-. lia.
Qed.


(** With [RFixed] or [RGuard], a root left pinned below its depth gets the entry that
    [first_call] allows. *)
Lemma root_adds_below rr K a pin nu d :
  rr <> RCode -> nu < d -> root_adds rr K a pin nu d = first_call K a pin.
Proof.
  intros Hr Hl. unfold root_adds. destruct rr; [congruence | apply andb_true_r |].
  apply Nat.ltb_lt in Hl. rewrite Hl, orb_true_r. apply andb_true_r.
Qed.

(** With [RGuard], a root in a heap at depth 1 gets an entry only where [RCode] gives one (on
    a pin-type change): no unpin depth (at least 1) is below depth 1.  So the debug assertion
    after the entry ([decheck.c:429] on main) runs in [RCode]'s cases only. *)
Theorem guard_root_heap K a pin nu :
  1 <= nu -> root_adds RGuard K a pin nu 1 = root_adds RCode K a pin nu 1.
Proof.
  intros H. unfold root_adds.
  assert (E : (nu <? 1) = false) by (apply Nat.ltb_ge; exact H).
  rewrite E, orb_false_r. reflexivity.
Qed.

(** The write barrier's down pointer.  Holds for either rule. *)
Lemma xinv_pindown rl x a o pin f E :
  XInv rl x -> stepw sched_sf (bs x) (pin_post (bs x) a o (Some (newpin pin f)) E) ->
  wd (bs x) a = WObj o pin -> cst (chunk_of (bs x) a) = Live ->
  XInv rl (mkx (pin_post (bs x) a o (Some (newpin pin f)) E)
               (if down_adds pin f then (a, Some f) :: rs x else rs x)
               (kupd (pk x) a (kind_down (pk x) a pin f)) (ed x)).
Proof.
  intros HX Hs Hw Hl. pose proof (x_inv rl x HX) as HI.
  pose proof (inv_stepw _ _ HI Hs) as HI'.
  destruct (down_adds pin f) eqn:Ed.
  - (* an entry from [f], and the unpin depth is now at most [f] *)
    apply (xinv_pin rl x a o pin); auto.
    + intros ud ->. exists (Nat.min ud f). simpl. split; [reflexivity | lia].
    + intros y g H. right. exact H.
    + intros z Hz Hk. unfold kupd. apply Nat.eqb_neq in Hz. rewrite Hz. exact Hk.
    + intros _. apply (kp_down rl _ a f f).
      * simpl. left. reflexivity.
      * simpl. rewrite pin_pinof, Nat.eqb_refl. f_equal.
        destruct pin as [ud|]; simpl in Ed |- *; [apply Nat.leb_le in Ed; lia | reflexivity].
      * left. lia.
  - (* the source is deeper than the unpin depth: nothing changes *)
    destruct pin as [ud|]; [|discriminate]. simpl in Ed. apply Nat.leb_gt in Ed.
    assert (Hmin : newpin (Some ud) f = ud) by (simpl; lia).
    assert (Hp : forall z, pinof (pin_post (bs x) a o (Some (newpin (Some ud) f)) E) z = pinof (bs x) z).
    { intros z. rewrite pin_pinof. destruct (Nat.eqb_spec z a) as [->|]; [|reflexivity].
      unfold pinof. rewrite Hw, Hmin. reflexivity. }
    refine (xinv_frame rl x _ HX _ _ _ _ _ _ _ _ _); cbn [bs rs pk ed].
    + exact HI'.
    + intros z o' p'. simpl. unfold upd. destruct (Nat.eqb_spec z a) as [->|].
      * intros _. exact (x_ach rl x HX _ _ _ Hw).
      * exact (x_ach rl x HX z o' p').
    + intros y [ud' [E1 H1]]. exists ud'. rewrite Hp in E1. split; [exact E1 | exact H1].
    + intros y _ Hly. exact Hly.
    + intros z ud' E1 _. rewrite Hp. exact E1.
    + intros p y _ _ H. exact H.
    + intros y g H. exact H.
    + intros z Hk. unfold kupd, kind_down. destruct (Nat.eqb_spec z a) as [->|]; [|exact Hk].
      destruct (Nat.ltb_spec f ud); [lia | exact Hk].
    + intros e H. exact H.
Qed.

(** The root of the walk, with the root rule [RFixed] or [RGuard].  Holds for either
    collection rule. *)
Lemma xinv_root rl rr x a o pin u E :
  rr <> RCode ->
  XInv rl x -> stepw sched_sf (bs x) (pin_post (bs x) a o (Some (newpin pin u)) E) ->
  wd (bs x) a = WObj o pin -> cst (chunk_of (bs x) a) = Live -> 1 <= u -> managed (pk x) a pin u ->
  XInv rl (mkx (pin_post (bs x) a o (Some (newpin pin u)) E)
               (if root_adds rr (pk x) a pin (newpin pin u) (dep (bs x) a) then (a, None) :: rs x else rs x)
               (kupd (pk x) a true) (ed x)).
Proof.
  intros Hrr HX Hs Hw Hl Hu Hm. pose proof (x_inv rl x HX) as HI.
  apply (xinv_pin rl x a o pin); auto.
  - exact (inv_stepw _ _ HI Hs).
  - intros ud ->. exists (Nat.min ud u). simpl. split; [reflexivity | lia].
  - intros y g H. destruct (root_adds rr (pk x) a pin (newpin pin u) (dep (bs x) a)); [right|]; exact H.
  - intros z Hz Hk. unfold kupd. apply Nat.eqb_neq in Hz. rewrite Hz. exact Hk.
  - intros Hpa.
    (* the root is pinned below its depth after the step, so the rule adds the entry *)
    assert (Hlt : newpin pin u < dep (bs x) a).
    { destruct Hpa as [ud [E1 H1]]. rewrite pin_pinof, Nat.eqb_refl in E1. injection E1 as <-.
      unfold dep, chunk_of, pin_post in *. simpl in H1. exact H1. }
    rewrite (root_adds_below rr (pk x) a pin _ _ Hrr Hlt).
    destruct (first_call (pk x) a pin) eqn:Ef.
    + apply kp_ent; simpl; [left; reflexivity | unfold kupd; rewrite Nat.eqb_refl; reflexivity].
    + (* [PIN_DOWN] at 1: no entry ([decheck.c:505]); its down-pointer entry stays *)
      unfold first_call in Ef. destruct pin as [[|[|k]]|]; try discriminate.
      assert (Hpb : pb (bs x) a).
      { destruct Hpa as [ud [E1 H1]]. rewrite pin_pinof, Nat.eqb_refl in E1. injection E1 as <-.
        exists 1. split; [unfold pinof; rewrite Hw; reflexivity|].
        unfold dep, chunk_of, pin_post in *. simpl in H1. destruct u; simpl in H1; [lia | exact H1]. }
      destruct (x_G rl x HX a Hpb) as [_ Hk].
      destruct (kp_down_kind rl x a Hk Ef) as [f [ud [Hin [Hp Hf]]]].
      unfold pinof in Hp. rewrite Hw in Hp. injection Hp as <-.
      apply (kp_down rl _ a f 1).
      * exact Hin.
      * cbn [bs]. rewrite pin_pinof, Nat.eqb_refl. f_equal. unfold newpin. lia.
      * left. exact Hf.
Qed.

(** An object the walk reaches through [p].  Through an up or internal pointer, either
    rule; through a down pointer, PR 45's rule. *)
Lemma xinv_child rl x p y o pin v E :
  XInv rl x -> stepw sched_sf (bs x) (pin_post (bs x) y o (Some (newpin pin v)) E) ->
  wd (bs x) y = WObj o pin -> cst (chunk_of (bs x) y) = Live ->
  p <> y -> (exists vp, pinof (bs x) p = Some vp /\ vp <= v) -> managed (pk x) y pin v ->
  (AC (bs x) p y \/ (rl = FPR45 /\ exists f, In (y, f) (rs x))) ->
  XInv rl (mkx (pin_post (bs x) y o (Some (newpin pin v)) E) (rs x) (kupd (pk x) y true) ((p, y) :: ed x)).
Proof.
  intros HX Hs Hw Hl Hne [vp [Hp Hvp]] Hm Hcase. pose proof (x_inv rl x HX) as HI.
  set (x' := mkx (pin_post (bs x) y o (Some (newpin pin v)) E) (rs x) (kupd (pk x) y true) ((p, y) :: ed x)).
  assert (Hky : pk x' y = true) by (simpl; unfold kupd; rewrite Nat.eqb_refl; reflexivity).
  assert (Hpy : pinof (bs x') y = Some (newpin pin v)) by (simpl; rewrite pin_pinof, Nat.eqb_refl; reflexivity).
  assert (Hpp : pinof (bs x') p = Some vp).
  { simpl. rewrite pin_pinof. apply Nat.eqb_neq in Hne. rewrite Hne. exact Hp. }
  apply (xinv_pin rl x y o pin); auto.
  - exact (inv_stepw _ _ HI Hs).
  - intros ud ->. exists (Nat.min ud v). simpl. split; [reflexivity | lia].
  - intros e H. right. exact H.
  - intros z Hz Hk. unfold kupd. apply Nat.eqb_neq in Hz. rewrite Hz. exact Hk.
  - intros Hpb'. fold x'.
    destruct Hcase as [Hac | [Hrl [f Hin]]].
    + (* through an up or internal pointer *)
      assert (Hlow : (pin = None \/ exists udy, pin = Some udy /\ v < udy) \/
                     (exists udy, pin = Some udy /\ udy <= v)).
      { destruct pin as [udy|]; [|left; left; reflexivity].
        destruct (Nat.lt_ge_cases v udy); [left; right | right]; eauto. }
      destruct Hlow as [Hlow | [udy [-> Hle]]].
      * (* the unpin depth becomes [v]: [p] is the anchor *)
        assert (Hnv : newpin pin v = v) by (destruct Hlow as [->|[udy [-> H]]]; simpl; lia).
        rewrite Hnv in Hpy.
        assert (Hvy : v < dep (bs x) y).
        { destruct Hpb' as [ud [E1 H1]]. rewrite pin_pinof, Nat.eqb_refl, Hnv in E1.
          injection E1 as <-. exact H1. }
        assert (Hpbp : pb (bs x) p) by (exists vp; split; [exact Hp | destruct Hac; lia]).
        destruct (x_G rl x HX p Hpbp) as [_ Hkp0].
        set (B := match pin with Some u0 => u0 | None => S v end).
        assert (Hkp' : kp rl x' p).
        { refine (kp_frame rl x x' y B _ _ _ _ _ _ p Hkp0 Hne Hpbp _).
          - intros z g H. exact H.
          - intros e H. right. exact H.
          - intros z Hz Hk. simpl. unfold kupd. apply Nat.eqb_neq in Hz. rewrite Hz. exact Hk.
          - intros z ud Hz E1 _. simpl. rewrite pin_pinof. apply Nat.eqb_neq in Hz. rewrite Hz. exact E1.
          - intros a c _ _ H. exact H.
          - intros _. left. intros ud E1. unfold pinof in E1. rewrite Hw in E1. subst pin. unfold B. simpl. lia.
          - intros ud E1. rewrite Hp in E1. injection E1 as <-. unfold B.
            destruct Hlow as [->|[udy [-> H]]]; simpl; lia. }
        apply (kp_anc rl x' p y vp v); auto.
        -- simpl. left. reflexivity.
      * (* not lowered: [PIN_DOWN], its down-pointer entry stays *)
        assert (Hk0 : pk x y = false) by (destruct Hm as [H|H]; [exact H | lia]).
        assert (Hpb : pb (bs x) y).
        { destruct Hpb' as [ud [E1 H1]]. rewrite pin_pinof, Nat.eqb_refl in E1. injection E1 as <-.
          assert (E1' : newpin (Some udy) v = udy) by (unfold newpin; lia). rewrite E1' in H1.
          exists udy. split; [unfold pinof; rewrite Hw; reflexivity|].
          unfold dep, chunk_of, pin_post in *. simpl in H1. lia. }
        destruct (x_G rl x HX y Hpb) as [_ Hk].
        destruct (kp_down_kind rl x y Hk Hk0) as [f [ud [Hin [Hp0 Hf]]]].
        unfold pinof in Hp0. rewrite Hw in Hp0. injection Hp0 as <-.
        apply (kp_down rl x' y f udy).
        -- exact Hin.
        -- rewrite Hpy. f_equal. unfold newpin. lia.
        -- left. exact Hf.
    + (* through a down pointer: the object's entry, which PR 45 keeps *)
      destruct f as [f|].
      * apply (kp_down rl x' y f (newpin pin v)); auto. right. split; auto.
      * apply kp_ent; auto.
Qed.

(** ** Local collections *)

(** C4 for anchors: an anchor of an object in the scope is in the scope. *)
Lemma scope_anchor s T m cp up p y :
  Inv s -> collect_pre s T m cp up -> infrom s T m y = true -> AC s p y ->
  cst (chunk_of s p) = Live -> infrom s T m p = true.
Proof.
  intros HI [AT [_ [Hsc _]]] Hy [Hd Ho] Hlp.
  unfold infrom, in_from in *.
  apply andb_true_iff in Hy as [Hy Hy4]. apply andb_true_iff in Hy as [Hy Hy3].
  apply andb_true_iff in Hy as [Hy1 Hy2].
  apply Nat.eqb_eq in Hy1. apply Nat.leb_le in Hy2. apply Nat.leb_le in Hy3.
  destruct (i_chunk s HI (ach s p)) as [Ap [_ [Dp _]]]; [unfold chunk_of in Hlp; rewrite Hlp; discriminate|].
  fold (chunk_of s p) in Ap, Dp.
  unfold dep, own in *.
  assert (Ho' : cown (chunk_of s p) = T).
  { destruct Ho as [E|E]; [congruence|].
    destruct (Nat.eq_dec (cown (chunk_of s p)) T) as [E'|E']; [exact E'|].
    exfalso. pose proof (scope_fd s T m _ HI AT Hsc (not_eq_sym (not_eq_sym E')) Ap) as Hf.
    rewrite fd_sym in Hf. rewrite Hy1 in E. lia. }
  rewrite Ho' in Dp |- *. rewrite Nat.eqb_refl, Hlp. simpl.
  repeat rewrite andb_true_iff. repeat split; try (apply Nat.leb_le; lia); try reflexivity.
Qed.

(** G's other half at a collection: an object pinned below its depth in the scope is kept. *)
Lemma kp_kept rl x T m cp up y :
  XInv rl x -> collect_pre (bs x) T m cp up ->
  kp rl x y -> pb (bs x) y -> infrom (bs x) T m y = true -> kept rl x T m y.
Proof.
  intros HX Hpre H. induction H as [y Hin Hk | y f ud Hin Hp Hkf | p y udp udy Hin Hp Hy Hle Hac Hk Hkp IH];
    intros Hpb Hif.
  - apply ke_ent; auto.
  - destruct Hpb as [u0 [E0 Hlt]]. rewrite Hp in E0. injection E0 as <-.
    apply (ke_down rl x T m y f ud); auto.
  - assert (Hpbp : pb (bs x) p) by exact (anchor_pb _ p y udp udy Hp Hy Hle Hac Hpb).
    destruct (x_G rl x HX p Hpbp) as [Hlp _].
    assert (Hifp : infrom (bs x) T m p = true)
      by exact (scope_anchor _ T m cp up p y (x_inv rl x HX) Hpre Hif Hac Hlp).
    apply (ke_mark rl x T m p y); auto.
    destruct (pinof_obj _ _ _ Hp) as [o Ho]. eauto.
Qed.

Lemma copyword_nopin w : match copyword w with WObj _ p => p | _ => None end = None.
Proof. destruct w; reflexivity. Qed.

Section XCollect.
Variables (rl : frule) (x : xst) (T m : nat) (cp up : list nat) (fate : nat -> status).
Variable R' : list (nat * option nat).
Hypothesis HX : XInv rl x.
Hypothesis Hpre : collect_pre (bs x) T m cp up.
Hypothesis Hkeep : forall y, kept rl x T m y -> fate (ach (bs x) y) = Live.
Hypothesis Hrs : rs_after rl x T m R'.

Lemma xc_inv : Inv (bs x).
Proof. exact (x_inv rl x HX). Qed.

(** An object pinned below its depth is neither copied nor unpinned (C1, C2). *)
Lemma xc_not_moved y : pb (bs x) y -> ~ In y cp /\ ~ In y up.
Proof.
  intros Hpb. destruct (pb_obj _ _ Hpb) as [o [ud [Hw Hlt]]].
  assert (Hc : forall a, copyable (bs x) T m a -> ~ pb (bs x) a).
  { intros a [_ [_ [_ [_ [o' [pin [Hw' Hu]]]]]]] Hp.
    destruct (pb_obj _ _ Hp) as [o2 [ud2 [Hw2 Hl2]]]. rewrite Hw' in Hw2. injection Hw2 as E1 E2. subst pin.
    simpl in Hu. unfold dep in Hl2. lia. }
  destruct Hpre as [_ [_ [_ [Hcp Hup]]]].
  split; intros H; [exact (Hc y (Hcp y H) Hpb) | exact (Hc y (Hup y H) Hpb)].
Qed.

(** What the collection leaves of an object that it neither copies nor unpins. *)
Lemma xc_old z :
  z < fresh (bs x) -> ach (bs x) z < fresh (bs x) -> ~ In z cp -> ~ In z up ->
  wd (collect_post (bs x) T m cp up fate) z = wd (bs x) z /\
  dep (collect_post (bs x) T m cp up fate) z = dep (bs x) z /\
  own (collect_post (bs x) T m cp up fate) z = own (bs x) z /\
  cst (chunk_of (collect_post (bs x) T m cp up fate) z) =
    (if infrom (bs x) T m z then fate (ach (bs x) z) else cst (chunk_of (bs x) z)).
Proof.
  intros Hz Ha Hcp Hup.
  assert (Ec : chunk_of (collect_post (bs x) T m cp up fate) z =
               if in_from (bs x) T m (chunk_of (bs x) z)
               then mkchunk (cown (chunk_of (bs x) z)) (cdep (chunk_of (bs x) z)) (fate (ach (bs x) z))
                            (clab (chunk_of (bs x) z))
               else chunk_of (bs x) z).
  { unfold chunk_of, collect_post; simpl. rewrite cach_old by exact Hz.
    unfold cchk. rewrite isnew_lt by exact Ha. reflexivity. }
  assert (Ew : wd (collect_post (bs x) T m cp up fate) z = wd (bs x) z).
  { unfold collect_post; simpl. rewrite cwd_old by exact Hz.
    destruct (inb z cp) eqn:E1; [apply inb_In in E1; contradiction|].
    destruct (inb z up) eqn:E2; [apply inb_In in E2; contradiction|]. reflexivity. }
  unfold dep, own, infrom. rewrite Ec.
  destruct (in_from (bs x) T m (chunk_of (bs x) z)); simpl; auto.
Qed.

(** An object pinned below its depth after the collection was so before, at the same
    address. *)
Lemma xc_back y : pb (collect_post (bs x) T m cp up fate) y -> pb (bs x) y.
Proof.
  intros [ud [E Hlt]].
  pose proof xc_inv as HI.
  assert (Hw : exists o, wd (bs x) y = WObj o (Some ud) /\ y < fresh (bs x) /\ ~ In y cp /\ ~ In y up).
  { unfold pinof, collect_post in E; simpl in E.
    destruct (Nat.lt_ge_cases y (fresh (bs x))) as [Hy|Hy].
    - rewrite cwd_old in E by exact Hy.
      destruct (inb y cp) eqn:E1; [discriminate|].
      destruct (inb y up) eqn:E2; [rewrite copyword_nopin in E; discriminate|].
      destruct (wd (bs x) y) as [|o p|a g] eqn:Ew; try discriminate. subst p.
      exists o. split; [reflexivity|]. split; [exact Hy|].
      split; intro H; apply inb_In in H; congruence.
    - exfalso. unfold cwd in E.
      rewrite (inb_ge (bs x) cp y (cp_lt _ T m cp up HI Hpre) Hy) in E.
      destruct (isnew (bs x) cp y); [rewrite copyword_nopin in E; discriminate|].
      rewrite (inb_ge (bs x) up y (up_lt _ T m cp up HI Hpre) Hy) in E.
      assert (Hn : wd (bs x) y = WNone).
      { destruct (wd (bs x) y) eqn:Ew; auto; exfalso;
          pose proof (i_word _ HI y ltac:(rewrite Ew; discriminate)); lia. }
      rewrite Hn in E. discriminate. }
  destruct Hw as [o [Hw [Hy [Hcp Hup]]]].
  pose proof (x_ach rl x HX _ _ _ Hw) as Ha.
  destruct (xc_old y Hy Ha Hcp Hup) as [_ [Ed _]].
  exists ud. split; [unfold pinof; rewrite Hw; reflexivity|]. rewrite <- Ed. exact Hlt.
Qed.

Lemma xc_pinned y :
  pb (bs x) y ->
  y < fresh (bs x) /\ ach (bs x) y < fresh (bs x) /\ ~ In y cp /\ ~ In y up.
Proof.
  intros Hpb. destruct (xc_not_moved y Hpb) as [H1 H2].
  split; [exact (pb_lt rl x y HX Hpb)|]. split; [exact (pb_ach rl x y HX Hpb)|]. auto.
Qed.

Let x' := mkx (collect_post (bs x) T m cp up fate) R' (pk x) (ed x).

Lemma xc_pinof y : pb (bs x) y -> pinof (bs x') y = pinof (bs x) y.
Proof.
  intros Hpb. destruct (xc_pinned y Hpb) as [H1 [H2 [H3 H4]]].
  destruct (xc_old y H1 H2 H3 H4) as [Ew _]. unfold pinof.
  change (wd (bs x') y) with (wd (collect_post (bs x) T m cp up fate) y). rewrite Ew. reflexivity.
Qed.

(** In the scope: the object is kept, and gets its entry back. *)
Lemma xc_kp_in y : kp rl x y -> pb (bs x) y -> infrom (bs x) T m y = true -> kp rl x' y.
Proof.
  intros Hk Hpb Hif.
  pose proof (kp_kept rl x T m cp up y HX Hpre Hk Hpb Hif) as Hkt.
  destruct (pk x y) eqn:Ek.
  - apply kp_ent; [|exact Ek]. simpl. apply Hrs. right; right. auto.
  - destruct (kp_down_kind rl x y Hk Ek) as [f [ud [Hin [Hp Hf]]]].
    destruct Hpb as [u0 [E0 Hlt]]. rewrite Hp in E0. injection E0 as <-.
    apply (kp_down rl x' y f ud).
    + simpl. apply Hrs. right; left. exists f, ud. auto 6.
    + rewrite xc_pinof by (exists ud; auto). exact Hp.
    + left. exact Hf.
Qed.

Lemma xc_kp y : kp rl x y -> pb (bs x) y -> kp rl x' y.
Proof.
  intros H. induction H as [y Hin Hk | y f ud Hin Hp Hkf | p y udp udy Hin Hp Hy Hle Hac Hk Hkp IH];
    intros Hpb.
  - destruct (infrom (bs x) T m y) eqn:Hif.
    + apply xc_kp_in; auto. apply kp_ent; auto.
    + apply kp_ent; auto. simpl. apply Hrs. left. auto.
  - destruct (infrom (bs x) T m y) eqn:Hif.
    + apply xc_kp_in; auto. eapply kp_down; eauto.
    + apply (kp_down rl x' y f ud); auto.
      * simpl. apply Hrs. left. auto.
      * rewrite xc_pinof by exact Hpb. exact Hp.
  - destruct (infrom (bs x) T m y) eqn:Hif.
    + apply xc_kp_in; auto. eapply kp_anc; eauto.
    + assert (Hpbp : pb (bs x) p) by exact (anchor_pb _ p y udp udy Hp Hy Hle Hac Hpb).
      destruct (xc_pinned p Hpbp) as [P1 [P2 [P3 P4]]].
      destruct (xc_pinned y Hpb) as [Y1 [Y2 [Y3 Y4]]].
      destruct (xc_old p P1 P2 P3 P4) as [_ [Dp [Op _]]].
      destruct (xc_old y Y1 Y2 Y3 Y4) as [_ [Dy [Oy _]]].
      apply (kp_anc rl x' p y udp udy); auto.
      * rewrite xc_pinof by exact Hpbp. exact Hp.
      * rewrite xc_pinof by exact Hpb. exact Hy.
      * unfold AC. simpl. rewrite Dp, Dy, Op, Oy.
        change (fd (collect_post (bs x) T m cp up fate)) with (fd (bs x)). exact Hac.
Qed.

Lemma xinv_collect : XInv rl x'.
Proof.
  pose proof xc_inv as HI.
  constructor.
  - simpl. apply (inv_stepw _ _ HI). apply W_step, C_step, SCollect. exact Hpre.
  - intros a o p Hw. simpl in Hw |- *. unfold collect_post in Hw |- *; simpl in Hw |- *.
    destruct (Nat.lt_ge_cases a (fresh (bs x))) as [Ha|Ha].
    + rewrite cach_old by exact Ha. rewrite cwd_old in Hw by exact Ha.
      destruct (inb a cp); [discriminate|].
      destruct (inb a up).
      * destruct (copyword_obj _ _ _ Hw) as [p' Hw']. pose proof (x_ach rl x HX _ _ _ Hw'). lia.
      * pose proof (x_ach rl x HX _ _ _ Hw). lia.
    + unfold cach. destruct (isnew (bs x) cp a) eqn:En.
      * destruct (isnew_spec _ _ _ En) as [_ Hin]. pose proof (cp_lt _ T m cp up HI Hpre _ Hin). lia.
      * exfalso. unfold cwd in Hw.
        rewrite (inb_ge (bs x) cp a (cp_lt _ T m cp up HI Hpre) Ha), En in Hw.
        rewrite (inb_ge (bs x) up a (up_lt _ T m cp up HI Hpre) Ha) in Hw.
        pose proof (i_word _ HI a ltac:(rewrite Hw; discriminate)). lia.
  - intros y Hy'. pose proof (xc_back y Hy') as Hy.
    destruct (x_G rl x HX y Hy) as [Hl Hk]. split.
    + destruct (xc_pinned y Hy) as [Y1 [Y2 [Y3 Y4]]].
      destruct (xc_old y Y1 Y2 Y3 Y4) as [_ [_ [_ Ec]]].
      change (cst (chunk_of (bs x') y)) with (cst (chunk_of (collect_post (bs x) T m cp up fate) y)).
      rewrite Ec.
      destruct (infrom (bs x) T m y) eqn:Hif; [|exact Hl].
      apply Hkeep. exact (kp_kept rl x T m cp up y HX Hpre Hk Hy Hif).
    + exact (xc_kp y Hk Hy).
Qed.

End XCollect.

(** ** The invariant holds, with PR 45's rule and [RFixed] or [RGuard] *)

Theorem xinv_step rr x x' : rr <> RCode -> XInv FPR45 x -> xstep FPR45 rr x x' -> XInv FPR45 x'.
Proof.
  intros Hrr HX H.
  destruct H as [x L Hs | x t Ht | x t c Ht Hc Ho | x t p b Ht | x t t' p Ht Ht'
                | x t p b Ht Hn Hout | x p c q Hp Hc Hout | x a o pin f E Hs Hw Hl
                | x a o pin u E Hs Hw Hl Hu Hm | x p y o pin v E Hs Hw Hl Hne Hp Hkp Hm Hcase
                | x T m cp up fate R' Hpre Hkeep Hrs | x c Hc Hnot].
  - apply xinv_ents; auto.
  - apply xinv_alloc; auto.
  - eapply xinv_alloc_in; eauto.
  - apply xinv_fork_local; auto.
  - apply xinv_fork_steal; auto.
  - apply (xinv_join_local _ x t p b); auto.
  - apply xinv_join_steal; auto.
  - apply xinv_pindown; auto.
  - apply xinv_root; auto.
  - apply xinv_child; auto.
    destruct Hcase as [H|[_ H]]; [left; exact H | right; split; [reflexivity | exact H]].
  - apply xinv_collect; auto.
  - apply xinv_free; auto.
Qed.

Theorem xinv_reach rr x : rr <> RCode -> xreachable FPR45 rr x -> XInv FPR45 x.
Proof. intros Hrr H. induction H; [apply xinv_init | eapply xinv_step; eauto]. Qed.

(** ** G *)

(** No free of any kind frees the chunk of an object pinned below its depth. *)
Theorem G_pinned_live rr x y :
  rr <> RCode -> xreachable FPR45 rr x -> pb (bs x) y -> cst (chunk_of (bs x) y) = Live.
Proof. intros Hrr Hr Hp. exact (proj1 (x_G _ _ (xinv_reach rr x Hrr Hr) y Hp)). Qed.

(** G's other half: every object pinned below its depth is reached from the remembered set,
    by an entry or through walk edges from one. *)
Theorem G_other_half rr x y : rr <> RCode -> xreachable FPR45 rr x -> pb (bs x) y -> kp FPR45 x y.
Proof. intros Hrr Hr Hp. exact (proj2 (x_G _ _ (xinv_reach rr x Hrr Hr) y Hp)). Qed.

(** ... and so every collection whose scope holds it keeps it. *)
Theorem G_kept rr x T m cp up y :
  rr <> RCode -> xreachable FPR45 rr x -> collect_pre (bs x) T m cp up -> pb (bs x) y ->
  infrom (bs x) T m y = true -> kept FPR45 x T m y.
Proof.
  intros Hrr Hr Hpre Hp Hif. pose proof (xinv_reach rr x Hrr Hr) as HX.
  exact (kp_kept _ x T m cp up y HX Hpre (G_other_half rr x y Hrr Hr Hp) Hp Hif).
Qed.

(** G: a local collection neither moves, nor unpins, nor frees an object pinned below its
    depth, in its scope or not. *)
Theorem G_collect rr x T m cp up fate y :
  rr <> RCode -> xreachable FPR45 rr x -> collect_pre (bs x) T m cp up ->
  (forall z, kept FPR45 x T m z -> fate (ach (bs x) z) = Live) ->
  pb (bs x) y ->
  ~ In y cp /\ ~ In y up /\ wd (collect_post (bs x) T m cp up fate) y = wd (bs x) y /\
  cst (chunk_of (collect_post (bs x) T m cp up fate) y) = Live.
Proof.
  intros Hrr Hr Hpre Hkeep Hp. pose proof (xinv_reach rr x Hrr Hr) as HX.
  destruct (xc_pinned _ x T m cp up HX Hpre y Hp) as [Y1 [Y2 [Y3 Y4]]].
  destruct (xc_old x T m cp up fate y Y1 Y2 Y3 Y4) as [Ew [_ [_ Ec]]].
  split; [exact Y3|]. split; [exact Y4|]. split; [exact Ew|]. rewrite Ec.
  destruct (infrom (bs x) T m y) eqn:Hif; [|exact (G_pinned_live rr x y Hrr Hr Hp)].
  apply Hkeep. exact (G_kept rr x T m cp up y Hrr Hr Hpre Hp Hif).
Qed.

(** EBR's frees meet premise C: a retired chunk holds no object pinned below its depth. *)
Corollary G_retired rr x c y :
  rr <> RCode -> xreachable FPR45 rr x -> cst (chk (bs x) c) = Retired -> ach (bs x) y = c -> ~ pb (bs x) y.
Proof.
  intros Hrr Hr Hc Ha Hp. pose proof (G_pinned_live rr x y Hrr Hr Hp) as Hl.
  unfold chunk_of in Hl. rewrite Ha, Hc in Hl. discriminate.
Qed.

(** ** The free premise of [parclear-route], for the lists a collection does not walk

    An entry of a suspect list (not a taken clear set's input) whose object is in the
    collection's scope, in a list the collection doesn't walk: its object is pinned below
    its depth ([good], Invariant.v, with C4), so its chunk stays. *)
Theorem free_unwalked rr x T m cp up fate l e :
  rr <> RCode -> xreachable FPR45 rr x -> collect_pre (bs x) T m cp up ->
  (forall z, kept FPR45 x T m z -> fate (ach (bs x) z) = Live) ->
  In (l, e) (ents (bs x)) -> lk l <> KCS -> walkedb T m l = false ->
  infrom (bs x) T m (ea e) = true ->
  pb (bs x) (ea e) /\ cst (chunk_of (collect_post (bs x) T m cp up fate) (ea e)) = Live.
Proof.
  intros Hrr Hr Hpre Hkeep Hin Hk Hw Hif.
  pose proof (xinv_reach rr x Hrr Hr) as HX. pose proof (x_inv _ _ HX) as HI.
  set (s := bs x) in *.
  assert (Hif' := Hif). unfold infrom, in_from in Hif'.
  apply andb_true_iff in Hif' as [Hif' H4]. apply andb_true_iff in Hif' as [Hif' H3].
  apply andb_true_iff in Hif' as [H1 H2].
  apply Nat.eqb_eq in H1. apply Nat.leb_le in H2. apply Nat.leb_le in H3.
  apply st_eqb_true in H4.
  destruct (i_ents s HI l e Hin) as [_ [_ Hok]].
  destruct Hok as [Hd|[[Hcs _]|[pin [Hwd [G1 [G2 [G3 [G4 G5]]]]]]]]; [congruence | contradiction|].
  destruct Hpre as [AT [Hnb [Hsc Hcp]]].
  assert (HL : lL l < cdep (chunk_of s (ea e))).
  { destruct (Nat.lt_ge_cases (lL l) (cdep (chunk_of s (ea e)))) as [|Hge]; [assumption|exfalso].
    destruct (Nat.eq_dec (lt l) T) as [Et|Et].
    - destruct (Nat.lt_ge_cases (cdep (chunk_of s (ea e))) (lL l)) as [Hlt|Hge2].
      + rewrite Et in G4. exact (scope_not_stolen s T m _ HI AT Hsc H2 (G4 _ (le_n _) Hlt)).
      + assert (Eq : lL l = cdep (chunk_of s (ea e))) by lia.
        destruct (lk l) eqn:Ek.
        * unfold walkedb in Hw. rewrite Ek, Et, Nat.eqb_refl in Hw. simpl in Hw.
          apply Nat.leb_gt in Hw. lia.
        * apply Hnb. exists l, e. split; [exact Hin|]. split; [exact Et|]. left; exact Ek.
        * apply Hnb. exists l, e. split; [exact Hin|]. split; [exact Et|]. right; exact Ek.
        * contradiction.
        * rewrite Et in G5. exact (scope_not_stolen s T m _ HI AT Hsc H2 (G5 eq_refl Hge)).
    - destruct G2 as [G2|G2]; [congruence|].
      rewrite H1 in G2.
      pose proof (scope_fd s T m (lt l) HI AT Hsc Et G1) as Hf. rewrite fd_sym in Hf. lia. }
  destruct (G3 HL) as [ud [-> Hud]].
  assert (Hpb : pb s (ea e)).
  { exists ud. split; [unfold pinof; rewrite Hwd; reflexivity | unfold dep; lia]. }
  split; [exact Hpb|].
  exact (proj2 (proj2 (proj2 (G_collect rr x T m cp up fate (ea e) Hrr Hr (conj AT (conj Hnb (conj Hsc Hcp))) Hkeep Hpb)))).
Qed.
