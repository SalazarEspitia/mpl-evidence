(** * An exception between the floor's set and its restore (S.sml:997-1029 at a4e8dce65),
    without a handler (a4e8dce65) and with the handler of try-parclear-no-lgc-exn.

    Where an exception can come from, and what it leaves (read from a4e8dce65):
    - Every call of maybeParClearSuspectsAtDepth on T's stack of parallel clears except the
      outermost runs inside the processLoop of the call below it (simpleParFork,
      S.sml:973-986 -> syncEndAtomic -> doClearSuspects, :805/:860).  Neither processLoop nor
      simpleParFork has a handler that drops an exception: simpleParFork catches the left
      branch's (Result.result, Result.sml) and re-raises it after the join (:983).  So an
      exception that escapes the innermost call escapes every call of the stack: they are
      all unwound.  Joins run during the unwinding (a re-raising simpleParFork joins first),
      and they may start and finish new calls normally, above the unwound ones.
    - The join waits for the stolen branch (syncEndAtomic: popDiscard, or the incounter and
      returnToSched) before the nested clear and before the re-raise: when an exception
      leaves a processLoop, every grain forked in it has returned.  Grains are C calls
      (processClearSetGrain) that raise no ML exception.
    - What is lost: a call unwound after its take and before its commit leaves its clear
      set's unprocessed entries and its outputs out of every list, for good; their chunks'
      counts still include them.

    The model.  An exceptional run is a run of the model of Model.v in which the unwound
    calls stay on the stack, abandoned: [xs] is that state; its stack is the live calls
    (the first [xn] frames) on top of the abandoned ones.  [xp] is the phase of the top
    live call: 0 floor set, set not taken (S.sml:997-998); 1 set taken, not committed
    (:999-1027); 2 committed (:1027-1029).  Every live call below the top is in phase 1:
    calls are pushed only from a processLoop.

    Three behaviours of the exception ([hmode]):
    - [NoHandler] (a4e8dce65): every live call is abandoned, the floor stays.
    - [Handler] (try-parclear-no-lgc-exn): the innermost call restores the floor and
      re-raises if its set is not out (phase 0 or 2); otherwise it re-raises and leaves the
      floor raised; every call below it is in phase 1, so it is abandoned.
    - [RestoreAlways] (the rejected design): the innermost call restores whatever its phase.
*)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant Theorems Words Runs.

Inductive hmode := NoHandler | Handler | RestoreAlways.

Record xstate := mkX { xs : state; xn : nat; xp : nat }.

(** An enclosing call (live or abandoned) has the same depth. *)
Definition same_below (f : frame) (r : list frame) : Prop := exists f', In f' r /\ fd f' = fd f.
(** No entry is out of the lists for a clear at depth d. *)
Definition none_out (s : state) (d : nat) : Prop :=
  forall e, In e (ents s) -> fdepth (ew e) <> Some d.

