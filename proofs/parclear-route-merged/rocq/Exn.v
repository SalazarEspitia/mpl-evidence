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

    The model.  One thread, [T], any thread, has the exception; every other thread goes on
    with the steps of Model.v (its own clears, collections, forks, steals and joins).  An
    exceptional run is a run of the model of Model.v in which [T]'s unwound calls stay on
    its stack, abandoned: [xs] is that state; its stack is the live calls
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
(** No entry is out of the lists for a clear of thread T at depth d. *)
Definition none_out (T : nat) (s : state) (d : nat) : Prop :=
  forall e, In e (ents s) -> fwin (ew e) <> Some (T, d).

Inductive xstep (T : nat) (h : hmode) : xstate -> xstate -> Prop :=
(** Every step of Model.v, of any thread, that is not a push, take, commit or pop of a call
    of T. *)
| XOther s s' n p :
    step true true true s s' -> stk (thr s' T) = stk (thr s T) ->
    (forall d, s' <> take_st s T d) -> (forall d, s' <> commit_st s T d) ->
    xstep T h (mkX s n p) (mkX s' n p)
(** A call of T goes parallel (S.sml:997-998): from user code, or from the processLoop of
    the top live call (phase 1). *)
| XPush s n p d :
    act (thr s T) = true -> gc (thr s T) = None -> (n = 0 \/ p = 1) ->
    xstep T h (mkX s n p) (mkX (push_st true s T d) (S n) 0)
(** Its take (S.sml:999), once. *)
| XTake s n f r :
    stk (thr s T) = f :: r -> gc (thr s T) = None -> 0 < n ->
    (forall e, In e (ents s) -> ew e = PList T (fd f) ->
       co s (ec e) = T /\ cd s (ec e) <= fd f) ->
    xstep T h (mkX s n 0) (mkX (take_st s T (fd f)) n 1)
(** Its commit (S.sml:1027), after processLoop has returned: every grain of its set has
    returned, so none of its entries is still in the set or held. *)
| XCommit s n f r :
    stk (thr s T) = f :: r -> gc (thr s T) = None -> 0 < n ->
    (same_below f r \/
     forall e, In e (ents s) -> ew e <> PCS T (fd f) /\ forall w, ew e <> PHeld T (fd f) w) ->
    xstep T h (mkX s n 1) (mkX (commit_st s T (fd f)) n 2)
(** Its delete and restore (S.sml:1028-1029), a normal return. *)
| XPop s n f r :
    stk (thr s T) = f :: r -> gc (thr s T) = None -> 0 < n ->
    xstep T h (mkX s n 2) (mkX (pop_st true s T f r) (pred n) 1)
(** An exception unwinds every live call of T and none restores the floor. *)
| XAbandon s n p :
    gc (thr s T) = None -> 0 < n -> (h = NoHandler \/ (h = Handler /\ p = 1)) ->
    xstep T h (mkX s n p) (mkX s 0 1)
(** An exception: the innermost call restores the floor (its handler), the calls below it
    are abandoned. *)
| XRestore s n p f r :
    stk (thr s T) = f :: r -> gc (thr s T) = None -> 0 < n ->
    ((h = Handler /\ p <> 1) \/ h = RestoreAlways) ->
    xstep T h (mkX s n p) (mkX (pop_st true s T f r) 0 1).

Inductive xreach (T : nat) (h : hmode) (x0 : xstate) : xstate -> Prop :=
| XR0 : xreach T h x0 x0
| XRS x x' : xreach T h x0 x -> xstep T h x x' -> xreach T h x0 x'.

(** The invariant of exceptional runs: Inv of the state with the abandoned calls kept, and
    the top live call of T, outside phase 1, has nothing of its depth out of the lists
    unless an enclosing call has its depth. *)
Record XInv (T : nat) (x : xstate) : Prop := {
  x_inv : Inv true (xs x);
  x_len : xn x <= length (stk (thr (xs x) T));
  x_top : 0 < xn x -> xp x <> 1 -> forall f r, stk (thr (xs x) T) = f :: r ->
            same_below f r \/ none_out T (xs x) (fd f)
}.

(** ** Lemmas *)

Lemma xreach_trans T h x0 x1 x2 : xreach T h x0 x1 -> xreach T h x1 x2 -> xreach T h x0 x2.
Proof.
  intros R1 R2. induction R2 as [|x x' R2 IH St]; [exact R1|]. eapply XRS; [exact IH|exact St].
Qed.

Lemma xreach_cons T h x0 x1 x : xstep T h x0 x1 -> xreach T h x1 x -> xreach T h x0 x.
Proof.
  intros H R. induction R as [|x x' R IH St].
  - eapply XRS; [apply XR0|exact H].
  - eapply XRS; [exact IH|exact St].
Qed.

Lemma in_skipn_in {A} n (l : list A) x : In x (skipn n l) -> In x l.
Proof. intros H. rewrite <- (firstn_skipn n l). apply in_or_app. right. exact H. Qed.

Lemma stk_push s T d :
  stk (thr (push_st true s T d) T) = mkF d (floor (thr s T)) :: stk (thr s T).
Proof. unfold push_st. rewrite thr_set_thr, updt_eq. reflexivity. Qed.

Lemma stk_pop s T f r : stk (thr (pop_st true s T f r) T) = r.
Proof. unfold pop_st. rewrite thr_set_thr, updt_eq. reflexivity. Qed.

(** A step that is not a push, take, commit or pop of T puts no new entry out of the lists
    for a depth of T that has none out. *)
Lemma other_none_out T s s' D :
  step true true true s s' -> stk (thr s' T) = stk (thr s T) ->
  (forall d, s' <> take_st s T d) -> (forall d, s' <> commit_st s T d) ->
  none_out T s D -> none_out T s' D.
Proof.
  intros St Hstk Ht Hc Hn. unfold none_out in *. destruct St.
  - (* SAlloc *) exact Hn.
  - (* SAdd *) unfold add_st; simpl. intros x [<-|Hin]; [simpl; discriminate|exact (Hn x Hin)].
  - (* SPromote *) exact Hn.
  - (* SMoveList *) unfold set_ents; simpl. intros x Hin. apply in_mid in Hin.
    destruct Hin as [->|Hin]; [simpl; discriminate|].
    apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - (* SClearList *) unfold clear_st, set_wd, drop_st, set_cnt, set_ents; simpl. intros x Hin.
    apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - (* SPush *) exact Hn.
  - (* STake *) destruct (Nat.eq_dec t T) as [E|Hne].
    { exfalso. rewrite E in Ht. exact (Ht d eq_refl). }
    intros x Hin. change (In x (map (take_place t d) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. intros Hw.
    destruct (take_place_win t d y T D Hw) as [Hw'|[_ [E _]]]; [exact (Hn y Hy Hw')|].
    exact (Hne (eq_sym E)).
  - (* SGrainRead *) unfold set_ents; simpl. intros x Hin. apply in_mid in Hin.
    destruct Hin as [->|Hin].
    + simpl. intros Hd. injection Hd as E1 E2.
      apply (Hn e); [rewrite H; apply in_mid; left; reflexivity|].
      rewrite H0. simpl. congruence.
    + apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - (* SGrainClear *) unfold clear_st, set_wd, drop_st, set_cnt, set_ents; simpl. intros x Hin.
    apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - (* SGrainOut *) unfold set_ents; simpl. intros x Hin. apply in_mid in Hin.
    destruct Hin as [->|Hin].
    + simpl. intros Hd. injection Hd as E1 E2.
      apply (Hn e); [rewrite H; apply in_mid; left; reflexivity|].
      rewrite H0. simpl. congruence.
    + apply Hn. rewrite H. apply in_mid. right. exact Hin.
  - (* SCommit *) intros x Hin. change (In x (map (commit_place t (fd f)) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. intros Hw.
    apply commit_place_win in Hw. exact (Hn y Hy Hw).
  - (* SPop *) exact Hn.
  - (* SGcBegin *) exact Hn.
  - (* SGcMove *) unfold move_st, set_cnt, set_ents; simpl. intros x Hin. apply in_mid in Hin.
    destruct Hin as [->|Hin].
    + simpl. discriminate.
    + apply Hn. rewrite H0. apply in_mid. right. exact Hin.
  - (* SGcDrop *) unfold drop_st, set_cnt, set_ents; simpl. intros x Hin.
    apply Hn. rewrite H0. apply in_mid. right. exact Hin.
  - (* SGcFree *) exact Hn.
  - (* SGcEnd *) intros x Hin. change (In x (map (end_place t) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [y [<- Hy]].
    destruct (end_place_same t y) as (_ & _ & _ & _ & E5). rewrite E5. exact (Hn y Hy).
  - (* SCcFree *) exact Hn.
  - (* SFork *) exact Hn.
  - (* SUnfork *) exact Hn.
  - (* SSteal *) exact Hn.
  - (* SJoin *) intros y Hin. change (In y (map (join_place x p) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [z [<- Hz]]. rewrite join_place_win.
    exact (Hn z Hz).
  - (* SAllocObj *) exact Hn.
  - (* SHdr *) exact Hn.
  - (* SGcCopy *) exact Hn.
  - (* SGcPass *) exact Hn.
  - (* SGcKeep *) unfold set_ents; simpl. intros x Hin. apply in_mid in Hin.
    destruct Hin as [->|Hin]; [simpl; discriminate|].
    apply Hn. rewrite H1. apply in_mid. right. exact Hin.
  - (* SGrainRetry *) unfold set_ents; simpl. intros x Hin. apply in_mid in Hin.
    destruct Hin as [->|Hin].
    + simpl. intros Hd. injection Hd as E1 E2.
      apply (Hn e); [rewrite H; apply in_mid; left; reflexivity|].
      rewrite H0. simpl. congruence.
    + apply Hn. rewrite H. apply in_mid. right. exact Hin.
Qed.

(** An exceptional step is a step of Model.v, or leaves the state as it is. *)
Lemma xstep_proj T h x x' :
  h <> RestoreAlways -> XInv T x -> xstep T h x x' ->
  step true true true (xs x) (xs x') \/ xs x' = xs x.
Proof.
  intros Hh X St. destruct St; cbn [xs xn xp] in *.
  - left. exact H.
  - left. apply SPush; assumption.
  - left. eapply STake; [exact H|reflexivity|exact H0|exact H2].
  - left. eapply SCommit; [exact H|exact H0].
  - left. eapply SPop; [exact H|exact H0|].
    exact (x_top _ _ X H1 ltac:(simpl; discriminate) f r H).
  - right. reflexivity.
  - left. eapply SPop; [exact H|exact H0|].
    destruct H2 as [[_ Hp]|Hr]; [|exfalso; exact (Hh Hr)].
    exact (x_top _ _ X H1 Hp f r H).
Qed.

Lemma xinv_step T h x x' :
  h <> RestoreAlways -> XInv T x -> xstep T h x x' -> XInv T x'.
Proof.
  intros Hh X St.
  assert (I' : Inv true (xs x')).
  { destruct (xstep_proj T h x x' Hh X St) as [S'|E].
    - exact (inv_step true true true _ _ eq_refl eq_refl eq_refl (x_inv _ _ X) S').
    - rewrite E. exact (x_inv _ _ X). }
  pose proof (x_len _ _ X) as XL. pose proof (x_top _ _ X) as XT. pose proof (x_inv _ _ X) as I.
  destruct St; cbn [xs xn xp] in *; split; cbn [xs xn xp]; try exact I'.
  - (* XOther *) rewrite H0. exact XL.
  - intros Hn Hp f r Hs. rewrite H0 in Hs. destruct (XT Hn Hp f r Hs) as [Hb|Hno]; [left; exact Hb|].
    right. exact (other_none_out T s s' (fd f) H H0 H1 H2 Hno).
  - (* XPush *) rewrite stk_push. simpl. lia.
  - intros _ _ f r Hs. rewrite stk_push in Hs. injection Hs as E1 E2. subst f r. simpl.
    destruct (existsb (fun g => fd g =? d) (stk (thr s T))) eqn:E.
    + left. apply existsb_exists in E. destruct E as [g [Hg Hgd]]. exists g.
      split; [exact Hg|apply Nat.eqb_eq; exact Hgd].
    + right. intros e Hin Hd. destruct (i_window _ _ I e T d Hin Hd) as [_ [_ [g [Hg Hgd]]]].
      assert (Ht : existsb (fun g => fd g =? d) (stk (thr s T)) = true).
      { apply existsb_exists. exists g. split; [exact Hg|apply Nat.eqb_eq; exact Hgd]. }
      congruence.
  - (* XTake *) exact XL.
  - intros _ Hp. exfalso. apply Hp. reflexivity.
  - (* XCommit *) exact XL.
  - intros _ _ f0 r0 Hs. change (stk (thr s T) = f0 :: r0) in Hs. rewrite H in Hs.
    injection Hs as E1 E2. subst f0 r0.
    destruct H2 as [Hb|Hg]; [left; exact Hb|right].
    intros y Hin. change (In y (map (commit_place T (fd f)) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [z [<- Hz]].
    destruct (Hg z Hz) as [Hcs Hhe]. unfold commit_place.
    destruct (ew z) as [k L|k d'|k d' w'|k d' u|k L] eqn:Ez.
    + simpl. rewrite Ez. simpl. discriminate.
    + simpl. rewrite Ez. simpl. intros Hd. injection Hd as E1 E2. apply Hcs. congruence.
    + simpl. rewrite Ez. simpl. intros Hd. injection Hd as E1 E2. apply (Hhe w'). congruence.
    + destruct ((k =? T) && (d' =? fd f)) eqn:B.
      * simpl. discriminate.
      * rewrite Ez. simpl. intros Hd. injection Hd as E1 E2. rewrite E1, E2 in B.
        rewrite !Nat.eqb_refl in B. simpl in B. discriminate B.
    + simpl. rewrite Ez. simpl. discriminate.
  - (* XPop *) rewrite stk_pop. rewrite H in XL. simpl in XL. lia.
  - intros _ Hp. exfalso. apply Hp. reflexivity.
  - (* XAbandon *) lia.
  - intros Hn. lia.
  - (* XRestore *) lia.
  - intros Hn. lia.
Qed.

Lemma xinv_init T s p : Inv true s -> XInv T (mkX s 0 p).
Proof. intros I. split; simpl; [exact I|lia|intros Hn; lia]. Qed.

Lemma xreach_sim T h x0 x :
  h <> RestoreAlways -> XInv T x0 -> xreach T h x0 x ->
  reach true true true (xs x0) (xs x) /\ XInv T x.
Proof.
  intros Hh X0 R. induction R as [|x x' R IH St]; [split; [apply R0|exact X0]|].
  destruct IH as [Rx Xx]. split; [|exact (xinv_step T h x x' Hh Xx St)].
  destruct (xstep_proj T h x x' Hh Xx St) as [S'|E].
  - eapply RS; [exact Rx|exact S'].
  - rewrite E. exact Rx.
Qed.

(** Abandoned calls stay abandoned: the abandoned part of T's stack only grows. *)
Lemma xstep_abandoned T h x x' :
  xstep T h x x' ->
  exists l, skipn (xn x') (stk (thr (xs x') T)) = l ++ skipn (xn x) (stk (thr (xs x) T)).
Proof.
  intros St. destruct St; cbn [xs xn xp].
  - exists []. rewrite H0. reflexivity.
  - exists []. rewrite stk_push. reflexivity.
  - exists []. reflexivity.
  - exists []. reflexivity.
  - exists []. rewrite stk_pop, H. destruct n as [|n]; [lia|]. reflexivity.
  - exists (firstn n (stk (thr s T))). rewrite firstn_skipn. reflexivity.
  - rewrite stk_pop, H. destruct n as [|n]; [lia|]. exists (firstn n r). simpl.
    rewrite firstn_skipn. reflexivity.
Qed.

(** ** (i) Safety with exceptions: every exceptional run, without the handler or with it,
    is a run of Model.v in which the abandoned calls stay on T's stack; so every theorem
    of Theorems.v holds in it, for every thread. *)

Theorem exn_reach T h si p x :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x -> reach true true true si (xs x).
Proof.
  intros Hh I R. exact (proj1 (xreach_sim T h _ x Hh (xinv_init T si p I) R)).
Qed.

Theorem exn_inv T h si p x :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x -> Inv true (xs x).
Proof.
  intros Hh I R.
  exact (inv_reach true true true si (xs x) eq_refl eq_refl eq_refl I (exn_reach T h si p x Hh I R)).
Qed.

Theorem exn_P1 T h si p x e :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x -> In e (ents (xs x)) ->
  valid (xs x) e.
Proof. intros Hh I R. exact (P1_reach si (xs x) e I (exn_reach T h si p x Hh I R)). Qed.

Theorem exn_count_exact T h si p x c :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x -> live (xs x) c = true ->
  cnt (xs x) c = cntin c (gen (xs x) c) (ents (xs x)).
Proof. intros Hh I R. exact (count_exact si (xs x) c I (exn_reach T h si p x Hh I R)). Qed.

Theorem exn_no_underflow T h si p x e :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x -> In e (ents (xs x)) ->
  1 <= cnt (xs x) (ec e).
Proof. intros Hh I R. exact (no_underflow true (xs x) e (exn_inv T h si p x Hh I R)). Qed.

Theorem exn_window_out_of_scope T h si p x e t d u m :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x ->
  In e (ents (xs x)) -> fwin (ew e) = Some (t, d) -> gc (thr (xs x) u) = Some m ->
  ~ (co (xs x) (ec e) = u /\ m <= cd (xs x) (ec e)).
Proof.
  intros Hh I R. exact (window_out_of_scope (xs x) e t d u m (exn_inv T h si p x Hh I R)).
Qed.

Theorem exn_lgc_free_zero T h si p x t c m :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x ->
  gc (thr (xs x) t) = Some m -> live (xs x) c = true -> m <= cd (xs x) c -> co (xs x) c = t ->
  (forall e, In e (ents (xs x)) -> ec e = c -> is_list (ew e) = false) ->
  cnt (xs x) c = 0 /\ forall e, In e (ents (xs x)) -> ec e <> c.
Proof.
  intros Hh I R. exact (lgc_free_zero (xs x) t c m (exn_inv T h si p x Hh I R)).
Qed.

Theorem exn_cc_free_no_entry T h si p x c :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x ->
  live (xs x) c = true -> cnt (xs x) c = 0 -> forall e, In e (ents (xs x)) -> ec e <> c.
Proof. intros Hh I R. exact (cc_free_no_entry (xs x) c (exn_inv T h si p x Hh I R)). Qed.

(** The floor of T is above every call on its stack, live or abandoned. *)
Theorem exn_floor_nested T h si p x f :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x -> In f (stk (thr (xs x) T)) ->
  S (fd f) <= floor (thr (xs x) T).
Proof. intros Hh I R. exact (floor_nested (xs x) T f (exn_inv T h si p x Hh I R)). Qed.

(** P2 (Words.v) in exceptional runs: the entries of a lost clear set stay at their
    objects' headers for good, like every entry out of the lists, while every thread goes
    on collecting. *)
Theorem exn_P2 T h si p x e :
  h <> RestoreAlways -> Inv true si -> WInv si -> xreach T h (mkX si 0 p) x ->
  In e (ents (xs x)) -> at_object (xs x) e \/ pend (xs x) e.
Proof. intros Hh I W R. exact (P2_reach si (xs x) e I W (exn_reach T h si p x Hh I R)). Qed.

Theorem exn_P2_window T h si p x e k d :
  h <> RestoreAlways -> Inv true si -> WInv si -> xreach T h (mkX si 0 p) x ->
  In e (ents (xs x)) -> fwin (ew e) = Some (k, d) -> at_object (xs x) e.
Proof.
  intros Hh I W R. exact (P2_window si (xs x) e k d I W (exn_reach T h si p x Hh I R)).
Qed.

(** ** (ii) What the floor does *)

(** Once abandoned, a call stays abandoned (any behaviour of the exception). *)
Theorem exn_abandoned_stay T h x1 x2 :
  xreach T h x1 x2 ->
  exists l, skipn (xn x2) (stk (thr (xs x2) T)) = l ++ skipn (xn x1) (stk (thr (xs x1) T)).
Proof.
  intros R. induction R as [|x x' R IH St]; [exists []; reflexivity|].
  destruct IH as [l1 E1]. destruct (xstep_abandoned T h x x' St) as [l2 E2].
  exists (l2 ++ l1). rewrite E2, E1, app_assoc. reflexivity.
Qed.

(** So the floor stays above an abandoned call at depth d, at least d+1, in every later
    state: T never again collects depth d or the depths above it. *)
Theorem exn_floor_stays T h si p x1 x2 f :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x1 ->
  In f (skipn (xn x1) (stk (thr (xs x1) T))) -> xreach T h x1 x2 ->
  S (fd f) <= floor (thr (xs x2) T).
Proof.
  intros Hh I R1 Hf R2.
  apply (exn_floor_nested T h si p x2 f Hh I (xreach_trans T h _ _ _ R1 R2)).
  destruct (exn_abandoned_stay T h x1 x2 R2) as [l E]. apply (in_skipn_in (xn x2)). rewrite E.
  apply in_or_app. right. exact Hf.
Qed.

(** The call an exception leaves without restoring (no handler, or the handler with the
    set out): the floor stays at least its depth + 1 for good. *)
Theorem exn_abandon_floor T h si p x x' x2 f r :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x ->
  xstep T h x x' -> 0 < xn x -> xn x' = 0 -> stk (thr (xs x') T) = stk (thr (xs x) T) ->
  stk (thr (xs x) T) = f :: r ->
  xreach T h x' x2 -> S (fd f) <= floor (thr (xs x2) T).
Proof.
  intros Hh I R St Hn Hn' Hs Hfr R2.
  apply (exn_floor_stays T h si p x' x2 f Hh I (XRS _ _ _ _ _ R St)); [|exact R2].
  rewrite Hn', Hs, Hfr. simpl. left. reflexivity.
Qed.

(** The handler leaves the floor raised only when the call's clear set is out (taken, not
    committed: phase 1). *)
Theorem exn_handler_abandon T x x' :
  xstep T Handler x x' -> 0 < xn x -> xn x' = 0 -> xs x' = xs x -> xp x = 1.
Proof.
  intros St Hn Hn' Hs. destruct St; cbn [xs xn xp] in *; try lia.
  - exfalso. rewrite <- Hs, stk_pop in H. exact (cons_neq _ _ (eq_sym H)).
  - destruct H1 as [H1|[_ H1]]; [discriminate|exact H1].
  - exfalso. rewrite <- Hs, stk_pop in H. exact (cons_neq _ _ (eq_sym H)).
Qed.

(** Every pop of a call, a normal return or the handler's restore, is as safe as the normal
    return of Model.v: nothing of its depth is out of the lists (unless an enclosing call has
    that depth), and the floor goes back to the value the call read, the value the calls
    below it set (LIFO). *)
Theorem exn_handler_restore T h si p x x' f r :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x ->
  xstep T h x x' -> stk (thr (xs x) T) = f :: r -> stk (thr (xs x') T) = r ->
  (same_below f r \/ none_out T (xs x) (fd f)) /\ floor (thr (xs x') T) = fold f /\
  fold f = tv (tb (thr (xs x) T)) r.
Proof.
  intros Hh I R St Hs Hs'.
  destruct (xreach_sim T h _ x Hh (xinv_init T si p I) R) as [_ X].
  assert (Hfl : floor (thr (xs x') T) = fold f /\ fold f = tv (tb (thr (xs x) T)) r).
  { destruct (xstep_proj T h x x' Hh X St) as [S'|E].
    - destruct (floor_lifo true true (xs x) (xs x') T f r (x_inv _ _ X) Hs S' Hs') as [_ H2].
      exact H2.
    - exfalso. rewrite E, Hs in Hs'. exact (cons_neq _ _ Hs'). }
  split; [|exact Hfl].
  destruct St; cbn [xs xn xp] in *.
  - exfalso. rewrite H0, Hs in Hs'. exact (cons_neq _ _ Hs').
  - exfalso. rewrite stk_push, Hs in Hs'. exact (cons2_neq _ _ _ Hs').
  - exfalso. change (stk (thr s T) = r) in Hs'. rewrite Hs in Hs'. exact (cons_neq _ _ Hs').
  - exfalso. change (stk (thr s T) = r) in Hs'. rewrite Hs in Hs'. exact (cons_neq _ _ Hs').
  - exact (x_top _ _ X H1 ltac:(simpl; discriminate) f r Hs).
  - exfalso. rewrite Hs in Hs'. exact (cons_neq _ _ Hs').
  - destruct H2 as [[_ Hp]|Hr]; [|exfalso; exact (Hh Hr)].
    exact (x_top _ _ X H1 Hp f r Hs).
Qed.

(** With no call in progress or abandoned, T's floor is at its base. *)
Theorem exn_handler_base T h si p x :
  h <> RestoreAlways -> Inv true si -> xreach T h (mkX si 0 p) x -> stk (thr (xs x) T) = [] ->
  floor (thr (xs x) T) = tb (thr (xs x) T).
Proof. intros Hh I R. exact (floor_restored (xs x) T (exn_inv T h si p x Hh I R)). Qed.

(** ** Runs, from Runs.v's s0 (chunk 1 at depth 2, one entry in T's list at depth 2, count
    1, T = thread 0 with floor 1) *)

Ltac xpush d :=
  eapply xreach_cons; [apply (XPush 0 _ _ _ _ d); [reflexivity|reflexivity|left; reflexivity]|].
Ltac xtake := eapply xreach_cons;
  [eapply (XTake 0 _ _ _ (mkF 2 1) []); [reflexivity|reflexivity|lia|];
   lazy; intros e [He|[]] _; subst e; split; [reflexivity|simpl; lia]|].

(** With the handler, an exception before the take: the floor goes back to 1. *)
Theorem exn_restore_run :
  exists x x', xreach 0 Handler (mkX s0 0 1) x /\ xstep 0 Handler x x' /\
    floor (thr (xs x) 0) = 3 /\ xp x = 0 /\ floor (thr (xs x') 0) = 1 /\
    stk (thr (xs x') 0) = [] /\ xn x' = 0.
Proof.
  eexists. eexists. split; [|split].
  - xpush 2. apply XR0.
  - eapply (XRestore 0 _ _ _ _ (mkF 2 1) []);
      [reflexivity|reflexivity|lia|left; split; [reflexivity|discriminate]].
  - lazy. repeat split.
Qed.

(** With the handler, an exception after the take: the floor stays 3 for good, above the
    lost entry's chunk at depth 2. *)
Theorem exn_keep_run :
  exists x, xreach 0 Handler (mkX s0 0 1) x /\ xn x = 0 /\ stk (thr (xs x) 0) = [mkF 2 1] /\
    floor (thr (xs x) 0) = 3 /\ In (mkE 1 1 1 (PCS 0 2) 0) (ents (xs x)) /\
    forall x2, xreach 0 Handler x x2 -> 3 <= floor (thr (xs x2) 0).
Proof.
  assert (R : xreach 0 Handler (mkX s0 0 1)
                (mkX (take_st (push_st true s0 0 2) 0 2) 0 1)).
  { xpush 2. xtake.
    eapply xreach_cons; [apply XAbandon; [reflexivity|lia|right; split; reflexivity]|].
    apply XR0. }
  eexists. split; [exact R|]. split; [reflexivity|]. split; [reflexivity|].
  split; [reflexivity|]. split; [lazy; left; reflexivity|].
  intros x2 R2.
  apply (exn_floor_stays 0 Handler s0 1 _ x2 (mkF 2 1) ltac:(discriminate) (s0_inv true) R);
    [lazy; left; reflexivity|exact R2].
Qed.

(** Restoring whatever the phase (the rejected design): after an exception in the window,
    a collection of depth 2 frees the lost entry's chunk with count 1 (the debug assertion,
    chunk.c:189); the lost entry is never read again, but the count is no longer exact. *)
Theorem exn_early_restore_free_nonzero :
  exists x s', xreach 0 RestoreAlways (mkX s0 0 1) x /\ step true true true (xs x) s' /\
    live (xs x) 1 = true /\ live s' 1 = false /\ cnt (xs x) 1 = 1 /\ floor (thr (xs x) 0) = 1.
Proof.
  eexists. eexists. split; [|split].
  - xpush 2. xtake.
    eapply xreach_cons;
    [eapply (XRestore 0 _ _ _ _ (mkF 2 1) []); [reflexivity|reflexivity|lia|right; reflexivity]|].
    eapply xreach_cons;
    [apply XOther;
     [apply (SGcBegin true true true _ 0 2); [reflexivity|reflexivity|lazy; lia|lazy; lia|scope_tac]
     |reflexivity
     |intros d Hd; apply (f_equal (fun z => gc (thr z 0))) in Hd; lazy in Hd; discriminate Hd
     |intros d Hd; apply (f_equal (fun z => gc (thr z 0))) in Hd; lazy in Hd; discriminate Hd]|].
    apply XR0.
  - eapply (SGcFree true true true _ 0 1 2);
      [reflexivity|reflexivity|reflexivity|lazy; lia|intros _; reflexivity|].
    lazy. intros e [He|[]] _. subst e. reflexivity.
  - lazy. repeat split.
Qed.
