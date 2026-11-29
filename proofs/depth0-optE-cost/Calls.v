(** * Design E (MPLLang/mpl issue 115): the call structure, and a bound on C.

    [Space.v] bounds size(H) with C, the chunk bytes added since the last check that said "don't
    collect".  Here the runtime calls are steps, on top of the space layer with the IntInf free
    ([IntInf.v]), so that a check provably precedes every chunk added outside a collection, and C
    is what one call added after its check.

    Before the boot every runtime call that can add a chunk to H calls
    [HM_ensureHierarchicalHeapAssurances] once (runtime/gc/local-heap.c:35-169 at 7ecbbee07), and
    that call starts with the check: [HM_HH_desiredCollectionScope] (:91-94), or, when forced,
    a collection (before the boot the root heap can always be collected, :91-92).  Either the
    check says "don't collect" or the collection runs (:96-103); both reset C.  After it, the
    function adds at most a grown stack's chunk (:126-138, growStackCurrent,
    garbage-collection.c:85, not counted) and one allocation chunk (:143-155, HM_HH_extend,
    counted at hierarchical-heap.c:664).  Then its caller may add more (the call kinds [CK]):
    - [GC_collect] (garbage-collection.c:190), [GC_switchToThread] (switch-thread.c:217):
      nothing more;
    - a small sequence (sequence-allocate.c:58): one more chunk, :69;
    - a large sequence (:94): its own chunk, :100;
    - [GC_copyThread] before the boot (new-object.c:104, newThreadInCurrentHeap): the new
      thread's stack chunk (:117, newStackInOwnChunk :296, counted :124-125), and, if the thread
      object crosses its block, one more (newObject, :33-44) [I: the reading doesn't show that this
      case is reached; it is allowed];
    - [GC_copyCurrentThread] (newThread): a chunk at newObject's block crossing (:40);
    - an IntInf primitive after its [GC_collect]: the epilogue's fresh chunk (int-inf.c:210 or
      :232) and the free of the oversized chunk the same call opened (:219-225).  The primitive
      makes no runtime call between the two (int-inf.c:160-161), and a chunk larger than a block
      is left to the mutator only there (enter_leave.c:31-51), so the epilogue adds only after
      such a [GC_collect] [I].
    Nothing else adds a chunk to H before the boot [V: every HM_HH_extend and chunk allocation
    into a heap's list at 7ecbbee07: the others are after the boot (joins, CC, the lazy heap,
    HM_HH_forceLeftHeap/forceNewChunk, used by the scheduler only), at the start (init-world.c),
    inside the collection (its to-space, hierarchical-heap-collection.c:903), or dead
    (copyStackOfThread)].

    So C, at any point, is at most one grown stack chunk and three counted chunks.  This
    corrects the earlier reading ("a stack chunk and an allocation chunk, or a large sequence's
    own chunk"): a large sequence's call can add all three, a small sequence two allocation
    chunks, a copy the new stack's chunk on top of the allocation chunk, and an IntInf primitive
    one chunk after the oversized one. *)

From Stdlib Require Import Arith Lia List PeanoNat Permutation.
From D0E Require Import Model Invariant Preserve Theorems Sanity.
From D0C Require Import Cost Space CostSanity Complete IntInf.
Import ListNotations.

Inductive CK := KCollect | KSwitch | KSeqSmall | KSeqLarge | KCopy | KCopyCurrent | KIntInf.

(** The chunk additions each kind of call may make after its check. *)
Definition budget (k : CK) : list Label :=
  match k with
  | KCollect | KSwitch => [LGrowStack; LExtend]
  | KSeqSmall => [LGrowStack; LExtend; LExtend]
  | KSeqLarge => [LGrowStack; LExtend; LAllocLarge]
  | KCopy => [LGrowStack; LExtend; LCopyEnd; LExtend]
  | KCopyCurrent => [LGrowStack; LExtend; LExtend]
  | KIntInf => [LGrowStack; LExtend; LExtend]
  end.

Definition label_eq_dec (a b : Label) : {a = b} + {a <> b}.
Proof. decide equality. Defined.

Fixpoint rm1 (l : Label) (ls : list Label) : list Label :=
  match ls with [] => [] | x :: t => if label_eq_dec l x then t else x :: rm1 l t end.