Inductive xstep (h : hmode) : xstate -> xstate -> Prop :=
(** Every step of Model.v that is not a push, take, commit or pop of a call. *)
| XOther s s' n p :
    step true true s s' -> stk s' = stk s ->
    (forall d, s' <> take_st s d) -> (forall d, s' <> commit_st s d) ->
    xstep h (mkX s n p) (mkX s' n p)
(** A call goes parallel (S.sml:997-998): from user code, or from the processLoop of the
    top live call (phase 1). *)
| XPush s n p d :
    gc s = None -> (n = 0 \/ p = 1) ->
    xstep h (mkX s n p) (mkX (push_st true s d) (S n) 0)
(** Its take (S.sml:999), once. *)
| XTake s n f r :
    stk s = f :: r -> gc s = None -> 0 < n ->
    (forall e, In e (ents s) -> ew e = PList 0 (fd f) -> cd s (ec e) <= fd f) ->
    xstep h (mkX s n 0) (mkX (take_st s (fd f)) n 1)
(** Its commit (S.sml:1027), after processLoop has returned: every grain of its set has
    returned, so none of its entries is still in the set or held. *)
| XCommit s n f r :
    stk s = f :: r -> gc s = None -> 0 < n ->
    (same_below f r \/
     forall e, In e (ents s) -> ew e <> PCS (fd f) /\ forall w, ew e <> PHeld (fd f) w) ->
    xstep h (mkX s n 1) (mkX (commit_st s (fd f)) n 2)
(** Its delete and restore (S.sml:1028-1029), a normal return. *)
| XPop s n f r :
    stk s = f :: r -> gc s = None -> 0 < n ->
    xstep h (mkX s n 2) (mkX (pop_st true s f r) (pred n) 1)
(** An exception unwinds every live call and none restores the floor. *)
| XAbandon s n p :
    gc s = None -> 0 < n -> (h = NoHandler \/ (h = Handler /\ p = 1)) ->
    xstep h (mkX s n p) (mkX s 0 1)
(** An exception: the innermost call restores the floor (its handler), the calls below it
    are abandoned. *)
| XRestore s n p f r :
    stk s = f :: r -> gc s = None -> 0 < n -> ((h = Handler /\ p <> 1) \/ h = RestoreAlways) ->
    xstep h (mkX s n p) (mkX (pop_st true s f r) 0 1).

Inductive xreach (h : hmode) (x0 : xstate) : xstate -> Prop :=
| XR0 : xreach h x0 x0
| XRS x x' : xreach h x0 x -> xstep h x x' -> xreach h x0 x'.

(** The invariant of exceptional runs: Inv of the state with the abandoned calls kept, and
    the top live call, outside phase 1, has nothing of its depth out of the lists unless an
    enclosing call has its depth. *)
Record XInv (base : nat) (x : xstate) : Prop := {
  x_inv : Inv true base (xs x);
  x_len : xn x <= length (stk (xs x));
  x_top : 0 < xn x -> xp x <> 1 -> forall f r, stk (xs x) = f :: r ->
            same_below f r \/ none_out (xs x) (fd f)
}.

(** ** Lemmas *)

Lemma xreach_trans h x0 x1 x2 : xreach h x0 x1 -> xreach h x1 x2 -> xreach h x0 x2.
Proof.
  intros R1 R2. induction R2 as [|x x' R2 IH St]; [exact R1|]. eapply XRS; [exact IH|exact St].
Qed.

Lemma xreach_cons h x0 x1 x : xstep h x0 x1 -> xreach h x1 x -> xreach h x0 x.
Proof.
  intros H R. induction R as [|x x' R IH St].
  - eapply XRS; [apply XR0|exact H].
  - eapply XRS; [exact IH|exact St].
Qed.

Lemma in_skipn_in {A} n (l : list A) x : In x (skipn n l) -> In x l.
Proof. intros H. rewrite <- (firstn_skipn n l). apply in_or_app. right. exact H. Qed.

(** A step that is not a push, take, commit or pop puts no new entry out of the lists for a
    depth that has none out. *)
Lemma other_none_out s s' D :
  step true true s s' -> stk s' = stk s ->
  (forall d, s' <> take_st s d) -> (forall d, s' <> commit_st s d) ->
  none_out s D -> none_out s' D.
Proof.
  intros St Hstk Ht Hc Hn. unfold none_out in *.
  destruct St; unfold alloc_st, add_st, promote_st, clear_st, drop_st, push_st, pop_st,
    gcbegin_st, move_st, free_st, gcend_st, allocobj_st, hdr_st, copy_st, pass_st, set_wd,
    set_ents, set_cnt in *; simpl in *.
  - exact Hn.
  - intros x [<-|Hin]; [simpl; discriminate|exact (Hn x Hin)].
  - exact Hn.
  - intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin]; [simpl; discriminate|].
    apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - intros x Hin. apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - exfalso. exact (cons_neq _ _ Hstk).
  - exfalso. exact (Ht d eq_refl).
  - intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + simpl. intros Hd. injection Hd as <-. apply (Hn e); [rewrite H; apply in_mid; left; reflexivity|].
      rewrite H0. reflexivity.
    + apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - intros x Hin. apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + simpl. intros Hd. injection Hd as <-. apply (Hn e); [rewrite H; apply in_mid; left; reflexivity|].
      rewrite H0. reflexivity.
    + apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - exfalso. exact (Hc (fd f) eq_refl).
  - exfalso. rewrite H in Hstk. exact (cons_neq _ _ (eq_sym Hstk)).
  - exact Hn.
  - intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + simpl. discriminate.
    + apply Hn. rewrite H0. apply in_mid. right. exact Hin.
  - intros x Hin. apply Hn. rewrite H0. apply in_mid. right. exact Hin.
  - exact Hn.
  - intros x Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (end_place_same y) as (_ & _ & _ & _ & E5). rewrite E5. exact (Hn y Hy).
  - exact Hn.
  - exact Hn.
  - exact Hn.
  - exact Hn.
  - exact Hn.
  - intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin]; [simpl; discriminate|].
    apply Hn. rewrite H1. apply in_mid. right. exact Hin.
  - intros x Hin. apply in_mid in Hin. destruct Hin as [->|Hin].
    + simpl. intros Hd. injection Hd as <-. apply (Hn e); [rewrite H; apply in_mid; left; reflexivity|].
      rewrite H0. reflexivity.
    + apply Hn. rewrite H. apply in_mid. right. exact Hin.
Qed.

(** An exceptional step is a step of Model.v, or leaves the state as it is. *)
Lemma xstep_proj h base x x' :
  h <> RestoreAlways -> XInv base x -> xstep h x x' -> step true true (xs x) (xs x') \/ xs x' = xs x.
