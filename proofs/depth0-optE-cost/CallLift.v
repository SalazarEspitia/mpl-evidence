(** * Design E (MPLLang/mpl issue 115): the call-labelled lift, and the bound on C for level-1 runs.

    [Complete.v] lifts every sized run of level 1 ([srun]) into the space layer, but with no
    check: the lifted run has no [YCheck], so C counts every chunk added since the last
    collection.  [Calls.v] bounds C by one call's additions (C <= cs + 3 ca) for its call layer
    ([zreach]), into which no level-1 run was lifted.  Here: a level-1 run labelled with calls
    ([lcrun], the named hypothesis H_calls) lifts into the call layer and, with the checks
    inserted, into the space layer ([yreach], no free); so C, in the lifted run, is exactly what
    the current call added after its check, and with caps on those chunks C <= cs + 3 ca.

    ** The hypothesis H_calls, and why the code gives it (runtime/gc at 7ecbbee07)

    Level 1 has no runtime calls and no check: the trigger is not a step of it.  In the C, the
    trigger is evaluated in exactly one place, [HM_ensureHierarchicalHeapAssurances]
    (local-heap.c:35-169), at its start: [HM_HH_desiredCollectionScope] (:93-94), unless the
    call forces a collection (:92).  Before the boot the root heap can be collected
    ([HM_HH_canCollectRootHeap], hierarchical-heap.c:1365-1370: no deque, before the boot, depth
    0), so the trigger's answer is scope 0 ("collect") or depth + 1 ("don't collect",
    hierarchical-heap.c:1380-1387, :1395-1403, :1419-1420), and [if (desiredScope <=
    thread->currentDepth)] (local-heap.c:96) runs the collection at once (:103), before anything
    else in the function.  After it, the function adds at most a grown stack's chunk (:126-138)
    and one allocation chunk (:143-155); then its caller may add what [Calls.v]'s [budget] lists.
    Every chunk added to H before the boot is added inside such a call, after its ensure
    ([Calls.v]'s header and the README's table: the other chunk allocations are after the boot,
    at the start, in the collection's to-space, or dead) [V for 7ecbbee07, by reading].  And every
    collection before the boot is the one an ensure runs (local-heap.c:103 is the only call of
    [HM_HHC_collectLocal] before the boot [V: its callers]).

    So H_calls says of a level-1 run, with ghost labels marking where the runtime's calls open
    and return (the labels are no steps of level 1, and add none):
    - (a) a call opens only when none is open, and opens either with the trigger saying "don't
      collect" in that state ([lc_check], hypothesis [HZ_check]), or with a collection as the
      step ([lc_collect]); a collection happens only there.  A collection labelled as the
      policy's needs the trigger to hold ([HZ_policy], as in [srun]); a forced one needs nothing
      and opens a [GC_collect] call ([KCollect]).  This is "a check that says collect is
      followed by the collection": a check whose trigger holds can't open a call by [lc_check],
      so the run must collect to go on adding chunks;
    - (b) a step that adds a chunk to H ([newc]) happens only in an open call, and its label is
      one of those the call's kind still allows ([budget], the reading of [Calls.v]);
    - (c) every other step (that adds no chunk) may happen anywhere, in a call or between calls;
      a call may stay open for any number of such steps, and returns when the labelling says;
    - (d) the sizing hypotheses of [srun], unchanged ([HZ_fin], [HZ_blocks], [HZ_new],
      [HZ_keep], [HZ_count], [HZ_surv], [HZ_surv_after]).
    Nothing more: no bound on how long a call stays open, on which kind opens, on how many
    quiet steps there are.  [lcrun_srun]: such a run is a run of [srun], so H_calls only adds
    the labels and (a) to (c).  What (b) rests on beyond the reading of the ensure is [Calls.v]'s
    per-kind budget, read in the code, with one entry inferred (the copy's fourth chunk);
    [HM_HH_getRoot] (hierarchical-heap.c:1076), an ensure that [Calls.v] doesn't list, adds no
    chunk after its ensure, so it labels as [KCollect] (grow + extend) [I: whether it runs before
    the boot wasn't checked; its budget is the ensure's alone either way]. *)

From Stdlib Require Import Arith Lia List PeanoNat Permutation.
From D0E Require Import Model Invariant Preserve Theorems Sanity.
From D0C Require Import Cost Space CostSanity Complete IntInf Calls.
Import ListNotations.

(** ** From the call layer to the space layer, when no free is made *)

(** A step of the call layer that makes no IntInf free is a step of the space layer, or none
    (a return).  The free is the only step that sets [zfreed] from false to true. *)
Lemma zstep_ystep P B m rn rd G c0 cL cG cK z z' :
  zstep P B m rn rd G c0 cL cG cK z z' -> (zfreed z' = true -> zfreed z = true) ->
  ystep P B m rn rd G c0 cL cG cK (zy z) (zy z') \/ zy z' = zy z.
Proof.
  destruct 1 as [x l s' f' S U C k o lf fr a Nl Bb St Lk Sz Ks Ga
               | x l s' f' c S U C k lf fr a Nl Bb St Lk Sz Ks Ga Ng Hin
               | x s' f' c S U C k lf fr a Bb St Lk Sz Ks Ga Hin
               | x tr S U C k k0 lf fr a Bb T Np
               | x s' tr f' l' forced S U C k k0 lf fr a Bb St T Pol Le Lk Sz Ks Le' Fk
               | x c c2 l1 l2 S U C lf a Bb F E Hin
               | y k lf fr a]; simpl; intro Nf; try (right; reflexivity); left.
  - exact (YOther P B m rn rd G c0 cL cG cK x l s' f' [] [] S U C Nl Bb St Lk Sz Ks Ga).
  - exact (YOther P B m rn rd G c0 cL cG cK x l s' f' [c] [] S U C Nl Bb St Lk Sz Ks Ga).
  - exact (YOther P B m rn rd G c0 cL cG cK x LGrowStack s' f' [] [c] S U C ltac:(discriminate) Bb St Lk Sz Ks Ga).
  - exact (YCheck P B m rn rd G c0 cL cG cK x tr S U C Bb T Np).
  - exact (YCollect P B m rn rd G c0 cL cG cK x s' tr f' l' forced S U C St T Pol Le Lk Sz Ks Le').
  - specialize (Nf eq_refl). discriminate.
Qed.

(** [Calls.v]'s [calls_C_exact], without its section's premise r >= 1, which its proof doesn't use. *)
Lemma zreach_C_exact P B m rn rd G c0 cL cG cK z :
  zreach P B m rn rd G c0 cL cG cK z -> yC (zy z) = addsum (zadd z).
Proof.
  induction 1 as [z (Yi & _ & EA & _) | z z' R IH St].
  - rewrite EA. destruct Yi as (_ & _ & _ & EC). simpl. exact EC.
  - destruct St; simpl in *; unfold asz in *; simpl in *; lia.
Qed.

Section CallLift.
Variable P : nat.
Hypothesis HP : 0 < P.
Variables (B m rn rd G c0 cL cG cK : nat).
(** The sizing, as in [Complete.v]: [sz s c], the bytes of chunk [c] in state [s]. *)
Variable sz : St -> Cid -> nat.

#[local] Abbreviation xreach := (xreach P B m rn rd G c0 cL cG cK).
#[local] Abbreviation yreach := (yreach P B m rn rd G c0 cL cG cK).
#[local] Abbreviation zreach := (zreach P B m rn rd G c0 cL cG cK).
#[local] Abbreviation zstep := (zstep P B m rn rd G c0 cL cG cK).
#[local] Abbreviation policy := (policy m rn rd).

(** The check at a call's opening says "don't collect": the trigger
    ([HM_HH_desiredCollectionScope], hierarchical-heap.c:1372-1440, before the boot) fails for
    the running thread and size(H) in this state (any list of H's chunks gives the same size,
    [hlink_sum_unique]). *)
Definition HZ_check (s : St) : Prop :=
  forall tr l, thr s (cur s 0) = Some tr -> hlink s l -> ~ policy tr (sumsz (sz s) l).

(** H_calls: a sized run of level 1 before the boot, labelled with calls.  The indices are the
    kind of the current (or last) call, whether it is open, what its kind still allows, and what
    it added after its check (label, chunk, size), as in [Calls.v]'s [Z]. *)
Inductive lcrun : St -> CK -> bool -> list Label -> list Add -> Prop :=
| lc_init s : init P s -> HZ_fin s -> HZ_blocks B sz s -> lcrun s KCollect false (budget KCollect) []
(** (c) a step that adds no chunk, anywhere. *)
| lc_quiet s k o lf a l s' : lcrun s k o lf a -> beforeBoot s -> l <> LCollect -> newc l = false ->
    step P l s s' -> HZ_new B sz s s' -> HZ_keep sz s s' -> HZ_count sz l s s' -> lcrun s' k o lf a
(** (b) a step that adds chunk [c], in an open call whose kind still allows its label. *)
| lc_add s k lf a l c s' : lcrun s k true lf a -> beforeBoot s -> l <> LCollect -> In l lf ->
    step P l s s' -> chk s c <> Some H -> chk s' c = Some H ->
    HZ_new B sz s s' -> HZ_keep sz s s' -> HZ_count sz l s s' ->
    lcrun s' k true (rm1 l lf) ((l, c, sz s' c) :: a)
(** (a) a call of kind [k] opens, no call being open, and its check says "don't collect". *)
| lc_check s k0 lf a k : lcrun s k0 false lf a -> beforeBoot s -> HZ_check s ->
    lcrun s k true (budget k) []
(** (a) a call of kind [k] opens with a collection: the policy's, whose trigger holds, or a
    forced one, in a [GC_collect] call. *)
| lc_collect s k0 lf a s' k (forced : bool) : lcrun s k0 false lf a -> step P LCollect s s' ->
    HZ_fin s' -> HZ_new B sz s s' -> HZ_keep sz s s' -> HZ_surv sz s s' -> HZ_surv_after sz s' ->
    (forced = false -> HZ_policy m rn rd sz s) -> (forced = true -> k = KCollect) ->
    lcrun s' k true (budget k) []
(** The call returns. *)
| lc_return s k lf a : lcrun s k true lf a -> lcrun s k false lf a.

(** H_calls only labels a run of [srun]: the labels are no steps, and the hypotheses on each
    step are [srun]'s. *)
Theorem lcrun_srun s k o lf a : lcrun s k o lf a -> srun P B m rn rd sz s.
Proof.
  induction 1.
  - apply srun_init; assumption.
  - eapply srun_other; eauto.
  - eapply srun_other; eauto.
  - assumption.
  - eapply srun_collect; eauto.
  - assumption.
Qed.

Lemma lcrun_reachable s k o lf a : lcrun s k o lf a -> reachable P s.
Proof. intro L. exact (srun_reachable P B m rn rd sz s (lcrun_srun s k o lf a L)). Qed.

(** The chunk a step adds is the one [chunks_monotone] names. *)
Lemma new_chunk_unique l s s' nl c :
  mono_ok l s s' nl -> chk s c <> Some H -> chk s' c = Some H -> In c nl.
Proof. intros (E & _) N C. apply E in C. destruct C as [C|C]; [exact C|contradiction]. Qed.

Lemma budget_newc k l : In l (budget k) -> newc l = true.
Proof. destruct k; simpl; intros Hin; repeat destruct Hin as [<-|Hin]; try reflexivity; destruct Hin. Qed.

Lemma rm1_incl l0 l ls : In l (rm1 l0 ls) -> In l ls.
Proof.
  induction ls as [|x t IH]; simpl; [tauto|].
  destruct (label_eq_dec l0 x); [intro; right; assumption|]. intros [E|E]; [left; exact E|right; auto].
Qed.

(** What a call still allows is part of its kind's budget. *)
Lemma lcrun_left_budget s k o lf a : lcrun s k o lf a -> forall l, In l lf -> In l (budget k).
Proof.
  induction 1; intros l0 Hin; auto.
  apply IHlcrun. exact (rm1_incl _ _ _ Hin).
Qed.

(** ** The lift *)

(** Every level-1 run labelled with calls is a run of the call layer, and a run of the space
    layer with a check ([YCheck]) wherever a call opened with "don't collect"; with the same
    state and sizes, and the call's kind, openness, budget left and additions as labelled. *)
Theorem lift_calls s k o lf a : lcrun s k o lf a ->
  exists z, zreach z /\ yreach (zy z) /\ zfreed z = false /\
    xs (yx (zy z)) = s /\ csz (yx (zy z)) = sz s /\
    zk z = k /\ zopen z = o /\ zleft z = lf /\ zadd z = a.
Proof.
  (* One step: from [z] to [z'], built by [zstep], with no free. *)
  assert (Two : forall z z', zreach z -> yreach (zy z) -> zfreed z = false -> zstep z z' -> zfreed z' = false ->
            zreach z' /\ yreach (zy z')).
  { intros z z' R Y Fz St Fz'. split; [exact (zr_step _ _ _ _ _ _ _ _ _ _ _ _ R St)|].
    destruct (zstep_ystep _ _ _ _ _ _ _ _ _ _ _ _ St) as [Ys|E].
    - intro X. rewrite Fz' in X. discriminate.
    - exact (yr_step _ _ _ _ _ _ _ _ _ _ _ _ Y Ys).
    - rewrite E. exact Y. }
  induction 1 as [s I Fn Bl
                 | s k o lf a l s' Lc IH Bb Nl Nc St Nw Kp Ct
                 | s k lf a l c s' Lc IH Bb Nl Hin St Cn0 Cs Nw Kp Ct
                 | s k0 lf a k Lc IH Bb Ck
                 | s k0 lf a s' k forced Lc IH St Fn Nw Kp Sv Sa Pl Fk
                 | s k lf a Lc IH].
  - (* the start *)
    destruct Fn as (l & Lk).
    exists (mkZ (mkY (mkX s (sz s) l 0 0 0 0 0) (sumsz (sz s) l) 0 0) KCollect false (budget KCollect) false []).
    assert (Yi : yinit P B (mkY (mkX s (sz s) l 0 0 0 0 0) (sumsz (sz s) l) 0 0)).
    { split; [|repeat split]. split; [exact I|]. split; [exact Lk|]. split; [|repeat split].
      intros c Hc. apply Bl. apply (proj2 Lk). exact Hc. }
    split; [apply zr_init; split; [exact Yi|repeat split]|].
    split; [apply yr_init; exact Yi|]. repeat split.
  - (* a quiet step *)
    destruct IH as ([[x Sy Uy Cy] k' o' lf' fr' a'] & R & Y & Fr & Exs & Ez & Ek & Eo & El & Ea).
    simpl in Fr, Exs, Ez, Ek, Eo, El, Ea. subst s fr' k' o' lf' a'.
    pose proof (yreach_xreach _ _ _ _ _ _ _ _ _ _ _ Y) as XR. simpl in XR.
    pose proof (xreach_reachable _ _ _ _ _ _ _ _ _ _ x XR) as R1.
    destruct (chunks_monotone P HP l (xs x) s' R1 Bb St Nl) as (nl & E & F & Len & Cn).
    rewrite Nc in Len. destruct nl; [|simpl in Len; lia].
    destruct (xreach_account _ _ _ _ _ _ _ _ _ _ x XR) as [Lk Sz]. rewrite Ez in Sz.
    assert (Lk' : hlink s' ([] ++ [] ++ hc x)).
    { apply (hlink_extend (xs x) s' [] (hc x) Lk E F). constructor. }
    pose proof (sizes_next B sz _ _ _ _ Lk Sz Nw Kp Lk') as Sz'.
    pose proof (keep_next sz _ _ _ _ Lk Lk' Kp) as Kp'. rewrite <- Ez in Kp'.
    assert (Ga : gAlloc s' = gAlloc (xs x) + sumsz (sz s') []).
    { simpl. destruct (counts l) eqn:Cs; [|rewrite (Cn eq_refl); lia].
      rewrite (proj2 Ct); [lia|]. destruct l; simpl in Nc, Cs; try discriminate; first [left; reflexivity | right; reflexivity]. }
    pose proof (ZQuiet P B m rn rd G c0 cL cG cK x l s' (sz s') Sy Uy Cy k o lf false a Nl Bb St Lk' Sz' Kp' Ga) as Zs.
    eexists. destruct (Two _ _ R Y eq_refl Zs eq_refl) as [R' Y']. split; [exact R'|]. split; [exact Y'|].
    repeat split.
  - (* a chunk added in an open call *)
    destruct IH as ([[x Sy Uy Cy] k' o' lf' fr' a'] & R & Y & Fr & Exs & Ez & Ek & Eo & El & Ea).
    simpl in Fr, Exs, Ez, Ek, Eo, El, Ea. subst s fr' k' o' lf' a'.
    pose proof (yreach_xreach _ _ _ _ _ _ _ _ _ _ _ Y) as XR. simpl in XR.
    pose proof (xreach_reachable _ _ _ _ _ _ _ _ _ _ x XR) as R1.
    destruct (chunks_monotone P HP l (xs x) s' R1 Bb St Nl) as (nl & E & F & Len & Cn).
    pose proof (new_chunk_unique l (xs x) s' nl c (conj E (conj F (conj Len Cn))) Cn0 Cs) as Inc.
    pose proof (budget_newc k l (lcrun_left_budget _ _ _ _ _ Lc l Hin)) as Nc. rewrite Nc in Len.
    destruct nl as [|d [|d' t]]; simpl in Len; try lia. destruct Inc as [->|[]].
    destruct (xreach_account _ _ _ _ _ _ _ _ _ _ x XR) as [Lk Sz]. rewrite Ez in Sz.
    destruct (label_eq_dec l LGrowStack) as [->|Ng].
    + (* a grown stack's chunk, not counted *)
      assert (Lk' : hlink s' ([] ++ [c] ++ hc x)).
      { apply (hlink_extend (xs x) s' [c] (hc x) Lk E F). apply len1_nodup. simpl. lia. }
      pose proof (sizes_next B sz _ _ _ _ Lk Sz Nw Kp Lk') as Sz'.
      pose proof (keep_next sz _ _ _ _ Lk Lk' Kp) as Kp'. rewrite <- Ez in Kp'.
      assert (Ga : gAlloc s' = gAlloc (xs x) + sumsz (sz s') []) by (simpl; rewrite (Cn eq_refl); lia).
      pose proof (ZAddStack P B m rn rd G c0 cL cG cK x s' (sz s') c Sy Uy Cy k lf false a Bb St Lk' Sz' Kp' Ga Hin) as Zs.
      eexists. destruct (Two _ _ R Y eq_refl Zs eq_refl) as [R' Y']. split; [exact R'|]. split; [exact Y'|].
      repeat split.
    + (* a counted chunk *)
      assert (Cd : counted l = true).
      { pose proof (lcrun_left_budget _ _ _ _ _ Lc l Hin) as Hb.
        destruct k; simpl in Hb; repeat destruct Hb as [<-|Hb]; try reflexivity; try contradiction; destruct Hb. }
      assert (Lk' : hlink s' ([c] ++ [] ++ hc x)).
      { apply (hlink_extend (xs x) s' [c] (hc x) Lk E F). apply len1_nodup. simpl. lia. }
      pose proof (sizes_next B sz _ _ _ _ Lk Sz Nw Kp Lk') as Sz'.
      pose proof (keep_next sz _ _ _ _ Lk Lk' Kp) as Kp'. rewrite <- Ez in Kp'.
      assert (Ga : gAlloc s' = gAlloc (xs x) + sumsz (sz s') [c]).
      { simpl. rewrite (proj1 Ct Cd c Cn0 Cs). lia. }
      pose proof (ZAddCounted P B m rn rd G c0 cL cG cK x l s' (sz s') c Sy Uy Cy k lf false a Nl Bb St Lk' Sz' Kp' Ga Ng Hin) as Zs.
      eexists. destruct (Two _ _ R Y eq_refl Zs eq_refl) as [R' Y']. split; [exact R'|]. split; [exact Y'|].
      repeat split.
  - (* a call opens with a check that says "don't collect" *)
    destruct IH as ([[x Sy Uy Cy] k' o' lf' fr' a'] & R & Y & Fr & Exs & Ez & Ek & Eo & El & Ea).
    simpl in Fr, Exs, Ez, Ek, Eo, El, Ea. subst s fr' k' o' lf' a'.
    pose proof (yreach_xreach _ _ _ _ _ _ _ _ _ _ _ Y) as XR. simpl in XR.
    pose proof (xreach_reachable _ _ _ _ _ _ _ _ _ _ x XR) as R1.
    destruct (i_holder _ _ (S1_invariant P HP _ R1 Bb)) as (tr & _ & T & _).
    destruct (xreach_account _ _ _ _ _ _ _ _ _ _ x XR) as [Lk _].
    assert (Np : ~ policy tr (hsz x)) by (unfold hsz; rewrite Ez; exact (Ck tr (hc x) T Lk)).
    pose proof (ZOpenCheck P B m rn rd G c0 cL cG cK x tr Sy Uy Cy k k0 lf false a Bb T Np) as Zs.
    eexists. destruct (Two _ _ R Y eq_refl Zs eq_refl) as [R' Y']. split; [exact R'|]. split; [exact Y'|].
    repeat split. exact Ez.
  - (* a call opens with a collection *)
    destruct IH as ([[x Sy Uy Cy] k' o' lf' fr' a'] & R & Y & Fr & Exs & Ez & Ek & Eo & El & Ea).
    simpl in Fr, Exs, Ez, Ek, Eo, El, Ea. subst s fr' k' o' lf' a'. destruct Fn as (l' & Lk').
    pose proof (yreach_xreach _ _ _ _ _ _ _ _ _ _ _ Y) as XR. simpl in XR.
    pose proof (xreach_reachable _ _ _ _ _ _ _ _ _ _ x XR) as R1.
    pose proof (S4_collect_only_before_boot P HP _ _ R1 St) as Bb.
    destruct (xreach_account _ _ _ _ _ _ _ _ _ _ x XR) as [Lk Sz]. rewrite Ez in Sz.
    destruct (holder_exists P HP B m rn rd G c0 cL cG cK x s' XR St) as (tr & T).
    assert (Zs : zstep (mkZ (mkY x Sy Uy Cy) k0 false lf false a)
                   (mkZ (mkY (mkX s' (sz s') l' (xA x)
                        (if forced then xW x else xW x + ccost G c0 cL cG cK (gSurv s') (kc x))
                        (if forced then xWf x + ccost G c0 cL cG cK (gSurv s') (kc x) else xWf x)
                        (if forced then xN x else Nat.succ (xN x)) (xM x)) (sumsz (sz s') l') 0 0)
                        k true (budget k) false [])).
    { apply (ZOpenCollect P B m rn rd G c0 cL cG cK x s' tr (sz s') l' forced Sy Uy Cy k k0 lf false a Bb St T).
      + intro Fz. unfold hsz. rewrite Ez. exact (Pl Fz tr (hc x) T Lk).
      + unfold hsz. rewrite Ez. exact (Sv _ Lk).
      + exact Lk'.
      + exact (sizes_next B sz _ _ _ _ Lk Sz Nw Kp Lk').
      + rewrite Ez. exact (keep_next sz _ _ _ _ Lk Lk' Kp).
      + exact (Sa _ Lk').
      + exact Fk. }
    eexists. destruct (Two _ _ R Y eq_refl Zs eq_refl) as [R' Y']. split; [exact R'|]. split; [exact Y'|].
    repeat split.
  - (* the call returns *)
    destruct IH as ([y k' o' lf' fr' a'] & R & Y & Fr & Exs & Ez & Ek & Eo & El & Ea).
    simpl in Fr, Exs, Ez, Ek, Eo, El, Ea. subst fr' k' o' lf' a'.
    pose proof (ZReturn P B m rn rd G c0 cL cG cK y k lf false a) as Zs.
    eexists. destruct (Two _ _ R Y eq_refl Zs eq_refl) as [R' Y']. split; [exact R'|]. split; [exact Y'|].
    repeat split; assumption.
Qed.

(** ** The bounds for level-1 runs *)

(** In the space layer with the checks: C is exactly what the current (or last) call added after
    its check, and that fits its kind's budget. *)
Corollary lift_calls_C s k o lf a : lcrun s k o lf a ->
  exists y, yreach y /\ xs (yx y) = s /\ csz (yx y) = sz s /\ yC y = addsum a /\
    Permutation (map alab a ++ lf) (budget k).
Proof.
  intro Lc. destruct (lift_calls s k o lf a Lc) as (z & R & Y & _ & E1 & E2 & Ek & _ & El & Ea).
  exists (zy z). split; [exact Y|]. split; [exact E1|]. split; [exact E2|]. split.
  - rewrite <- Ea. exact (zreach_C_exact P B m rn rd G c0 cL cG cK z R).
  - rewrite <- Ea, <- El, <- Ek. exact (calls_budget P B m rn rd G c0 cL cG cK z R).
Qed.

(** S8's space bound for every level-1 run labelled with calls, with C what the current call
    added after its check: size(H) <= (1 + r) S + (4/3) U + m + (that call's additions). *)
Theorem lift_calls_space (Hr : rd <= rn) s k o lf a : lcrun s k o lf a ->
  exists y, yreach y /\ xs (yx y) = s /\ csz (yx y) = sz s /\ yC y = addsum a /\
    3 * rd * hsz (yx y) <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * addsum a.
Proof.
  intro Lc. destruct (lift_calls_C s k o lf a Lc) as (y & Y & E1 & E2 & Ec & _).
  exists y. split; [exact Y|]. split; [exact E1|]. split; [exact E2|]. split; [exact Ec|].
  rewrite <- Ec. exact (S8_space P HP B m rn rd G c0 cL cG cK Hr y Y).
Qed.

(** With caps on the chunks the current call added (a grown stack's at most [cs] bytes, a
    counted one at most [ca]): C <= cs + 3 ca, and
    size(H) <= (1 + r) S + (4/3) U + m + cs + 3 ca. *)
Corollary lift_calls_space_caps (Hr : rd <= rn) cs ca s k o lf a : lcrun s k o lf a ->
  (forall e, In e a -> asz e <= ucap cs ca (alab e)) ->
  exists y, yreach y /\ xs (yx y) = s /\ csz (yx y) = sz s /\ yC y <= cs + 3 * ca /\
    3 * rd * hsz (yx y) <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * (cs + 3 * ca).
Proof.
  intros Lc Hc. destruct (lift_calls s k o lf a Lc) as (z & R & Y & _ & E1 & E2 & _ & _ & _ & Ea).
  subst a. pose proof (calls_C_bound_uniform P HP B m rn rd G c0 cL cG cK Hr cs ca z R Hc) as Cb.
  exists (zy z). split; [exact Y|]. split; [exact E1|]. split; [exact E2|]. split; [exact Cb|].
  pose proof (S8_space P HP B m rn rd G c0 cL cG cK Hr _ Y).
  assert (3 * rd * yC (zy z) <= 3 * rd * (cs + 3 * ca)) by (apply Nat.mul_le_mono_l; exact Cb). lia.
Qed.

(** The labelled chunks are still in H, at the size they were labelled with: so the caps can be
    read off the current state (the chunks the current call added, as they are now). *)
Theorem lcrun_adds_in_H s k o lf a : lcrun s k o lf a ->
  forall e, In e a -> chk s (achk e) = Some H /\ asz e = sz s (achk e).
Proof.
  induction 1 as [s I Fn Bl
                 | s k o lf a l s' Lc IH Bb Nl Nc St Nw Kp Ct
                 | s k lf a l c s' Lc IH Bb Nl Hin St Cn Cs Nw Kp Ct
                 | s k0 lf a k Lc IH Bb Ck
                 | s k0 lf a s' k forced Lc IH St Fn Nw Kp Sv Sa Pl Fk
                 | s k lf a Lc IH]; intros e Hin'; try (destruct Hin'; fail); auto.
  - pose proof (lcrun_reachable _ _ _ _ _ Lc) as R1.
    destruct (IH e Hin') as [Ch Ez].
    pose proof (chunks_monotone_keep P HP l s s' (achk e) R1 Bb St Nl Ch) as Ch'.
    split; [exact Ch'|]. rewrite (Kp _ Ch Ch'). exact Ez.
  - pose proof (lcrun_reachable _ _ _ _ _ Lc) as R1.
    destruct Hin' as [<-|Hin'].
    + unfold achk, asz. simpl. split; [exact Cs|reflexivity].
    + destruct (IH e Hin') as [Ch Ez].
      pose proof (chunks_monotone_keep P HP l s s' (achk e) R1 Bb St Nl Ch) as Ch'.
      split; [exact Ch'|]. rewrite (Kp _ Ch Ch'). exact Ez.
Qed.

(** The caps stated on the state: if every chunk the current call added is, now, within its cap,
    the bound of [lift_calls_space_caps] holds. *)
Corollary lift_calls_space_caps_now (Hr : rd <= rn) cs ca s k o lf a : lcrun s k o lf a ->
  (forall e, In e a -> sz s (achk e) <= ucap cs ca (alab e)) ->
  exists y, yreach y /\ xs (yx y) = s /\ csz (yx y) = sz s /\ yC y <= cs + 3 * ca /\
    3 * rd * hsz (yx y) <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * (cs + 3 * ca).
Proof.
  intros Lc Hc. apply (lift_calls_space_caps Hr cs ca s k o lf a Lc).
  intros e He. rewrite (proj2 (lcrun_adds_in_H s k o lf a Lc e He)). exact (Hc e He).
Qed.

End CallLift.

(** ** H_calls isn't contradictory: a labelled run with a check

    One processor, m >= 1, chunk 2 of [m + B] bytes and every other chunk a block.  At the start
    a [GC_collect] call opens with a check that says "don't collect" (the counter is 0, below
    m / 4); its [HM_HH_extend] adds chunk 2, counted; the call returns.  Lifted, C is [m + B],
    the one chunk the call added, and the space bound holds with it. *)
Section CallLiftRun.
Variables (B m rn rd G c0 cL cG cK : nat).
Hypothesis Hm : 1 <= m.

Definition szr : St -> Cid -> nat := fun _ => f1 B m.

Lemma lcrun_s1 : lcrun 1 B m rn rd szr (s1 B m) KCollect true (rm1 LExtend (budget KCollect)) [(LExtend, 2, m + B)].
Proof.
  assert (Ch1 : forall c, chk (s1 B m) c = Some H <-> In c [2; 0; 1]) by (intro c; symmetry; apply (proj2 (hlink_s1 B m))).
  assert (Ch0 : forall c, chk s0 c = Some H <-> In c [0; 1]) by (intro c; symmetry; apply (proj2 hlink_s0)).
  change (m + B) with (szr (s1 B m) 2).
  apply (lc_add 1 B m rn rd szr s0 KCollect (budget KCollect) [] LExtend 2 (s1 B m)).
  - apply (lc_check 1 B m rn rd szr s0 KCollect (budget KCollect) [] KCollect).
    + apply lc_init.
      * exact (init_state_init 1 ltac:(lia)).
      * exists [0; 1]. exact hlink_s0.
      * intros c _. unfold szr, f1. destruct (Nat.eqb c 2); lia.
    + split; reflexivity.
    + intros tr l T _ (_ & X & _). change (cur s0 0) with 0 in T. simpl in T. injection T as <-.
      simpl in X. lia.
  - split; reflexivity.
  - discriminate.
  - simpl. right. left. reflexivity.
  - apply (SExtend 1 s0 0 2 (nA B m) 1 tr0 H 0); try reflexivity; lia.
  - intro X. apply Ch0 in X. simpl in X. lia.
  - apply Ch1. simpl. left. reflexivity.
  - intros c _ _. unfold szr, f1. destruct (Nat.eqb c 2); lia.
  - intros c _ _. reflexivity.
  - split.
    + intros _ c N C. apply Ch1 in C. destruct C as [<-|C]; [reflexivity|].
      exfalso. apply N. apply Ch0. exact C.
    + intros [X|X]; discriminate.
Qed.

Theorem calls_lift_run (Hr : rd <= rn) :
  lcrun 1 B m rn rd szr (s1 B m) KCollect false (rm1 LExtend (budget KCollect)) [(LExtend, 2, m + B)] /\
  exists y, yreach 1 B m rn rd G c0 cL cG cK y /\ xs (yx y) = s1 B m /\ yC y = m + B /\
    3 * rd * hsz (yx y) <= 3 * (rd + rn) * yS y + 4 * rd * yU y + 3 * rd * m + 3 * rd * (m + B).
Proof.
  assert (L : lcrun 1 B m rn rd szr (s1 B m) KCollect false (rm1 LExtend (budget KCollect)) [(LExtend, 2, m + B)])
    by (apply lc_return; exact lcrun_s1).
  split; [exact L|].
  destruct (lift_calls_space 1 ltac:(lia) B m rn rd G c0 cL cG cK szr Hr _ _ _ _ _ L) as (y & Y & E1 & _ & Ec & Sp).
  assert (Ea : addsum [(LExtend, 2, m + B)] = m + B) by (unfold asz; simpl; lia). rewrite Ea in Ec, Sp.
  exists y. split; [exact Y|]. split; [exact E1|].
  split; [exact Ec|exact Sp].
Qed.

End CallLiftRun.
