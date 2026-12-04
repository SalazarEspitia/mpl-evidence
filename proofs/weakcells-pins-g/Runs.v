(** * Concrete runs.

    1. With the code's write barrier ([wb_code], [assign.c:213-217] as it is), a run reaches
       F1: lemma S fails at a collection, and the next collection's [copySuspect] follows a
       forwarding pointer an earlier collection wrote, to a copy that is not the object's
       live copy any more (or, in a variant, whose chunk is freed).  The write's unpin depth
       stays within the writer's depth: the run does not need upstream issue 270's
       over-depth, only an unpin depth deeper than the source object, which that over-depth
       implies.  The run's schedule (W's fork at depth 2 not stolen, its later fork at depth
       3 stolen) is allowed by the model's scope rule but not by MaPLe's scheduler, where
       thieves take a thread's shallowest fork first: the run shows that the invariant needs
       the bound on the depth, not that the code reaches F1 (README.md, "The counterexample").
    2. The same run with [wb_bounded] cannot take the write: P2 holds there (Theorems.v).
    3. Non-vacuity: with [wb_bounded], a collection forwards an object, keeps its chunk
       (another object in it is pinned), and [copySuspect] follows the forwarding pointer it
       wrote to the copy.

    Threads: 0 is the root (W), 1 and 2 are stolen right sides (R2, Y).  [false] is the left
    side of a fork, [true] the right. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model Invariant Preserve Theorems.

Ltac act := unfold active; vm_compute; discriminate.
Ltac cmp := vm_compute; reflexivity.
Ltac ltc := apply Nat.ltb_lt; vm_compute; reflexivity.
Ltac lec := apply Nat.leb_le; vm_compute; reflexivity.
Ltac no_out := intros ? ? Hin Hk _; vm_compute in Hin;
  repeat (destruct Hin as [Hin|Hin]; [injection Hin as <- <-; simpl in Hk; discriminate|]);
  destruct Hin.
Ltac not_busy := intros [? [? [Hin [_ Hk]]]]; vm_compute in Hin;
  repeat (destruct Hin as [Hin|Hin]; [injection Hin as <- <-; simpl in Hk; destruct Hk; discriminate|]);
  destruct Hin.

(** ** Phase 1: W forks a stolen R2 (depth 3); W allocates X at depth 3; R2 reads X through
    entanglement, which pins it with unpin depth 2 = [lcaHeapDepth] (the fork) and lists it
    at depth 2; R2 joins (X now at depth 2, pinned at 2); the clear at depth 2 finds X not
    "not ready" (2 < 2 is false) and clears its suspect bit (the entry is dropped). *)

Definition c1 := set_thr s0 (upd (thr s0) 0 (Some ([] ++ [false]))).
Definition c2 := set_thr c1 (upd (upd (thr c1) 0 (Some ([false] ++ [false]))) 1 (Some ([false] ++ [true]))).
Definition c3 := alloc_post c2 0.
Definition c4 := mkst (thr c3) (chk c3) (ach c3) (upd (wd c3) 0 (WObj 0 (Some (newpin None 2))))
                      ((mkloc KHeldE 1 2, mkent 0 0) :: ents c3) (gc c3) (fresh c3).
Definition c5 := set_ents c4 ([] ++ (mkloc KList 1 2, mkent 0 0) :: []).
Definition c6 := join_post c5 (fun x => Nat.eqb 0 x || Nat.eqb 1 x) 0 [false] (S (length [false])).
Definition c7 := set_ents c6 ([] ++ (mkloc KHeldC 0 2, mkent 0 0) :: []).
Definition c8 := set_ents c7 ([] ++ []).

