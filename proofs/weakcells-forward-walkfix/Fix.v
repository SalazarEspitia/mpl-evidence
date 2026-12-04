(** * Change (a): [make_entangled] lists a reached object at [min(unpinDepth, its own depth)].

    Added on 2026-12-03 (FIX-NOTES.md).  Walk.v has the walk as the code does it
    ([decheck.c:384-458] on [fork/fix-entangled-unpin-depth] 358949955): every mutable object
    the walk reaches is pinned at [min(old, u)] and listed at depth [u] of the current
    thread's chain, whatever the object's own depth [dX].  With an up pointer from the root,
    [dX < u] and the entry is deeper than its object; Walk.v needs the steal order
    ([sched_sf]) to show that no collection copies such an object.

    The change: list it at [min(u, dX)] ([ES_add] into [HM_HH_getHeapAtDepth(thread,
    min(u, dX))]); the pin is unchanged ([min(old, u)]).  SKETCH.diff has the code.

    This file proves, with no premise on the scheduler:
    - [inv_stepa], [inv_reachablea]: the invariant of Invariant.v holds;
    - [shallow_reachablea]: the old depth fact is back: every entry at an object's header is
      at most as deep as the object ([L <= dX]), and a grain's output is strictly above it;
    - [lemma_S_a], [P2_entry_a], [P2_copySuspect_a], [out_not_copied_a],
      [deep_not_copied_a], [no_deep_a];
    - [S_walk_blocked_a], [F1_walk_blocked_a], [P2_walk_blocked_a]: the conclusions of
      Walk.v's failing runs ([S_fails_walk], [F1_walk], [P2_fails_walk]) hold in no
      reachable state;
    - [fixa_run]: the walk of Walk.v's run, under the change, in a run where the thread's
      fork at depth 1 is not stolen: the entry goes to depth 1, X's own depth, and the
      collection of depths 1..2 that copies X walks it there (the change is exercised and
      lemma S is not vacuous). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve Theorems Runs Cap Walk.

(** ** The steps: Cap.v's, and the walk with the entry at [min u dX] *)

Inductive stepa : state -> state -> Prop :=
| A_step s s' : stepc s s' -> stepa s s'
| A_walk s t r a o pin u :
    active s t -> cst (chunk_of s r) = Live -> cown (chunk_of s r) <> t ->
    fd s t (cown (chunk_of s r)) < cdep (chunk_of s r) ->
    u <= cap s t r (lca (path s t) (clab (chunk_of s r))) ->
    wd s a = WObj o pin -> cst (chunk_of s a) = Live -> in_chain s (cown (chunk_of s r)) a ->
    stepa s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                 ((mkloc KHeldE t (Nat.min u (cdep (chunk_of s a))), mkent a o) :: ents s)
                 (gc s) (fresh s))
| A_walkwb s t r b a o pin u :
    active s t -> cst (chunk_of s r) = Live -> in_chain s t r ->
    cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
    fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
    u <= cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) ->
    wd s a = WObj o pin -> cst (chunk_of s a) = Live -> in_chain s (cown (chunk_of s r)) a ->
    stepa s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                 ((mkloc KHeldE t (Nat.min u (cdep (chunk_of s a))), mkent a o) :: ents s)
                 (gc s) (fresh s)).

Inductive reachablea : state -> Prop :=
| ra_init : reachablea s0
| ra_step s s' : reachablea s -> stepa s s' -> reachablea s'.

(** ** The invariant, with no premise on the scheduler *)

(** The entry the changed walk makes: no deeper than the object, so the clause on stolen
    forks is empty. *)
Lemma inv_walk_entry_a s t a o pin u :
  Inv s -> active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
  (t = cown (chunk_of s a) \/ Nat.min u (cdep (chunk_of s a)) <= fd s t (cown (chunk_of s a))) ->
  Inv (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
            ((mkloc KHeldE t (Nat.min u (cdep (chunk_of s a))), mkent a o) :: ents s)
            (gc s) (fresh s)).
Proof.
  intros HI Ht Hw Hl Hown. apply inv_pin_add; auto.
  unfold good; simpl. split; [exact Ht|]. split; [|split; [|split]].
  - destruct Hown as [E|E]; [left; exact E | right; lia].
  - intros Hlt. exists (newpin pin u). split; [reflexivity|]. destruct pin; simpl; lia.
  - intros d H1 H2. lia.
  - intros H; discriminate.
Qed.