Proof.
  intros Hh X St. destruct St; simpl in *.
  - left. exact H.
  - left. apply SPush. exact H.
  - left. eapply STake; [exact H|reflexivity|exact H0|exact H2].
  - left. eapply SCommit; [exact H|exact H0].
  - left. eapply SPop; [exact H|exact H0|].
    exact (x_top _ _ X H1 ltac:(simpl; discriminate) f r H).
  - right. reflexivity.
  - left. eapply SPop; [exact H|exact H0|].
    destruct H2 as [[_ Hp]|Hr]; [|exfalso; exact (Hh Hr)].
    exact (x_top _ _ X H1 Hp f r H).
Qed.

Lemma xinv_step h base x x' :
  h <> RestoreAlways -> XInv base x -> xstep h x x' -> XInv base x'.
Proof.
  intros Hh X St.
  assert (I' : Inv true base (xs x')).
  { destruct (xstep_proj h base x x' Hh X St) as [S'|E].
    - exact (inv_step true true base _ _ eq_refl eq_refl (x_inv _ _ X) S').
    - rewrite E. exact (x_inv _ _ X). }
  pose proof (x_len _ _ X) as XL. pose proof (x_top _ _ X) as XT. pose proof (x_inv _ _ X) as I.
  destruct St; simpl in *; split; simpl; try exact I'.
  - (* XOther *) rewrite H0. exact XL.
  - intros Hn Hp f r Hs. rewrite H0 in Hs. destruct (XT Hn Hp f r Hs) as [Hb|Hno]; [left; exact Hb|].
    right. exact (other_none_out s s' (fd f) H H0 H1 H2 Hno).
  - (* XPush *) lia.
  - intros _ _ f r Hs. injection Hs as <- <-. simpl.
    destruct (existsb (fun g => fd g =? d) (stk s)) eqn:E.
    + left. apply existsb_exists in E. destruct E as [g [Hg Hgd]]. exists g.
      split; [exact Hg|apply Nat.eqb_eq; exact Hgd].
    + right. intros e Hin Hd. destruct (i_window _ _ _ I e d Hin Hd) as [_ [g [Hg Hgd]]].
      assert (Ht : existsb (fun g => fd g =? d) (stk s) = true).
      { apply existsb_exists. exists g. split; [exact Hg|apply Nat.eqb_eq; exact Hgd]. }
      congruence.
  - (* XTake *) exact XL.
  - intros _ Hp. exfalso. apply Hp. reflexivity.
  - (* XCommit *) exact XL.
  - intros _ _ f0 r0 Hs. rewrite H in Hs. injection Hs as <- <-.
    destruct H2 as [Hb|Hg]; [left; exact Hb|right].
    intros x Hin. apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (Hg y Hy) as [Hcs Hhe]. unfold commit_place.
    destruct (ew y) as [k L|d'|d' w'|d' u|k L] eqn:Ey; simpl.
    + rewrite Ey. discriminate.
    + rewrite Ey. simpl. intros Hd. injection Hd as ->. exact (Hcs eq_refl).
    + rewrite Ey. simpl. intros Hd. injection Hd as ->. exact (Hhe w' eq_refl).
    + destruct (Nat.eqb_spec d' (fd f)) as [E|E]; simpl.
      * discriminate.
      * rewrite Ey. simpl. intros Hd. injection Hd as ->. exact (E eq_refl).
    + rewrite Ey. discriminate.
  - (* XPop *) rewrite H in XL. simpl in XL. lia.
  - intros _ Hp. exfalso. apply Hp. reflexivity.
  - (* XAbandon *) lia.
  - intros Hn. lia.
  - (* XRestore *) lia.
  - intros Hn. lia.
Qed.

Lemma xinv_init base s p : Inv true base s -> XInv base (mkX s 0 p).
Proof. intros I. split; simpl; [exact I|lia|intros Hn; lia]. Qed.

Lemma xreach_sim h base x0 x :
  h <> RestoreAlways -> XInv base x0 -> xreach h x0 x -> reach true true (xs x0) (xs x) /\ XInv base x.
Proof.
  intros Hh X0 R. induction R as [|x x' R IH St]; [split; [apply R0|exact X0]|].
  destruct IH as [Rx Xx]. split; [|exact (xinv_step h base x x' Hh Xx St)].
  destruct (xstep_proj h base x x' Hh Xx St) as [S'|E].
  - eapply RS; [exact Rx|exact S'].
  - rewrite E. exact Rx.
Qed.

(** Abandoned calls stay abandoned: the abandoned part of the stack only grows. *)
Lemma xstep_abandoned h x x' :
  xstep h x x' -> exists l, skipn (xn x') (stk (xs x')) = l ++ skipn (xn x) (stk (xs x)).
Proof.
  intros St. destruct St; simpl.
  - exists []. rewrite H0. reflexivity.
  - exists []. reflexivity.
  - exists []. reflexivity.
  - exists []. reflexivity.
  - exists []. rewrite H. destruct n as [|n]; [lia|]. reflexivity.
  - exists (firstn n (stk s)). rewrite firstn_skipn. reflexivity.
  - rewrite H. destruct n as [|n]; [lia|]. exists (firstn n r). simpl. rewrite firstn_skipn.
    reflexivity.
Qed.

(** ** (i) Safety with exceptions: every exceptional run, without the handler or with it,
    is a run of Model.v in which the abandoned calls stay on the stack; so every theorem
    of Theorems.v holds in it. *)

Theorem exn_reach h base si p x :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x -> reach true true si (xs x).
Proof.
  intros Hh I R. exact (proj1 (xreach_sim h base _ x Hh (xinv_init base si p I) R)).
Qed.

Theorem exn_inv h base si p x :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x -> Inv true base (xs x).
Proof.
  intros Hh I R. exact (inv_reach true true base si (xs x) eq_refl eq_refl I (exn_reach h base si p x Hh I R)).
Qed.

Theorem exn_P1 h base si p x e :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x -> In e (ents (xs x)) ->
  valid (xs x) e.
Proof. intros Hh I R. exact (P1_reach base si (xs x) e I (exn_reach h base si p x Hh I R)). Qed.

Theorem exn_count_exact h base si p x c :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x -> live (xs x) c = true ->
  cnt (xs x) c = cntin c (gen (xs x) c) (ents (xs x)).
Proof. intros Hh I R. exact (count_exact base si (xs x) c I (exn_reach h base si p x Hh I R)). Qed.

Theorem exn_no_underflow h base si p x e :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x -> In e (ents (xs x)) ->
  1 <= cnt (xs x) (ec e).
Proof. intros Hh I R. exact (no_underflow true base (xs x) e (exn_inv h base si p x Hh I R)). Qed.

Theorem exn_window_out_of_scope h base si p x e d m :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x ->
  In e (ents (xs x)) -> fdepth (ew e) = Some d -> gc (xs x) = Some m -> cd (xs x) (ec e) < m.
Proof.
  intros Hh I R. exact (window_out_of_scope base (xs x) e d m (exn_inv h base si p x Hh I R)).
Qed.

Theorem exn_lgc_free_zero h base si p x c m :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x ->
  gc (xs x) = Some m -> live (xs x) c = true -> m <= cd (xs x) c ->
  (forall e, In e (ents (xs x)) -> ec e = c -> is_list (ew e) = false) ->
  cnt (xs x) c = 0 /\ forall e, In e (ents (xs x)) -> ec e <> c.
Proof.
  intros Hh I R. exact (lgc_free_zero base (xs x) c m (exn_inv h base si p x Hh I R)).
Qed.

Theorem exn_cc_free_no_entry h base si p x c :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x ->
  live (xs x) c = true -> cnt (xs x) c = 0 -> forall e, In e (ents (xs x)) -> ec e <> c.
Proof. intros Hh I R. exact (cc_free_no_entry base (xs x) c (exn_inv h base si p x Hh I R)). Qed.

(** P2 (Words.v) in exceptional runs: the entries of a lost clear set stay at their
    objects' headers for good, like every entry out of the lists. *)
Theorem exn_P2 h base si p x e :
  h <> RestoreAlways -> Inv true base si -> WInv si -> xreach h (mkX si 0 p) x ->
  In e (ents (xs x)) -> at_object (xs x) e \/ pend (xs x) e.
Proof.
  intros Hh I W R. exact (P2_reach base si (xs x) e I W (exn_reach h base si p x Hh I R)).
Qed.

Theorem exn_P2_window h base si p x e d :
  h <> RestoreAlways -> Inv true base si -> WInv si -> xreach h (mkX si 0 p) x ->
  In e (ents (xs x)) -> fdepth (ew e) = Some d -> at_object (xs x) e.
Proof.
  intros Hh I W R. exact (P2_window base si (xs x) e d I W (exn_reach h base si p x Hh I R)).
Qed.

(** The floor is above every call on the stack, live or abandoned. *)
Theorem exn_floor_nested h base si p x f :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x -> In f (stk (xs x)) ->
  S (fd f) <= floor (xs x).
Proof. intros Hh I R. exact (floor_nested base (xs x) f (exn_inv h base si p x Hh I R)). Qed.

(** ** (ii) What the floor does *)

(** Once abandoned, a call stays abandoned (any behaviour of the exception). *)
Theorem exn_abandoned_stay h x1 x2 :
  xreach h x1 x2 -> exists l, skipn (xn x2) (stk (xs x2)) = l ++ skipn (xn x1) (stk (xs x1)).
Proof.
  intros R. induction R as [|x x' R IH St]; [exists []; reflexivity|].
  destruct IH as [l1 E1]. destruct (xstep_abandoned h x x' St) as [l2 E2].
  exists (l2 ++ l1). rewrite E2, E1, app_assoc. reflexivity.
Qed.

(** So the floor stays above an abandoned call at depth d, at least d+1, in every later
    state: T never again collects depth d or the depths above it. *)
Theorem exn_floor_stays h base si p x1 x2 f :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x1 ->
  In f (skipn (xn x1) (stk (xs x1))) -> xreach h x1 x2 -> S (fd f) <= floor (xs x2).
Proof.
  intros Hh I R1 Hf R2. apply (exn_floor_nested h base si p x2 f Hh I (xreach_trans h _ _ _ R1 R2)).
  destruct (exn_abandoned_stay h x1 x2 R2) as [l E]. apply (in_skipn_in (xn x2)). rewrite E.
  apply in_or_app. right. exact Hf.
Qed.

(** The call an exception leaves without restoring (no handler, or the handler with the
    set out): the floor stays at least its depth + 1 for good. *)
Theorem exn_abandon_floor h base si p x x' x2 f r :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x ->
  xstep h x x' -> 0 < xn x -> xn x' = 0 -> stk (xs x') = stk (xs x) -> stk (xs x) = f :: r ->
  xreach h x' x2 -> S (fd f) <= floor (xs x2).
Proof.
  intros Hh I R St Hn Hn' Hs Hfr R2.
  apply (exn_floor_stays h base si p x' x2 f Hh I (XRS _ _ _ _ R St)); [|exact R2].
  rewrite Hn', Hs, Hfr. simpl. left. reflexivity.
Qed.

(** The handler leaves the floor raised only when the call's clear set is out (taken, not
    committed: phase 1). *)
Theorem exn_handler_abandon x x' :
  xstep Handler x x' -> 0 < xn x -> xn x' = 0 -> xs x' = xs x -> xp x = 1.
Proof.
  intros St Hn Hn' Hs. destruct St; simpl in *; try lia.
  - exfalso. rewrite <- Hs in H. unfold pop_st in H. simpl in H. exact (cons_neq _ _ (eq_sym H)).
  - destruct H1 as [H1|[_ H1]]; [discriminate|exact H1].
  - exfalso. rewrite <- Hs in H. unfold pop_st in H. simpl in H. exact (cons_neq _ _ (eq_sym H)).
Qed.

(** Every pop of a call, a normal return or the handler's restore, is as safe as the normal
    return of Model.v: nothing of its depth is out of the lists (unless an enclosing call has
    that depth), and the floor goes back to the value the call read, the value the calls
    below it set (LIFO). *)
Theorem exn_handler_restore h base si p x x' f r :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x ->
  xstep h x x' -> stk (xs x) = f :: r -> stk (xs x') = r ->
  (same_below f r \/ none_out (xs x) (fd f)) /\ floor (xs x') = fold f /\ fold f = tv base r.
Proof.
  intros Hh I R St Hs Hs'.
  destruct (xreach_sim h base _ x Hh (xinv_init base si p I) R) as [_ X].
  assert (Hfl : floor (xs x') = fold f /\ fold f = tv base r).
  { destruct (xstep_proj h base x x' Hh X St) as [S'|E].
    - destruct (floor_lifo true base (xs x) (xs x') f r (x_inv _ _ X) Hs S' Hs') as [_ H2]. exact H2.
    - exfalso. rewrite E, Hs in Hs'. exact (cons_neq _ _ Hs'). }
  split; [|exact Hfl].
  destruct St; simpl in *.
  - exfalso. rewrite H0, Hs in Hs'. exact (cons_neq _ _ Hs').
  - exfalso. rewrite Hs in Hs'. exact (cons2_neq _ _ _ Hs').
  - exfalso. rewrite Hs in Hs'. exact (cons_neq _ _ Hs').
  - exfalso. rewrite Hs in Hs'. exact (cons_neq _ _ Hs').
  - exact (x_top _ _ X H1 ltac:(simpl; discriminate) f r Hs).
  - exfalso. rewrite Hs in Hs'. exact (cons_neq _ _ Hs').
  - destruct H2 as [[_ Hp]|Hr]; [|exfalso; exact (Hh Hr)].
    exact (x_top _ _ X H1 Hp f r Hs).
Qed.

(** With no call in progress or abandoned, the floor is at its base. *)
Theorem exn_handler_base h base si p x :
  h <> RestoreAlways -> Inv true base si -> xreach h (mkX si 0 p) x -> stk (xs x) = [] ->
  floor (xs x) = base.
Proof. intros Hh I R. exact (floor_restored base (xs x) (exn_inv h base si p x Hh I R)). Qed.

(** ** Runs, from Runs.v's s0 (chunk 1 at depth 2, one entry in T's list at depth 2, count
    1, floor 1) *)

Ltac xpush d := eapply xreach_cons; [apply (XPush _ _ _ _ d); [reflexivity|left; reflexivity]|].
Ltac xtake := eapply xreach_cons;
  [eapply (XTake _ _ _ (mkF 2 1) []); [reflexivity|reflexivity|lia|];
   lazy; intros e [He|[]] _; subst e; lia|].

(** With the handler, an exception before the take: the floor goes back to 1. *)
Theorem exn_restore_run :
  exists x x', xreach Handler (mkX s0 0 1) x /\ xstep Handler x x' /\
    floor (xs x) = 3 /\ xp x = 0 /\ floor (xs x') = 1 /\ stk (xs x') = [] /\ xn x' = 0.
Proof.
  eexists. eexists. split; [|split].
  - xpush 2. apply XR0.
  - eapply (XRestore _ _ _ _ (mkF 2 1) []); [reflexivity|reflexivity|lia|left; split; [reflexivity|discriminate]].
  - lazy. repeat split.
Qed.

(** With the handler, an exception after the take: the floor stays 3 for good, above the
    lost entry's chunk at depth 2. *)
Theorem exn_keep_run :
  exists x, xreach Handler (mkX s0 0 1) x /\ xn x = 0 /\ stk (xs x) = [mkF 2 1] /\
    floor (xs x) = 3 /\ In (mkE 1 1 1 (PCS 2) 0) (ents (xs x)) /\
    forall x2, xreach Handler x x2 -> 3 <= floor (xs x2).
Proof.
  assert (R : xreach Handler (mkX s0 0 1)
                (mkX (take_st (push_st true s0 2) 2) 0 1)).
  { xpush 2. xtake.
    eapply xreach_cons; [apply XAbandon; [reflexivity|lia|right; split; reflexivity]|].
    apply XR0. }
  eexists. split; [exact R|]. split; [reflexivity|]. split; [reflexivity|].
  split; [reflexivity|]. split; [lazy; left; reflexivity|].
  intros x2 R2.
  apply (exn_floor_stays Handler 1 s0 1 _ x2 (mkF 2 1) ltac:(discriminate) (s0_inv true) R);
    [lazy; left; reflexivity|exact R2].
Qed.

(** Restoring whatever the phase (the rejected design): after an exception in the window,
    a collection of depth 2 frees the lost entry's chunk with count 1 (the debug assertion,
    chunk.c:189); the lost entry is never read again, but the count is no longer exact. *)
Theorem exn_early_restore_free_nonzero :
  exists x s', xreach RestoreAlways (mkX s0 0 1) x /\ step true true (xs x) s' /\
    live (xs x) 1 = true /\ live s' 1 = false /\ cnt (xs x) 1 = 1 /\ floor (xs x) = 1.
Proof.
  eexists. eexists. split; [|split].
  - xpush 2. xtake.
    eapply xreach_cons; [eapply (XRestore _ _ _ _ (mkF 2 1) []); [reflexivity|reflexivity|lia|right; reflexivity]|].
    eapply xreach_cons;
    [apply XOther; [apply (SGcBegin true true _ 2); [reflexivity|lazy; lia]|reflexivity
                   |intros d Hd; apply (f_equal gc) in Hd; discriminate
                   |intros d Hd; apply (f_equal gc) in Hd; discriminate]|].
    apply XR0.
  - eapply (SGcFree true true _ 1 2); [reflexivity|reflexivity|reflexivity|lazy; lia|].
    lazy. intros e [He|[]] _. subst e. reflexivity.
  - lazy. repeat split.
Qed.