Lemma rm1_perm l ls : In l ls -> Permutation ls (l :: rm1 l ls).
Proof.
  induction ls as [|x t IH]; simpl; [intros []|]. intros Hin.
  destruct (label_eq_dec l x) as [->|N]; [apply Permutation_refl|].
  destruct Hin as [<-|Hin]; [congruence|].
  apply (perm_trans (perm_skip x (IH Hin))). apply perm_swap.
Qed.

(** A call's additions: label, chunk, size. *)
Definition Add := (Label * Cid * nat)%type.
Definition alab (e : Add) : Label := fst (fst e).
Definition achk (e : Add) : Cid := snd (fst e).
Definition asz (e : Add) : nat := snd e.

Fixpoint addsum (a : list Add) : nat := match a with [] => 0 | e :: t => asz e + addsum t end.
(** The counted ones (all but a grown stack). *)
Fixpoint csum (a : list Add) : nat :=
  match a with [] => 0 | e :: t => (if label_eq_dec (alab e) LGrowStack then 0 else asz e) + csum t end.

Lemma csum_in a l c n : In (l, c, n) a -> l <> LGrowStack -> n <= csum a.
Proof.
  induction a as [|e a IH]; simpl; [intros []|]. intros [->|Hin] N.
  - unfold alab, asz. simpl. destruct (label_eq_dec l LGrowStack); [contradiction|lia].
  - specialize (IH Hin N). lia.
Qed.

Fixpoint capsum (cap : Label -> nat) (ls : list Label) : nat :=
  match ls with [] => 0 | l :: t => cap l + capsum cap t end.

Lemma capsum_app cap a b : capsum cap (a ++ b) = capsum cap a + capsum cap b.
Proof. induction a; simpl; lia. Qed.

Lemma capsum_perm cap a b : Permutation a b -> capsum cap a = capsum cap b.
Proof. induction 1; simpl; lia. Qed.

Lemma addsum_le_caps cap a : (forall e, In e a -> asz e <= cap (alab e)) -> addsum a <= capsum cap (map alab a).
Proof.
  induction a as [|e a IH]; simpl; intro Hc; [lia|].
  pose proof (Hc e (or_introl eq_refl)). assert (addsum a <= capsum cap (map alab a)) by (apply IH; auto). lia.
Qed.

(** A cap for a grown stack's chunk and one for any counted chunk. *)
Definition is_grow (l : Label) : bool := match l with LGrowStack => true | _ => false end.
Definition ucap (cs ca : nat) (l : Label) : nat := if is_grow l then cs else ca.

Lemma budget_ucap k cs ca : capsum (ucap cs ca) (budget k) <= cs + 3 * ca.
Proof. destruct k; unfold ucap; simpl; lia. Qed.

Lemma budget_len k : length (budget k) <= 4.
Proof. destruct k; simpl; lia. Qed.

(** The state: the space layer's, the kind of the current (or last) call, whether it is open
    (its check made, not returned yet), what its kind still allows, whether its IntInf free was
    made, and what it added after its check. *)
Record Z := mkZ { zy : Y; zk : CK; zopen : bool; zleft : list Label; zfreed : bool; zadd : list Add }.

Section Calls.
Variable P : nat.
Hypothesis HP : 0 < P.
Variables (B m rn rd G c0 cL cG cK : nat).
Hypothesis Hr : rd <= rn.

#[local] Abbreviation policy := (policy m rn rd).
#[local] Abbreviation sizes_ok := (sizes_ok B).
#[local] Abbreviation ccost := (ccost G c0 cL cG cK).
#[local] Abbreviation iystep := (iystep P B m rn rd G c0 cL cG cK).
#[local] Abbreviation iyreach := (iyreach P B m rn rd G c0 cL cG cK).

Inductive zstep : Z -> Z -> Prop :=
(** A step that adds no chunk, inside a call or between calls. *)
| ZQuiet x l s' f' S U C k o lf fr a :
    l <> LCollect -> beforeBoot (xs x) -> step P l (xs x) s' ->
    hlink s' ([] ++ [] ++ hc x) -> sizes_ok f' ([] ++ [] ++ hc x) ->
    keep_sizes (csz x) f' (hc x) ([] ++ [] ++ hc x) ->
    gAlloc s' = gAlloc (xs x) + sumsz f' [] ->
    zstep (mkZ (mkY x S U C) k o lf fr a)
          (mkZ (mkY (mkX s' f' ([] ++ [] ++ hc x) (xA x + (gAlloc s' - gAlloc (xs x))) (xW x) (xWf x)
                         (xN x) (Nat.succ (xM x)))
                    S (U + sumsz f' []) (C + sumsz f' ([] ++ []))) k o lf fr a)
(** A counted chunk, in an open call whose kind allows it. *)
| ZAddCounted x l s' f' c S U C k lf fr a :
    l <> LCollect -> beforeBoot (xs x) -> step P l (xs x) s' ->
    hlink s' ([c] ++ [] ++ hc x) -> sizes_ok f' ([c] ++ [] ++ hc x) ->
    keep_sizes (csz x) f' (hc x) ([c] ++ [] ++ hc x) ->
    gAlloc s' = gAlloc (xs x) + sumsz f' [c] ->
    l <> LGrowStack -> In l lf ->
    zstep (mkZ (mkY x S U C) k true lf fr a)
          (mkZ (mkY (mkX s' f' ([c] ++ [] ++ hc x) (xA x + (gAlloc s' - gAlloc (xs x))) (xW x) (xWf x)
                         (xN x) (Nat.succ (xM x)))
                    S (U + sumsz f' []) (C + sumsz f' ([c] ++ []))) k true (rm1 l lf) fr ((l, c, f' c) :: a))
(** A grown stack's chunk (not counted), in an open call. *)
| ZAddStack x s' f' c S U C k lf fr a :
    beforeBoot (xs x) -> step P LGrowStack (xs x) s' ->
    hlink s' ([] ++ [c] ++ hc x) -> sizes_ok f' ([] ++ [c] ++ hc x) ->
    keep_sizes (csz x) f' (hc x) ([] ++ [c] ++ hc x) ->
    gAlloc s' = gAlloc (xs x) + sumsz f' [] ->
    In LGrowStack lf ->
    zstep (mkZ (mkY x S U C) k true lf fr a)
          (mkZ (mkY (mkX s' f' ([] ++ [c] ++ hc x) (xA x + (gAlloc s' - gAlloc (xs x))) (xW x) (xWf x)
                         (xN x) (Nat.succ (xM x)))
                    S (U + sumsz f' [c]) (C + sumsz f' ([] ++ [c])))
               k true (rm1 LGrowStack lf) fr ((LGrowStack, c, f' c) :: a))
(** A call of kind [k] starts: its check says "don't collect". *)
| ZOpenCheck x tr S U C k k0 lf fr a :
    beforeBoot (xs x) -> thr (xs x) (cur (xs x) 0) = Some tr -> ~ policy tr (hsz x) ->
    zstep (mkZ (mkY x S U C) k0 false lf fr a) (mkZ (mkY x S U 0) k true (budget k) false [])
(** A call of kind [k] starts with a collection: the policy's, or forced (GC_collect with
    force, MLton.GC.collect). *)
| ZOpenCollect x s' tr f' l' (forced : bool) S U C k k0 lf fr a :
    beforeBoot (xs x) -> step P LCollect (xs x) s' -> thr (xs x) (cur (xs x) 0) = Some tr ->
    (forced = false -> policy tr (hsz x)) -> gSurv s' <= hsz x ->
    hlink s' l' -> sizes_ok f' l' -> keep_sizes (csz x) f' (hc x) l' -> gSurv s' <= sumsz f' l' ->
    (forced = true -> k = KCollect) ->
    zstep (mkZ (mkY x S U C) k0 false lf fr a)
          (mkZ (mkY (mkX s' f' l' (xA x)
                         (if forced then xW x else xW x + ccost (gSurv s') (kc x))
                         (if forced then xWf x + ccost (gSurv s') (kc x) else xWf x)
                         (if forced then xN x else Nat.succ (xN x)) (xM x))
                    (sumsz f' l') 0 0) k true (budget k) false [])
(** The IntInf free, once per IntInf call, of a chunk this call counted. *)
| ZFree x c c2 l1 l2 S U C lf a :
    beforeBoot (xs x) -> free_ok (xs x) c c2 -> hc x = l1 ++ c :: l2 ->
    In (LExtend, c, csz x c) a ->
    zstep (mkZ (mkY x S U C) KIntInf true lf false a)
          (mkZ (mkY (mkX (ifree (xs x) c c2 (fdec x c)) (csz x) (l1 ++ l2) (xA x - fdec x c)
                         (xW x) (xWf x) (xN x) (Nat.succ (xM x))) S U C) KIntInf true lf true a)
(** The call returns. *)
| ZReturn y k lf fr a : zstep (mkZ y k true lf fr a) (mkZ y k false lf fr a).

Definition zinit (z : Z) : Prop :=
  yinit P B (zy z) /\ zopen z = false /\ zadd z = [] /\ zleft z = budget (zk z).

Inductive zreach : Z -> Prop :=
| zr_init z : zinit z -> zreach z
| zr_step z z' : zreach z -> zstep z z' -> zreach z'.

(** Every step of this layer is a step of the space layer with the free, or none. *)
Lemma zstep_iystep z z' : zstep z z' -> iystep (zy z) (zy z') \/ zy z' = zy z.
Proof.
  destruct 1 as [x l s' f' S U C k o lf fr a Nl Bb St Lk Sz Ks Ga
               | x l s' f' c S U C k lf fr a Nl Bb St Lk Sz Ks Ga Ng Hin
               | x s' f' c S U C k lf fr a Bb St Lk Sz Ks Ga Hin
               | x tr S U C k k0 lf fr a Bb T Np
               | x s' tr f' l' forced S U C k k0 lf fr a Bb St T Pol Le Lk Sz Ks Le' Fk
               | x c c2 l1 l2 S U C lf a Bb F E Hin
               | y k lf fr a];
    simpl; try (right; reflexivity); left.
  - exact (IYOther P B m rn rd G c0 cL cG cK x l s' f' [] [] S U C Nl Bb St Lk Sz Ks Ga).
  - exact (IYOther P B m rn rd G c0 cL cG cK x l s' f' [c] [] S U C Nl Bb St Lk Sz Ks Ga).
  - exact (IYOther P B m rn rd G c0 cL cG cK x LGrowStack s' f' [] [c] S U C ltac:(discriminate) Bb St Lk Sz Ks Ga).
  - exact (IYCheck P B m rn rd G c0 cL cG cK x tr S U C Bb T Np).
  - exact (IYCollect P B m rn rd G c0 cL cG cK x s' tr f' l' forced S U C Bb St T Pol Le Lk Sz Ks Le').
  - exact (IYFree P B m rn rd G c0 cL cG cK x c c2 l1 l2 S U C Bb F E).
Qed.

Theorem zreach_iyreach z : zreach z -> iyreach (zy z).
Proof.
  induction 1 as [z I | z z' R IH St]; [apply iyr_init; exact (proj1 I)|].
  destruct (zstep_iystep z z' St) as [Y1|E]; [exact (iyr_step _ _ _ _ _ _ _ _ _ _ _ _ IH Y1)|rewrite E; exact IH].
Qed.

Lemma zreach_account z : zreach z -> hlink (xs (yx (zy z))) (hc (yx (zy z))).
Proof.
  intro R. pose proof (zreach_iyreach z R) as Y1.
  eapply iyreach_ixreach in Y1; try exact HP. eapply ixreach_account in Y1; try exact HP.
  exact (proj1 Y1).
Qed.

(** ** C is what the current (or last) call added after its check *)

Theorem calls_C_exact z : zreach z -> yC (zy z) = addsum (zadd z).
Proof.
  induction 1 as [z (Yi & _ & EA & _) | z z' R IH St].
  - rewrite EA. destruct Yi as (_ & _ & _ & EC). simpl. exact EC.
  - destruct St; simpl in *; unfold asz in *; simpl in *; lia.
Qed.

(** What it added fits its kind's budget. *)
Theorem calls_budget z : zreach z -> Permutation (map alab (zadd z) ++ zleft z) (budget (zk z)).
Proof.
  induction 1 as [z (_ & _ & EA & EL) | z z' R IH St].
  - rewrite EA, EL. apply Permutation_refl.
  - destruct St as [x l s' f' S U C k o lf fr a Nl Bb St Lk Sz Ks Ga
                   | x l s' f' c S U C k lf fr a Nl Bb St Lk Sz Ks Ga Ng Hin
                   | x s' f' c S U C k lf fr a Bb St Lk Sz Ks Ga Hin
                   | | | | ]; simpl in *; try exact IH; try apply Permutation_refl.
    + eapply perm_trans; [apply Permutation_middle|].
      eapply perm_trans; [apply Permutation_app_head; apply Permutation_sym; apply rm1_perm; exact Hin|].
      exact IH.
    + eapply perm_trans; [apply Permutation_middle|].
      eapply perm_trans; [apply Permutation_app_head; apply Permutation_sym; apply rm1_perm; exact Hin|].
      exact IH.
Qed.

(** A check precedes every chunk added outside a collection: a chunk that a step adds to H is
    added in an open call, after its check, and recorded in that call's additions; or it is the
    to-space of the collection that opens a call. *)
Theorem calls_check_precedes z z' c :
  zreach z -> zstep z z' -> chk (xs (yx (zy z))) c = None -> chk (xs (yx (zy z'))) c = Some H ->
  (zopen z = true /\ zopen z' = true /\ In c (map achk (zadd z'))) \/
  (zopen z = false /\ zopen z' = true /\ zadd z' = [] /\ gAlloc (xs (yx (zy z'))) = 0).
Proof.
  intros R St Cn Cs. pose proof (zreach_account z R) as [_ El].
  destruct St as [x l s' f' S U C k o lf fr a Nl Bb St Lk Sz Ks Ga
                 | x l s' f' c1 S U C k lf fr a Nl Bb St Lk Sz Ks Ga Ng Hin
                 | x s' f' c1 S U C k lf fr a Bb St Lk Sz Ks Ga Hin
                 | x tr S U C k k0 lf fr a Bb T Np
                 | x s' tr f' l' forced S U C k k0 lf fr a Bb St T Pol Le Lk Sz Ks Le' Fk
                 | x c1 c2 l1 l2 S U C lf a Bb F E Hin
                 | y k lf fr a];
    cbn [zy yx xs zopen zadd hc] in El, Cn, Cs |- *.
  - exfalso. apply (proj2 Lk) in Cs. simpl in Cs. apply El in Cs. congruence.
  - left. split; [reflexivity|]. split; [reflexivity|]. apply (proj2 Lk) in Cs.
    simpl in Cs |- *. destruct Cs as [<-|Cs]; [left; reflexivity|]. apply El in Cs. congruence.
  - left. split; [reflexivity|]. split; [reflexivity|]. apply (proj2 Lk) in Cs.
    simpl in Cs |- *. destruct Cs as [<-|Cs]; [left; reflexivity|]. apply El in Cs. congruence.
  - congruence.
  - right. split; [reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
    exact (collect_zeroes P _ _ St).
  - exfalso. revert Cs. change (chk (ifree (xs x) c1 c2 (fdec x c1)) c) with (upd (chk (xs x)) c1 None c).
    unfold upd. destruct (Nat.eqb c c1); intro X; congruence.
  - congruence.
Qed.

(** ** The bound on C *)

(** With a cap on each kind of chunk a call adds, C is at most the caps of the call's budget. *)
Theorem calls_C_bound cap z : zreach z -> (forall e, In e (zadd z) -> asz e <= cap (alab e)) ->
  yC (zy z) <= capsum cap (budget (zk z)).
Proof.
  intros R Hc. rewrite (calls_C_exact z R).
  pose proof (addsum_le_caps cap (zadd z) Hc).
  rewrite <- (capsum_perm cap _ _ (calls_budget z R)), capsum_app. lia.
Qed.

(** In particular, with every grown stack's chunk at most [cs] bytes and every counted chunk at
    most [ca]: C <= cs + 3 ca. *)
Corollary calls_C_bound_uniform cs ca z : zreach z ->
  (forall e, In e (zadd z) -> asz e <= ucap cs ca (alab e)) -> yC (zy z) <= cs + 3 * ca.
Proof. intros R Hc. pose proof (calls_C_bound (ucap cs ca) z R Hc). pose proof (budget_ucap (zk z) cs ca). lia. Qed.

(** And at most four chunks, of which at most one a grown stack's. *)
Corollary calls_add_count z : zreach z ->
  length (zadd z) <= 4 /\ capsum (ucap 1 0) (map alab (zadd z)) <= 1.
Proof.
  intro R. pose proof (calls_budget z R) as Pm. split.
  - pose proof (Permutation_length Pm) as L. rewrite length_app, length_map in L.
    pose proof (budget_len (zk z)). lia.
  - pose proof (capsum_perm (ucap 1 0) _ _ Pm) as Co. rewrite capsum_app in Co.
    assert (capsum (ucap 1 0) (budget (zk z)) <= 1) by (destruct (zk z); unfold ucap; simpl; lia). lia.
Qed.

(** ** The space bound with C bounded *)

(** S8's space bound, C being what the current call added after its check. *)
Theorem S8_space_calls z : zreach z ->
  3 * rd * hsz (yx (zy z)) <=
    3 * (rd + rn) * yS (zy z) + 4 * rd * yU (zy z) + 3 * rd * m + 3 * rd * addsum (zadd z).
Proof.
  intro R. rewrite <- (calls_C_exact z R).
  exact (S8F_space P HP B m rn rd G c0 cL cG cK Hr _ (zreach_iyreach z R)).
Qed.

(** The same with the caps: size(H) <= (1 + r) S + (4/3) U + m + cs + 3 ca. *)
Corollary S8_space_calls_caps cs ca z : zreach z ->
  (forall e, In e (zadd z) -> asz e <= ucap cs ca (alab e)) ->
  3 * rd * hsz (yx (zy z)) <=
    3 * (rd + rn) * yS (zy z) + 4 * rd * yU (zy z) + 3 * rd * m + 3 * rd * (cs + 3 * ca).
Proof.
  intros R Hc. pose proof (S8F_space P HP B m rn rd G c0 cL cG cK Hr _ (zreach_iyreach z R)).
  pose proof (calls_C_bound_uniform cs ca z R Hc).
  assert (3 * rd * yC (zy z) <= 3 * rd * (cs + 3 * ca)) by (apply Nat.mul_le_mono_l; assumption). lia.
Qed.

(** ** The equality size(H) = S + a + U, with the free *)

(** In an open call before its free, the counter holds at least what the call counted. *)
Lemma calls_counted_le z : zreach z -> zopen z = true -> zfreed z = false ->
  csum (zadd z) <= gAlloc (xs (yx (zy z))).
Proof.
  induction 1 as [z (_ & Eo & _) | z z' R IH St]; intros Eo' Ef'.
  - congruence.
  - destruct St as [x l s' f' S U C k o lf fr a Nl Bb St Lk Sz Ks Ga
                   | x l s' f' c S U C k lf fr a Nl Bb St Lk Sz Ks Ga Ng Hin
                   | x s' f' c S U C k lf fr a Bb St Lk Sz Ks Ga Hin
                   | | | x c c2 l1 l2 S U C lf a Bb F E Hin
                   | y k lf fr a]; simpl in *; try discriminate; try lia.
    + rewrite Ga. simpl. specialize (IH Eo' Ef'). lia.
    + rewrite Ga. simpl. unfold alab, asz. simpl. destruct (label_eq_dec l LGrowStack); [contradiction|].
      specialize (IH eq_refl Ef'). lia.
    + rewrite Ga. simpl. specialize (IH eq_refl Ef'). lia.
Qed.

Lemma other_hsz x s' f' nw nu A W Wf N M :
  keep_sizes (csz x) f' (hc x) (nw ++ nu ++ hc x) ->
  hsz (mkX s' f' (nw ++ nu ++ hc x) A W Wf N M) = sumsz f' nw + sumsz f' nu + hsz x.
Proof.
  intro Ks. unfold hsz. simpl. rewrite !sumsz_app'.
  rewrite (sumsz_ext' (csz x) f' (hc x)) by (intros c Hc; apply Ks; [exact Hc|]; apply in_or_app; right; apply in_or_app; right; exact Hc).
  lia.
Qed.

Lemma hsz_free' x s c l1 l2 A W Wf N M :
  hc x = l1 ++ c :: l2 -> hsz (mkX s (csz x) (l1 ++ l2) A W Wf N M) + csz x c = hsz x.
Proof. intro E. unfold hsz. simpl. rewrite E, !sumsz_app'. simpl. lia. Qed.

Theorem calls_space_equality z : zreach z -> hsz (yx (zy z)) = yS (zy z) + gAlloc (xs (yx (zy z))) + yU (zy z).
Proof.
  induction 1 as [z I | z z' R IH St].
  - destruct I as (((I0 & _) & ES & EU & _) & _). rewrite ES, EU, (init_gAlloc P _ I0). lia.
  - pose proof (calls_counted_le z R) as Cg.
    destruct St as [x l s' f' S U C k o lf fr a Nl Bb St Lk Sz Ks Ga
                   | x l s' f' c S U C k lf fr a Nl Bb St Lk Sz Ks Ga Ng Hin
                   | x s' f' c S U C k lf fr a Bb St Lk Sz Ks Ga Hin
                   | x tr S U C k k0 lf fr a Bb T Np
                   | x s' tr f' l' forced S U C k k0 lf fr a Bb St T Pol Le Lk Sz Ks Le' Fk
                   | x c c2 l1 l2 S U C lf a Bb F E Hin
                   | y k lf fr a];
      cbn [zy yx yS yU xs zopen zfreed zadd] in IH, Cg |- *.
    + rewrite (other_hsz x s' f' [] [] _ _ _ _ _ Ks), Ga. cbn [sumsz]. lia.
    + rewrite (other_hsz x s' f' [c] [] _ _ _ _ _ Ks), Ga. cbn [sumsz]. lia.
    + rewrite (other_hsz x s' f' [] [c] _ _ _ _ _ Ks), Ga. cbn [sumsz]. lia.
    + exact IH.
    + unfold hsz. cbn [csz hc]. rewrite (collect_zeroes P _ _ St). lia.
    + pose proof (hsz_free' x (ifree (xs x) c c2 (fdec x c)) c l1 l2 (xA x - fdec x c) (xW x) (xWf x) (xN x) (Nat.succ (xM x)) E) as Hs.
      pose proof (csum_in a LExtend c (csz x c) Hin ltac:(discriminate)) as Ca.
      specialize (Cg eq_refl eq_refl).
      change (gAlloc (ifree (xs x) c c2 (fdec x c))) with (gAlloc (xs x) - fdec x c).
      assert (Fd : fdec x c = csz x c) by (unfold fdec; apply Nat.min_l; lia).
      rewrite Fd in Hs |- *. lia.
    + exact IH.
Qed.

End Calls.

(** ** The layer has runs: an IntInf call, with its free

    One processor, m >= 1.  The check at the start says "don't collect" (the counter is 0 < m/4);
    the call's [HM_HH_extend] adds chunk 2, of [m + B] bytes, counted; the epilogue frees it and
    the thread goes back to chunk 0; the call returns.  C is [m + B]; the counter and A (net) are
    back to 0; size(H) is the two first chunks again. *)
Section CallsRun.
Variables (B m rn rd G c0 cL cG cK : nat).
Hypothesis Hm : 1 <= m.

Definition z0 : Z := mkZ (mkY (x0 B) (hsz (x0 B)) 0 0) KCollect false (budget KCollect) false [].
Definition z1 : Z := mkZ (mkY (x0 B) (hsz (x0 B)) 0 0) KIntInf true (budget KIntInf) false [].
Definition xc2 : X :=
  mkX (s1 B m) (f1 B m) ([2] ++ [] ++ hc (x0 B)) (xA (x0 B) + (gAlloc (s1 B m) - gAlloc (xs (x0 B))))
      (xW (x0 B)) (xWf (x0 B)) (xN (x0 B)) (Nat.succ (xM (x0 B))).
Definition z2 : Z :=
  mkZ (mkY xc2 (hsz (x0 B)) (0 + sumsz (f1 B m) []) (0 + sumsz (f1 B m) ([2] ++ []))) KIntInf true
      (rm1 LExtend (budget KIntInf)) false [(LExtend, 2, f1 B m 2)].
Definition z3 : Z :=
  mkZ (mkY (mkX (ifree (s1 B m) 2 0 (fdec xc2 2)) (f1 B m) ([] ++ [0; 1]) (xA xc2 - fdec xc2 2)
                (xW xc2) (xWf xc2) (xN xc2) (Nat.succ (xM xc2)))
           (hsz (x0 B)) (0 + sumsz (f1 B m) []) (0 + sumsz (f1 B m) ([2] ++ [])))
      KIntInf true (rm1 LExtend (budget KIntInf)) true [(LExtend, 2, f1 B m 2)].
Definition z4 : Z := mkZ (zy z3) KIntInf false (rm1 LExtend (budget KIntInf)) true [(LExtend, 2, f1 B m 2)].

Theorem calls_intinf_run :
  zreach 1 B m rn rd G c0 cL cG cK z4 /\ yC (zy z4) = m + B /\ gAlloc (xs (yx (zy z4))) = 0 /\
  xA (yx (zy z4)) = 0 /\ hsz (yx (zy z4)) = 2 * B.
Proof.
  assert (Fe : f1 B m 2 = m + B) by reflexivity.
  assert (Ga : gAlloc (s1 B m) = m + B) by reflexivity.
  assert (Fd : fdec xc2 2 = m + B).
  { unfold fdec. change (csz xc2 2) with (f1 B m 2). change (gAlloc (xs xc2)) with (gAlloc (s1 B m)).
    rewrite Fe, Ga. apply Nat.min_id. }
  split; [|split; [|split; [|split]]].
  - apply (zr_step 1 B m rn rd G c0 cL cG cK z3 z4); [|apply ZReturn].
    apply (zr_step 1 B m rn rd G c0 cL cG cK z2 z3).
    apply (zr_step 1 B m rn rd G c0 cL cG cK z1 z2).
    apply (zr_step 1 B m rn rd G c0 cL cG cK z0 z1).
    + apply zr_init. split; [|repeat split]. split; [exact (xinit_exists B)|]. repeat split.
    + refine (ZOpenCheck 1 B m rn rd G c0 cL cG cK (x0 B) tr0 (hsz (x0 B)) 0 0 KIntInf KCollect
                         (budget KCollect) false [] _ _ _).
      * split; reflexivity.
      * reflexivity.
      * intros (_ & X & _). simpl in X. lia.
    + refine (ZAddCounted 1 B m rn rd G c0 cL cG cK (x0 B) LExtend (s1 B m) (f1 B m) 2 (hsz (x0 B)) 0 0
                          KIntInf (budget KIntInf) false [] _ _ _ _ _ _ _ _ _).
      * discriminate.
      * split; reflexivity.
      * apply (SExtend 1 s0 0 2 (nA B m) 1 tr0 H 0); try reflexivity; lia.
      * exact (hlink_s1 B m).
      * intros c _. unfold f1. destruct (Nat.eqb c 2); lia.
      * intros c Hc _. simpl in Hc. unfold f1. destruct Hc as [<-|[<-|[]]]; reflexivity.
      * change (gAlloc (xs (x0 B))) with 0. rewrite Ga. simpl. rewrite Fe. lia.
      * discriminate.
      * simpl. right. left. reflexivity.
    + refine (ZFree 1 B m rn rd G c0 cL cG cK xc2 2 0 [] [0; 1] (hsz (x0 B)) (0 + sumsz (f1 B m) [])
                    (0 + sumsz (f1 B m) ([2] ++ [])) (rm1 LExtend (budget KIntInf)) [(LExtend, 2, f1 B m 2)]
                    _ _ _ _).
      * split; reflexivity.
      * repeat split; discriminate.
      * reflexivity.
      * left. reflexivity.
  - change (yC (zy z4)) with (0 + (f1 B m 2 + 0)). rewrite Fe. lia.
  - change (gAlloc (xs (yx (zy z4)))) with (gAlloc (s1 B m) - fdec xc2 2). rewrite Ga, Fd. lia.
  - change (xA (yx (zy z4))) with ((0 + (gAlloc (s1 B m) - 0)) - fdec xc2 2). rewrite Ga, Fd. lia.
  - change (hsz (yx (zy z4))) with (f1 B m 0 + (f1 B m 1 + 0)).
    change (f1 B m 0) with B. change (f1 B m 1) with B. lia.
Qed.

End CallsRun.