(** The ownership facts of the two walks, as in Walk.v's [inv_stepw]. *)
Lemma walk_own s t r a u :
  Inv s -> cst (chunk_of s r) = Live -> cown (chunk_of s r) <> t ->
  fd s t (cown (chunk_of s r)) < cdep (chunk_of s r) ->
  u <= cap s t r (lca (path s t) (clab (chunk_of s r))) -> in_chain s (cown (chunk_of s r)) a ->
  t = cown (chunk_of s a) \/ Nat.min u (cdep (chunk_of s a)) <= fd s t (cown (chunk_of s a)).
Proof.
  intros HI Hlr Hne Hcon Hu Hch.
  pose proof (live_chunk_ok s r HI Hlr) as Hokr.
  assert (HuF : u <= fd s t (cown (chunk_of s r))).
  { rewrite (D1_lca s t _ Hokr Hcon) in Hu. unfold cap in Hu. lia. }
  destruct (Nat.eq_dec t (cown (chunk_of s a))) as [E|E]; [left; exact E | right].
  destruct Hch as [E'|E'].
  - rewrite E'. lia.
  - pose proof (fd_ultra s t (cown (chunk_of s r)) (cown (chunk_of s a))). lia.
Qed.

Lemma walkwb_own s t r b a u :
  Inv s -> active s t -> cst (chunk_of s r) = Live -> in_chain s t r ->
  cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
  fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
  u <= cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) ->
  in_chain s (cown (chunk_of s r)) a ->
  t = cown (chunk_of s a) \/ Nat.min u (cdep (chunk_of s a)) <= fd s t (cown (chunk_of s a)).
Proof.
  intros HI Ht Hlr Hord Hlb Hne Hcon Hu Hch.
  pose proof (capwb_le_fork s t r b HI Ht Hlr Hord Hlb Hne Hcon) as Hcap.
  assert (Hur : u <= cdep (chunk_of s r)) by (unfold cap in Hu; lia).
  destruct (Nat.eq_dec t (cown (chunk_of s a))) as [E|E]; [left; exact E | right].
  destruct Hord as [Er|Er]; destruct Hch as [E'|E'].
  - exfalso. apply E. rewrite E'. symmetry. exact Er.
  - rewrite Er in E'. lia.
  - rewrite E'. lia.
  - pose proof (fd_ultra s t (cown (chunk_of s r)) (cown (chunk_of s a))). lia.
Qed.

