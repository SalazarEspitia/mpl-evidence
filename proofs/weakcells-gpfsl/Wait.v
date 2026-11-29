(** * The killer's wait (ES_chunkDying's loop, entanglement-suspects.c:186-212): when it
    ends, and when it need not.

    The Iris specifications are partial correctness: [dying_loop_spec] says what holds
    if the loop ends.  This file is a small transition system in plain Rocq for the loop's
    termination.  It models the cell word while the killer waits, with exactly the moves
    that the specifications of SpecR.v allow then:

    - the killer holds all of the chunk's token [cn_a] ([free_chunk_spec] takes
      [ChunkAlive ch χ 1]), so no thread can add a reference: [new_entry] needs a part of
      it ([killer_excludes_adders] in SpecR.v); and the cell is alive (only the killer's
      CAS sets the dead bit), so neither dead branch (ES_newEntry's :92-108, ES_lease's
      :119-125) runs;
    - so every RMW of the word by another thread is a lease's add (+LEASE, [lease]) or a
      release (-LEASE, or -LEASE-REF when the entry is dropped, [release]), and the lease
      field is the number of processors that hold a lease (the invariant [CellInv]:
      [leases = |S|], each processor in [S] at most once, [ProcTok]);
    - the killer's own moves: a load when the word it holds has a lease (:189-197), and the
      CAS otherwise (:199-200), which succeeds iff the word is still the one it loaded,
      and on failure reloads it (:200, or the model's re-read).

    The word is [(size held, refs)] (the lease field and the entries; the dead bit is 0
    and the chunk's reference is there throughout the wait).  A load reads the current
    word: that is the assumption that a load eventually sees the newest store, which
    C11 states only as a recommendation (C11 7.17.3p16 / C++ [atomics.order]p11: "should
    ... within a reasonable amount of time") and ORC11 does not give at all: in ORC11 a
    load may return the same old message forever, so no termination proof is possible
    there without such an assumption.

    Theorems:
    - [wait_terminates]: if (A) only finitely many leases are taken on the cell while the
      killer waits, (B) every lease that is held is released later (its holder takes
      finitely many steps under the lease and is scheduled), and (C) the killer is
      scheduled infinitely often while it waits, then the wait ends.
    - [wait_can_starve]: without (A) it need not end: an execution in which (B) and (C)
      hold, every lease is held for at most four steps, two processors take turns
      leasing so that a lease is always held, and the killer never finishes.  So the
      written proof's "it ends if every lease ends" (section 4.5) needs (A) as well. *)

From iris.prelude Require Import prelude.
From stdpp Require Import gmap.

Inductive actor :=
  | Killer
  | Lease (p : nat)
  | Release (p : nat) (drop : bool)
  | Other.
Global Instance actor_eq_dec : EqDecision actor.
Proof. solve_decision. Defined.

(** [held]: the processors holding a lease; [refs]: the entries (the chunk's own
    reference is not counted); [kpc]: [Some st] while the killer waits with the word
    [st] it loaded, [None] once its CAS has succeeded. *)
Record state := St { held : gset nat; refs : nat; kpc : option (nat * nat) }.

Definition word (s : state) : nat * nat := (size (held s), refs s).

Inductive step : actor → state → state → Prop :=
  | step_lease p S E k :
      p ∉ S → step (Lease p) (St S E k) (St ({[p]} ∪ S) E k)
  | step_release p S E k :
      p ∈ S → step (Release p false) (St S E k) (St (S ∖ {[p]}) E k)
  | step_release_drop p S E k :
      p ∈ S → step (Release p true) (St S (Datatypes.S E) k) (St (S ∖ {[p]}) E k)
  | step_other s : step Other s s
  (* a lease in the word it holds: load again (:196) *)
  | step_kill_load S E st :
      1 ≤ st.1 → step Killer (St S E (Some st)) (St S E (Some (size S, E)))
  (* no lease: the CAS (:200) succeeds iff the word is the one loaded *)
  | step_kill_cas_ok S E st :
      st.1 = 0 → st = (size S, E) → step Killer (St S E (Some st)) (St S E None)
  | step_kill_cas_fail S E st :
      st.1 = 0 → st ≠ (size S, E) → step Killer (St S E (Some st)) (St S E (Some (size S, E))).

(** ** Facts about one move *)
Lemma step_done a s s' : step a s s' → kpc s = None → kpc s' = None.
Proof. intros Hs Hk. inversion Hs; subst; simpl in *; done. Qed.

Lemma step_env_kpc a s s' : step a s s' → a ≠ Killer → kpc s' = kpc s.
Proof. intros Hs Ha. inversion Hs; subst; simpl in *; done. Qed.

Lemma step_held_le a s s' : step a s s' → (∀ p, a ≠ Lease p) → size (held s') ≤ size (held s).
Proof.
  intros Hs Ha. inversion Hs; subst; simpl; try lia.
  - exfalso. by eapply Ha.
  - apply subseteq_size. set_solver.
  - apply subseteq_size. set_solver.
Qed.

Lemma step_release_lt a s s' p :
  step a s s' → (a = Release p false ∨ a = Release p true) → size (held s') < size (held s).
Proof.
  intros Hs Ha. destruct Ha as [->| ->]; inversion Hs; subst; simpl;
    apply subset_size; set_solver.
Qed.

Lemma step_frozen a s s' :
  step a s s' → (∀ p, a ≠ Lease p) → held s = ∅ → held s' = ∅ ∧ refs s' = refs s.
Proof.
  intros Hs Ha Hh. inversion Hs; subst; simpl in *; try done.
  - exfalso. by eapply Ha.
  - set_solver.
  - set_solver.
Qed.

Lemma step_killer_frozen s s' :
  step Killer s s' → held s = ∅ → kpc s' = None ∨ kpc s' = Some (0, refs s).
Proof.
  intros Hs Hh. inversion Hs; subst; simpl in *; [right|left|right]; try done;
    by rewrite Hh size_empty.
Qed.

Lemma step_killer_holding s s' :
  step Killer s s' → held s = ∅ → kpc s = Some (0, refs s) → kpc s' = None.
Proof.
  intros Hs Hh Hk. inversion Hs as [| | | |S E st Hst|S E st H1 H2|S E st H1 H2]; subst;
    simpl in *; try done.
  - injection Hk as ->. simpl in Hst. lia.
  - injection Hk as ->. exfalso. apply H2. by rewrite Hh size_empty.
Qed.

Section wait.
Context (exec : nat → state) (act : nat → actor).

Definition valid : Prop := ∀ n, step (act n) (exec n) (exec (S n)).
Definition waiting (n : nat) : Prop := kpc (exec n) ≠ None.

(** (A) Finitely many leases are taken while the killer waits. *)
Definition fin_leases : Prop := ∃ N, ∀ n p, N ≤ n → waiting n → act n ≠ Lease p.
(** (B) Every lease that is held is released later, or the wait is over by then. *)
Definition leases_released : Prop :=
  ∀ n p, p ∈ held (exec n) →
    ∃ m, n ≤ m ∧ (act m = Release p false ∨ act m = Release p true ∨ kpc (exec m) = None).
(** (C) The killer is scheduled infinitely often while it waits. *)
Definition killer_fair : Prop := ∀ n, ∃ m, n ≤ m ∧ (act m = Killer ∨ kpc (exec m) = None).

Hypothesis VALID : valid.

Lemma done_stays n : kpc (exec n) = None → ∀ m, n ≤ m → kpc (exec m) = None.
Proof.
  intros Hn m Hm. induction Hm as [|m Hm IH]; [done|].
  by eapply step_done; [apply VALID|].
Qed.

Lemma waiting_before n m : n ≤ m → waiting m → waiting n.
Proof. intros Hle Hm Hn. apply Hm. by eapply done_stays. Qed.

Section bound.
Context (N : nat) (FIN : ∀ n p, N ≤ n → waiting n → act n ≠ Lease p).

Lemma no_lease_after n : N ≤ n → waiting n → ∀ p, act n ≠ Lease p.
Proof. intros. by apply FIN. Qed.

Lemma held_mono n m : N ≤ n → n ≤ m → waiting m → size (held (exec m)) ≤ size (held (exec n)).
Proof.
  intros HN Hle Hw. induction Hle as [|m Hle IH]; [done|].
  have Hwm : waiting m by (eapply waiting_before; [|exact Hw]; lia).
  etrans; [|apply IH, Hwm].
  eapply step_held_le; [apply VALID|]. apply no_lease_after; [lia|done].
Qed.

(** After (A)'s bound, the leases are all given back: a time when none is held. *)
Lemma leases_drain :
  leases_released →
  ∀ k n, N ≤ n → size (held (exec n)) ≤ k →
    ∃ m, n ≤ m ∧ (held (exec m) = ∅ ∨ kpc (exec m) = None).
Proof.
  intros REL k. induction k as [|k IH]; intros n HN Hk.
  { exists n. split; [done|]. left. apply leibniz_equiv, size_empty_inv. lia. }
  destruct (decide (held (exec n) = ∅)) as [He|Hne]; [exists n; by split; [|left]|].
  apply set_choose_L in Hne as [p Hp].
  destruct (REL n p Hp) as (m & Hnm & Hm).
  destruct (decide (kpc (exec m) = None)) as [Hd|Hw]; [exists m; by split; [|right]|].
  have Hrel : act m = Release p false ∨ act m = Release p true by destruct Hm as [?|[?|?]]; auto.
  have Hmono := held_mono n m HN Hnm Hw.
  have Hdrop := step_release_lt _ _ _ p (VALID m) Hrel.
  destruct (IH (S m)) as (m' & Hm' & Hfin); [lia|lia|].
  exists m'. split; [lia|done].
Qed.

(** With no lease held after [M], the word never changes again while the killer waits. *)
Lemma word_frozen M :
  N ≤ M → held (exec M) = ∅ →
  ∀ m, M ≤ m → waiting m → held (exec m) = ∅ ∧ refs (exec m) = refs (exec M).
Proof.
  intros HNM HM m Hle Hw. induction Hle as [|m Hle IH]; [done|].
  have Hwm : waiting m by (eapply waiting_before; [|exact Hw]; lia).
  destruct (IH Hwm) as [Hh Hr].
  destruct (step_frozen _ _ _ (VALID m)) as [Hh' Hr']; [apply no_lease_after; [lia|done]|done|].
  split; [done|]. by rewrite Hr' Hr.
Qed.
End bound.

Theorem wait_terminates :
  fin_leases → leases_released → killer_fair → ∃ n, kpc (exec n) = None.
Proof.
  intros [N FIN] REL FAIR.
  destruct (leases_drain N FIN REL (size (held (exec N))) N ltac:(lia) ltac:(lia))
    as (M & HNM & [HM|HM]); [|by eauto].
  set E0 := refs (exec M).
  (* the killer's first move after M leaves it holding the frozen word (0, E0) *)
  destruct (FAIR M) as (m1 & Hm1 & [HK1|HD]); [|by eauto].
  destruct (decide (kpc (exec (S m1)) = None)) as [HD|Hw1]; [by eauto|].
  have Hw1' : waiting m1 by (eapply waiting_before; [|exact Hw1]; lia).
  destruct (word_frozen N FIN M HNM HM m1 ltac:(lia) Hw1') as [Hh1 Hr1].
  have VK1 := VALID m1. rewrite HK1 in VK1.
  have Hst1 : kpc (exec (S m1)) = Some (0, E0).
  { destruct (step_killer_frozen _ _ VK1 Hh1) as [H|H]; [done|]. by rewrite H Hr1. }
  (* from then on, while it waits, the killer holds (0, E0) *)
  have Hhold : ∀ m, S m1 ≤ m → waiting m → kpc (exec m) = Some (0, E0).
  { intros m Hle Hw. induction Hle as [|m Hle IH]; [done|].
    have Hwm : waiting m by (eapply waiting_before; [|exact Hw]; lia).
    specialize (IH Hwm).
    destruct (word_frozen N FIN M HNM HM m ltac:(lia) Hwm) as [Hh Hr].
    destruct (decide (act m = Killer)) as [HK|HK].
    - exfalso. apply Hw. have VK := VALID m. rewrite HK in VK.
      eapply step_killer_holding; [exact VK|done|]. by rewrite IH Hr.
    - rewrite (step_env_kpc _ _ _ (VALID m) HK). done. }
  (* its next move is a successful CAS *)
  destruct (FAIR (S m1)) as (m2 & Hm2 & [HK2|HD]); [|by eauto].
  exists (S m2).
  destruct (decide (kpc (exec m2) = None)) as [HD|Hw2].
  { eapply done_stays; [exact HD|lia]. }
  have Hk2 := Hhold m2 Hm2 Hw2.
  destruct (word_frozen N FIN M HNM HM m2 ltac:(lia) Hw2) as [Hh2 Hr2].
  have VK2 := VALID m2. rewrite HK2 in VK2.
  eapply step_killer_holding; [exact VK2|done|]. by rewrite Hk2 Hr2.
Qed.
End wait.

(** ** Without (A), the wait can go on forever *)
Section starve.
Definition E1 : nat := 1.
Definition S0 : gset nat := {[0]}.
Definition S01 : gset nat := {[0; 1]}.
Definition S1 : gset nat := {[1]}.

(** A cycle of six moves: processor 1 leases, the killer loads (two leases), processor
    0 releases, processor 0 leases again, processor 1 releases, the killer loads (one
    lease).  A lease is held at every moment; each lease is held for at most four moves. *)
Definition starve_state (k : nat) : state :=
  match k with
  | 0 => St S0 E1 (Some (1, E1))
  | 1 => St S01 E1 (Some (1, E1))
  | 2 => St S01 E1 (Some (2, E1))
  | 3 => St S1 E1 (Some (2, E1))
  | 4 => St S01 E1 (Some (2, E1))
  | _ => St S0 E1 (Some (2, E1))
  end.
Definition starve_act (k : nat) : actor :=
  match k with
  | 0 => Lease 1 | 1 => Killer | 2 => Release 0 false
  | 3 => Lease 0 | 4 => Release 1 false | _ => Killer
  end.

Definition sexec (n : nat) : state := starve_state (n `mod` 6).
Definition sact (n : nat) : actor := starve_act (n `mod` 6).

Lemma size_S01 : size S01 = 2.
Proof. rewrite /S01 size_union; [|set_solver]. by rewrite !size_singleton. Qed.
Lemma size_S0 : size S0 = 1.
Proof. apply size_singleton. Qed.

Lemma step_eq a s s1 s2 : step a s s1 → s1 = s2 → step a s s2.
Proof. by intros ? <-. Qed.

Lemma mod6_S n : (S n) `mod` 6 = (S (n `mod` 6)) `mod` 6.
Proof.
  have Hb := Nat.mod_upper_bound n 6 ltac:(lia).
  have Hd := Nat.div_mod n 6 ltac:(lia).
  destruct (decide (n `mod` 6 = 5)) as [H|H].
  - rewrite H. change ((S 5) `mod` 6) with 0.
    symmetry. apply (Nat.mod_unique (S n) 6 (S (n `div` 6)) 0); lia.
  - rewrite (Nat.mod_small (S (n `mod` 6))); [|lia].
    symmetry. apply (Nat.mod_unique (S n) 6 (n `div` 6) (S (n `mod` 6))); lia.
Qed.

Lemma starve_valid : valid sexec sact.
Proof.
  intros n. rewrite /sexec /sact mod6_S.
  have Hb := Nat.mod_upper_bound n 6 ltac:(lia).
  destruct (n `mod` 6) as [|[|[|[|[|[|k]]]]]]; try lia; simpl.
  - eapply step_eq; [apply step_lease; rewrite /S0; set_solver|].
    f_equal; try (cbv [S0 S01 S1]; set_solver).
  - eapply step_eq; [apply step_kill_load; simpl; lia|]. by rewrite size_S01.
  - eapply step_eq; [apply (step_release 0); rewrite /S01; set_solver|].
    f_equal; try (cbv [S0 S01 S1]; set_solver).
  - eapply step_eq; [apply step_lease; rewrite /S1; set_solver|].
    f_equal; try (cbv [S0 S01 S1]; set_solver).
  - eapply step_eq; [apply (step_release 1); rewrite /S01; set_solver|].
    f_equal; try (cbv [S0 S01 S1]; set_solver).
  - eapply step_eq; [apply step_kill_load; simpl; lia|]. by rewrite size_S0.
Qed.

Theorem wait_can_starve :
  ∃ exec act, valid exec act ∧ leases_released exec act ∧ killer_fair exec act ∧
    ¬ fin_leases exec act ∧ ∀ n, kpc (exec n) ≠ None.
Proof.
  exists sexec, sact. split; [apply starve_valid|]. split; [|split; [|split]].
  - (* every lease is released within four moves *)
    intros n p Hp.
    have Hm : ∀ d, sact (n + d) = starve_act ((n `mod` 6 + d) `mod` 6).
    { intros d. rewrite /sact. by rewrite Nat.Div0.add_mod_idemp_l. }
    assert (∃ d, d ≤ 4 ∧ starve_act ((n `mod` 6 + d) `mod` 6) = Release p false)
      as (d & _ & Hd).
    { revert Hp. rewrite /sexec.
      have Hb := Nat.mod_upper_bound n 6 ltac:(lia).
      destruct (n `mod` 6) as [|[|[|[|[|[|k]]]]]]; try lia; simpl; cbv [S0 S01 S1];
        intros Hp; set_unfold.
      - subst p. (exists 2; split; [lia|reflexivity]).
      - destruct Hp as [-> | ->]; [(exists 1; split; [lia|reflexivity])|(exists 3; split; [lia|reflexivity])].
      - destruct Hp as [-> | ->]; [(exists 0; split; [lia|reflexivity])|(exists 2; split; [lia|reflexivity])].
      - subst p. (exists 1; split; [lia|reflexivity]).
      - destruct Hp as [-> | ->]; [(exists 4; split; [lia|reflexivity])|(exists 0; split; [lia|reflexivity])].
      - subst p. (exists 3; split; [lia|reflexivity]). }
    exists (n + d). split; [lia|]. left. by rewrite Hm.
  - (* the killer moves every six steps *)
    intros n. exists (n + (5 - n `mod` 6)). split; [lia|]. left. rewrite /sact.
    have Hb := Nat.mod_upper_bound n 6 ltac:(lia).
    rewrite -Nat.Div0.add_mod_idemp_l.
    replace (n `mod` 6 + (5 - n `mod` 6)) with 5 by lia. done.
  - (* a lease is taken in every cycle *)
    intros [N FIN]. apply (FIN (6 * N) 1); [lia| |].
    + rewrite /waiting /sexec Nat.mul_comm Nat.Div0.mod_mul. done.
    + rewrite /sact Nat.mul_comm Nat.Div0.mod_mul. done.
  - intros n. rewrite /sexec.
    destruct (n `mod` 6) as [|[|[|[|[|[|k]]]]]]; done.
Qed.
End starve.
