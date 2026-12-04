(** * Runs of Pins.v (added on 2026-12-03).

    (a) Issue 282, with main's rule ([FMain]), whatever the root's rule: a down pointer pins
        Y ([PIN_DOWN] at 2, entry from depth 2); a walk reaches Y through a down pointer of
        its root V and lowers Y's unpin depth to 1 ([PIN_ANY]); a collection of Y's heap
        drops the entry at [:1615] (2 > 1), nothing else keeps Y, and the collection frees
        Y's chunk while Y is pinned below its depth.  With PR 45's rule ([FPR45]) the
        collection keeps Y ([pr45_keeps]).
    (b) With PR 45's rule and the code's root rule ([RCode]): a walk rooted at P reaches Y
        (an internal pointer, same heap) and pins it [PIN_ANY] at 2, with no entry of its
        own: it is kept through P's entry.  A second walk, from a reader nearer the root,
        has Y as its root and lowers it to 1: Y is already [PIN_ANY], so [pinChange] is
        false and no entry is added ([decheck.c:425]).  The join of P's and Y's heap into
        depth 2 makes P unpinnable (2 >= 2); the collection drops P's entry ([:1569]) and
        frees Y's chunk while Y is pinned at 1 < 2.  With [RFixed] or [RGuard] the second walk
        adds Y's entry ([guard_adds_b] for [RGuard]) and G holds (Pins.v).
    (c) The literal form of G's other half ("every object pinned below its depth has an
        entry") is false even with both fixes: after the first walk of (b), Y is pinned
        below its depth and has no entry ([literal_completeness_fails]).

    Threads: 0 is the root thread; [false] is the left side of a fork, [true] the right.
    Addresses and chunks: each allocation gets the next number for both. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve Theorems Cap Walk Pins.

Ltac act := unfold active; vm_compute; discriminate.
Ltac cmp := vm_compute; reflexivity.
Ltac ltc := apply Nat.ltb_lt; vm_compute; reflexivity.
Ltac lec := apply Nat.leb_le; vm_compute; reflexivity.
Ltac no_out := intros ? ? Hin Hk _; vm_compute in Hin;
  repeat (destruct Hin as [Hin|Hin]; [injection Hin as <- <-; simpl in Hk; discriminate|]);
  destruct Hin.
(** [~ busy s T] when the held entries belong to other threads *)
Ltac not_busy_of := let l := fresh "l" in let e := fresh "e" in
  intros [l [e [Hin [Ht Hk]]]]; vm_compute in Hin;
  repeat match type of Hin with _ \/ _ => destruct Hin as [Hin|Hin] end;
  try contradiction; inversion Hin; subst; simpl in Ht, Hk; try discriminate;
  destruct Hk as [Hk|Hk]; discriminate.
Ltac split_in H := vm_compute in H;
  repeat match type of H with _ \/ _ => destruct H as [H|H] end;
  try contradiction; inversion H; subst; clear H.
Ltac in_list := vm_compute; repeat first [left; reflexivity | right].

(** Nothing is kept when no entry keeps anything. *)
Lemma nokept rl x T m :
  (forall y, In (y, None) (rs x) -> infrom (bs x) T m y = true -> pb (bs x) y -> False) ->
  (forall y f ud, In (y, Some f) (rs x) -> infrom (bs x) T m y = true ->
     pinof (bs x) y = Some ud -> ud < dep (bs x) y -> keepf rl (pk x) y f ud -> False) ->
  forall y, ~ kept rl x T m y.
Proof.
  intros H1 H2 y H. induction H as [y Hin Hif Hpb | y f ud Hin Hif Hp Hlt Hk | p y _ IH].
  - exact (H1 y Hin Hif Hpb).
  - exact (H2 y f ud Hin Hif Hp Hlt Hk).
  - exact IH.
Qed.

Definition fdead (c : nat) : status := if Nat.eqb c 1 then Dead else Live.

(** ** (a) Issue 282 *)

(** Thread 0 forks; thread 1 steals the right side (depth 2), allocates V, forks (not
    stolen, depth 3) and allocates Y. *)
Definition a1 := mkx (set_thr (bs x0) (upd (upd (thr (bs x0)) 0 (Some ([] ++ [false]))) 1 (Some ([] ++ [true]))))
                     (rs x0) (pk x0) (ed x0).
Definition a2 := mkx (alloc_post (bs a1) 1) (rs a1) (pk a1) (ed a1).
Definition a3 := mkx (set_thr (bs a2) (upd (thr (bs a2)) 1 (Some ([true] ++ [false])))) (rs a2) (pk a2) (ed a2).
Definition a4 := mkx (alloc_post (bs a3) 1) (rs a3) (pk a3) (ed a3).
(** A down pointer from depth 2 (V's) to Y: [PIN_DOWN] at 2, entry [(Y, from 2)]. *)
Definition a5 := mkx (pin_post (bs a4) 1 1 (Some (newpin None 2)) (ents (bs a4)))
                     ((1, Some 2) :: rs a4) (kupd (pk a4) 1 (kind_down (pk a4) 1 None 2)) (ed a4).
(** Thread 0 reads V (depth 2, the fork at depth 1): the walk's root, [PIN_ANY] at 1, with an
    entangled entry. *)
Definition a6 := mkx (pin_post (bs a5) 0 0 (Some (newpin None 1)) ((mkloc KHeldE 0 1, mkent 0 0) :: ents (bs a5)))
                     ((0, None) :: rs a5) (kupd (pk a5) 0 true) (ed a5).
(** The walk goes on through V's down pointer to Y: Y is now [PIN_ANY] at 1, and keeps only
    its down-pointer entry from depth 2. *)
Definition a7 := mkx (pin_post (bs a6) 1 1 (Some (newpin (Some 2) 1)) ((mkloc KHeldE 0 1, mkent 1 1) :: ents (bs a6)))
                     (rs a6) (kupd (pk a6) 1 true) ((0, 1) :: ed a6).
(** Thread 1 collects its depth 3 (Y's heap): with [FMain] nothing is kept; Y's chunk is
    freed. *)
Definition a8 := mkx (collect_post (bs a7) 1 3 [] [] fdead) [(0, None)] (pk a7) (ed a7).

Ltac dct_a := intros Fq dq [zq [Hzq [Haq Eq]]] ? ?; destruct zq as [|[|z]];
  [contradiction | vm_compute in Eq; subst Fq; lia | exfalso; apply Haq; reflexivity].

Lemma ra7 rl rr : xreachable rl rr a7.
Proof.
  assert (H1 : xreachable rl rr a1).
  { eapply xr_step; [apply xr_init|]. exact (X_fork_steal rl rr x0 0 1 [] eq_refl eq_refl). }
  assert (H2 : xreachable rl rr a2).
  { eapply xr_step; [exact H1|]. refine (X_alloc rl rr a1 1 _). act. }
  assert (H3 : xreachable rl rr a3).
  { eapply xr_step; [exact H2|]. exact (X_fork_local rl rr a2 1 [true] false eq_refl). }
  assert (H4 : xreachable rl rr a4).
  { eapply xr_step; [exact H3|]. refine (X_alloc rl rr a3 1 _). act. }
  assert (H5 : xreachable rl rr a5).
  { eapply xr_step; [exact H4|]. refine (X_pindown rl rr a4 1 1 None 2 (ents (bs a4)) _ _ _).
    - apply W_step, C_step. apply (SPin wb_none (bs a4) 1 1 1 None 2); [act | cmp | cmp].
    - cmp.
    - cmp. }
  assert (H6 : xreachable rl rr a6).
  { eapply xr_step; [exact H5|].
    assert (Hs : xstep rl rr a5 (mkx (pin_post (bs a5) 0 0 (Some (newpin None 1))
                                        ((mkloc KHeldE 0 1, mkent 0 0) :: ents (bs a5)))
                                     (if root_adds rr (pk a5) 0 None (newpin None 1) (dep (bs a5) 0) then (0, None) :: rs a5 else rs a5)
                                     (kupd (pk a5) 0 true) (ed a5))).
    { refine (X_root rl rr a5 0 0 None 1 _ _ _ _ _ _).
      - apply (W_walk sched_sf (bs a5) 0 0 0 0 None 1).
        + act. + cmp. + vm_compute; discriminate. + ltc. + lec. + cmp. + cmp.
        + left. cmp. + dct_a.
      - cmp. - cmp. - lia. - exact I. }
    destruct rr; exact Hs. }
  eapply xr_step; [exact H6|].
  refine (X_child rl rr a6 0 1 1 (Some 2) 1 _ _ _ _ _ _ _ _ _).
  - apply (W_walk sched_sf (bs a6) 0 0 1 1 (Some 2) 1).
    + act. + cmp. + vm_compute; discriminate. + ltc. + lec. + cmp. + cmp.
    + left. cmp. + dct_a.
  - cmp. - cmp. - discriminate. - exists 1. split; [cmp | lia]. - cmp.
  - simpl. right. lia.
  - right. split; [ltc|]. exists (Some 2). in_list.
Qed.

Lemma nokept_a : forall y, ~ kept FMain a7 1 3 y.
Proof.
  apply nokept.
  - intros y Hin Hif _. split_in Hin. vm_compute in Hif. discriminate.
  - intros y f ud Hin _ Hp _ Hk. split_in Hin. vm_compute in Hp. injection Hp as <-.
    destruct Hk as [Hk|[Hk _]]; [lia | discriminate].
Qed.

Lemma ra8 rr : xreachable FMain rr a8.
Proof.
  eapply xr_step; [exact (ra7 FMain rr)|].
  refine (X_collect FMain rr a7 1 3 [] [] fdead [(0, None)] _ _ _).
  - split; [act|]. split; [not_busy_of|]. split.
    + split; [lia|]. split; [lec|]. intros d Hd1 Hd2. vm_compute in Hd2. lia.
    + split; intros a [].
  - intros y Hk. exfalso. exact (nokept_a y Hk).
  - intros y f. split.
    + intros [H|[]]. inversion H; subst. left. split; [in_list | cmp].
    + intros [[Hin Hif]|[[f' [ud [Ef [Hin [Hif [Hp [Hlt Hle]]]]]]]|[_ [Hk _]]]].
      * split_in Hin; [left; reflexivity | vm_compute in Hif; discriminate].
      * split_in Hin. vm_compute in Hp. injection Hp as <-. lia.
      * exfalso. exact (nokept_a y Hk).
Qed.

(** Issue 282: with main's rule, a collection frees the chunk of an object pinned below its
    depth, in its scope (G fails). *)
Theorem issue282 rr :
  xreachable FMain rr a8 /\ pinof (bs a8) 1 = Some 1 /\ dep (bs a8) 1 = 3 /\
  pb (bs a8) 1 /\ cst (chunk_of (bs a8) 1) = Dead.
Proof.
  split; [exact (ra8 rr)|]. split; [cmp|]. split; [cmp|]. split; [|cmp].
  exists 1. split; [cmp | ltc].
Qed.

(** With PR 45's rule the same collection keeps Y: every allowed [fate] keeps Y's chunk, and
    the state before it is reachable with PR 45's rule and [RFixed], where G holds. *)
Theorem pr45_keeps :
  xreachable FPR45 RFixed a7 /\ kept FPR45 a7 1 3 1 /\ fdead (ach (bs a7) 1) = Dead.
Proof.
  split; [exact (ra7 FPR45 RFixed)|]. split; [|cmp].
  apply (ke_down FPR45 a7 1 3 1 2 1).
  - in_list. - cmp. - cmp. - ltc. - right. split; [reflexivity | cmp].
Qed.

(** ** (b) The second walk's root gets no entry ([RCode]) *)

(** Thread 1 forks again, stolen by thread 2 (depth 3), which allocates P and Y. *)
Definition b2 := mkx (set_thr (bs a1) (upd (upd (thr (bs a1)) 1 (Some ([true] ++ [false]))) 2 (Some ([true] ++ [true]))))
                     (rs a1) (pk a1) (ed a1).
Definition b3 := mkx (alloc_post (bs b2) 2) (rs b2) (pk b2) (ed b2).
Definition b4 := mkx (alloc_post (bs b3) 2) (rs b3) (pk b3) (ed b3).
(** Thread 1 reads P (fork at depth 2): the root, [PIN_ANY] at 2, with an entry. *)
Definition b5 := mkx (pin_post (bs b4) 0 0 (Some (newpin None 2)) ((mkloc KHeldE 1 2, mkent 0 0) :: ents (bs b4)))
                     ((0, None) :: rs b4) (kupd (pk b4) 0 true) (ed b4).
(** The walk goes on through P's field to Y (same heap): [PIN_ANY] at 2, no entry. *)
Definition b6 := mkx (pin_post (bs b5) 1 1 (Some (newpin None 2)) ((mkloc KHeldE 1 2, mkent 1 1) :: ents (bs b5)))
                     (rs b5) (kupd (pk b5) 1 true) ((0, 1) :: ed b5).
(** Thread 0 reads Y (fork at depth 1): Y is the root, lowered to 1; no entry ([RCode]). *)
Definition b7 := mkx (pin_post (bs b6) 1 1 (Some (newpin (Some 2) 1)) ((mkloc KHeldE 0 1, mkent 1 1) :: ents (bs b6)))
                     (rs b6) (kupd (pk b6) 1 true) (ed b6).
(** Thread 1's reads finish (its held entries go to its lists). *)
Definition b8 := mkx (set_ents (bs b7) ([(mkloc KHeldE 0 1, mkent 1 1)] ++ (mkloc KList 1 2, mkent 1 1)
                                          :: [(mkloc KHeldE 1 2, mkent 0 0)]))
                     (rs b7) (pk b7) (ed b7).
Definition b9 := mkx (set_ents (bs b8) ([(mkloc KHeldE 0 1, mkent 1 1); (mkloc KList 1 2, mkent 1 1)] ++
                                          (mkloc KList 1 2, mkent 0 0) :: []))
                     (rs b8) (pk b8) (ed b8).
(** Threads 1 and 2 join: P and Y are now at depth 2. *)
Definition b10 := mkx (join_post (bs b9) (fun y => Nat.eqb 1 y || Nat.eqb 2 y) 1 [true] (S (length [true])))
                      (rs b9) (pk b9) (ed b9).
(** Thread 1 collects depth 2: P is unpinned (2 >= 2), its entry dropped; Y's chunk freed. *)
Definition b11 := mkx (collect_post (bs b10) 1 2 [] [0] fdead) [] (pk b10) (ed b10).

Ltac dct_b1 := intros Fq dq [zq [Hzq [Haq Eq]]] ? ?; destruct zq as [|[|[|z]]];
  [ vm_compute in Eq; subst Fq; lia
  | contradiction
  | vm_compute in Eq; subst Fq; assert (dq = 1) by lia; subst dq;
    exists 0; split; [discriminate | split; [act | cmp]]
  | exfalso; apply Haq; reflexivity ].
Ltac dct_b0 := intros Fq dq [zq [Hzq [Haq Eq]]] ? ?; destruct zq as [|[|[|z]]];
  [ contradiction | vm_compute in Eq; subst Fq; lia | vm_compute in Eq; subst Fq; lia
  | exfalso; apply Haq; reflexivity ].

Lemma rb6 rl rr : xreachable rl rr b6.
Proof.
  assert (H1 : xreachable rl rr a1).
  { eapply xr_step; [apply xr_init|]. exact (X_fork_steal rl rr x0 0 1 [] eq_refl eq_refl). }
  assert (H2 : xreachable rl rr b2).
  { eapply xr_step; [exact H1|]. exact (X_fork_steal rl rr a1 1 2 [true] eq_refl eq_refl). }
  assert (H3 : xreachable rl rr b3).
  { eapply xr_step; [exact H2|]. refine (X_alloc rl rr b2 2 _). act. }
  assert (H4 : xreachable rl rr b4).
  { eapply xr_step; [exact H3|]. refine (X_alloc rl rr b3 2 _). act. }
  assert (H5 : xreachable rl rr b5).
  { eapply xr_step; [exact H4|].
    assert (Hs : xstep rl rr b4 (mkx (pin_post (bs b4) 0 0 (Some (newpin None 2))
                                        ((mkloc KHeldE 1 2, mkent 0 0) :: ents (bs b4)))
                                     (if root_adds rr (pk b4) 0 None (newpin None 2) (dep (bs b4) 0) then (0, None) :: rs b4 else rs b4)
                                     (kupd (pk b4) 0 true) (ed b4))).
    { refine (X_root rl rr b4 0 0 None 2 _ _ _ _ _ _).
      - apply (W_walk sched_sf (bs b4) 1 0 0 0 None 2).
        + act. + cmp. + vm_compute; discriminate. + ltc. + lec. + cmp. + cmp.
        + left. cmp. + dct_b1.
      - cmp. - cmp. - lia. - exact I. }
    destruct rr; exact Hs. }
  eapply xr_step; [exact H5|].
  refine (X_child rl rr b5 0 1 1 None 2 _ _ _ _ _ _ _ _ _).
  - apply (W_walk sched_sf (bs b5) 1 0 1 1 None 2).
    + act. + cmp. + vm_compute; discriminate. + ltc. + lec. + cmp. + cmp.
    + left. cmp. + dct_b1.
  - cmp. - cmp. - discriminate. - exists 2. split; [cmp | lia]. - cmp.
  - exact I.
  - left. split; [lec | left; cmp].
Qed.

Lemma rb10 rl : xreachable rl RCode b10.
Proof.
  assert (H7 : xreachable rl RCode b7).
  { eapply xr_step; [exact (rb6 rl RCode)|].
    refine (X_root rl RCode b6 1 1 (Some 2) 1 _ _ _ _ _ _).
    - apply (W_walk sched_sf (bs b6) 0 1 1 1 (Some 2) 1).
      + act. + cmp. + vm_compute; discriminate. + ltc. + lec. + cmp. + cmp.
      + left. cmp. + dct_b0.
    - cmp. - cmp. - lia. - simpl. right. lia. }
  assert (H8 : xreachable rl RCode b8).
  { eapply xr_step; [exact H7|]. refine (X_ents rl RCode b7 _ _).
    apply W_step, C_step.
    apply (SEnt2 wb_none (bs b7) [(mkloc KHeldE 0 1, mkent 1 1)] [(mkloc KHeldE 1 2, mkent 0 0)] 1 2 (mkent 1 1)).
    cmp. }
  assert (H9 : xreachable rl RCode b9).
  { eapply xr_step; [exact H8|]. refine (X_ents rl RCode b8 _ _).
    apply W_step, C_step.
    apply (SEnt2 wb_none (bs b8) [(mkloc KHeldE 0 1, mkent 1 1); (mkloc KList 1 2, mkent 1 1)] [] 1 2 (mkent 0 0)).
    cmp. }
  eapply xr_step; [exact H9|].
  refine (X_join_steal rl RCode b9 1 2 [true] _ _ _); [cmp | cmp | no_out].
Qed.

Lemma nokept_b : forall y, ~ kept FPR45 b10 1 2 y.
Proof.
  apply nokept.
  - intros y Hin _ [ud [Hp Hlt]]. split_in Hin. vm_compute in Hp. injection Hp as <-.
    vm_compute in Hlt. lia.
  - intros y f ud Hin. split_in Hin.
Qed.

Lemma rb11 : xreachable FPR45 RCode b11.
Proof.
  eapply xr_step; [exact (rb10 FPR45)|].
  refine (X_collect FPR45 RCode b10 1 2 [] [0] fdead [] _ _ _).
  - split; [act|]. split; [not_busy_of|]. split.
    + split; [lia|]. split; [lec|]. intros d Hd1 Hd2. vm_compute in Hd2. lia.
    + split; [intros a []|]. intros a [<-|[]].
      split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
      exists 0, (Some 2). split; [cmp | unfold unpinnable; lec].
  - intros y Hk. exfalso. exact (nokept_b y Hk).
  - intros y f. split; [intros []|].
    intros [[Hin Hif]|[[f' [ud [Ef [Hin _]]]]|[_ [Hk _]]]].
    + split_in Hin. vm_compute in Hif. discriminate.
    + split_in Hin.
    + exfalso. exact (nokept_b y Hk).
Qed.

(** With PR 45's rule and the code's root rule, a collection frees the chunk of an object
    pinned below its depth, in its scope (G fails without [RFixed]). *)
Theorem root_no_entry :
  xreachable FPR45 RCode b11 /\ pinof (bs b11) 1 = Some 1 /\ dep (bs b11) 1 = 2 /\
  pb (bs b11) 1 /\ cst (chunk_of (bs b11) 1) = Dead.
Proof.
  split; [exact rb11|]. split; [cmp|]. split; [cmp|]. split; [|cmp].
  exists 1. split; [cmp | ltc].
Qed.

(** With [RGuard] (added 2026-12-04), the second walk of (b) adds Y's entry: Y is already
    [PIN_ANY] (no pin-type change, so [RCode] adds none), and its new unpin depth 1 is below
    its depth. *)
Theorem guard_adds_b :
  root_adds RGuard (pk b6) 1 (Some 2) (newpin (Some 2) 1) (dep (bs b6) 1) = true /\
  root_adds RCode (pk b6) 1 (Some 2) (newpin (Some 2) 1) (dep (bs b6) 1) = false.
Proof. split; cmp. Qed.

(** ** (c) The literal other half of G is false, with both fixes *)

Theorem literal_completeness_fails rr :
  xreachable FPR45 rr b6 /\ pb (bs b6) 1 /\ ~ (exists f, In (1, f) (rs b6)).
Proof.
  split; [exact (rb6 FPR45 rr)|]. split.
  - exists 2. split; [cmp | ltc].
  - intros [f Hin]. vm_compute in Hin. destruct Hin as [Hin|[]]. discriminate.
Qed.