Theorem inv_stepa s s' : Inv s -> stepa s s' -> Inv s'.
Proof.
  intros HI Hs. destruct Hs as [s s' Hc | s t r a o pin u Ht Hlr Hne Hcon Hu Hw Hl Hch
                                | s t r b a o pin u Ht Hlr Hord Hlb Hne Hcon Hu Hw Hl Hch].
  - exact (inv_stepc s s' HI Hc).
  - apply inv_walk_entry_a; auto. exact (walk_own s t r a u HI Hlr Hne Hcon Hu Hch).
  - apply inv_walk_entry_a; auto. exact (walkwb_own s t r b a u HI Ht Hlr Hord Hlb Hne Hcon Hu Hch).
Qed.

Theorem inv_reachablea s : reachablea s -> Inv s.
Proof. intros Hr. induction Hr; [apply inv_init | eapply inv_stepa; eauto]. Qed.

(** ** The depth fact [L <= dX] is back

    [shallow_e s l e]: if the entry's chunk is not freed and its word is the header of the
    object it was made for, the entry is no deeper than the object, and a grain's output is
    strictly shallower.  Walk.v's invariant allows [dX < L] when the forks in between are
    stolen; with the change no step makes such an entry. *)
Definition shallow_e (s : state) (l : loc) (e : entry) : Prop :=
  cst (chunk_of s (ea e)) <> Dead -> (exists pin, wd s (ea e) = WObj (eo e) pin) ->
  lL l <= cdep (chunk_of s (ea e)) /\ (lk l = KOut -> lL l < cdep (chunk_of s (ea e))).

Definition Shallow (s : state) : Prop := forall l e, In (l, e) (ents s) -> shallow_e s l e.

Lemma shallow_init : Shallow s0.
Proof. intros l e []. Qed.

Lemma shallow_frame s s' l e :
  shallow_e s l e ->
  cdep (chunk_of s' (ea e)) = cdep (chunk_of s (ea e)) ->
  (cst (chunk_of s' (ea e)) <> Dead -> cst (chunk_of s (ea e)) <> Dead) ->
  ((exists pin, wd s' (ea e) = WObj (eo e) pin) -> exists pin, wd s (ea e) = WObj (eo e) pin) ->
  shallow_e s' l e.
Proof.
  unfold shallow_e. intros H E1 E2 E3 Hd Hw. rewrite E1. exact (H (E2 Hd) (E3 Hw)).
Qed.

Lemma shallow_eq s s' l e :
  shallow_e s l e -> chunk_of s' (ea e) = chunk_of s (ea e) -> wd s' (ea e) = wd s (ea e) ->
  shallow_e s' l e.
Proof. unfold shallow_e. intros H E1 E2. rewrite E1, E2. exact H. Qed.

Lemma shallow_set_ents s L :
  (forall l e, In (l, e) L -> shallow_e s l e) -> Shallow (set_ents s L).
Proof. intros H l e Hin. exact (H l e Hin). Qed.

Lemma shallow_replace s l1 l2 l e l' :
  Shallow s -> ents s = l1 ++ (l, e) :: l2 -> (shallow_e s l e -> shallow_e s l' e) ->
  Shallow (set_ents s (l1 ++ (l', e) :: l2)).
Proof.
  intros HS E Himp. apply shallow_set_ents. intros l0 e0 Hin.
  apply in_split_cases in Hin as [Hin|Hin].
  - injection Hin as -> ->.
    assert (Hm : In (l, e) (ents s)) by (rewrite E; apply in_split_mid).
    exact (Himp (HS l e Hm)).
  - assert (Hm : In (l0, e0) (ents s)) by (rewrite E; apply in_split_keep; exact Hin).
    exact (HS l0 e0 Hm).
Qed.

Lemma shallow_drop s l1 l2 x : Shallow s -> ents s = l1 ++ x :: l2 -> Shallow (set_ents s (l1 ++ l2)).
Proof.
  intros HS E. apply shallow_set_ents. intros l e Hin.
  assert (Hm : In (l, e) (ents s)) by (rewrite E; apply in_split_keep; exact Hin).
  exact (HS l e Hm).
Qed.

(** A pin changes only the pin bits of one header. *)
Lemma shallow_pin_frame s a o pin p' l e :
  wd s a = WObj o pin -> shallow_e s l e ->
  shallow_e (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o p')) (ents s) (gc s) (fresh s)) l e.
Proof.
  intros Hw H. apply (shallow_frame s); [exact H | reflexivity | intros X; exact X |].
  cbn [wd]. unfold upd. destruct (Nat.eqb_spec (ea e) a) as [E|E].
  - intros [q Hq]. injection Hq as Ho _. exists pin. rewrite E, Hw, Ho. reflexivity.
  - intros X; exact X.
Qed.

Lemma shallow_pin_add s a o pin p' L :
  Shallow s -> wd s a = WObj o pin -> (forall l e, In (l, e) L -> shallow_e s l e) ->
  Shallow (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o p')) (L ++ ents s) (gc s) (fresh s)).
Proof.
  intros HS Hw HL l e Hin. cbn [ents] in Hin. apply in_app_iff in Hin as [Hin|Hin].
  - exact (shallow_pin_frame s a o pin p' l e Hw (HL l e Hin)).
  - exact (shallow_pin_frame s a o pin p' l e Hw (HS l e Hin)).
Qed.

Lemma shallow_new_entry s l a o :
  lL l <= cdep (chunk_of s a) -> lk l <> KOut -> shallow_e s l (mkent a o).
Proof. intros H1 H2 _ _. cbn [ea]. split; [exact H1 | intros H; contradiction]. Qed.

Lemma shallow_alloc s t : Inv s -> Shallow s -> Shallow (alloc_post s t).
Proof.
  intros HI HS l e Hin. cbn [ents alloc_post] in Hin.
  destruct (i_ents s HI l e Hin) as [B1 [B2 _]].
  apply (shallow_eq s); [exact (HS l e Hin) | |].
  - unfold chunk_of, alloc_post, upd. cbn [chk ach].
    destruct (Nat.eqb_spec (ea e) (fresh s)) as [E|E]; [lia|].
    destruct (Nat.eqb_spec (ach s (ea e)) (fresh s)) as [E'|E']; [lia|]. reflexivity.
  - unfold alloc_post, upd. cbn [wd].
    destruct (Nat.eqb_spec (ea e) (fresh s)) as [E|E]; [lia|]. reflexivity.
Qed.

Lemma shallow_alloc_in s c : Inv s -> Shallow s -> Shallow (alloc_in_post s c).
Proof.
  intros HI HS l e Hin. cbn [ents alloc_in_post] in Hin.
  destruct (i_ents s HI l e Hin) as [B1 [B2 _]].
  apply (shallow_eq s); [exact (HS l e Hin) | |].
  - unfold chunk_of, alloc_in_post, upd. cbn [chk ach].
    destruct (Nat.eqb_spec (ea e) (fresh s)) as [E|E]; [lia|]. reflexivity.
  - unfold alloc_in_post, upd. cbn [wd].
    destruct (Nat.eqb_spec (ea e) (fresh s)) as [E|E]; [lia|]. reflexivity.
Qed.

Lemma shallow_thr s f : Shallow s -> Shallow (set_thr s f).
Proof. intros HS l e Hin. exact (HS l e Hin). Qed.

Lemma shallow_free s c : Shallow s ->
  Shallow (set_chk s (upd (chk s) c (mkchunk (cown (chk s c)) (cdep (chk s c)) Dead (clab (chk s c))))).
Proof.
  intros HS l e Hin. pose proof (HS l e Hin) as H.
  destruct (Nat.eqb_spec (ach s (ea e)) c) as [E|E].
  - intros Hd _. exfalso. apply Hd. unfold chunk_of, set_chk, upd. cbn [chk ach].
    rewrite E, Nat.eqb_refl. reflexivity.
  - apply (shallow_eq s); [exact H | | reflexivity].
    unfold chunk_of, set_chk, upd. cbn [chk ach].
    apply Nat.eqb_neq in E. rewrite E. reflexivity.
Qed.

Lemma shallow_take s t D : Shallow s -> Shallow (set_ents s (map (take_ent t D) (ents s))).
Proof.
  intros HS. apply shallow_set_ents. intros l e Hin.
  apply in_map_iff in Hin as [[l0 e0] [Hx Hin]].
  unfold take_ent in Hx; cbn [fst snd] in Hx.
  destruct (kind_eqb (lk l0) KList && (lt l0 =? t) && (lL l0 =? D)) eqn:Ec.
  - injection Hx as <- <-. intros Hd Hw. destruct (HS l0 e0 Hin Hd Hw) as [H1 _].
    apply andb_true_iff in Ec as [_ E3]. apply Nat.eqb_eq in E3. cbn [lL lk]. subst D.
    split; [exact H1 | intros H; discriminate H].
  - injection Hx as <- <-. exact (HS l0 e0 Hin).
Qed.

(** Joins: the depth of an entry and of its object are promoted together, and an object
    that is promoted while its entry is not is deeper than the fork between the two chains. *)
Lemma shallow_join s J p q bp :
  Inv s -> J p = true -> thr s p = Some (q ++ [bp]) ->
  (forall y py, J y = true -> thr s y = Some py -> exists b, py = q ++ [b]) ->
  (forall x px, J x = false -> thr s x = Some px -> ~ prefix q px) ->
  out_ok s J (S (length q)) -> Shallow s ->
  Shallow (join_post s J p q (S (length q))).
Proof.
  intros HI HJp Hp HJ HnJ Hout HS l' e Hin.
  apply in_map_iff in Hin as [[l e0] [Hx Hin]].
  unfold mvent in Hx; cbn [fst snd] in Hx. injection Hx as <- <-.
  intros Hd Hw.
  change (chunk_of (join_post s J p q (S (length q))) (ea e0))
    with (mvchunk J p (S (length q)) (chunk_of s (ea e0))) in Hd |- *.
  change (wd (join_post s J p q (S (length q))) (ea e0)) with (wd s (ea e0)) in Hw.
  assert (Hd0 : cst (chunk_of s (ea e0)) <> Dead)
    by (unfold mvchunk in Hd; destruct (J (cown (chunk_of s (ea e0)))); exact Hd).
  destruct (HS l e0 Hin Hd0 Hw) as [S1 S2].
  destruct (i_ents s HI l e0 Hin) as [_ [_ Hok]].
  destruct Hok as [Hdd|[[Hk [a' [g Hf]]]|[pin [Hw' Hg]]]].
  { contradiction. }
  { destruct Hw as [pin Hw]. rewrite Hw in Hf. discriminate. }
  destruct Hg as [G1 [G2 _]].
  assert (A : active s (cown (chunk_of s (ea e0)))).
  { exact (proj1 (i_chunk s HI (ach s (ea e0)) Hd0)). }
  unfold mvloc, mvchunk.
  destruct (J (lt l)) eqn:EK, (J (cown (chunk_of s (ea e0)))) eqn:ET; cbn [lL lk cdep].
  - split.
    + unfold promote.
      destruct (Nat.eqb_spec (lL l) (S (S (length q)))), (Nat.eqb_spec (cdep (chunk_of s (ea e0))) (S (S (length q)))); lia.
    + intros Hk. specialize (Hout l e0 Hin Hk EK). specialize (S2 Hk).
      unfold promote.
      destruct (Nat.eqb_spec (lL l) (S (S (length q)))), (Nat.eqb_spec (cdep (chunk_of s (ea e0))) (S (S (length q)))); lia.
  - pose proof (promote_le_self (S (length q)) (lL l)). split; [lia|]. intros Hk. specialize (S2 Hk). lia.
  - assert (Hne : lt l <> cown (chunk_of s (ea e0))) by (intro E; rewrite E in EK; congruence).
    destruct G2 as [G2|G2]; [contradiction|].
    destruct (j_fd_mixed s J p q HJp HJ HnJ (cown (chunk_of s (ea e0))) (lt l) ET A EK G1) as [_ Hf].
    rewrite fd_sym in Hf.
    split.
    + unfold promote. destruct (Nat.eqb_spec (cdep (chunk_of s (ea e0))) (S (S (length q)))); lia.
    + intros Hk. specialize (S2 Hk).
      unfold promote. destruct (Nat.eqb_spec (cdep (chunk_of s (ea e0))) (S (S (length q)))); lia.
  - exact (conj S1 S2).
Qed.

Lemma shallow_join_local s t p b :
  Inv s -> thr s t = Some (p ++ [b]) ->
  (forall x px, x <> t -> thr s x = Some px -> ~ prefix p px) ->
  out_ok s (Nat.eqb t) (S (length p)) -> Shallow s ->
  Shallow (join_post s (Nat.eqb t) t p (S (length p))).
Proof.
  intros HI Ht Hn Hout HS. apply (shallow_join s (Nat.eqb t) t p b); auto.
  - apply Nat.eqb_refl.
  - intros y py Hy Ey. apply Nat.eqb_eq in Hy. subst. rewrite Ht in Ey. inversion Ey; eauto.
  - intros x px Hx Ex. apply Nat.eqb_neq in Hx. apply (Hn x); auto.
Qed.

Lemma shallow_join_steal s p c q :
  Inv s -> thr s p = Some (q ++ [false]) -> thr s c = Some (q ++ [true]) ->
  out_ok s (fun x => Nat.eqb p x || Nat.eqb c x) (S (length q)) -> Shallow s ->
  Shallow (join_post s (fun x => Nat.eqb p x || Nat.eqb c x) p q (S (length q))).
Proof.
  intros HI Hp Hc Hout HS. apply (shallow_join s _ p q false); auto.
  - rewrite Nat.eqb_refl. reflexivity.
  - intros y py Hy Ey. apply orb_true_iff in Hy as [Hy|Hy]; apply Nat.eqb_eq in Hy; subst.
    + rewrite Hp in Ey. inversion Ey; eauto.
    + rewrite Hc in Ey. inversion Ey; eauto.
  - intros x px Hx Ex. apply orb_false_iff in Hx as [Hx1 Hx2].
    apply Nat.eqb_neq in Hx1. apply Nat.eqb_neq in Hx2.
    intros [r Er]. subst px. destruct r as [|b r].
    + rewrite app_nil_r in Ex. apply (i_pf s HI x p q (q ++ [false])); auto. apply prefix_app.
    + destruct b.
      * apply (i_pf s HI c x (q ++ [true]) (q ++ true :: r)); auto. exists r. rewrite <- app_assoc. reflexivity.
      * apply (i_pf s HI p x (q ++ [false]) (q ++ false :: r)); auto. exists r. rewrite <- app_assoc. reflexivity.
Qed.

(** Collections: a kept entry keeps its depth and its object's; the entry [copySuspect]
    makes for a copy is at the depth of the old one, and the copy at the object's. *)
Lemma shallow_collect s T m cp up fate :
  Inv s -> collect_pre s T m cp up -> Shallow s -> Shallow (collect_post s T m cp up fate).
Proof.
  intros HI Hpre HS l' e' Hin.
  apply in_flat_map in Hin as [[l e] [Hin Hx]].
  destruct (i_ents s HI l e Hin) as [Ha [Hach Hok]].
  assert (Hkeep : shallow_e (collect_post s T m cp up fate) l e).
  { destruct (cchk_old s T m cp fate (ach s (ea e)) (isnew_lt s cp _ Hach)) as [_ [Ed [_ Edead]]].
    apply (shallow_frame s); [exact (HS l e Hin) | | |].
    - unfold chunk_of at 1. cbn [chk ach collect_post]. rewrite (cach_old s cp _ Ha). exact Ed.
    - unfold chunk_of at 1. cbn [chk ach collect_post]. rewrite (cach_old s cp _ Ha).
      intros H1 H2. apply H1, Edead, H2.
    - cbn [wd collect_post]. rewrite (cwd_old s cp up) by exact Ha.
      destruct (inb (ea e) cp); [intros [q Hq]; discriminate Hq|].
      destruct (inb (ea e) up); [|intros X; exact X].
      intros [q Hq]. apply copyword_obj in Hq as [q' Hq]. exists q'. exact Hq. }
  unfold pass in Hx. destruct (walkedb T m l) eqn:Ew.
  - destruct (st_eqb (cst (chunk_of s (ea e))) Dead) eqn:Ed; [destruct Hx|].
    destruct (cwd s (gc s) cp up (ea e)) eqn:Ec;
      try (destruct Hx as [Hx|[]]; injection Hx as <- <-; exact Hkeep).
    destruct (scope_test s T m (chunk_of s (ea e))); [|destruct Hx].
    destruct Hx as [Hx|[]]. injection Hx as <- <-.
    destruct (collect_follow s T m cp up HI Hpre l e a g Hin Ew (st_eqb_false_dead _ Ed) Ec)
      as [Hcp [Ea [Eg [Elt EL]]]]. subst a.
    assert (Hlk : lk l = KList).
    { unfold walkedb in Ew. rewrite !andb_true_iff in Ew. destruct Ew as [[Ew _] _].
      apply kind_eqb_true; auto. }
    intros _ _. unfold chunk_of at 1 2. cbn [ea chk ach collect_post].
    rewrite (cach_new s cp) by exact Hcp. rewrite (cchk_new s T m cp fate) by exact Hcp.
    cbn [cdep]. split; [rewrite EL; apply Nat.le_refl | intros Hk; rewrite Hlk in Hk; discriminate Hk].
  - destruct Hx as [Hx|[]]. injection Hx as <- <-. exact Hkeep.
Qed.

(** Every step keeps it. *)
Theorem shallow_stepa s s' : Inv s -> Shallow s -> stepa s s' -> Shallow s'.
Proof.
  intros HI HS Hs. destruct Hs as [s s' Hc | s t r a o pin u Ht Hlr Hne Hcon Hu Hw Hl Hch
                                  | s t r b a o pin u Ht Hlr Hord Hlb Hne Hcon Hu Hw Hl Hch].
  - destruct Hc as [s s' Hb | s t a o pin b u L Ht Ha Hla Hord Hlb Hne Hcon Hu H1 H2].
    + destruct Hb.
      * apply shallow_alloc; auto.
      * apply shallow_alloc_in; auto.
      * apply shallow_thr; auto.
      * apply shallow_thr; auto.
      * eapply shallow_join_local; eauto.
      * apply shallow_join_steal; auto.
      * (* SWB *) apply shallow_set_ents. intros l0 e0 [Hin0|Hin0]; [|exact (HS l0 e0 Hin0)].
        injection Hin0 as <- <-. apply shallow_new_entry; cbn [lL lk]; [lia | discriminate].
      * (* SPin *) eapply shallow_pin_add with (L := []); [exact HS | eassumption | intros l0 e0 []].
      * (* SEnt1 *)
        eapply shallow_pin_add with (L := [_]); [exact HS | eassumption |].
        intros l0 e0 [Hin0|[]]. injection Hin0 as <- <-.
        match goal with
        | Hl : cst (chunk_of _ ?a) = Live, Hc : fd _ ?t (cown (chunk_of _ ?a)) < cdep (chunk_of _ ?a) |- _ =>
          pose proof (D1_lca _ t _ (live_chunk_ok _ a HI Hl) Hc) as ED
        end.
        apply shallow_new_entry; cbn [lL lk]; [lia | discriminate].
      * (* SEnt2 *) eapply shallow_replace; [exact HS | eassumption |].
        intros Hsh Hd0 Hw0. destruct (Hsh Hd0 Hw0) as [Hs1 _]. cbn [lL lk] in *.
        split; [exact Hs1 | intros Hk0; discriminate Hk0].
      * (* SWBE, excluded by [wb_none] *) match goal with H : wb_none _ _ _ |- _ => destruct H end.
      * (* SDrop *) eapply shallow_drop; eassumption.
      * (* SClearMove *) eapply shallow_replace; [exact HS | eassumption |].
        intros Hsh Hd0 Hw0. destruct (Hsh Hd0 Hw0) as [Hs1 _]. cbn [lL lk] in *.
        split; [lia | intros Hk0; discriminate Hk0].
      * (* SClearRead *) eapply shallow_replace; [exact HS | eassumption |].
        intros Hsh Hd0 Hw0. destruct (Hsh Hd0 Hw0) as [Hs1 _]. cbn [lL lk] in *.
        split; [exact Hs1 | intros Hk0; discriminate Hk0].
      * (* SClearRestore *) eapply shallow_replace; [exact HS | eassumption |].
        intros Hsh Hd0 Hw0. destruct (Hsh Hd0 Hw0) as [Hs1 _]. cbn [lL lk] in *.
        split; [exact Hs1 | intros Hk0; discriminate Hk0].
      * (* STake *) apply shallow_take; auto.
      * (* SGrainOut *) eapply shallow_replace; [exact HS | eassumption |].
        intros Hsh Hd0 Hw0. destruct (Hsh Hd0 Hw0) as [Hs1 _]. cbn [lL lk] in *.
        split; [lia | intros _; lia].
      * (* SCommit *) eapply shallow_replace; [exact HS | eassumption |].
        intros Hsh Hd0 Hw0. destruct (Hsh Hd0 Hw0) as [_ Hs2]. cbn [lL lk] in *.
        split; [specialize (Hs2 eq_refl); lia | intros Hk0; discriminate Hk0].
      * (* SCollect *) apply shallow_collect; auto.
      * (* SFree *) apply shallow_free; auto.
    + (* the capped write *)
      apply (shallow_pin_add s a o pin _ [_]); [exact HS | exact Ha |].
      intros l0 e0 [Hin0|[]]. injection Hin0 as <- <-.
      pose proof (cap_le_source s t a (lca (clab (chunk_of s b)) (clab (chunk_of s a)))).
      apply shallow_new_entry; cbn [lL lk]; [lia | discriminate].
  - apply (shallow_pin_add s a o pin _ [_]); [exact HS | exact Hw |].
    intros l0 e0 [Hin0|[]]. injection Hin0 as <- <-.
    apply shallow_new_entry; cbn [lL lk]; [lia | discriminate].
  - apply (shallow_pin_add s a o pin _ [_]); [exact HS | exact Hw |].
    intros l0 e0 [Hin0|[]]. injection Hin0 as <- <-.
    apply shallow_new_entry; cbn [lL lk]; [lia | discriminate].
Qed.

Theorem shallow_reachablea s : reachablea s -> Inv s /\ Shallow s.
Proof.
  intros Hr. induction Hr as [|s s' Hr [IH1 IH2] Hs]; [split; [apply inv_init | apply shallow_init]|].
  split; [eapply inv_stepa; eauto | eapply shallow_stepa; eauto].
Qed.

(** The depth invariant, stated for entries: the one Walk.v had to weaken is back. *)
Theorem depth_a s l e pin :
  reachablea s -> In (l, e) (ents s) -> cst (chunk_of s (ea e)) <> Dead ->
  wd s (ea e) = WObj (eo e) pin ->
  lL l <= cdep (chunk_of s (ea e)) /\ (lk l = KOut -> lL l < cdep (chunk_of s (ea e))).
Proof.
  intros Hr Hin Hd Hw. destruct (shallow_reachablea s Hr) as [_ HS]. apply (HS l e Hin Hd). eauto.
Qed.

(** ** P2, lemma S and F, with no premise on the scheduler *)

Theorem P2_entry_a s l e :
  reachablea s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  exists pin, wd s (ea e) = WObj (eo e) pin /\
              (forall a2 p2, wd s a2 = WObj (eo e) p2 -> a2 = ea e).
Proof. intros Hr. apply P2_entry_inv. exact (inv_reachablea s Hr). Qed.

Theorem lemma_S_a s T m cp up a l e :
  reachablea s -> collect_pre s T m cp up -> In a cp -> In (l, e) (ents s) -> ea e = a ->
  lk l = KCS \/
  (lk l = KList /\ lt l = T /\ lL l = cdep (chunk_of s a) /\ walkedb T m l = true).
Proof. intros Hr. apply lemma_S_inv. exact (inv_reachablea s Hr). Qed.

Theorem P2_copySuspect_a s T m cp up fate l e a' g :
  reachablea s -> collect_pre s T m cp up -> In (l, e) (ents s) -> walkedb T m l = true ->
  cst (chunk_of s (ea e)) <> Dead -> cwd s (gc s) cp up (ea e) = WFwd a' g ->
  g = gc s /\ scope_test s T m (chunk_of s (ea e)) = true /\
  wd (collect_post s T m cp up fate) a' = WObj (eo e) None /\
  cst (chunk_of (collect_post s T m cp up fate) a') = Live /\
  cown (chunk_of (collect_post s T m cp up fate) a') = T /\
  (forall a2 p2, wd (collect_post s T m cp up fate) a2 = WObj (eo e) p2 -> a2 = a').
Proof. intros Hr. apply P2_copySuspect_inv. exact (inv_reachablea s Hr). Qed.

Theorem out_not_copied_a s T m cp up l e :
  reachablea s -> collect_pre s T m cp up -> In (l, e) (ents s) -> lk l = KOut ->
  ~ In (ea e) cp.
Proof.
  intros Hr Hpre Hin Hk Hcp.
  destruct (lemma_S_a s T m cp up (ea e) l e Hr Hpre Hcp Hin eq_refl) as [H|[H _]];
    rewrite Hk in H; discriminate.
Qed.

Theorem deep_not_copied_a s T m cp up l e :
  reachablea s -> collect_pre s T m cp up -> In (l, e) (ents s) -> lk l <> KCS ->
  cdep (chunk_of s (ea e)) < lL l -> ~ In (ea e) cp.
Proof.
  intros Hr Hpre Hin Hk Hdeep Hcp.
  destruct (lemma_S_a s T m cp up (ea e) l e Hr Hpre Hcp Hin eq_refl) as [H|[_ [_ [H _]]]];
    [contradiction | lia].
Qed.

(** Stronger: there is no entry deeper than its object at all (outside a taken clear set's
    input, where an entry may sit at a forwarding pointer). *)
Theorem no_deep_a s l e :
  reachablea s -> In (l, e) (ents s) -> lk l <> KCS -> cst (chunk_of s (ea e)) <> Dead ->
  lL l <= cdep (chunk_of s (ea e)).
Proof.
  intros Hr Hin Hk Hd. destruct (P2_entry_a s l e Hr Hin Hk Hd) as [pin [Hw _]].
  exact (proj1 (depth_a s l e pin Hr Hin Hd Hw)).
Qed.

(** ** The runs of Walk.v are blocked

    Each theorem is the negation of the conclusion of one of Walk.v's runs without the steal
    order ([S_fails_walk], [F1_walk], [P2_fails_walk]), for the changed walk. *)

Theorem S_walk_blocked_a : ~ exists s T m cp up a l e,
  reachablea s /\ collect_pre s T m cp up /\ In a cp /\ In (l, e) (ents s) /\ ea e = a /\
  lk l = KOut.
Proof.
  intros (s & T & m & cp & up & a & l & e & Hr & Hpre & Ha & Hin & Hea & Hk). subst a.
  exact (out_not_copied_a s T m cp up l e Hr Hpre Hin Hk Ha).
Qed.

Theorem F1_walk_blocked_a : ~ exists s T m cp up l e a' g,
  reachablea s /\ collect_pre s T m cp up /\ In (l, e) (ents s) /\ walkedb T m l = true /\
  cst (chunk_of s (ea e)) = Retired /\ cwd s (gc s) cp up (ea e) = WFwd a' g /\ g <> gc s.
Proof.
  intros (s & T & m & cp & up & l & e & a' & g & Hr & Hpre & Hin & Hw & Hret & Hf & Hg).
  assert (Hd : cst (chunk_of s (ea e)) <> Dead) by (rewrite Hret; discriminate).
  destruct (P2_copySuspect_a s T m cp up (fun _ => Live) l e a' g Hr Hpre Hin Hw Hd Hf) as [E _].
  contradiction.
Qed.

Theorem P2_walk_blocked_a : ~ exists s l e a' g,
  reachablea s /\ In (l, e) (ents s) /\ lk l = KList /\
  cst (chunk_of s (ea e)) = Live /\ wd s (ea e) = WFwd a' g.
Proof.
  intros (s & l & e & a' & g & Hr & Hin & Hk & Hl & Hw).
  assert (Hd : cst (chunk_of s (ea e)) <> Dead) by (rewrite Hl; discriminate).
  assert (Hk' : lk l <> KCS) by (rewrite Hk; discriminate).
  destruct (P2_entry_a s l e Hr Hin Hk' Hd) as [pin [Hw' _]]. rewrite Hw in Hw'. discriminate.
Qed.

(** ** The changed walk in Walk.v's run

    Walk.v's run without the steal order up to the walk ([w4]: W at depth 3, its fork at
    depth 2 stolen by E, its fork at depth 1 not stolen; E's immutable R at depth 3 points
    up to X at depth 1).  The walk's depth is still 2 ([walk_depths]); under the change X is
    pinned at 2 as before but listed at depth 1.  E joins; W, at depth 2, collects depths
    1..2 and copies X: X's entry is in W's list at X's depth, which the collection walks. *)

Definition x5 := mkst (thr w4) (chk w4) (ach w4) (upd (wd w4) 0 (WObj 0 (Some (newpin None 2))))
                      ((mkloc KHeldE 0 (Nat.min 2 (cdep (chunk_of w4 0))), mkent 0 0) :: ents w4)
                      (gc w4) (fresh w4).
Definition x6 := set_ents x5 ([] ++ (mkloc KList 0 1, mkent 0 0) :: []).
Definition x7 := join_post x6 (fun x => Nat.eqb 0 x || Nat.eqb 1 x) 0 [false] (S (length [false])).

Lemma basea s s' : step wb_none s s' -> stepa s s'.
Proof. intros H. apply A_step, C_step, H. Qed.

Lemma rx7 : reachablea x7.
Proof.
  assert (H1 : reachablea w1) by (eapply ra_step; [apply ra_init | apply basea, (SAlloc _ s0 0); act]).
  assert (H2 : reachablea w2) by (eapply ra_step; [exact H1 | apply basea, (SForkLocal _ w1 0 [] false); cmp]).
  assert (H3 : reachablea w3) by (eapply ra_step; [exact H2 | apply basea, (SForkSteal _ w2 0 1 [false]); cmp]).
  assert (H4 : reachablea w4) by (eapply ra_step; [exact H3 | apply basea, (SAlloc _ w3 1); act]).
  assert (H5 : reachablea x5).
  { eapply ra_step; [exact H4|]. apply (A_walk w4 0 1 0 0 None 2).
    - act. - cmp. - vm_compute; discriminate. - ltc. - lec. - cmp. - cmp.
    - right. lec. }
  assert (H6 : reachablea x6).
  { eapply ra_step; [exact H5|]. apply basea, (SEnt2 _ x5 [] [] 0 1 (mkent 0 0)). cmp. }
  eapply ra_step; [exact H6|]. apply basea, (SJoinSteal _ x6 0 1 [false]); [cmp | cmp | no_out].
Qed.

Lemma x_only_thread_0 : forall x, x <> 0 -> thr x7 x = None.
Proof. intros [|[|x]] H; [contradiction | cmp | cmp]. Qed.

Lemma xpre7 : collect_pre x7 0 1 [0] [].
Proof.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply x_only_thread_0. exact Hx.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 0, (Some 2). split; [cmp | cbn [unpinnable]; lec].
Qed.

Theorem fixa_run :
  cap w4 0 1 (lca (path w4 0) (clab (chunk_of w4 1))) = 2 /\ cdep (chunk_of w4 0) = 1 /\
  reachablea x7 /\ collect_pre x7 0 1 [0] [] /\
  In (mkloc KList 0 1, mkent 0 0) (ents x7) /\ cdep (chunk_of x7 0) = 1 /\
  walkedb 0 1 (mkloc KList 0 1) = true.
Proof.
  split; [cmp|]. split; [cmp|]. split; [exact rx7|]. split; [exact xpre7|].
  split; [vm_compute; left; reflexivity|]. split; cmp.
Qed.