(** ** Phase 2: W forks (not stolen) to depth 3 and again, stolen by Y, to depth 4; Y
    allocates D; W stores X into D ([assign.c:217]): [u = lcaHeapDepth(label(D), label(X))]
    = 3, deeper than X (depth 2), within W (depth 4); X is already PIN_ANY at 2 <= 3, so the
    entry goes to depth u = 3 of W's chain ([decheck.c:516-519]). *)

Definition c9 := set_thr c8 (upd (thr c8) 0 (Some ([false] ++ [false]))).
Definition c10 := set_thr c9 (upd (upd (thr c9) 0 (Some ([false; false] ++ [false]))) 2 (Some ([false; false] ++ [true]))).
Definition c11 := alloc_post c10 2.
Definition c12 := mkst (thr c11) (chk c11) (ach c11) (upd (wd c11) 0 (WObj 0 (Some (newpin (Some 2) 3))))
                       ((mkloc KList 0 3, mkent 0 0) :: ents c11) (gc c11) (fresh c11).

(** ** Phase 3: Y joins (W at depth 3); the clear at depth 3 is parallel: it takes the list;
    a grain finds X PIN_ANY at 2 < 3 and puts the entry in its output for depth 2; while the
    output is out, W collects depths 2..3 (its fork at depth 2 is not stolen): X, unpinnable
    (2 >= its depth 2), is copied, its chunk retired; the entry is in no list the collection
    walks: lemma S fails.  The commit puts the entry in W's list at depth 2, at the old
    forwarding pointer.  The next collection of depths 2..3 copies the copy again, and its
    [copySuspect] follows the old pointer: F1. *)

Definition c13 := join_post c12 (fun x => Nat.eqb 0 x || Nat.eqb 2 x) 0 [false; false] (S (length [false; false])).
Definition c14 := set_ents c13 (map (take_ent 0 3) (ents c13)).
Definition c15 := set_ents c14 ([] ++ (mkloc KOut 0 2, mkent 0 0) :: []).
Definition fate1 (c : nat) : status := if Nat.eqb c 0 then Retired else Live.
Definition c16 := collect_post c15 0 2 [0] [] fate1.
Definition c17 := set_ents c16 ([] ++ (mkloc KList 0 2, mkent 0 0) :: []).
Definition c18 := collect_post c17 0 2 [2] [] (fun _ => Live).

(** Steps 1 to 11 do not depend on the write barrier's rule. *)
Lemma r11 w : reachable w c11.
Proof.
  assert (H1 : reachable w c1) by (eapply r_step; [apply r_init | apply (SForkLocal w s0 0 [] false); reflexivity]).
  assert (H2 : reachable w c2) by (eapply r_step; [exact H1 | apply (SForkSteal w c1 0 1 [false]); cmp]).
  assert (H3 : reachable w c3) by (eapply r_step; [exact H2 | apply (SAlloc w c2 0); act]).
  assert (H4 : reachable w c4).
  { eapply r_step; [exact H3|]. apply (SEnt1 w c3 1 0 0 None 2 2).
    - act. - cmp. - cmp. - vm_compute; discriminate. - ltc. - cmp. - lec. - lec. }
  assert (H5 : reachable w c5) by (eapply r_step; [exact H4 | apply (SEnt2 w c4 [] [] 1 2 (mkent 0 0)); cmp]).
  assert (H6 : reachable w c6).
  { eapply r_step; [exact H5|]. apply (SJoinSteal w c5 0 1 [false]); [cmp | cmp | no_out]. }
  assert (H7 : reachable w c7) by (eapply r_step; [exact H6 | apply (SClearRead w c6 [] [] 0 2 (mkent 0 0)); cmp]).
  assert (H8 : reachable w c8).
  { eapply r_step; [exact H7|]. apply (SDrop w c7 [] [] (mkloc KHeldC 0 2) (mkent 0 0)); [cmp | right; left; reflexivity]. }
  assert (H9 : reachable w c9) by (eapply r_step; [exact H8 | apply (SForkLocal w c8 0 [false] false); cmp]).
  assert (H10 : reachable w c10) by (eapply r_step; [exact H9 | apply (SForkSteal w c9 0 2 [false; false]); cmp]).
  eapply r_step; [exact H10 | apply (SAlloc w c10 2); act].
Qed.

(** The write in the run: its unpin depth (3) is deeper than the source X (depth 2) and
    within the writer W (depth 4). *)
Lemma run_write_depths :
  lca (clab (chunk_of c11 1)) (clab (chunk_of c11 0)) = 3 /\ cdep (chunk_of c11 0) = 2 /\ cur c11 0 = 4.
Proof. vm_compute. auto. Qed.

(** With [wb_bounded] the write is not allowed. *)
Lemma run_write_not_bounded : ~ wb_bounded c11 0 3.
Proof. unfold wb_bounded. vm_compute. lia. Qed.

Lemma r12 : reachable wb_code c12.
Proof.
  eapply r_step; [exact (r11 wb_code)|]. apply (SWBE wb_code c11 0 0 0 (Some 2) 1 3 3).
  - act. - cmp. - cmp. - left; cmp. - cmp. - vm_compute; discriminate. - ltc. - cmp. - exact I. - lec. - lec.
Qed.

Lemma r15 : reachable wb_code c15.
Proof.
  assert (H13 : reachable wb_code c13).
  { eapply r_step; [exact r12|]. apply (SJoinSteal wb_code c12 0 2 [false; false]); [cmp | cmp | no_out]. }
  assert (H14 : reachable wb_code c14) by (eapply r_step; [exact H13 | apply STake]).
  eapply r_step; [exact H14|]. apply (SGrainOut wb_code c14 [] [] 0 3 (mkent 0 0) 0 2); [cmp | cmp | ltc].
Qed.

Lemma only_thread_0 : forall x, x <> 0 -> thr c15 x = None.
Proof. intros [|[|[|x]]] H; [contradiction | cmp | cmp | cmp]. Qed.

Lemma pre15 : collect_pre c15 0 2 [0] [].
Proof.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply only_thread_0. exact Hx.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 0, (Some 2). split; [cmp | cbn [unpinnable]; lec].
Qed.

Lemma r17 : reachable wb_code c17.
Proof.
  assert (H16 : reachable wb_code c16) by (eapply r_step; [exact r15 | apply SCollect; exact pre15]).
  eapply r_step; [exact H16|]. apply (SCommit wb_code c16 [] [] 0 2 (mkent 0 0)). cmp.
Qed.

Lemma pre17 : collect_pre c17 0 2 [2] [].
Proof.
  assert (Ho : forall x, x <> 0 -> thr c17 x = None) by exact only_thread_0.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply Ho. exact Hx.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 0, None. split; [cmp | exact I].
Qed.

(** Lemma S fails with the code's rule: the collection of [c15] copies X while X's entry is
    in a grain's output, a list no collection walks. *)
Theorem S_fails_code : exists s T m cp up a l e,
  reachable wb_code s /\ collect_pre s T m cp up /\ In a cp /\ In (l, e) (ents s) /\ ea e = a /\
  lk l <> KCS /\ walkedb T m l = false.
Proof.
  exists c15, 0, 2, [0], [], 0, (mkloc KOut 0 2), (mkent 0 0).
  split; [exact r15|]. split; [exact pre15|]. split; [left; reflexivity|].
  split; [vm_compute; left; reflexivity|]. split; [reflexivity|]. split; [discriminate | reflexivity].
Qed.

(** F1 with the code's rule: [copySuspect] in the collection of [c17] meets a forwarding
    pointer at a live (retired) chunk, the scope test passes, the pointer was written by an
    earlier collection, and its target is not the object's header any more (the running
    collection copied the copy again): the entry made at [:1252] is for a stale copy. *)
Theorem F1_code : exists s T m cp up l e a' g,
  reachable wb_code s /\ collect_pre s T m cp up /\ In (l, e) (ents s) /\ walkedb T m l = true /\
  cst (chunk_of s (ea e)) = Retired /\ cwd s (gc s) cp up (ea e) = WFwd a' g /\
  scope_test s T m (chunk_of s (ea e)) = true /\ g <> gc s /\
  (forall pin, cwd s (gc s) cp up a' <> WObj (eo e) pin).
Proof.
  exists c17, 0, 2, [2], [], (mkloc KList 0 2), (mkent 0 0), 2, 0.
  split; [exact r17|]. split; [exact pre17|]. split; [vm_compute; left; reflexivity|].
  split; [cmp|]. split; [cmp|]. split; [cmp|]. split; [cmp|].
  split; [vm_compute; intro H; discriminate H|]. intros pin. vm_compute. intro H; discriminate H.
Qed.

(** After that collection, an entry in a heap's list, in a live chunk, is at a forwarding
    pointer: the conclusion of [P2_entry] fails for the code's rule. *)
Theorem P2_fails_code : exists s l e a' g,
  reachable wb_code s /\ In (l, e) (ents s) /\ lk l = KList /\
  cst (chunk_of s (ea e)) = Live /\ wd s (ea e) = WFwd a' g.
Proof.
  exists c18, (mkloc KList 0 2), (mkent 2 0), 6, 1.
  split; [eapply r_step; [exact r17 | apply SCollect; exact pre17]|].
  split; [vm_compute; left; reflexivity|]. split; [reflexivity|]. split; cmp.
Qed.

(** The variant where the target is freed: between the grain and the commit, a collection
    copies the copy and frees its chunk; after the commit, [copySuspect] follows the old
    pointer to a freed chunk ([ES_newEntry] then reads and may CAS that chunk's header word,
    [entanglement-suspects.c:70, :77]: the review's F1 damage). *)
Definition fate2 (c : nat) : status := if Nat.eqb c 2 then Dead else Live.
Definition c16b := collect_post c16 0 2 [2] [] fate2.
Definition c17b := set_ents c16b ([] ++ (mkloc KList 0 2, mkent 0 0) :: []).

Lemma pre16 : collect_pre c16 0 2 [2] [].
Proof.
  assert (Ho : forall x, x <> 0 -> thr c16 x = None) by exact only_thread_0.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply Ho. exact Hx.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 0, None. split; [cmp | exact I].
Qed.

Lemma r17b : reachable wb_code c17b.
Proof.
  assert (H16 : reachable wb_code c16) by (eapply r_step; [exact r15 | apply SCollect; exact pre15]).
  assert (H16b : reachable wb_code c16b) by (eapply r_step; [exact H16 | apply SCollect; exact pre16]).
  eapply r_step; [exact H16b|]. apply (SCommit wb_code c16b [] [] 0 2 (mkent 0 0)). cmp.
Qed.

Lemma pre17b : collect_pre c17b 0 2 [] [].
Proof.
  assert (Ho : forall x, x <> 0 -> thr c17b x = None) by exact only_thread_0.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply Ho. exact Hx.
  - split; intros a [].
Qed.

Theorem F1_freed_code : exists s T m cp up l e a' g,
  reachable wb_code s /\ collect_pre s T m cp up /\ In (l, e) (ents s) /\ walkedb T m l = true /\
  cst (chunk_of s (ea e)) = Retired /\ cwd s (gc s) cp up (ea e) = WFwd a' g /\
  scope_test s T m (chunk_of s (ea e)) = true /\ g <> gc s /\ cst (chunk_of s a') = Dead.
Proof.
  exists c17b, 0, 2, [], [], (mkloc KList 0 2), (mkent 0 0), 2, 0.
  split; [exact r17b|]. split; [exact pre17b|]. split; [vm_compute; left; reflexivity|].
  split; [cmp|]. split; [cmp|]. split; [cmp|]. split; [cmp|].
  split; [vm_compute; intro H; discriminate H | cmp].
Qed.

(** ** Non-vacuity, with [wb_bounded]: W forks a stolen R2; W allocates X and Z in one chunk
    at depth 3; R2 reads Z through entanglement (pinned at 2, below its depth 3: it cannot be
    unpinned there); W's write barrier lists X; W collects depth 3: X is copied, the chunk is
    kept (Z is pinned), and [copySuspect] follows the forwarding pointer at X, which this
    collection wrote, to X's copy. *)

Definition n4 := alloc_in_post c3 0.
Definition n5 := mkst (thr n4) (chk n4) (ach n4) (upd (wd n4) 1 (WObj 1 (Some (newpin None 2))))
                      ((mkloc KHeldE 1 2, mkent 1 1) :: ents n4) (gc n4) (fresh n4).
Definition n6 := set_ents n5 ([] ++ (mkloc KList 1 2, mkent 1 1) :: []).
Definition n7 := set_ents n6 ((mkloc KList 0 (cdep (chunk_of n6 0)), mkent 0 0) :: ents n6).
Definition n8 := collect_post n7 0 3 [0] [] (fun _ => Live).

Lemma rn7 : reachable wb_bounded n7.
Proof.
  assert (H3 : reachable wb_bounded c3).
  { assert (H1 : reachable wb_bounded c1) by (eapply r_step; [apply r_init | apply (SForkLocal _ s0 0 [] false); reflexivity]).
    assert (H2 : reachable wb_bounded c2) by (eapply r_step; [exact H1 | apply (SForkSteal _ c1 0 1 [false]); cmp]).
    eapply r_step; [exact H2 | apply (SAlloc _ c2 0); act]. }
  assert (H4 : reachable wb_bounded n4) by (eapply r_step; [exact H3 | apply (SAllocIn _ c3 0 0); [act | cmp | cmp]]).
  assert (H5 : reachable wb_bounded n5).
  { eapply r_step; [exact H4|]. apply (SEnt1 _ n4 1 1 1 None 2 2).
    - act. - cmp. - cmp. - vm_compute; discriminate. - ltc. - cmp. - lec. - lec. }
  assert (H6 : reachable wb_bounded n6) by (eapply r_step; [exact H5 | apply (SEnt2 _ n5 [] [] 1 2 (mkent 1 1)); cmp]).
  eapply r_step; [exact H6|]. apply (SWB _ n6 0 0 0 None); [act | cmp | cmp | left; cmp].
Qed.

Lemma pren7 : collect_pre n7 0 3 [0] [].
Proof.
  split; [act|]. split; [not_busy|]. split.
  - split; [lia|]. split; [lec|]. intros d H1 H2. exfalso. vm_compute in H2. lia.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [cmp|]. split; [cmp|]. split; [lec|]. split; [lec|].
    exists 0, None. split; [cmp | exact I].
Qed.

Theorem nonvacuous : exists s T m cp up fate l e a' g,
  reachable wb_bounded s /\ collect_pre s T m cp up /\ In (l, e) (ents s) /\ walkedb T m l = true /\
  cst (chunk_of s (ea e)) = Live /\ cwd s (gc s) cp up (ea e) = WFwd a' g /\
  scope_test s T m (chunk_of s (ea e)) = true /\ g = gc s /\
  wd (collect_post s T m cp up fate) a' = WObj (eo e) None /\
  (** the chunk is kept, with the forwarding pointer in it, and another object pinned *)
  cst (chunk_of (collect_post s T m cp up fate) (ea e)) = Live /\
  wd (collect_post s T m cp up fate) (ea e) = WFwd a' g /\
  (exists z oz ud, ach s z = ach s (ea e) /\ wd (collect_post s T m cp up fate) z = WObj oz (Some ud) /\
                   ud < cdep (chunk_of s (ea e))) /\
  (** and the entry now refers to the copy *)
  In (l, mkent a' (eo e)) (ents (collect_post s T m cp up fate)) /\
  reachable wb_bounded (collect_post s T m cp up fate).
Proof.
  exists n7, 0, 3, [0], [], (fun _ => Live), (mkloc KList 0 3), (mkent 0 0), 2, 0.
  split; [exact rn7|]. split; [exact pren7|]. split; [vm_compute; left; reflexivity|].
  split; [cmp|]. split; [cmp|]. split; [cmp|]. split; [cmp|]. split; [cmp|]. split; [cmp|].
  split; [cmp|]. split; [cmp|].
  split; [exists 1, 1, 2; split; [cmp|]; split; [cmp | ltc]|].
  split; [vm_compute; left; reflexivity|].
  eapply r_step; [exact rn7 | apply SCollect; exact pren7].
Qed.
