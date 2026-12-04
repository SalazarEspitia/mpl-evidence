(** * With PR 52, every add and every pin is on o's current copy (Protocol.v, [fx] = true).

    [Inv] is an inductive invariant of [step true] (30 clauses; check.py checks the same
    clauses on every state it reaches).  The key clauses:
    - [i_post] and [i_regpost]: the wait.  Once the collection is past its read of the counter,
      the reader is idle or in a window that began after that read ([rpost]); such a reader
      holds only o's current copy, or (after the copy) the from-space copy that r's field still
      points to, until the field is updated.
    - [i_reg]: every address the reader holds is live, and is o's current copy or a forwarding
      pointer to it whose chunk is either retired and not yet past a quiescent point
      ([ret] = 1) or about to be retired by the running collection.
    - [i_kept]: a pinned from-space object is kept by the walk, or is still ahead in markAndAdd.
    - [i_commit], [i_cas], [i_add]: from the pin's CAS to the add, the address is o's current
      copy, live, pinned, its header not yet marked.
    The proof of [inv_step] is by cases on the step and the clause; the tactics below do most
    cases, and a few clauses are by hand (the reader's pre-facts, the walk, the root skip, the
    free). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From A1W Require Import Protocol.

(** The collection's phases. *)
Definition after_cas (g : gpc) : bool :=
  match g with GStoreFld _ | GRoots | GRRel _ | GRCopy _ _ | GRStore _ _ | GFree => true | _ => false end.
Definition traced (g : gpc) : bool :=
  match g with GRoots | GRRel _ | GRCopy _ _ | GRStore _ _ | GFree => true | _ => false end.
Definition walked (g : gpc) : bool :=
  match g with GTrace | GCCopy _ _ | GCCas _ _ _ | GStoreFld _ => true | g => traced g end.
(** r's field not yet dealt with by markAndAdd, for o at [y]. *)
Definition pretrace (g : gpc) (y : addr) : bool :=
  match g with GTrace => true | GCCopy p _ | GCCas p _ _ => p =? y | _ => false end.
(** A copy made but not yet published. *)
Definition inflight (g : gpc) (y : addr) : bool :=
  match g with GCCas _ _ q | GRStore _ q => q =? y | _ => false end.

(** The addresses the reader holds. *)
Definition regs (r : rpc) : list addr :=
  match r with
  | RLoaded p | RHdr p | RFwd p | RPin p | RCas p _ | RRem p | RTest p | RAdd p => [p]
  | RRacy p0 p => [p0; p]
  | _ => []
  end.

(** What a reader whose window began after the collection read the counter can hold. *)
Definition regpost (s : st) (y : addr) : Prop :=
  match gp s with
  | GIdle => True
  | GWait _ | GWalk | GTrace => y = cur s /\ fld s = Some y
  | GCCopy _ _ | GCCas _ _ _ => y = cur s
  | GStoreFld _ => y = cur s \/ fld s = Some y
  | _ => (y = cur s -> fs s y = false \/ kept s y = true) /\ (y <> cur s -> fs s y = true)
  end.

(** The wait: while the counter still reads [seen], the reader is in a window that began
    before the read; once it has moved on, the reader is idle or in a later window. *)
Definition postok (s : st) : Prop :=
  match gp s with
  | GIdle => rpost s = false
  | GWait seen => Nat.odd seen = true /\ seen <= cnt s /\ (cnt s = seen -> rpost s = false) /\
                  (cnt s <> seen -> rpost s = true \/ is_idle (rp s) = true)
  | _ => rpost s = true \/ is_idle (rp s) = true
  end.

Record Inv (o : nat) (s : st) : Prop := {
  i_cnt : Nat.odd (cnt s) = negb (is_idle (rp s));
  i_hdr : forall y o' b pn, wd s y = WObj o' b pn ->
          o' = o /\ ((y = cur s /\ live s y = true) \/ inflight (gp s) y = true);
  i_cur : live s (cur s) = true -> ishdr (wd s (cur s)) = true;
  i_curret : ret s (cur s) = 0 /\ rch s (cur s) = false;
  i_dead : forall y, live s y = false -> ret s y = 0 /\ fs s y = false /\ kept s y = false /\ rch s y = false;
  i_fs : forall y, fs s y = true -> live s y = true;
  i_kfs : forall y, kept s y = true \/ rch s y = true -> fs s y = true;
  i_kpin : forall y, kept s y = true -> ispin (wd s y) = true;
  i_rch : forall y, rch s y = true -> isfwd (wd s y) = true;
  i_ret : forall y, ret s y <> 0 ->
          live s y = true /\ fs s y = false /\ (ret s y = 1 \/ ret s y = 2) /\ isfwd (wd s y) = true;
  i_ret1 : forall y, ret s y = 1 -> is_idle (rp s) = false;
  i_rem : forall y, ispin (wd s y) = true -> In y (rem s) \/ rp s = RRem y;
  i_kept : walked (gp s) = true -> forall y, fs s y = true -> ispin (wd s y) = true ->
           kept s y = true \/ (fld s = Some y /\ pretrace (gp s) y = true);
  i_gcc : forall p h, (gp s = GCCopy p h \/ exists q, gp s = GCCas p h q) ->
          p = cur s /\ live s p = true /\ fs s p = true /\ kept s p = false /\ fld s = Some p /\
          (exists b, h = WObj o b None) /\ (wd s p = h \/ ispin (wd s p) = true);
  i_gcas : forall p h q, gp s = GCCas p h q ->
           q <> p /\ live s q = true /\ fs s q = false /\ wd s q = h /\ ret s q = 0 /\ rch s q = false;
  i_grr : forall p, (gp s = GRRel p \/ (exists h, gp s = GRCopy p h) \/ (exists q, gp s = GRStore p q)) ->
          p = cur s /\ root s = Some p /\ live s p = true /\ fs s p = true /\ kept s p = false /\
          isunp (wd s p) = true;
  i_grc : forall p h, gp s = GRCopy p h -> wd s p = h;
  i_grs : forall p q, gp s = GRStore p q ->
          q <> p /\ live s q = true /\ fs s q = false /\ ishdr (wd s q) = true /\ ret s q = 0 /\ rch s q = false;
  i_gsf : forall q, gp s = GStoreFld q ->
          q = cur s /\ live s q = true /\ fs s q = false /\
          exists x, fld s = Some x /\ wd s x = WFwd q 0 /\ live s x = true /\ fs s x = true /\
                    rch s x = true /\ kept s x = false;
  i_fld : forall y, fld s = Some y -> (y = cur s /\ live s y = true) \/ gp s = GStoreFld (cur s);
  i_root : forall y, root s = Some y -> (y = cur s /\ live s y = true) \/
           (((exists q, gp s = GStoreFld q) \/ gp s = GRoots) /\ wd s y = WFwd (cur s) 0 /\
            live s y = true /\ fs s y = true /\ rch s y = true /\ kept s y = false /\ fs s (cur s) = false /\
            live s (cur s) = true);
  i_traced : traced (gp s) = true -> forall y, fld s = Some y -> fs s y = false \/ kept s y = true;
  i_free : gp s = GFree -> forall y, root s = Some y -> fs s y = false \/ kept s y = true;
  i_post : postok s;
  i_reg : forall y, In y (regs (rp s)) -> live s y = true /\
          (y = cur s \/ (wd s y = WFwd (cur s) 0 /\ live s (cur s) = true /\
                         (ret s y = 1 \/ (after_cas (gp s) = true /\ fs s y = true /\ rch s y = true /\
                                          kept s y = false /\ fs s (cur s) = false))));
  i_regpost : rpost s = true -> forall y, In y (regs (rp s)) -> regpost s y;
  i_commit : forall y, (rp s = RRem y \/ rp s = RTest y \/ rp s = RAdd y) ->
             y = cur s /\ live s y = true /\ ispin (wd s y) = true;
  i_cas : forall y h, rp s = RCas y h -> exists b, h = WObj o b None;
  i_rfwd : forall y, rp s = RFwd y -> live s (cur s) = true /\ ispin (wd s (cur s)) = true;
  i_add : forall y, rp s = RAdd y -> issusp (wd s y) = false }.

Ltac unf := unfold free_st, walk_keep, age, dies, retires in *;
  cbn [alloc_st set_live set_wd set_fs set_kept set_rch set_ret set_fld set_root set_rem set_cnt set_rp set_gp
       set_cur set_rpost live wd fs kept rch ret fld root rem cnt rp gp cur rpost] in *.

Ltac norm := unfold is_idle, regs, regpost, postok, after_cas, traced, walked, pretrace, inflight in *;
  simpl in *.

Ltac rw_eqs := repeat match goal with
  | H : rp ?s = ?v |- _ => progress (rewrite H in *)
  | H : gp ?s = ?v |- _ => progress (rewrite H in *)
  end.

Ltac upd_t := unfold upd in *; repeat match goal with
  | |- context [?a =? ?a] => rewrite Nat.eqb_refl
  | H : context [?a =? ?a] |- _ => rewrite Nat.eqb_refl in H
  | N : ?a <> ?b |- context [?a =? ?b] => rewrite (proj2 (Nat.eqb_neq a b) N)
  | N : ?a <> ?b, H : context [?a =? ?b] |- _ => rewrite (proj2 (Nat.eqb_neq a b) N) in H
  | N : ?b <> ?a |- context [?a =? ?b] => rewrite (proj2 (Nat.eqb_neq a b) (not_eq_sym N))
  | N : ?b <> ?a, H : context [?a =? ?b] |- _ => rewrite (proj2 (Nat.eqb_neq a b) (not_eq_sym N)) in H
  | |- context [?a =? ?b] => destruct (Nat.eqb_spec a b); subst
  | H : context [?a =? ?b] |- _ => destruct (Nat.eqb_spec a b); subst
  end.

Ltac bsplit := repeat match goal with
  | |- context [if ?b then _ else _] => destruct b eqn:?
  | H : context [if ?b then _ else _] |- _ => destruct b eqn:?
  end.

Ltac dj := repeat match goal with
  | H : _ /\ _ |- _ => destruct H
  | H : exists _, _ |- _ => destruct H
  | H : In _ [] |- _ => destruct H
  | H : In _ (_ :: _) |- _ => destruct H as [H|H]
  | H : Some _ = Some _ |- _ => injection H as H
  | H : (_ && _)%bool = true |- _ => apply andb_true_iff in H
  | H : (_ || _)%bool = true |- _ => apply orb_true_iff in H
  | H : negb _ = true |- _ => apply negb_true_iff in H
  | H : (_ =? _) = true |- _ => apply Nat.eqb_eq in H
  | H : (_ =? _) = false |- _ => apply Nat.eqb_neq in H
  | H : ?C _ _ _ = ?C _ _ _ |- _ => injection H; clear H; intros
  | H : ?C _ _ = ?C _ _ |- _ => injection H; clear H; intros
  | H : ?C _ = ?C _ |- _ => injection H; clear H; intros
  end.

Ltac fin := try discriminate; try congruence; try lia;
  repeat (match goal with |- _ /\ _ => split end); try assumption; try reflexivity; try discriminate;
  try congruence; try lia;
  try solve [eauto 2]; try (left; solve [eauto 2 | congruence]); try (right; solve [eauto 2 | congruence]).

(** Split disjunctions too (in hypotheses that are not quantified), pruning by discriminate. *)
Ltac dj2 := repeat (dj; match goal with
  | H : _ \/ _ |- _ => destruct H as [H|H]; try discriminate; try congruence
  end); dj.

(** Introduce the new clause's variables and premises, specializing the old clause [H] (the
    same field of the invariant) at each, as long as the types match. *)
Ltac go H := repeat (match goal with
  | |- forall x : _, _ => let x' := fresh x in intro x'; try specialize (H x')
  end).

(** Modus ponens on non-dependent implications in the context. *)
Ltac mp := repeat match goal with
  | H : ?a = ?a -> _ |- _ => specialize (H eq_refl)
  | H : ?A -> ?B, H2 : ?A |- _ => match type of A with Prop => specialize (H H2) end
  end.

(** Case on the equalities that premises test. *)
Ltac dec := repeat match goal with
  | H : (?a = ?b -> _) |- _ => let E := fresh in destruct (Nat.eq_dec a b) as [E|E]; [specialize (H E) | clear H]
  | H : (?a <> ?b -> _) |- _ => let E := fresh in destruct (Nat.eq_dec a b) as [E|E]; [clear H | specialize (H E)]
  end.

(** Instantiate the clauses about the collection's phase, and about r's field and the root. *)
Ltac gsat := 
  try match goal with E : gp ?s = GCCopy ?p ?h, I : _ |- _ =>
    first [pose proof (I p h (or_introl E)) | pose proof (I p h (or_introl eq_refl))] end;
  try match goal with E : gp ?s = GCCas ?p ?h ?q, I : _ |- _ =>
    first [pose proof (I p h (or_intror (ex_intro _ q E))) | pose proof (I p h (or_intror (ex_intro _ q eq_refl)))] end;
  try match goal with E : gp ?s = GCCas ?p ?h ?q, I : _ |- _ =>
    first [pose proof (I p h q E) | pose proof (I p h q eq_refl)] end;
  try match goal with E : gp ?s = GRRel ?p, I : _ |- _ =>
    first [pose proof (I p (or_introl E)) | pose proof (I p (or_introl eq_refl))] end;
  try match goal with E : gp ?s = GRCopy ?p ?h, I : _ |- _ =>
    first [pose proof (I p (or_intror (or_introl (ex_intro _ h E))))
          | pose proof (I p (or_intror (or_introl (ex_intro _ h eq_refl))))] end;
  try match goal with E : gp ?s = GRCopy ?p ?h, I : _ |- _ =>
    first [pose proof (I p h E) | pose proof (I p h eq_refl)] end;
  try match goal with E : gp ?s = GRStore ?p ?q, I : _ |- _ =>
    first [pose proof (I p (or_intror (or_intror (ex_intro _ q E))))
          | pose proof (I p (or_intror (or_intror (ex_intro _ q eq_refl))))] end;
  try match goal with E : gp ?s = GRStore ?p ?q, I : _ |- _ =>
    first [pose proof (I p q E) | pose proof (I p q eq_refl)] end;
  try match goal with E : gp ?s = GStoreFld ?q, I : _ |- _ =>
    first [pose proof (I q E) | pose proof (I q eq_refl)] end;
  try match goal with E : fld ?s = Some ?y, I : _ |- _ => pose proof (I y E) end;
  try match goal with E : root ?s = Some ?y, I : _ |- _ => pose proof (I y E) end;
  try match goal with E : ret ?s ?y = 1, I : _ |- _ => pose proof (I y E) end.

(** Rewrite words known to be a constructor everywhere. *)
Ltac rwwd := repeat match goal with
  | E : wd ?s ?y = WFwd _ _ |- _ => progress (rewrite E in *)
  | E : wd ?s ?y = WObj _ _ _ |- _ => progress (rewrite E in *)
  | E : wd ?s ?y = WNone |- _ => progress (rewrite E in *)
  | E : fld ?s = _, H : context [match fld ?s with _ => _ end] |- _ => rewrite E in H
  | E : root ?s = _, H : context [match root ?s with _ => _ end] |- _ => rewrite E in H
  end.

Lemma wk_pin s y : existsb (fun y0 => (y0 =? y) && ispin (wd s y0)) (rem s) = true ->
  ispin (wd s y) = true /\ In y (rem s).
Proof.
  intros H; apply existsb_exists in H as [x [Hin Hx]]; apply andb_true_iff in Hx as [E P].
  apply Nat.eqb_eq in E; subst; auto.
Qed.



(** A small goal-directed prover for what is left. *)
Ltac pr := first [ assumption | reflexivity | discriminate | congruence | lia
  | match goal with |- _ /\ _ => split; pr end
  | match goal with |- _ \/ _ => first [left; pr | right; pr] end
  | match goal with |- exists _, _ => eexists; pr end
  | match goal with |- _ -> _ => intro; pr end
  | match goal with |- context [?a =? ?b] => destruct (Nat.eqb_spec a b); subst; pr end
  | solve [eauto 4] ].

(** Case on a word that a premise tests, and instantiate the header clause. *)
Ltac wcase := match goal with H : ?f (wd ?s ?y) = _ |- _ =>
  lazymatch f with
  | ispin => idtac | isunp => idtac | ishdr => idtac | isfwd => idtac | issusp => idtac end;
  let E := fresh "Ew" in destruct (wd s y) as [|? ? [?|]|? ?] eqn:E; cbn in *; try discriminate end.
Ltac wsat := try match goal with
  | E : wd ?s ?y = WObj ?o' ?b ?pn, I : _ |- _ =>
    let F := fresh "Fh" in let Eo := fresh "Eo" in pose proof (I y o' b pn E) as F; destruct F as [Eo _];
    try (subst o')
  end.

(** Rewrite boolean facts into the goal. *)
Ltac rwb := repeat match goal with
  | H : ?x = ?b |- context [?x] =>
    lazymatch b with true => idtac | false => idtac end;
    lazymatch x with true => fail | false => fail | _ => rewrite H end
  end.
Ltac rwbh := repeat match goal with
  | H : ?x = ?b, H2 : context [?x] |- _ =>
    lazymatch b with true => idtac | false => idtac end;
    lazymatch x with true => fail | false => fail | _ => rewrite H in H2 end
  end.

(** Instantiate the clauses whose first premise is a known fact about one chunk. *)
Ltac sat1 := repeat match goal with
  | E : ?f ?s ?y = ?b, I : _ |- _ =>
    lazymatch f with live => idtac | fs => idtac | kept => idtac | rch => idtac | ret => idtac end;
    let T := type of (I y E) in lazymatch goal with _ : T |- _ => fail | _ => pose proof (I y E) end
  | E : ?f ?s ?y = true, I : _ |- _ =>
    lazymatch f with kept => idtac | rch => idtac end;
    let T := type of (I y (or_introl E)) in lazymatch goal with _ : T |- _ => fail | _ => pose proof (I y (or_introl E)) end
  | E : ?f ?s ?y = true, I : _ |- _ =>
    lazymatch f with kept => idtac | rch => idtac end;
    let T := type of (I y (or_intror E)) in lazymatch goal with _ : T |- _ => fail | _ => pose proof (I y (or_intror E)) end
  | E : ret ?s ?y = S _, I : _ |- _ =>
    let P := constr:(I y ltac:(lia)) in let T := type of P in
    lazymatch goal with _ : T |- _ => fail | _ => pose proof P end
  end.
Ltac bnorm := rewrite ?andb_true_r, ?andb_false_r, ?orb_false_r, ?orb_true_r, ?andb_true_l, ?andb_false_l in *.
Ltac again := rw_eqs; cbn in *; mp; gsat; wsat; mp; dec; rwwd; rwb; norm; dj2; subst; mp; rwwd; rwb; norm; fin; try solve [pr].

Ltac tt H := norm; dj2; subst; upd_t; bsplit; dj2; subst; norm; try assumption; fin;
  try (mp; rwwd; norm; dj2; subst; mp; fin); try solve [pr]; try solve [gsat; dec; again]; try solve [gsat; wcase; wsat; again].

Ltac t H := try assumption; let H0 := fresh "Hc" in pose proof H as H0; go H0; tt H.

(** The reader's registers, with the old [Ireg] and [Iregpost] at the same address. *)
Ltac treg Ireg Iregpost := let y := fresh "y" in let Hy := fresh "Hy" in intros y Hy;
  pose proof (Ireg y Hy) as RgY; pose proof (fun E => Iregpost E y Hy) as RpY;
  match type of Hy with In _ (regs (rp ?s)) => let Ni := fresh "Ni" in
    assert (Ni : is_idle (rp s) = false) by (destruct (rp s); cbn in Hy; first [reflexivity | contradiction]) end;
  clear Ireg; tt Ireg.

Ltac tregp Ireg Iregpost := let E := fresh "E" in let y := fresh "y" in let Hy := fresh "Hy" in intros E y Hy;
  pose proof (Ireg y Hy) as RgY; try pose proof (Iregpost E y Hy) as RpY; clear Iregpost; tt Iregpost.

(** Destruct the collection's phase (in the goal and everywhere). *)
Ltac dg := match goal with |- context [gp ?s] => destruct (gp s) eqn:? end; rw_eqs; cbn in *.

Ltac prep := rw_eqs; constructor; unf; rw_eqs.



(** The reader's facts about an address [p] it holds in the old state (before [prep]). *)
Ltac rf0 p Ireg Iregpost Iret := match goal with Hr : rp ?s = _ |- _ =>
  let Hin := fresh "Hin" in
  assert (Hin : In p (regs (rp s))) by (rewrite Hr; simpl; auto);
  let Rg := fresh "Rg" in let Rp := fresh "Rp" in let Rt := fresh "Rt" in
  pose proof (Ireg p Hin) as Rg; pose proof (fun E => Iregpost E p Hin) as Rp;
  assert (Rt : ret s p = 1 -> fs s p = false)
    by (let E := fresh in intro E; destruct (Iret p ltac:(lia)) as (_ & ? & _); assumption);
  clear Hin end.

Ltac rpt0 Ipost := match goal with Hr : rp ?s = _ |- _ =>
  let R := fresh "Rpt" in
  assert (R : rpost s = true \/ gp s = GIdle \/ exists seen, gp s = GWait seen)
    by (let Eg := fresh in destruct (gp s) eqn:Eg; rewrite ?Eg in Ipost; cbn in Ipost; eauto;
        destruct Ipost as [?|Hi]; auto; rewrite Hr in Hi; discriminate) end.

Ltac t2 := try (match goal with |- context [gp ?s] => destruct (gp s) eqn:? end); gsat; rw_eqs; cbn in *; dj2; subst; dec; again.

Ltac t3 := sat1; rwbh; bnorm; again.
Ltac bcase := repeat match goal with |- context [?f ?s ?y] =>
  lazymatch f with live => idtac | fs => idtac | kept => idtac | rch => idtac end;
  let E := fresh "B" in destruct (f s y) eqn:E end.
Ltac t4 := bcase; cbn in *; sat1; rwbh; bnorm; again.

Lemma inv_step o s s' : Inv o s -> step true s s' -> Inv o s'.
Proof.
  intros I St.
  destruct I as [Icnt Ihdr Icur Icurret Idead Ifs Ikfs Ikpin Irch Iret Iret1 Irem Ikept Igcc Igcas Igrr Igrc
    Igrs Igsf Ifld Iroot Itraced Ifree Ipost Ireg Iregpost Icommit Icas Irfwd Iadd].
  unfold postok, regpost in *.
  destruct St.
  - (* R_enter *) (prep; [> (rewrite Nat.odd_succ, <- Nat.negb_odd, Icnt; reflexivity) | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | (unfold postok, is_idle in *; cbn in *; dg; dj; pr) | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* R_load_none *) (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* R_load *) match goal with Hf : fld s = Some ?p |- _ => destruct (Ifld p Hf) as [[? ?]|Gs]; [subst p | pose proof (Igsf _ Gs) as Fs] end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost; t2 | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_decheck *) (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* R_hdr_pinned *) match goal with Hr : rp s = RHdr ?p |- _ => rf0 p Ireg Iregpost Iret end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_hdr_manage *) match goal with Hr : rp s = RHdr ?p |- _ => rf0 p Ireg Iregpost Iret end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_racy_fwd *) match goal with Hr : rp s = RRacy ?p0 ?p |- _ => rf0 p0 Ireg Iregpost Iret; rf0 p Ireg Iregpost Iret end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost; t2 | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_racy_pinned *) match goal with Hr : rp s = RRacy ?p0 ?p |- _ => rf0 p0 Ireg Iregpost Iret; rf0 p Ireg Iregpost Iret end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_racy_pin *) match goal with Hr : rp s = RRacy ?p0 ?p |- _ => rf0 p0 Ireg Iregpost Iret; rf0 p Ireg Iregpost Iret end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_fwd_fwd *) match goal with Hr : rp s = RFwd ?p |- _ => rf0 p Ireg Iregpost Iret; pose proof (Irfwd p Hr) as Rf end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost; t2 | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_fwd_end *) match goal with Hr : rp s = RFwd ?p |- _ => rf0 p Ireg Iregpost Iret; pose proof (Irfwd p Hr) as Rf end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_pin_fwd *) match goal with Hr : rp s = RPin ?p |- _ => rf0 p Ireg Iregpost Iret end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost; t2 | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_pin_already *) match goal with Hr : rp s = RPin ?p |- _ => rf0 p Ireg Iregpost Iret end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_pin_read *) match goal with Hr : rp s = RPin ?p |- _ => rf0 p Ireg Iregpost Iret end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | (intros y h E; injection E as Ey Eh; subst y h; destruct Rg as [Lp [Ec|[F _]]]; [subst p | rewrite F in *; cbn in *; discriminate]; specialize (Icur Lp); destruct (wd s (cur s)) as [|o' b [u|]|n a] eqn:E; rwwd; cbn in *; try discriminate; destruct (Ihdr _ _ _ _ E) as [-> _]; eauto) | t Irfwd | t Iadd ]) .. ].
  - (* R_cas_ok *) match goal with Hr : rp s = RCas ?p ?h, Hw : wd s ?p = ?h |- _ => destruct (Icas p h Hr) as [b0 Eh]; revert Hw; subst h; intro Hw; rf0 p Ireg Iregpost Iret; destruct Rg as [Lp [Ec|[F _]]]; [subst p | rewrite F in Hw; discriminate]; rpt0 Ipost end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept; t2 | t Igcc | t Igcas | t Igrr; t2 | t Igrc; t2 | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_cas_fail *) (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* R_rem *) match goal with Hr : rp s = RRem ?p |- _ => pose proof (Icommit p (or_introl Hr)) as Cm end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_test_susp *) (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* R_test *) match goal with Hr : rp s = RTest ?p |- _ => pose proof (Icommit p (or_intror (or_introl Hr))) as Cm end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_add *) match goal with Hr : rp s = RAdd ?p |- _ => destruct (Icommit p (or_intror (or_intror Hr))) as (Ec & Lp & Pp); subst p; destruct (wd s (cur s)) as [|o' b [u|]|n a] eqn:Ew; cbn in Pp; try discriminate; destruct (Ihdr _ _ _ _ Ew) as [-> _]; rpt0 Ipost end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept; t2 | t Igcc | t Igcas | t Igrr; t2 | t Igrc; t2 | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* R_leave *) (prep; [> (rewrite Nat.odd_succ, <- Nat.negb_odd, Icnt; reflexivity) | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | (unfold postok, is_idle in *; cbn in *; dg; dj; pr) | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* O_clear *) (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* O_store *) (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | (intros y E; destruct (Iroot y E) as [?|[[[? ?]|?] _]]; [left; assumption | discriminate | discriminate]) | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* O_drop *) (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]).
  - (* G_begin *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | (unfold postok in *; cbn [gp cnt rpost rp andb] in *; destruct (Nat.odd (cnt s)) eqn:Eo; [cbn; repeat split; auto; intros; congruence | cbn; right; try rewrite Eo in Icnt; destruct (rp s); cbn in *; congruence]) | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_wait *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_walk *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin; match goal with H : existsb _ _ = true |- _ => apply wk_pin in H as [? ?]; assumption end | t Irch | t Iret | t Iret1 | t Irem | (intros _ y Hfs Hpin; destruct (Irem y Hpin) as [Hin|Hr]; [left; apply orb_true_iff; right; rewrite Hfs; cbn [andb]; apply existsb_exists; exists y; rewrite Nat.eqb_refl, Hpin; split; [assumption | reflexivity] | right; destruct Ipost as [Rp|Hi]; [|rewrite Hr in Hi; discriminate]; pose proof (Iregpost Rp y) as R; rewrite Hr in R; cbn in R; destruct (R (or_introl eq_refl)) as [_ Hf]; auto]) | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_trace_fwd *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_trace_pinned *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_trace_read *) gsat; match goal with Hu : isunp (wd s ?p) = true |- _ => assert (kept s p = false) by (destruct (kept s p) eqn:K; [specialize (Ikpin p K); destruct (wd s p) as [|? ? [?|]|? ?]; discriminate | reflexivity]); destruct (wd s p) as [|o' b [u|]|n a] eqn:Ew; cbn in Hu; try discriminate end; wsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_trace_skip *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_ccopy *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | (intros y Hr; destruct (Icommit y (or_intror (or_intror Hr))) as (_ & Ly & _); pose proof (Iadd y Hr) as Ay; unfold upd; destruct (Nat.eqb_spec y q); [subst; congruence | exact Ay]) ]) .. ].
  - (* G_ccas_ok *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_ccas_fail *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_storefld *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_root_fwd *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_root_read *) gsat; match goal with Hu : isunp (wd s ?p) = true |- _ => assert (kept s p = false) by (destruct (kept s p) eqn:K; [specialize (Ikpin p K); destruct (wd s p) as [|? ? [?|]|? ?]; discriminate | reflexivity]); destruct (wd s p) as [|o' b [u|]|n a] eqn:Ew; cbn in Hu; try discriminate end; wsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_root_skip *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | (intros _ y Ey; pose proof (Iroot y Ey) as Ry; destruct (fs s y) eqn:F; [right | left; reflexivity]; revert Ry; rewrite Ey in *; intros Ry; match goal with Hm0 : fs s y = false \/ _ |- _ => rename Hm0 into Hm end; destruct Hm as [Hm|[Hm|Hm]]; [congruence | destruct Ry as [[E1 L1]|[_ [W1 _]]]; [subst y; specialize (Icur L1); rewrite Hm in Icur; discriminate | congruence] | destruct (Ikept eq_refl y F Hm) as [K|[_ K]]; [exact K | discriminate]]) | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_rrel_read *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_rrel_no *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_rcopy *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | (intros y Hr; destruct (Icommit y (or_intror (or_intror Hr))) as (_ & Ly & _); pose proof (Iadd y Hr) as Ay; unfold upd; destruct (Nat.eqb_spec y q); [subst; congruence | exact Ay]) ]) .. ].
  - (* G_rstore *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (treg Ireg Iregpost; t3) | (tregp Ireg Iregpost) | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
  - (* G_free *) gsat; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | (intros y Hl; repeat split; pose proof (Ifs y) as A1; pose proof (Idead y) as A2; destruct (Nat.eq_dec (ret s y) 0) as [R0|R0]; [|pose proof (Iret y R0) as A3]; destruct (fs s y), (kept s y), (rch s y), (live s y); cbn in *; mp; intuition (try discriminate; try congruence; try lia; try reflexivity)) | t Ifs | t Ikfs | t Ikpin | t Irch | (intros y Hr; pose proof (Ifs y) as A1; pose proof (Irch y) as A4; destruct (Nat.eq_dec (ret s y) 0) as [R0|R0]; [|pose proof (Iret y R0) as A3]; destruct (fs s y), (kept s y), (rch s y), (live s y), (is_idle (rp s)); cbn in *; mp; intuition (try discriminate; try congruence; try lia; try reflexivity)) | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | (intros y Hy; pose proof (Ireg y Hy) as Rg; assert (Ni : is_idle (rp s) = false) by (destruct (rp s); cbn in Hy; first [reflexivity | contradiction]); assert (Rp : rpost s = true) by (destruct Ipost as [?|Hi]; [assumption | rewrite Ni in Hi; discriminate]); pose proof (Iregpost Rp y Hy) as Py; destruct Rg as [Ly [Ec|(Wy & Lc & [R1|(_ & Fy & Ry & Ky & Fc)])]]; [ subst y; split; [|left; reflexivity]; pose proof (proj1 Py eq_refl) as FK; rewrite Ly; destruct (fs s (cur s)), (kept s (cur s)), (rch s (cur s)); cbn in *; destruct FK; congruence | exfalso; destruct (Nat.eq_dec y (cur s)) as [E|E]; [subst y; specialize (Icur Lc); rewrite Wy in Icur; discriminate | destruct (Iret y ltac:(lia)) as (_ & F & _); rewrite (proj2 Py E) in F; discriminate] | split; [rewrite Ly, Fy, Ky, Ry; reflexivity|]; right; rewrite ?Fy, ?Ky, ?Ry, ?Wy, ?Lc, ?Fc, ?Ni; cbn; repeat split; try reflexivity; left; reflexivity ]) | (tregp Ireg Iregpost) | (intros y Hc; destruct (Icommit y Hc) as (Ey & Ly & Pc); subst y; assert (Hy : In (cur s) (regs (rp s))) by (destruct Hc as [E|[E|E]]; rewrite E; left; reflexivity); assert (Ni : is_idle (rp s) = false) by (destruct (rp s); cbn in Hy; first [reflexivity | contradiction]); assert (Rp : rpost s = true) by (destruct Ipost as [?|Hi]; [assumption | rewrite Ni in Hi; discriminate]); pose proof (proj1 (Iregpost Rp _ Hy) eq_refl) as FK; split; [reflexivity|]; rewrite Ly; destruct (fs s (cur s)), (kept s (cur s)), (rch s (cur s)); cbn in *; destruct FK; try discriminate; auto) | t Icas | (intros y Hr; destruct (Irfwd y Hr) as [Lc Pc]; assert (Hy : In y (regs (rp s))) by (rewrite Hr; left; reflexivity); assert (Ni : is_idle (rp s) = false) by (rewrite Hr; reflexivity); assert (Rp : rpost s = true) by (destruct Ipost as [?|Hi]; [assumption | rewrite Ni in Hi; discriminate]); pose proof (Iregpost Rp y Hy) as Py; destruct (Ireg y Hy) as [Ly [Ec|(Wy & _ & [R1|(_ & Fy & Ry & Ky & Fc)])]]; [ subst y; pose proof (proj1 Py eq_refl) as FK; rewrite Lc; destruct (fs s (cur s)), (kept s (cur s)), (rch s (cur s)); cbn in *; destruct FK; try discriminate; auto | exfalso; destruct (Nat.eq_dec y (cur s)) as [E|E]; [subst y; rewrite Wy in Pc; discriminate | destruct (Iret y ltac:(lia)) as (_ & F & _); rewrite (proj2 Py E) in F; discriminate] | rewrite Lc, Fc; cbn; auto ]) | t Iadd ]) .. ].
  - (* E_free *) match goal with H : ret s ?c = 2 |- _ => destruct (Iret c ltac:(lia)) as (Lc & Fc & _ & Wc); assert (Kc : kept s c = false) by (destruct (kept s c) eqn:K; [rewrite (Ikfs c (or_introl K)) in Fc; discriminate | reflexivity]); assert (Rc : rch s c = false) by (destruct (rch s c) eqn:K; [rewrite (Ikfs c (or_intror K)) in Fc; discriminate | reflexivity]); assert (Nc : c <> cur s) by (intro E; subst c; destruct Icurret as [E0 _]; lia) end; [> (prep; [> t Icnt | t Ihdr | t Icur | t Icurret | t Idead | t Ifs | t Ikfs | t Ikpin | t Irch | t Iret | t Iret1 | t Irem | t Ikept | t Igcc | t Igcas | t Igrr | t Igrc | t Igrs | t Igsf | t Ifld | t Iroot | t Itraced | t Ifree | t Ipost | t Ireg | t Iregpost | t Icommit | t Icas | t Irfwd | t Iadd ]) .. ].
Qed.

Lemma inv_init o s : Init o s -> Inv o s.
Proof.
  intros [Hrp Hgp Hcnt Hrpost Hlive [b0 [pn0 [Hw0 Hrem0]]] Hother Hfld Hroot Hret Hfs].
  assert (Hoh : forall y o' b pn, wd s y = WObj o' b pn -> y = cur s /\ o' = o).
  { intros y o' b pn E. destruct (Nat.eq_dec y (cur s)) as [->|ne].
    - rewrite Hw0 in E. injection E as -> _ _. auto.
    - specialize (Hother y ne). rewrite E in Hother. discriminate. }
  assert (Hf : forall y, fs s y = false) by (intro y; apply Hfs).
  assert (Hk : forall y, kept s y = false) by (intro y; apply Hfs).
  assert (Hc : forall y, rch s y = false) by (intro y; apply Hfs).
  constructor.
  - rewrite Hrp. cbn. rewrite <- Nat.negb_even, Hcnt. reflexivity.
  - intros y o' b pn E. destruct (Hoh _ _ _ _ E) as [-> ->]. split; [reflexivity | left; auto].
  - intros _. rewrite Hw0. reflexivity.
  - split; [apply Hret | apply Hc].
  - intros y _. repeat split; auto.
  - intros y E. rewrite Hf in E. discriminate.
  - intros y [E|E]; [rewrite Hk in E | rewrite Hc in E]; discriminate.
  - intros y E. rewrite Hk in E. discriminate.
  - intros y E. rewrite Hc in E. discriminate.
  - intros y E. rewrite Hret in E. congruence.
  - intros y E. rewrite Hret in E. discriminate.
  - intros y E. left. destruct (wd s y) as [|o' b pn|n a] eqn:W; try discriminate.
    destruct (Hoh _ _ _ _ W) as [-> ->]. rewrite Hw0 in W. injection W as <- <-.
    apply Hrem0. destruct pn0; [discriminate | cbn in E; discriminate].
  - rewrite Hgp. cbn. discriminate.
  - intros p h [E|[q E]]; rewrite Hgp in E; discriminate.
  - intros p h q E. rewrite Hgp in E. discriminate.
  - intros p [E|[[h E]|[q E]]]; rewrite Hgp in E; discriminate.
  - intros p h E. rewrite Hgp in E. discriminate.
  - intros p q E. rewrite Hgp in E. discriminate.
  - intros q E. rewrite Hgp in E. discriminate.
  - intros y E. destruct Hfld as [F|F]; rewrite F in E; [discriminate | injection E as <-; left; auto].
  - intros y E. destruct Hroot as [F|F]; rewrite F in E; [discriminate | injection E as <-; left; auto].
  - rewrite Hgp. cbn. discriminate.
  - intros E. rewrite Hgp in E. discriminate.
  - unfold postok. rewrite Hgp. exact Hrpost.
  - intros y. rewrite Hrp. cbn. tauto.
  - rewrite Hrpost. discriminate.
  - intros y. rewrite Hrp. intros [E|[E|E]]; discriminate.
  - intros y h. rewrite Hrp. discriminate.
  - intros y. rewrite Hrp. discriminate.
  - intros y. rewrite Hrp. discriminate.
Qed.

Theorem inv_reach o s0 s : Init o s0 -> reach true s0 s -> Inv o s.
Proof.
  intros Hi R. induction R.
  - apply inv_init. exact Hi.
  - eapply inv_step; eauto.
Qed.

(** ** The results, with PR 52 *)

(** A1 at word level: when the reader is about to add (ES_add's fetch_or), the address is o's
    current copy, its chunk is live, and the word there is o's header, pinned, its suspect bit
    not yet set. *)
Theorem A1_add o s0 s p :
  Init o s0 -> reach true s0 s -> rp s = RAdd p ->
  p = cur s /\ live s p = true /\ exists u, wd s p = WObj o false (Some u).
Proof.
  intros Hi R Hp. pose proof (inv_reach o s0 s Hi R) as I.
  destruct (i_commit _ _ I p (or_intror (or_intror Hp))) as [Hc [Hl Hpin]].
  pose proof (i_add _ _ I p Hp) as Hs.
  split; [exact Hc | split; [exact Hl |]].
  destruct (wd s p) as [|o' b [u|]|n a] eqn:E; try discriminate.
  destruct (i_hdr _ _ I p o' b (Some u) E) as [-> _]. cbn in Hs. subst b. eauto.
Qed.

(** The pin: when its CAS is about to succeed, it is on o's current copy, live, an unpinned
    header of o. *)
Theorem A1_pin o s0 s p h :
  Init o s0 -> reach true s0 s -> rp s = RCas p h -> wd s p = h ->
  p = cur s /\ live s p = true /\ exists b, h = WObj o b None.
Proof.
  intros Hi R Hp Hw. pose proof (inv_reach o s0 s Hi R) as I.
  destruct (i_cas _ _ I p h Hp) as [b Hb].
  assert (Hin : In p (regs (rp s))) by (rewrite Hp; left; reflexivity).
  destruct (i_reg _ _ I p Hin) as [Hl [Hc | [Hf _]]].
  - eauto.
  - congruence.
Qed.

(** And it stays there: from the pin to the add, the address is o's current copy, pinned. *)
Theorem A1_pinned o s0 s p :
  Init o s0 -> reach true s0 s -> (rp s = RRem p \/ rp s = RTest p \/ rp s = RAdd p) ->
  p = cur s /\ live s p = true /\ ispin (wd s p) = true.
Proof.
  intros Hi R Hp. exact (i_commit _ _ (inv_reach o s0 s Hi R) p Hp).
Qed.

(** No use after free in the barrier: every address the reader holds (decheck's chunk, every
    header it reads) is in a live chunk. *)
Theorem reader_live o s0 s y :
  Init o s0 -> reach true s0 s -> In y (regs (rp s)) -> live s y = true.
Proof.
  intros Hi R Hy. exact (proj1 (i_reg _ _ (inv_reach o s0 s Hi R) y Hy)).
Qed.

