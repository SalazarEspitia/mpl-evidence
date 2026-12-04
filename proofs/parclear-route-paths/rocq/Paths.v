(** * Task paths and the depth discipline: T1 and lemma S as theorems
    (proofs/parclear-route-paths, 2026-12-03).

    The multi model (Invariant.v, [Inv0]) took two facts from outside: T1 at every take
    and, at every free by a collection, "no list entry of any thread into the chunk".  This
    file adds a second invariant, [PInv], with
    - the threads' task paths (from proofs/weakcells-forward): every running thread's path
      has length depth - 1, no running thread's path is a prefix of another's, a stolen
      task's path is its parent's down to the fork plus the stolen side, and the deque's
      structure: a fork of a thread's own part of its path whose other side has a running
      descendant has a running thief ([p_own]);
    - "no heap deeper than its thread" ([p_chunk]);
    - the depth discipline of the lists: an entry of thread k's list at depth L points into
      a chunk of k's chain, or L is at most the depth of the fork that separates k from the
      chunk's owner ([p_disc]).
    From [Inv0] and [PInv]: T1 ([T1_of]), lemma S ([S_of]), and that a collection's scope is
    below every fork that separates its thread from another running thread ([scope_sep],
    C4 in proofs/weakcells-forward's form, here from the deque's scope rule).  Then [Inv] is
    the two together and [inv_step] has the multi model's statement. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From PCR Require Import Model Invariant.

(** ** Paths *)

Lemma lcp_sym p q : lcp p q = lcp q p.
Proof.
  revert q; induction p as [|a p IH]; intros [|b q]; simpl; auto.
  destruct a, b; simpl; rewrite ?IH; reflexivity.
Qed.

Lemma lcp_le_l p q : lcp p q <= length p.
Proof.
  revert q; induction p as [|a p IH]; intros [|b q]; simpl; try lia.
  destruct (Bool.eqb a b); [specialize (IH q); lia | lia].
Qed.

Lemma prefix_cons a p q : prefix (a :: p) (a :: q) <-> prefix p q.
Proof.
  split; intros [r Hr]; exists r; [inversion Hr; auto | simpl; congruence].
Qed.

Lemma prefix_refl p : prefix p p.
Proof. exists []. rewrite app_nil_r. reflexivity. Qed.

Lemma prefix_app p r : prefix p (p ++ r).
Proof. exists r; reflexivity. Qed.

Lemma prefix_trans a b c : prefix a b -> prefix b c -> prefix a c.
Proof. intros [r1 H1] [r2 H2]; exists (r1 ++ r2); subst; rewrite app_assoc; reflexivity. Qed.

Lemma prefix_firstn n l : prefix (firstn n l) l.
Proof. exists (skipn n l). symmetry. apply firstn_skipn. Qed.

Lemma prefix_length p q : prefix p q -> length p <= length q.
Proof. intros [r ->]. rewrite length_app. lia. Qed.

Lemma lcp_notprefix_lt p q : ~ prefix p q -> lcp p q < length p.
Proof.
  revert q; induction p as [|a p IH]; intros q H.
  - exfalso; apply H; exists q; reflexivity.
  - destruct q as [|b q]; simpl; [lia|].
    destruct (Bool.eqb a b) eqn:E; [|lia].
    apply Bool.eqb_prop in E; subst b.
    assert (~ prefix p q) as H' by (intro Hp; apply H, prefix_cons, Hp).
    specialize (IH q H'); lia.
Qed.

Lemma lcp_app_notprefix p q r : ~ prefix p q -> lcp (p ++ r) q = lcp p q.
Proof.
  revert q; induction p as [|a p IH]; intros q H.
  - exfalso; apply H; exists q; reflexivity.
  - destruct q as [|b q]; simpl; [reflexivity|].
    destruct (Bool.eqb a b) eqn:E; [|reflexivity].
    apply Bool.eqb_prop in E; subst b.
    rewrite IH; [reflexivity|]. intro Hp; apply H, prefix_cons, Hp.
Qed.

Lemma prefix_app_one x p b : prefix x (p ++ [b]) -> prefix x p \/ x = p ++ [b].
Proof.
  intros [r Hr]. induction r as [|c r _] using rev_ind.
  - right. rewrite app_nil_r in Hr. auto.
  - left. rewrite app_assoc in Hr. apply app_inj_tail in Hr as [Hr _]. exists r; auto.
Qed.

(** Where two paths part: they agree before [lcp], and differ at it. *)
Lemma lcp_diff p q :
  lcp p q < length p -> lcp p q < length q ->
  firstn (lcp p q) p = firstn (lcp p q) q /\ nth (lcp p q) p false <> nth (lcp p q) q false.
Proof.
  revert q; induction p as [|a p IH]; intros [|b q] H1 H2; simpl in *; try lia.
  destruct (Bool.eqb a b) eqn:E.
  - apply Bool.eqb_prop in E. subst b. simpl.
    destruct (IH q ltac:(lia) ltac:(lia)) as [IH1 IH2]. split; [congruence|exact IH2].
  - simpl. split; [reflexivity|]. intros ->. rewrite Bool.eqb_reflx in E. discriminate.
Qed.

Lemma nth_firstn_lt n l i : i < n -> nth i (firstn n l) false = nth i l false.
Proof. intros H. rewrite nth_firstn. apply Nat.ltb_lt in H. rewrite H. reflexivity. Qed.

Lemma firstn_snoc i (l : list bool) : i < length l -> firstn (S i) l = firstn i l ++ [nth i l false].
Proof.
  revert i; induction l as [|a l IH]; intros i H; simpl in H; [lia|].
  destruct i as [|i]; [reflexivity|].
  change (a :: firstn (S i) l = (a :: firstn i l) ++ [nth i l false]).
  rewrite (IH i ltac:(lia)). reflexivity.
Qed.

(** A path that agrees with [A] on its first [length A] bits and has [true] next extends
    [A ++ [true]], and back. *)
Lemma prefix_of_firstn i A Q :
  i < length Q -> firstn i Q = A -> nth i Q false = true -> prefix (A ++ [true]) Q.
Proof.
  intros Hi Hf Hn. exists (skipn (S i) Q). rewrite <- (firstn_skipn (S i) Q) at 1.
  rewrite (firstn_snoc i Q Hi), Hf, Hn. reflexivity.
Qed.

Lemma prefix_snoc_inv A b Q :
  prefix (A ++ [b]) Q -> length A < length Q /\ firstn (length A) Q = A /\ nth (length A) Q false = b.
Proof.
  intros [r ->]. rewrite !length_app. simpl. split; [lia|]. split.
  - rewrite <- app_assoc, firstn_app, Nat.sub_diag, firstn_O, app_nil_r, firstn_all. reflexivity.
  - rewrite <- app_assoc, app_nth2 by lia. rewrite Nat.sub_diag. reflexivity.
Qed.

(** Two paths equal up to [n] with only [false] bits after it: one is a prefix of the other. *)
Lemma prefix_of_nth A B :
  length A <= length B -> (forall i, i < length A -> nth i A false = nth i B false) -> prefix A B.
Proof.
  intros Hl Hn. exists (skipn (length A) B).
  assert (E : firstn (length A) B = A).
  { apply (nth_ext _ _ false false).
    - rewrite length_firstn. lia.
    - intros i Hi. rewrite length_firstn in Hi. rewrite nth_firstn_lt by lia. symmetry.
      apply Hn. lia. }
  transitivity (firstn (length A) B ++ skipn (length A) B); [symmetry; apply firstn_skipn|].
  rewrite E. reflexivity.
Qed.

Lemma same_then_false n A B :
  firstn n A = firstn n B -> n <= length A -> n <= length B ->
  (forall i, n <= i -> i < length A -> nth i A false = false) ->
  (forall i, n <= i -> i < length B -> nth i B false = false) ->
  prefix A B \/ prefix B A.
Proof.
  intros Hf HA HB FA FB.
  assert (Hn : forall i, i < Nat.min (length A) (length B) -> nth i A false = nth i B false).
  { intros i Hi. destruct (Nat.lt_ge_cases i n) as [Hlt|Hge].
    - rewrite <- (nth_firstn_lt n A i Hlt), <- (nth_firstn_lt n B i Hlt), Hf. reflexivity.
    - rewrite FA, FB by lia. reflexivity. }
  destruct (Nat.le_ge_cases (length A) (length B)) as [H|H].
  - left. apply prefix_of_nth; [exact H|]. intros i Hi. apply Hn. lia.
  - right. apply prefix_of_nth; [exact H|]. intros i Hi. symmetry. apply Hn. lia.
Qed.

Lemma length_resize n p : length (resize n p) = n.
Proof. unfold resize. rewrite length_app, length_firstn, repeat_length. lia. Qed.

Lemma resize_le n p : n <= length p -> resize n p = firstn n p.
Proof. intros H. unfold resize. replace (n - length p) with 0 by lia. apply app_nil_r. Qed.

Lemma resize_snoc p : resize (S (length p)) p = p ++ [false].
Proof.
  unfold resize. rewrite firstn_all2 by lia. replace (S (length p) - length p) with 1 by lia.
  reflexivity.
Qed.

(** ** The invariant of paths, chunks and lists *)

(** Position [i] of [t]'s path is a fork of [t]'s own (not of the thread it was stolen from):
    at or below the depth it was stolen at. *)
Definition own_pos (s : state) (t i : nat) : Prop :=
  match par (thr s t) with Some (_, F) => F <= i | None => True end.

Record PInv (s : state) : Prop := {
  (** a running thread's path has one bit per level above it *)
  p_len : forall t, act (thr s t) = true -> td (thr s t) = S (length (pth (thr s t)));
  (** no running thread's path is a prefix of another's: their tasks are concurrent *)
  p_pf : forall t y, t <> y -> act (thr s t) = true -> act (thr s y) = true ->
           ~ prefix (pth (thr s t)) (pth (thr s y));
  (** a stolen task: its parent runs, the fork is above the parent, and its path is the
      parent's down to the fork, then the stolen side; the parent's side there is its own *)
  p_steal : forall t p F, act (thr s t) = true -> par (thr s t) = Some (p, F) ->
           act (thr s p) = true /\ 1 <= F /\ F < td (thr s p) /\ F <= length (pth (thr s t)) /\
           firstn F (pth (thr s t)) = firstn (pred F) (pth (thr s p)) ++ [true] /\
           nth (pred F) (pth (thr s p)) false = false;
  (** a thread's own forks keep it on the left side *)
  p_own0 : forall t i, act (thr s t) = true -> own_pos s t i -> i < length (pth (thr s t)) ->
           nth i (pth (thr s t)) false = false;
  (** the deque: a running thread on the stolen side of one of [t]'s own forks descends from
      a running thief of that fork *)
  p_own : forall t y i, t <> y -> act (thr s t) = true -> act (thr s y) = true ->
           own_pos s t i -> i < length (pth (thr s t)) ->
           prefix (firstn i (pth (thr s t)) ++ [true]) (pth (thr s y)) ->
           exists x, act (thr s x) = true /\ par (thr s x) = Some (t, S i);
  (** no heap deeper than its thread *)
  p_chunk : forall c, live s c = true ->
           act (thr s (co s c)) = true /\ cd s c <= td (thr s (co s c));
  (** lists belong to running threads *)
  p_lact : forall e k L, In e (ents s) -> ew e = PList k L -> act (thr s k) = true;
  (** the lists' depth discipline *)
  p_disc : forall e k L, In e (ents s) -> ew e = PList k L ->
           co s (ec e) = k \/ L <= sepd s k (co s (ec e))
}.

(** ** What it gives *)

Lemma par_neq s t p F : PInv s -> act (thr s t) = true -> par (thr s t) = Some (p, F) -> p <> t.
Proof.
  intros P Ha Hp ->. destruct (p_steal s P t t F Ha Hp) as [_ [H1 [_ [HF [Hf Hn]]]]].
  apply (f_equal (fun l => nth (pred F) l false)) in Hf.
  rewrite nth_firstn_lt in Hf by lia. rewrite app_nth2 in Hf by (rewrite length_firstn; lia).
  rewrite length_firstn in Hf. replace (pred F - Nat.min (pred F) (length (pth (thr s t)))) with 0 in Hf by lia.
  simpl in Hf. congruence.
Qed.

Lemma own_pos_mono s t i j : own_pos s t i -> i <= j -> own_pos s t j.
Proof. unfold own_pos. destruct (par (thr s t)) as [[p F]|]; auto; lia. Qed.

(** The fork that separates two running threads is above both. *)
Lemma sep_lt_td s t y :
  PInv s -> t <> y -> act (thr s t) = true -> act (thr s y) = true -> sepd s t y < td (thr s t).
Proof.
  intros P Hne Ht Hy. unfold sepd. rewrite (p_len s P t Ht).
  pose proof (lcp_notprefix_lt _ _ (p_pf s P t y Hne Ht Hy)). lia.
Qed.

Lemma sepd_sym s a b : sepd s a b = sepd s b a.
Proof. unfold sepd. rewrite lcp_sym. reflexivity. Qed.

(** A running thread is not idle. *)
Lemma act_of_gc s t m : Inv0 true s -> gc (thr s t) = Some m -> act (thr s t) = true.
Proof.
  intros I Hm. destruct (act (thr s t)) eqn:E; [reflexivity|].
  destruct (j_idle _ _ I t E) as [_ Hg]. congruence.
Qed.

Lemma act_of_stk s t f r : Inv0 true s -> stk (thr s t) = f :: r -> act (thr s t) = true.
Proof.
  intros I Hs. destruct (act (thr s t)) eqn:E; [reflexivity|].
  destruct (j_idle _ _ I t E) as [Hs' _]. congruence.
Qed.

(** C4 in the form of proofs/weakcells-forward, from the deque's scope rule ([scope_ok],
    Model.v): a collection of thread t with minimum m claims only depths below every fork
    that separates t from another running thread. *)
Lemma scope_sep s t m y :
  Inv0 true s -> PInv s -> gc (thr s t) = Some m -> act (thr s y) = true -> y <> t ->
  sepd s t y < m.
Proof.
  intros I P Hm Hy Hne. pose proof (act_of_gc s t m I Hm) as Ht.
  destruct (j_gc _ _ I t m Hm) as [_ [_ [S1 S2]]].
  set (A := pth (thr s t)). set (B := pth (thr s y)).
  assert (HA : lcp A B < length A) by exact (lcp_notprefix_lt _ _ (p_pf s P t y (not_eq_sym Hne) Ht Hy)).
  assert (HB : lcp A B < length B).
  { rewrite lcp_sym. exact (lcp_notprefix_lt _ _ (p_pf s P y t Hne Hy Ht)). }
  destruct (lcp_diff A B HA HB) as [Hf Hd].
  unfold sepd. fold A B. set (i := lcp A B) in *.
  (* the own forks of t: the other side has a thief, whose fork is below the scope *)
  assert (Hown : own_pos s t i -> S i < m).
  { intros Ho. pose proof (p_own0 s P t i Ht Ho HA) as H0. fold A in H0.
    assert (H1 : nth i B false = true) by (destruct (nth i B false); [reflexivity|congruence]).
    destruct (p_own s P t y i (not_eq_sym Hne) Ht Hy Ho HA) as [x [Hx Hpx]].
    { fold A B. apply (prefix_of_firstn i); [exact HB|symmetry; exact Hf|exact H1]. }
    exact (S2 x (S i) Hx Hpx). }
  unfold own_pos in Hown. destruct (par (thr s t)) as [[p F]|] eqn:Ep.
  - pose proof (S1 p F eq_refl) as HF.
    destruct (Nat.lt_ge_cases i F) as [Hlt|Hge]; [lia|exact (Hown Hge)].
  - exact (Hown Logic.I).
Qed.

(** T1, both clauses, at every take the model allows. *)
Lemma T1_of s : Inv0 true s -> PInv s -> T1fact s.
Proof.
  intros I P t f r e Hs Htd Hin Hw. pose proof (act_of_stk s t f r I Hs) as Ht.
  destruct (j_valid _ _ I e Hin) as [Hl _]. destruct (p_chunk s P (ec e) Hl) as [Ha Hcd].
  destruct (p_disc s P e t (fd f) Hin Hw) as [Hco|Hle].
  - split; [exact Hco|]. rewrite Hco in Hcd. lia.
  - destruct (Nat.eq_dec (co s (ec e)) t) as [Hco|Hne].
    + split; [exact Hco|]. rewrite Hco in Hcd. lia.
    + exfalso. pose proof (sep_lt_td s t (co s (ec e)) P (not_eq_sym Hne) Ht Ha). lia.
Qed.

(** Lemma S, at entry level: an entry into a chunk a collection may copy or free is in a
    list it walks, or shallower than its scope. *)
Lemma S_of s : Inv0 true s -> PInv s -> Sfact s.
Proof.
  intros I P t m c e k L Hm Hl Hco Hmc Hin Hec Hw.
  destruct (Nat.le_gt_cases m L) as [HmL|HLm]; [|right; exact HLm].
  destruct (Nat.eq_dec k t) as [->|Hkt]; [left; split; [reflexivity|exact HmL]|].
  exfalso. destruct (p_disc s P e k L Hin Hw) as [Hc|Hle]; [rewrite Hec, Hco in Hc; congruence|].
  rewrite Hec, Hco in Hle. rewrite sepd_sym in Hle.
  pose proof (scope_sep s t m k I P Hm (p_lact s P e k L Hin Hw) Hkt). lia.
Qed.

(** ** The invariant is kept *)

Definition shape (h : thread) := (act h, par h, td h, pth h).

(** Steps that change no thread's act, par, depth or path. *)
Lemma pinv_shape s s' :
  PInv s ->
  (forall y, shape (thr s' y) = shape (thr s y)) ->
  (forall c, live s' c = true -> act (thr s (co s' c)) = true /\ cd s' c <= td (thr s (co s' c))) ->
  (forall e k L, In e (ents s') -> ew e = PList k L ->
     act (thr s k) = true /\ (co s' (ec e) = k \/ L <= sepd s k (co s' (ec e)))) ->
  PInv s'.
Proof.
  intros P Hsh Hc He.
  assert (Ea : forall y, act (thr s' y) = act (thr s y)) by (intros y; specialize (Hsh y); unfold shape in Hsh; congruence).
  assert (Ep : forall y, par (thr s' y) = par (thr s y)) by (intros y; specialize (Hsh y); unfold shape in Hsh; congruence).
  assert (Et : forall y, td (thr s' y) = td (thr s y)) by (intros y; specialize (Hsh y); unfold shape in Hsh; congruence).
  assert (Eh : forall y, pth (thr s' y) = pth (thr s y)) by (intros y; specialize (Hsh y); unfold shape in Hsh; congruence).
  assert (Eo : forall t i, own_pos s' t i <-> own_pos s t i) by (intros t i; unfold own_pos; rewrite Ep; tauto).
  assert (Es : forall a b, sepd s' a b = sepd s a b) by (intros a b; unfold sepd; rewrite !Eh; reflexivity).
  constructor.
  - intros t. rewrite Ea, Et, Eh. apply (p_len s P).
  - intros t y. rewrite !Ea, !Eh. apply (p_pf s P).
  - intros t p F. rewrite !Ea, Ep, !Et, !Eh. apply (p_steal s P).
  - intros t i. rewrite Ea, Eo, Eh. apply (p_own0 s P).
  - intros t y i. rewrite !Ea, Eo, !Eh. intros H1 H2 H3 H4 H5 H6.
    destruct (p_own s P t y i H1 H2 H3 H4 H5 H6) as [x [Hx Hpx]]. exists x. rewrite Ea, Ep. auto.
  - intros c Hl. rewrite Ea, Et. exact (Hc c Hl).
  - intros e k L Hin Hw. rewrite Ea. exact (proj1 (He e k L Hin Hw)).
  - intros e k L Hin Hw. rewrite Es. exact (proj2 (He e k L Hin Hw)).
Qed.

Lemma shape_updt s t v y :
  shape v = shape (thr s t) -> shape (updt (thr s) t v y) = shape (thr s y).
Proof.
  intros H. destruct (Nat.eq_dec y t) as [->|Hne]; [rewrite updt_eq; exact H|].
  rewrite updt_neq by exact Hne. reflexivity.
Qed.

(** The separating forks after one thread's path changes, when no other running thread
    extends the common part. *)
Lemma lcp_snoc_l q b B : ~ prefix q B -> lcp (q ++ [b]) B = lcp q B.
Proof. apply lcp_app_notprefix. Qed.

Lemma lcp_snoc_r q b B : ~ prefix q B -> lcp B (q ++ [b]) = lcp B q.
Proof. intros H. rewrite lcp_sym, lcp_snoc_l by exact H. apply lcp_sym. Qed.

(** If a thread's path is [q ++ [false]], a running thread that extends [q] extends
    [q ++ [true]]. *)
Lemma ext_true s t y q :
  PInv s -> t <> y -> act (thr s t) = true -> act (thr s y) = true ->
  pth (thr s t) = q ++ [false] -> prefix q (pth (thr s y)) ->
  prefix (q ++ [true]) (pth (thr s y)).
Proof.
  intros P Hne Ht Hy Eq [r Hr].
  destruct r as [|b r].
  - exfalso. apply (p_pf s P y t (not_eq_sym Hne) Hy Ht). rewrite Hr, app_nil_r, Eq. apply prefix_app.
  - destruct b.
    + exists r. rewrite Hr, <- app_assoc. reflexivity.
    + exfalso. apply (p_pf s P t y Hne Ht Hy). rewrite Hr, Eq. exists r. rewrite <- app_assoc. reflexivity.
Qed.

Ltac thr_cases y t := destruct (Nat.eq_dec y t) as [->|?]; [rewrite ?updt_eq|rewrite ?updt_neq by assumption].

(** One thread's depth and path change (a fork, a join of an unstolen side): what the new
    record must satisfy. *)
Lemma pinv_thr1 s s' t v :
  PInv s -> (forall e, In e (ents s) -> live s (ec e) = true) ->
  thr s' = updt (thr s) t v ->
  live s' = live s -> co s' = co s -> cd s' = cd s -> ents s' = ents s ->
  act v = act (thr s t) -> par v = par (thr s t) -> act (thr s t) = true ->
  td v = S (length (pth v)) ->
  (forall y, y <> t -> act (thr s y) = true ->
     ~ prefix (pth v) (pth (thr s y)) /\ ~ prefix (pth (thr s y)) (pth v)) ->
  (forall p F, par (thr s t) = Some (p, F) ->
     F <= length (pth v) /\ firstn F (pth v) = firstn F (pth (thr s t))) ->
  (forall x F, act (thr s x) = true -> par (thr s x) = Some (t, F) ->
     F < td v /\ firstn (pred F) (pth v) = firstn (pred F) (pth (thr s t)) /\
     nth (pred F) (pth v) false = nth (pred F) (pth (thr s t)) false) ->
  (forall i, own_pos s t i -> i < length (pth v) -> nth i (pth v) false = false) ->
  (forall y i, y <> t -> act (thr s y) = true -> own_pos s t i -> i < length (pth v) ->
     prefix (firstn i (pth v) ++ [true]) (pth (thr s y)) ->
     exists x, act (thr s x) = true /\ par (thr s x) = Some (t, S i)) ->
  (forall X, prefix (X ++ [true]) (pth v) -> prefix (X ++ [true]) (pth (thr s t))) ->
  (forall c, live s c = true -> co s c = t -> cd s c <= td v) ->
  (forall a, a <> t -> act (thr s a) = true ->
     lcp (pth v) (pth (thr s a)) = lcp (pth (thr s t)) (pth (thr s a))) ->
  PInv s'.
Proof.
  intros P Hval Eth El Eco Ecd Ee Hact Hpar Ht Hlen Hpf Hst Hthief Hown0 Hown Hext Hchunk Hlcp.
  assert (Tt : thr s' t = v) by (rewrite Eth; apply updt_eq).
  assert (To : forall y, y <> t -> thr s' y = thr s y) by (intros y Hne; rewrite Eth; apply updt_neq; exact Hne).
  assert (A : forall y, act (thr s' y) = act (thr s y)).
  { intros y. destruct (Nat.eq_dec y t) as [->|Hne]; [rewrite Tt; exact Hact|rewrite (To y Hne); reflexivity]. }
  assert (Pa : forall y, par (thr s' y) = par (thr s y)).
  { intros y. destruct (Nat.eq_dec y t) as [->|Hne]; [rewrite Tt; exact Hpar|rewrite (To y Hne); reflexivity]. }
  assert (Eo : forall y i, own_pos s' y i <-> own_pos s y i) by (intros y i; unfold own_pos; rewrite Pa; tauto).
  constructor.
  - intros y Hy. rewrite A in Hy. destruct (Nat.eq_dec y t) as [->|Hne].
    + rewrite Tt. exact Hlen.
    + rewrite (To y Hne). exact (p_len s P y Hy).
  - intros a b Hab Ha Hb. rewrite A in Ha, Hb.
    destruct (Nat.eq_dec a t) as [->|Hat]; destruct (Nat.eq_dec b t) as [->|Hbt].
    + contradiction.
    + rewrite Tt, (To b Hbt). exact (proj1 (Hpf b Hbt Hb)).
    + rewrite Tt, (To a Hat). exact (proj2 (Hpf a Hat Ha)).
    + rewrite (To a Hat), (To b Hbt). exact (p_pf s P a b Hab Ha Hb).
  - intros y p F Hy Hp. rewrite A in Hy. rewrite Pa in Hp.
    destruct (p_steal s P y p F Hy Hp) as [H1 [H2 [H3 [H4 [H5 H6]]]]].
    destruct (Nat.eq_dec y t) as [->|Hyt].
    + assert (Hpt : p <> t) by exact (par_neq s t p F P Hy Hp).
      rewrite A, Tt, (To p Hpt). destruct (Hst p F Hp) as [G1 G2].
      split; [exact H1|]. split; [exact H2|]. split; [exact H3|]. split; [exact G1|].
      split; [rewrite G2; exact H5|exact H6].
    + rewrite A, (To y Hyt). destruct (Nat.eq_dec p t) as [->|Hpt].
      * rewrite Tt. destruct (Hthief y F Hy Hp) as [G1 [G2 G3]].
        split; [exact H1|]. split; [exact H2|]. split; [exact G1|]. split; [exact H4|].
        split; [rewrite G2; exact H5|rewrite G3; exact H6].
      * rewrite (To p Hpt). repeat split; assumption.
  - intros y i Hy Ho Hi. rewrite A in Hy. rewrite Eo in Ho. destruct (Nat.eq_dec y t) as [->|Hyt].
    + rewrite Tt in Hi |- *. exact (Hown0 i Ho Hi).
    + rewrite (To y Hyt) in Hi |- *. exact (p_own0 s P y i Hy Ho Hi).
  - intros a b i Hab Ha Hb Ho Hi Hpre. rewrite A in Ha, Hb. rewrite Eo in Ho.
    assert (Hw : forall x, act (thr s x) = true /\ par (thr s x) = Some (a, S i) ->
                 exists x, act (thr s' x) = true /\ par (thr s' x) = Some (a, S i)).
    { intros x [H1 H2]. exists x. rewrite A, Pa. auto. }
    destruct (Nat.eq_dec a t) as [->|Hat].
    + rewrite Tt in Hi, Hpre. assert (Hbt : b <> t) by congruence. rewrite (To b Hbt) in Hpre.
      destruct (Hown b i Hbt Hb Ho Hi Hpre) as [x Hx]. exact (Hw x Hx).
    + rewrite (To a Hat) in Hi, Hpre. destruct (Nat.eq_dec b t) as [->|Hbt].
      * rewrite Tt in Hpre. pose proof (Hext _ Hpre) as Hpre'.
        destruct (p_own s P a t i Hat Ha Ht Ho Hi Hpre') as [x Hx]. exact (Hw x Hx).
      * rewrite (To b Hbt) in Hpre. destruct (p_own s P a b i Hab Ha Hb Ho Hi Hpre) as [x Hx].
        exact (Hw x Hx).
  - intros c Hc. rewrite El in Hc. rewrite Eco, Ecd, A. destruct (p_chunk s P c Hc) as [H1 H2].
    split; [exact H1|]. destruct (Nat.eq_dec (co s c) t) as [E|Hne].
    + rewrite E, Tt. exact (Hchunk c Hc E).
    + rewrite (To _ Hne). exact H2.
  - intros e k L Hin Hw. rewrite Ee in Hin. rewrite A. exact (p_lact s P e k L Hin Hw).
  - intros e k L Hin Hw. rewrite Ee in Hin. rewrite Eco.
    destruct (p_disc s P e k L Hin Hw) as [H|H]; [left; exact H|].
    destruct (Nat.eq_dec (co s (ec e)) k) as [E|Hne]; [left; exact E|right].
    assert (Hk : act (thr s k) = true) by exact (p_lact s P e k L Hin Hw).
    assert (Hc : act (thr s (co s (ec e))) = true) by exact (proj1 (p_chunk s P _ (Hval e Hin))).
    unfold sepd in *. set (c := co s (ec e)) in *.
    destruct (Nat.eq_dec k t) as [->|Hkt]; destruct (Nat.eq_dec c t) as [Hct|Hct].
    + exfalso. apply Hne. exact Hct.
    + rewrite Tt, (To c Hct), (Hlcp c Hct Hc). exact H.
    + rewrite Hct, Tt, (To k Hkt), lcp_sym, (Hlcp k Hkt Hk), lcp_sym. rewrite Hct in H. exact H.
    + rewrite (To k Hkt), (To c Hct). exact H.
Qed.

Lemma depth_thr s t k y : thr (depth_st s t k) y = updt (thr s) t (th_td (thr s t) k) y.
Proof. reflexivity. Qed.

(** SFork: the path gets the bit of the side that keeps the thread. *)
Lemma pinv_fork s t :
  Inv0 true s -> PInv s -> act (thr s t) = true -> PInv (depth_st s t (S (td (thr s t)))).
Proof.
  intros I P Ht. pose proof (p_len s P t Ht) as Hl.
  assert (EA : pth (th_td (thr s t) (S (td (thr s t)))) = pth (thr s t) ++ [false]).
  { change (resize (pred (S (td (thr s t)))) (pth (thr s t)) = pth (thr s t) ++ [false]).
    rewrite Hl. exact (resize_snoc _). }
  assert (Hnp : forall y, y <> t -> act (thr s y) = true -> ~ prefix (pth (thr s t)) (pth (thr s y))).
  { intros y Hne Hy. exact (p_pf s P t y (not_eq_sym Hne) Ht Hy). }
  apply (pinv_thr1 s _ t (th_td (thr s t) (S (td (thr s t))))); try reflexivity; try assumption.
  - intros e Hin. exact (proj1 (j_valid _ _ I e Hin)).
  - rewrite EA, length_app. simpl. rewrite Hl. lia.
  - intros y Hne Hy. rewrite EA. split.
    + intros Hp. apply (Hnp y Hne Hy). exact (prefix_trans _ _ _ (prefix_app _ [false]) Hp).
    + intros Hp. destruct (prefix_app_one _ _ _ Hp) as [Hp'|Hp'].
      * exact (p_pf s P y t Hne Hy Ht Hp').
      * apply (Hnp y Hne Hy). rewrite Hp'. apply prefix_app.
  - intros p F Hp. destruct (p_steal s P t p F Ht Hp) as [_ [_ [_ [H4 _]]]]. rewrite EA. split.
    + rewrite length_app. lia.
    + rewrite firstn_app. replace (F - length (pth (thr s t))) with 0 by lia.
      rewrite firstn_O, app_nil_r. reflexivity.
  - intros x F Hx Hp. destruct (p_steal s P x t F Hx Hp) as [_ [H2 [H3 _]]]. rewrite EA.
    split; [simpl; lia|]. split.
    + rewrite firstn_app. replace (pred F - length (pth (thr s t))) with 0 by lia.
      rewrite firstn_O, app_nil_r. reflexivity.
    + rewrite app_nth1 by lia. reflexivity.
  - intros i Ho Hi. rewrite EA in Hi |- *. rewrite length_app in Hi. simpl in Hi.
    destruct (Nat.lt_ge_cases i (length (pth (thr s t)))) as [Hlt|Hge].
    + rewrite app_nth1 by exact Hlt. exact (p_own0 s P t i Ht Ho Hlt).
    + rewrite app_nth2 by exact Hge. replace (i - length (pth (thr s t))) with 0 by lia. reflexivity.
  - intros y i Hne Hy Ho Hi Hpre. rewrite EA in Hi, Hpre. rewrite length_app in Hi. simpl in Hi.
    destruct (Nat.lt_ge_cases i (length (pth (thr s t)))) as [Hlt|Hge].
    + rewrite firstn_app in Hpre. replace (i - length (pth (thr s t))) with 0 in Hpre by lia.
      rewrite firstn_O, app_nil_r in Hpre.
      exact (p_own s P t y i (not_eq_sym Hne) Ht Hy Ho Hlt Hpre).
    + exfalso. replace i with (length (pth (thr s t))) in Hpre by lia.
      rewrite firstn_app, Nat.sub_diag, firstn_O, app_nil_r, firstn_all in Hpre.
      apply (Hnp y Hne Hy). exact (prefix_trans _ _ _ (prefix_app _ [true]) Hpre).
  - intros X Hp. rewrite EA in Hp. destruct (prefix_app_one _ _ _ Hp) as [Hp'|Hp']; [exact Hp'|].
    apply app_inj_tail in Hp' as [_ E]. discriminate E.
  - intros c Hc Hco. destruct (p_chunk s P c Hc) as [_ H]. rewrite Hco in H. simpl. lia.
  - intros a Hne Ha. rewrite EA. apply lcp_app_notprefix. exact (Hnp a Hne Ha).
Qed.

(** SUnfork: the path loses its last bit, which is the thread's own side. *)
Lemma pinv_unfork s t k :
  Inv0 true s -> PInv s -> act (thr s t) = true -> td (thr s t) = S k ->
  (forall p F, par (thr s t) = Some (p, F) -> F < k) ->
  (forall x F, act (thr s x) = true -> par (thr s x) = Some (t, F) -> F < k) ->
  (forall c, live s c = true -> co s c = t -> cd s c <= k) -> 1 <= k ->
  PInv (depth_st s t k).
Proof.
  intros I P Ht Htd Hp1 Hp2 Hck Hk. pose proof (p_len s P t Ht) as Hl. rewrite Htd in Hl.
  injection Hl as Hl.
  set (q := firstn (pred k) (pth (thr s t))).
  assert (Eq : pth (th_td (thr s t) k) = q).
  { change (resize (pred k) (pth (thr s t)) = q). apply resize_le. lia. }
  assert (Hlq : length q = pred k) by (unfold q; rewrite length_firstn; lia).
  assert (Hown_last : own_pos s t (pred k)).
  { unfold own_pos. destruct (par (thr s t)) as [[p F]|] eqn:E; [|exact Logic.I].
    pose proof (Hp1 p F eq_refl). lia. }
  assert (EP : pth (thr s t) = q ++ [false]).
  { unfold q. rewrite <- (p_own0 s P t (pred k) Ht Hown_last ltac:(lia)).
    rewrite <- firstn_snoc by lia. replace (S (pred k)) with k by lia.
    rewrite firstn_all2 by lia. reflexivity. }
  assert (Hqp : prefix q (pth (thr s t))) by (rewrite EP; apply prefix_app).
  assert (Hnq : forall y, y <> t -> act (thr s y) = true -> ~ prefix q (pth (thr s y))).
  { intros y Hne Hy Hp. pose proof (ext_true s t y q P (not_eq_sym Hne) Ht Hy EP Hp) as H.
    destruct (p_own s P t y (pred k) (not_eq_sym Hne) Ht Hy Hown_last ltac:(lia)) as [x [Hx Hpx]].
    { fold q. exact H. }
    pose proof (Hp2 x _ Hx Hpx). lia. }
  apply (pinv_thr1 s _ t (th_td (thr s t) k)); try reflexivity; try assumption.
  - intros e Hin. exact (proj1 (j_valid _ _ I e Hin)).
  - rewrite Eq, Hlq. simpl. lia.
  - intros y Hne Hy. rewrite Eq. split; [exact (Hnq y Hne Hy)|].
    intros Hp. exact (p_pf s P y t Hne Hy Ht (prefix_trans _ _ _ Hp Hqp)).
  - intros p F Hp. pose proof (Hp1 p F Hp). rewrite Eq. split; [lia|].
    unfold q. rewrite firstn_firstn. f_equal. lia.
  - intros x F Hx Hp. pose proof (Hp2 x F Hx Hp).
    destruct (p_steal s P x t F Hx Hp) as [_ [H2 _]]. rewrite Eq. split; [simpl; lia|]. split.
    + unfold q. rewrite firstn_firstn. f_equal. lia.
    + unfold q. apply nth_firstn_lt. lia.
  - intros i Ho Hi. rewrite Eq in Hi |- *. unfold q. rewrite nth_firstn_lt by lia.
    apply (p_own0 s P t i Ht Ho). lia.
  - intros y i Hne Hy Ho Hi Hpre. rewrite Eq in Hi, Hpre. unfold q in Hpre.
    rewrite firstn_firstn in Hpre. replace (Nat.min i (pred k)) with i in Hpre by lia.
    exact (p_own s P t y i (not_eq_sym Hne) Ht Hy Ho ltac:(lia) Hpre).
  - intros X Hp. rewrite Eq in Hp. exact (prefix_trans _ _ _ Hp Hqp).
  - intros a Hne Ha. rewrite Eq, EP. symmetry. apply lcp_app_notprefix. exact (Hnq a Hne Ha).
Qed.

(** SSteal: the thief's path is the parent's down to the fork, then the stolen side; no
    running thread is there yet (the deque: [p_own] and the step's "no thief at that fork"). *)
Lemma pinv_steal s p x F b :
  Inv0 true s -> PInv s -> act (thr s p) = true -> act (thr s x) = false -> F < td (thr s p) ->
  (forall y, act (thr s y) = true -> par (thr s y) <> Some (p, F)) ->
  1 <= F -> (forall q G, par (thr s p) = Some (q, G) -> G < F) ->
  PInv (steal_st s p x F b).
Proof.
  intros I P Hp Hx HF Hno H1F HG.
  assert (Hxp : x <> p) by congruence.
  pose proof (p_len s P p Hp) as Hlp.
  assert (Tx : thr (steal_st s p x F b) x = th_new p F b (spath s p F)) by exact (updt_eq _ _ _).
  assert (To : forall y, y <> x -> thr (steal_st s p x F b) y = thr s y).
  { intros y Hne. exact (updt_neq _ _ _ _ Hne). }
  assert (Eco : co (steal_st s p x F b) = co s) by reflexivity.
  assert (Ee : ents (steal_st s p x F b) = ents s) by reflexivity.
  assert (El : live (steal_st s p x F b) = live s) by reflexivity.
  assert (HlX : length (spath s p F) = F).
  { unfold spath. rewrite length_app, length_firstn. simpl. lia. }
  assert (Hownp : own_pos s p (pred F)).
  { unfold own_pos. destruct (par (thr s p)) as [[q G]|] eqn:E; [|exact Logic.I].
    pose proof (HG q G eq_refl). lia. }
  assert (HnP : nth (pred F) (pth (thr s p)) false = false) by exact (p_own0 s P p (pred F) Hp Hownp ltac:(lia)).
  assert (Hnoext : forall y, act (thr s y) = true -> ~ prefix (spath s p F) (pth (thr s y))).
  { intros y Hy Hpre. destruct (Nat.eq_dec y p) as [->|Hyp].
    - unfold spath in Hpre. apply prefix_snoc_inv in Hpre. destruct Hpre as [_ [_ Hn]].
      rewrite length_firstn in Hn. replace (Nat.min (pred F) (length (pth (thr s p)))) with (pred F) in Hn by lia.
      congruence.
    - destruct (p_own s P p y (pred F) (not_eq_sym Hyp) Hp Hy Hownp ltac:(lia) Hpre) as [z [Hz Hpz]].
      replace (S (pred F)) with F in Hpz by lia. exact (Hno z Hz Hpz). }
  assert (Hnoext2 : forall y, act (thr s y) = true -> ~ prefix (pth (thr s y)) (spath s p F)).
  { intros y Hy Hpre. unfold spath in Hpre. destruct (prefix_app_one _ _ _ Hpre) as [H|H].
    - destruct (Nat.eq_dec y p) as [->|Hyp].
      + apply prefix_length in H. rewrite length_firstn in H. lia.
      + exact (p_pf s P y p Hyp Hy Hp (prefix_trans _ _ _ H (prefix_firstn _ _))).
    - apply (Hnoext y Hy). unfold spath. rewrite H. apply prefix_refl. }
  assert (Hyx : forall y, act (thr s y) = true -> y <> x) by congruence.
  constructor.
  - intros y Hy. destruct (Nat.eq_dec y x) as [->|Hne].
    + rewrite Tx. simpl. rewrite HlX. reflexivity.
    + rewrite (To y Hne) in Hy |- *. exact (p_len s P y Hy).
  - intros a c Hac Ha Hc.
    destruct (Nat.eq_dec a x) as [->|Hax]; destruct (Nat.eq_dec c x) as [->|Hcx].
    + contradiction.
    + rewrite Tx. rewrite (To c Hcx) in Hc |- *. exact (Hnoext c Hc).
    + rewrite Tx. rewrite (To a Hax) in Ha |- *. exact (Hnoext2 a Ha).
    + rewrite (To a Hax) in Ha |- *. rewrite (To c Hcx) in Hc |- *. exact (p_pf s P a c Hac Ha Hc).
  - intros y q G Hy Hq. destruct (Nat.eq_dec y x) as [->|Hne].
    + rewrite Tx in Hq |- *. simpl in Hq. injection Hq as <- <-. rewrite (To p (not_eq_sym Hxp)). simpl.
      split; [exact Hp|]. split; [exact H1F|]. split; [exact HF|]. split; [rewrite HlX; lia|].
      split; [|exact HnP]. rewrite firstn_all2 by (rewrite HlX; lia). reflexivity.
    + rewrite (To y Hne) in Hy, Hq |- *. pose proof (p_steal s P y q G Hy Hq) as H.
      rewrite (To q (Hyx q (proj1 H))). exact H.
  - intros y i Hy Ho Hi. destruct (Nat.eq_dec y x) as [->|Hne].
    + exfalso. unfold own_pos in Ho. rewrite Tx in Ho, Hi. simpl in Ho, Hi. rewrite HlX in Hi. lia.
    + unfold own_pos in Ho. rewrite (To y Hne) in Hy, Ho, Hi |- *. exact (p_own0 s P y i Hy Ho Hi).
  - intros a c i Hac Ha Hc Ho Hi Hpre.
    assert (Hw : forall w, act (thr s w) = true -> par (thr s w) = Some (a, S i) ->
                 exists w, act (thr (steal_st s p x F b) w) = true /\
                           par (thr (steal_st s p x F b) w) = Some (a, S i)).
    { intros w Hw1 Hw2. exists w. rewrite (To w (Hyx w Hw1)). auto. }
    destruct (Nat.eq_dec a x) as [->|Hax].
    + exfalso. unfold own_pos in Ho. rewrite Tx in Ho, Hi. simpl in Ho, Hi. rewrite HlX in Hi. lia.
    + unfold own_pos in Ho. rewrite (To a Hax) in Ha, Ho, Hi, Hpre. fold (own_pos s a i) in Ho.
      destruct (Nat.eq_dec c x) as [->|Hcx].
      * rewrite Tx in Hpre. simpl in Hpre.
        apply prefix_snoc_inv in Hpre. destruct Hpre as [Hlt [Hf Hn]].
        rewrite length_firstn in Hlt, Hf, Hn.
        replace (Nat.min i (length (pth (thr s a)))) with i in Hlt, Hf, Hn by lia.
        rewrite HlX in Hlt.
        assert (EX2 : forall j, j <= pred F -> firstn j (spath s p F) = firstn j (pth (thr s p))).
        { intros j Hj. unfold spath. rewrite firstn_app, firstn_firstn, length_firstn.
          replace (j - Nat.min (pred F) (length (pth (thr s p)))) with 0 by lia.
          rewrite firstn_O, app_nil_r. f_equal. lia. }
        destruct (Nat.lt_ge_cases i (pred F)) as [Hi1|Hi1].
        -- assert (EX1 : nth i (spath s p F) false = nth i (pth (thr s p)) false).
           { unfold spath. rewrite app_nth1 by (rewrite length_firstn; lia). apply nth_firstn_lt. lia. }
           assert (Hpp : prefix (firstn i (pth (thr s a)) ++ [true]) (pth (thr s p))).
           { apply (prefix_of_firstn i); [lia|rewrite <- (EX2 i ltac:(lia)); exact Hf|congruence]. }
           destruct (Nat.eq_dec a p) as [->|Hap].
           ++ exfalso. pose proof (p_own0 s P p i Hp Ho ltac:(lia)). congruence.
           ++ destruct (p_own s P a p i Hap Ha Hp Ho Hi Hpp) as [w [Hw1 Hw2]]. exact (Hw w Hw1 Hw2).
        -- assert (Ei : i = pred F) by lia. subst i.
           destruct (Nat.eq_dec a p) as [->|Hap].
           ++ exists x. rewrite Tx. simpl. split; [reflexivity|]. do 2 f_equal. lia.
           ++ exfalso. rewrite (EX2 (pred F) ltac:(lia)) in Hf.
              assert (Hna : nth (pred F) (pth (thr s a)) false = false) by exact (p_own0 s P a _ Ha Ho Hi).
              assert (Hfa : firstn F (pth (thr s a)) = firstn F (pth (thr s p))).
              { replace F with (S (pred F)) by lia.
                rewrite (firstn_snoc (pred F) (pth (thr s a)) Hi), (firstn_snoc (pred F) (pth (thr s p)) ltac:(lia)).
                rewrite Hna, HnP, Hf. reflexivity. }
              destruct (same_then_false F (pth (thr s a)) (pth (thr s p)) Hfa ltac:(lia) ltac:(lia)) as [H|H].
              ** intros j Hj Hj2. apply (p_own0 s P a j Ha); [|exact Hj2].
                 apply (own_pos_mono s a (pred F)); [exact Ho|lia].
              ** intros j Hj Hj2. apply (p_own0 s P p j Hp); [|exact Hj2].
                 apply (own_pos_mono s p (pred F)); [exact Hownp|lia].
              ** exact (p_pf s P a p Hap Ha Hp H).
              ** exact (p_pf s P p a (not_eq_sym Hap) Hp Ha H).
      * rewrite (To c Hcx) in Hc, Hpre. destruct (p_own s P a c i Hac Ha Hc Ho Hi Hpre) as [w [Hw1 Hw2]].
        exact (Hw w Hw1 Hw2).
  - intros c Hc. rewrite El in Hc. rewrite Eco. destruct (p_chunk s P c Hc) as [H1 H2].
    rewrite (To _ (Hyx _ H1)). auto.
  - intros e k L Hin Hw. rewrite Ee in Hin. pose proof (p_lact s P e k L Hin Hw) as H.
    rewrite (To k (Hyx k H)). exact H.
  - intros e k L Hin Hw. rewrite Ee in Hin. rewrite Eco.
    destruct (p_disc s P e k L Hin Hw) as [H|H]; [left; exact H|right].
    pose proof (p_lact s P e k L Hin Hw) as Hk.
    pose proof (proj1 (p_chunk s P _ (proj1 (j_valid _ _ I e Hin)))) as Hc.
    unfold sepd in *. rewrite (To k (Hyx k Hk)), (To _ (Hyx _ Hc)). exact H.
Qed.

(** SJoin: the child's path was the parent's with the stolen side at the fork; the parent
    goes back to the fork's depth and takes the child's chunks and lists. *)
Lemma pinv_join s p x F :
  Inv0 true s -> PInv s -> x <> p -> act (thr s p) = true -> act (thr s x) = true ->
  par (thr s x) = Some (p, F) -> td (thr s p) = S F -> td (thr s x) = S F ->
  (forall y G, act (thr s y) = true -> par (thr s y) <> Some (x, G)) ->
  (forall q G, par (thr s p) = Some (q, G) -> G < F) ->
  (forall c, live s c = true -> (co s c = x \/ co s c = p) -> cd s c <= F) ->
  PInv (join_st s p x F).
Proof.
  intros I P Hxp Hp Hx Hpx Htp Htx Hnx HG Hcd.
  destruct (p_steal s P x p F Hx Hpx) as [_ [H1F [_ [HFx [Hfx Hnp]]]]].
  pose proof (p_len s P p Hp) as Hlp. rewrite Htp in Hlp. injection Hlp as Hlp.
  pose proof (p_len s P x Hx) as Hlx. rewrite Htx in Hlx. injection Hlx as Hlx.
  set (q := firstn (pred F) (pth (thr s p))) in *.
  assert (EX : pth (thr s x) = q ++ [true]).
  { rewrite <- Hfx. symmetry. apply firstn_all2. lia. }
  assert (EP : pth (thr s p) = q ++ [false]).
  { unfold q. rewrite <- Hnp. rewrite <- firstn_snoc by lia. replace (S (pred F)) with F by lia.
    symmetry. apply firstn_all2. lia. }
  assert (Hlq : length q = pred F) by (unfold q; rewrite length_firstn; lia).
  assert (Eq : pth (th_td (thr s p) F) = q).
  { change (resize (pred F) (pth (thr s p)) = q). apply resize_le. lia. }
  assert (Hqp : prefix q (pth (thr s p))) by (rewrite EP; apply prefix_app).
  assert (Hnq : forall y, y <> p -> y <> x -> act (thr s y) = true -> ~ prefix q (pth (thr s y))).
  { intros y Hyp Hyx Hy Hpre. pose proof (ext_true s p y q P (not_eq_sym Hyp) Hp Hy EP Hpre) as H.
    rewrite <- EX in H. exact (p_pf s P x y (not_eq_sym Hyx) Hx Hy H). }
  assert (Tp : thr (join_st s p x F) p = th_td (thr s p) F) by (rewrite join_thr, Nat.eqb_refl; reflexivity).
  assert (Tx : thr (join_st s p x F) x = th_off (thr s x)).
  { rewrite join_thr. destruct (Nat.eqb_spec x p) as [E|_]; [contradiction|]. rewrite Nat.eqb_refl. reflexivity. }
  assert (To : forall y, y <> p -> y <> x -> thr (join_st s p x F) y = thr s y).
  { intros y H1 H2. rewrite join_thr. apply Nat.eqb_neq in H1, H2. rewrite H1, H2. reflexivity. }
  assert (AP : forall w, w <> x ->
            act (thr (join_st s p x F) w) = act (thr s w) /\ par (thr (join_st s p x F) w) = par (thr s w)).
  { intros w Hw. destruct (Nat.eq_dec w p) as [->|Hwp]; [rewrite Tp; split; reflexivity|].
    rewrite (To w Hwp Hw). split; reflexivity. }
  assert (Hact : forall y, act (thr (join_st s p x F) y) = true -> y <> x /\ act (thr s y) = true).
  { intros y Hy. destruct (Nat.eq_dec y x) as [->|Hyx]; [rewrite Tx in Hy; discriminate Hy|].
    split; [exact Hyx|]. rewrite <- (proj1 (AP y Hyx)). exact Hy. }
  assert (Eo : forall y i, y <> x -> own_pos (join_st s p x F) y i <-> own_pos s y i).
  { intros y i Hy. unfold own_pos. rewrite (proj2 (AP y Hy)). tauto. }
  set (mp := fun z => if z =? x then p else z).
  assert (Eco : forall c, co (join_st s p x F) c = mp (co s c)) by reflexivity.
  assert (Hpth : forall z, act (thr s z) = true -> z <> x -> z <> p ->
                 pth (thr (join_st s p x F) z) = pth (thr s z)).
  { intros z _ H1 H2. rewrite (To z H2 H1). reflexivity. }
  (* the separating forks after the join *)
  assert (Hsep : forall a c, act (thr s a) = true -> act (thr s c) = true -> a <> c -> mp a <> mp c ->
            sepd (join_st s p x F) (mp a) (mp c) = sepd s a c).
  { intros a c Ha Hc Hac Hm.
    assert (Mxp : forall z, z = x \/ z = p -> mp z = p).
    { intros z [-> | ->]; unfold mp; [rewrite Nat.eqb_refl; reflexivity|].
      destruct (Nat.eqb_spec p x) as [E|E]; [congruence|reflexivity]. }
    assert (Mo : forall z, z <> x -> mp z = z).
    { intros z H. unfold mp. destruct (Nat.eqb_spec z x); [contradiction|reflexivity]. }
    assert (Pq : forall z, z = x \/ z = p -> exists bb, pth (thr s z) = q ++ [bb]).
    { intros z [-> | ->]; [exists true; exact EX|exists false; exact EP]. }
    assert (Dz : forall z, (z = x \/ z = p) \/ (z <> x /\ z <> p)).
    { intros z. destruct (Nat.eq_dec z x); destruct (Nat.eq_dec z p); tauto. }
    unfold sepd. f_equal.
    destruct (Dz a) as [Ia|[Hax Hap]]; destruct (Dz c) as [Ic|[Hcx Hcp]].
    - exfalso. apply Hm. rewrite (Mxp a Ia), (Mxp c Ic). reflexivity.
    - rewrite (Mxp a Ia), (Mo c Hcx), Tp, Eq, (To c Hcp Hcx). destruct (Pq a Ia) as [bb ->].
      symmetry. apply lcp_app_notprefix. exact (Hnq c Hcp Hcx Hc).
    - rewrite (Mo a Hax), (Mxp c Ic), Tp, Eq, (To a Hap Hax). destruct (Pq c Ic) as [bb ->].
      rewrite (lcp_sym _ (q ++ _)), (lcp_sym _ q). symmetry. apply lcp_app_notprefix.
      exact (Hnq a Hap Hax Ha).
    - rewrite (Mo a Hax), (Mo c Hcx), (To a Hap Hax), (To c Hcp Hcx). reflexivity. }
  constructor.
  - intros y Hy. destruct (Hact y Hy) as [Hyx Hy']. destruct (Nat.eq_dec y p) as [->|Hyp].
    + rewrite Tp. change (F = S (length (pth (th_td (thr s p) F)))). rewrite Eq, Hlq. lia.
    + rewrite (To y Hyp Hyx). exact (p_len s P y Hy').
  - intros a c Hac Ha Hc. destruct (Hact a Ha) as [Hax Ha']. destruct (Hact c Hc) as [Hcx Hc'].
    destruct (Nat.eq_dec a p) as [->|Hap]; destruct (Nat.eq_dec c p) as [->|Hcp].
    + contradiction.
    + rewrite Tp, Eq, (To c Hcp Hcx). exact (Hnq c Hcp Hcx Hc').
    + rewrite Tp, Eq, (To a Hap Hax). intros H. exact (p_pf s P a p Hap Ha' Hp (prefix_trans _ _ _ H Hqp)).
    + rewrite (To a Hap Hax), (To c Hcp Hcx). exact (p_pf s P a c Hac Ha' Hc').
  - intros y q0 G Hy Hq. destruct (Hact y Hy) as [Hyx Hy']. rewrite (proj2 (AP y Hyx)) in Hq.
    destruct (p_steal s P y q0 G Hy' Hq) as [H1 [H2 [H3 [H4 [H5 H6]]]]].
    assert (Hq0x : q0 <> x) by (intros ->; exact (Hnx y G Hy' Hq)).
    destruct (Nat.eq_dec y p) as [->|Hyp].
    + assert (Hq0p : q0 <> p) by exact (par_neq s p q0 G P Hp Hq).
      pose proof (HG q0 G Hq) as HGF.
      rewrite Tp, (To q0 Hq0p Hq0x), Eq. split; [exact H1|]. split; [exact H2|]. split; [exact H3|].
      split; [lia|]. split; [|exact H6]. rewrite <- H5. unfold q. rewrite firstn_firstn. f_equal. lia.
    + rewrite (To y Hyp Hyx). destruct (Nat.eq_dec q0 p) as [->|Hq0p].
      * assert (HGF : G <> F).
        { intros ->. apply (p_pf s P x y (not_eq_sym Hyx) Hx Hy'). rewrite EX. unfold q. rewrite <- H5.
          apply prefix_firstn. }
        rewrite Tp, Eq. simpl. rewrite Htp in H3.
        split; [exact H1|]. split; [exact H2|]. split; [lia|]. split; [exact H4|]. split.
        -- rewrite H5. unfold q. rewrite firstn_firstn. f_equal. f_equal. lia.
        -- unfold q. rewrite nth_firstn_lt by lia. exact H6.
      * rewrite (To q0 Hq0p Hq0x). repeat split; assumption.
  - intros y i Hy Ho Hi. destruct (Hact y Hy) as [Hyx Hy']. rewrite (Eo y i Hyx) in Ho.
    destruct (Nat.eq_dec y p) as [->|Hyp].
    + rewrite Tp, Eq in *. rewrite Hlq in Hi. unfold q. rewrite nth_firstn_lt by lia.
      exact (p_own0 s P p i Hp Ho ltac:(lia)).
    + rewrite (To y Hyp Hyx) in Hi |- *. exact (p_own0 s P y i Hy' Ho Hi).
  - intros a c i Hac Ha Hc Ho Hi Hpre. destruct (Hact a Ha) as [Hax Ha']. destruct (Hact c Hc) as [Hcx Hc'].
    rewrite (Eo a i Hax) in Ho.
    assert (Hw : forall w, act (thr s w) = true -> par (thr s w) = Some (a, S i) -> w <> x ->
                 exists w, act (thr (join_st s p x F) w) = true /\
                           par (thr (join_st s p x F) w) = Some (a, S i)).
    { intros w Hw1 Hw2 Hwx. exists w. destruct (AP w Hwx) as [E1 E2]. rewrite E1, E2. auto. }
    destruct (Nat.eq_dec a p) as [->|Hap].
    + rewrite Tp, Eq in Hi, Hpre. rewrite Hlq in Hi.
      assert (Hcp : c <> p) by congruence. rewrite (To c Hcp Hcx) in Hpre.
      unfold q in Hpre. rewrite firstn_firstn in Hpre. replace (Nat.min i (pred F)) with i in Hpre by lia.
      destruct (p_own s P p c i Hac Hp Hc' Ho ltac:(lia) Hpre) as [w [Hw1 Hw2]].
      apply (Hw w Hw1 Hw2). intros ->. rewrite Hpx in Hw2. injection Hw2 as E. lia.
    + rewrite (To a Hap Hax) in Hi, Hpre. destruct (Nat.eq_dec c p) as [->|Hcp].
      * rewrite Tp, Eq in Hpre. pose proof (prefix_trans _ _ _ Hpre Hqp) as Hpre'.
        destruct (p_own s P a p i Hap Ha' Hp Ho Hi Hpre') as [w [Hw1 Hw2]].
        apply (Hw w Hw1 Hw2). intros ->. rewrite Hpx in Hw2. injection Hw2 as E. congruence.
      * rewrite (To c Hcp Hcx) in Hpre. destruct (p_own s P a c i Hac Ha' Hc' Ho Hi Hpre) as [w [Hw1 Hw2]].
        apply (Hw w Hw1 Hw2). intros ->. rewrite Hpx in Hw2. injection Hw2 as E. congruence.
  - intros c Hc. change (live s c = true) in Hc. rewrite Eco. unfold mp.
    destruct (p_chunk s P c Hc) as [H1 H2].
    destruct (Nat.eqb_spec (co s c) x) as [E|E].
    + rewrite Tp. simpl. split; [exact Hp|]. apply Hcd; [exact Hc|left; exact E].
    + destruct (Nat.eq_dec (co s c) p) as [E'|E'].
      * rewrite E', Tp. simpl. split; [exact Hp|]. apply Hcd; [exact Hc|right; exact E'].
      * rewrite (To _ E' E). auto.
  - intros e k L Hin Hw. change (In e (map (join_place x p) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [e0 [<- He0]]. unfold join_place in Hw.
    destruct (ew e0) as [k0 L0|k0 d0|k0 d0|k0 d0 u0] eqn:E0; try (rewrite E0 in Hw; discriminate Hw).
    pose proof (p_lact s P e0 k0 L0 He0 E0) as Hk0.
    destruct (Nat.eqb_spec k0 x) as [->|Hk0x].
    + simpl in Hw. injection Hw as <- <-. rewrite Tp. exact Hp.
    + rewrite E0 in Hw. injection Hw as <- <-. rewrite (proj1 (AP k0 Hk0x)). exact Hk0.
  - intros e k L Hin Hw. change (In e (map (join_place x p) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [e0 [<- He0]].
    rewrite (proj1 (join_place_ec x p e0)), Eco.
    assert (Hw' : ew (join_place x p e0) = PList k L) by exact Hw.
    unfold join_place in Hw.
    destruct (ew e0) as [k0 L0|k0 d0|k0 d0|k0 d0 u0] eqn:E0; try (rewrite E0 in Hw; discriminate Hw).
    assert (Ek : k = mp k0 /\ L = L0).
    { unfold mp. destruct (Nat.eqb_spec k0 x) as [->|Hk0x].
      - simpl in Hw. injection Hw as <- <-. split; reflexivity.
      - rewrite E0 in Hw. injection Hw as <- <-. split; reflexivity. }
    destruct Ek as [-> ->].
    pose proof (p_lact s P e0 k0 L0 He0 E0) as Hk0.
    pose proof (proj1 (p_chunk s P _ (proj1 (j_valid _ _ I e0 He0)))) as Hc0.
    destruct (p_disc s P e0 k0 L0 He0 E0) as [H|H]; [left; rewrite H; reflexivity|].
    destruct (Nat.eq_dec (mp (co s (ec e0))) (mp k0)) as [E|E]; [left; exact E|right].
    destruct (Nat.eq_dec k0 (co s (ec e0))) as [E'|E']; [exfalso; apply E; rewrite E'; reflexivity|].
    rewrite (Hsep k0 (co s (ec e0)) Hk0 Hc0 E' (not_eq_sym E)). exact H.
Qed.

Lemma ent_old s e k L :
  PInv s -> In e (ents s) -> ew e = PList k L ->
  act (thr s k) = true /\ (co s (ec e) = k \/ L <= sepd s k (co s (ec e))).
Proof. intros P Hin Hw. exact (conj (p_lact s P e k L Hin Hw) (p_disc s P e k L Hin Hw)). Qed.

Lemma in_rest {A} (x : A) l1 l2 e l : l = l1 ++ e :: l2 -> In x (l1 ++ l2) -> In x l.
Proof. intros -> H. apply in_mid. right. exact H. Qed.

Lemma in_hole {A} (e : A) l1 l2 l : l = l1 ++ e :: l2 -> In e l.
Proof. intros ->. apply in_elt. Qed.

Lemma pinv_step s s' : Inv0 true s -> PInv s -> step true true true s s' -> PInv s'.
Proof.
  intros I P St.
  assert (Hval : forall e, In e (ents s) -> live s (ec e) = true) by (intros e Hin; exact (proj1 (j_valid _ _ I e Hin))).
  destruct St.
  - (* SAlloc *) apply (pinv_shape s _ P); [reflexivity| |].
    + intros c Hc. change (updb (live s) n true c = true) in Hc.
      change (act (thr s (updn (co s) n t c)) = true /\ updn (cd s) n k c <= td (thr s (updn (co s) n t c))).
      destruct (Nat.eq_dec c n) as [->|Hne]; [rewrite !updn_eq; split; assumption|].
      rewrite updb_neq in Hc by exact Hne. rewrite !updn_neq by exact Hne. exact (p_chunk s P c Hc).
    + intros e k0 L Hin Hw. change (In e (ents s)) in Hin.
      assert (Hne : ec e <> n) by (intros E; rewrite <- E, Hval in H by exact Hin; discriminate H).
      change (act (thr s k0) = true /\ (updn (co s) n t (ec e) = k0 \/ L <= sepd s k0 (updn (co s) n t (ec e)))).
      rewrite updn_neq by exact Hne. exact (ent_old s e k0 L P Hin Hw).
  - (* SAdd *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros e k0 L0 Hin Hw. destruct Hin as [<-|Hin]; [|exact (ent_old s e k0 L0 P Hin Hw)].
    simpl in Hw. injection Hw as <- <-. simpl. destruct H0 as [Hk [[Ho HL]|[Hne [_ HL]]]].
    + split; [exact Hk|]. destruct Ho as [Ho|Ho]; [left; exact Ho|right; lia].
    + split; [exact Hk|right; exact HL].
  - (* SPromote *) apply (pinv_shape s _ P); [reflexivity| |].
    + intros c' Hc'. change (live s c' = true) in Hc'.
      change (act (thr s (co s c')) = true /\ updn (cd s) c k c' <= td (thr s (co s c'))).
      destruct (p_chunk s P c' Hc') as [H1 H2]. split; [exact H1|].
      destruct (Nat.eq_dec c' c) as [->|Hne]; [rewrite updn_eq; lia|rewrite updn_neq by exact Hne; exact H2].
    + intros e k0 L Hin Hw. exact (ent_old s e k0 L P Hin Hw).
  - (* SMoveList *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k0 L0 Hin Hw. change (In x (l1 ++ with_place e (PList k L') :: l2)) in Hin.
    apply in_mid in Hin. destruct Hin as [->|Hin].
    + simpl in Hw. injection Hw as <- <-.
      destruct (ent_old s e k L P (in_hole e l1 l2 _ H) H0)
        as [H2 [H3|H3]]; simpl; [split; [exact H2|left; exact H3]|split; [exact H2|right; lia]].
    + exact (ent_old s x k0 L0 P (in_rest x l1 l2 e _ H Hin) Hw).
  - (* SClearList *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k0 L0 Hin Hw. exact (ent_old s x k0 L0 P (in_rest x l1 l2 e _ H Hin) Hw).
  - (* SPush *) apply (pinv_shape s _ P); [intros y; apply shape_updt; reflexivity|exact (p_chunk s P)|].
    intros e k L Hin Hw. exact (ent_old s e k L P Hin Hw).
  - (* STake *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k L Hin Hw. change (In x (map (take_place t d) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. rewrite (proj1 (take_place_ec t d y)).
    unfold take_place in Hw. destruct (ew y) as [k1 L1|k1 d1|k1 d1|k1 d1 u1] eqn:Ey;
      try (rewrite Ey in Hw; discriminate Hw).
    destruct ((k1 =? t) && (L1 =? d)); [discriminate Hw|]. 
    exact (ent_old s y k L P Hy Hw).
  - (* SGrainRead *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k0 L0 Hin Hw. change (In x (l1 ++ with_place e (PHeld k d) :: l2)) in Hin.
    apply in_mid in Hin. destruct Hin as [->|Hin]; [discriminate Hw|].
    exact (ent_old s x k0 L0 P (in_rest x l1 l2 e _ H Hin) Hw).
  - (* SGrainClear *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k0 L0 Hin Hw. exact (ent_old s x k0 L0 P (in_rest x l1 l2 e _ H Hin) Hw).
  - (* SGrainOut *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k0 L0 Hin Hw. change (In x (l1 ++ with_place e (POut k d u) :: l2)) in Hin.
    apply in_mid in Hin. destruct Hin as [->|Hin]; [discriminate Hw|].
    exact (ent_old s x k0 L0 P (in_rest x l1 l2 e _ H Hin) Hw).
  - (* SCommit *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k L Hin Hw. change (In x (map (commit_place t (fd f)) (ents s))) in Hin.
    apply in_map_iff in Hin. destruct Hin as [y [<- Hy]]. rewrite (proj1 (commit_place_ec t (fd f) y)).
    unfold commit_place in Hw. destruct (ew y) as [k1 L1|k1 d1|k1 d1|k1 d1 u1] eqn:Ey;
      try (rewrite Ey in Hw; discriminate Hw).
    + exact (ent_old s y k L P Hy Hw).
    + destruct ((k1 =? t) && (d1 =? fd f)) eqn:B; [|rewrite Ey in Hw; discriminate Hw].
      simpl in Hw. injection Hw as <- <-. apply andb_true_iff in B. destruct B as [B _].
      apply Nat.eqb_eq in B. subst k1.
      destruct (j_window _ _ I y t d1 Hy ltac:(rewrite Ey; reflexivity)) as [Hco _].
      split; [exact (act_of_stk s t f r I H)|left; exact Hco].
  - (* SPop *) apply (pinv_shape s _ P); [intros y; apply shape_updt; reflexivity|exact (p_chunk s P)|].
    intros e k L Hin Hw. exact (ent_old s e k L P Hin Hw).
  - (* SGcBegin *) apply (pinv_shape s _ P); [intros y; apply shape_updt; reflexivity|exact (p_chunk s P)|].
    intros e k L Hin Hw. exact (ent_old s e k L P Hin Hw).
  - (* SGcMove *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k0 L0 Hin Hw. change (In x (l1 ++ mkE (eo e) n (gen s n) (ew e) :: l2)) in Hin.
    apply in_mid in Hin. destruct Hin as [->|Hin].
    + simpl in Hw. rewrite H1 in Hw. injection Hw as <- <-. simpl.
      split; [exact (act_of_gc s t m I H)|left; exact H7].
    + exact (ent_old s x k0 L0 P (in_rest x l1 l2 e _ H0 Hin) Hw).
  - (* SGcDrop *) apply (pinv_shape s _ P); [reflexivity|exact (p_chunk s P)|].
    intros x k0 L0 Hin Hw. exact (ent_old s x k0 L0 P (in_rest x l1 l2 e _ H0 Hin) Hw).
  - (* SGcFree *) apply (pinv_shape s _ P); [reflexivity| |].
    + intros c' Hc'. change (updb (live s) c false c' = true) in Hc'.
      destruct (Nat.eq_dec c' c) as [->|Hne]; [rewrite updb_eq in Hc'; discriminate Hc'|].
      rewrite updb_neq in Hc' by exact Hne. exact (p_chunk s P c' Hc').
    + intros e k L Hin Hw. exact (ent_old s e k L P Hin Hw).
  - (* SGcEnd *) apply (pinv_shape s _ P); [intros y; apply shape_updt; reflexivity|exact (p_chunk s P)|].
    intros e k L Hin Hw. exact (ent_old s e k L P Hin Hw).
  - (* SCcFree *) apply (pinv_shape s _ P); [reflexivity| |].
    + intros c' Hc'. change (updb (live s) c false c' = true) in Hc'.
      destruct (Nat.eq_dec c' c) as [->|Hne]; [rewrite updb_eq in Hc'; discriminate Hc'|].
      rewrite updb_neq in Hc' by exact Hne. exact (p_chunk s P c' Hc').
    + intros e k L Hin Hw. exact (ent_old s e k L P Hin Hw).
  - (* SFork *) exact (pinv_fork s t I P H).
  - (* SUnfork *) exact (pinv_unfork s t k I P H H1 H2 H3 H4 H5).
  - (* SSteal *) exact (pinv_steal s p x F b I P H H0 H1 H3 H4 H5).
  - (* SJoin *) exact (pinv_join s p x F I P H H0 H1 H2 H3 H4 H8 H9 H10).
Qed.

(** ** The invariant of the model: the multi model's and this one together *)

Record Inv (route : bool) (s : state) : Prop := { i_base : Inv0 route s; i_paths : PInv s }.

Definition i_valid route s (I : Inv route s) := j_valid route s (i_base route s I).
Definition i_count route s (I : Inv route s) := j_count route s (i_base route s I).
Definition i_window route s (I : Inv route s) := j_window route s (i_base route s I).
Definition i_floor route s (I : Inv route s) := j_floor route s (i_base route s I).
Definition i_gc route s (I : Inv route s) := j_gc route s (i_base route s I).
Definition i_tosp route s (I : Inv route s) := j_tosp route s (i_base route s I).
Definition i_idle route s (I : Inv route s) := j_idle route s (i_base route s I).
Definition i_depth route s (I : Inv route s) := j_depth route s (i_base route s I).

Lemma window_floor s e t d :
  Inv true s -> In e (ents s) -> fwin (ew e) = Some (t, d) ->
  co s (ec e) = t /\ cd s (ec e) < floor (thr s t).
Proof. intros I. exact (window_floor0 s e t d (i_base _ _ I)). Qed.

Lemma inv_step route keep own s s' :
  route = true -> keep = true -> own = true ->
  Inv route s -> step route keep own s s' -> Inv route s'.
Proof.
  intros Hr Hk Ho [I P] Hs. subst route keep own. split.
  - exact (inv0_step s s' I (T1_of s I P) (S_of s I P) Hs).
  - exact (pinv_step s s' I P Hs).
Qed.

Lemma inv_reach route keep own s0 s :
  route = true -> keep = true -> own = true ->
  Inv route s0 -> reach route keep own s0 s -> Inv route s.
Proof.
  intros Hr Hk Ho I0 R. induction R as [|s s' R IH Hs]; [exact I0|].
  exact (inv_step route keep own s s' Hr Hk Ho IH Hs).
Qed.

(** ** The theorems of this extension *)

(** T1, both clauses, in every state the invariant holds in (every reachable one): when
    thread t is at depth d with a parallel clear of depth d on top of its stack (the state
    in which STake may run), every entry of t's list at depth d points into a chunk of t's
    own chain of depth <= d.  It is no longer a premise of STake. *)
Theorem T1_holds s t f r e :
  Inv true s -> stk (thr s t) = f :: r -> td (thr s t) = fd f ->
  In e (ents s) -> ew e = PList t (fd f) -> co s (ec e) = t /\ cd s (ec e) <= fd f.
Proof. intros [I P]. exact (T1_of s I P t f r e). Qed.

Theorem T1_reach s0 s t f r e :
  Inv true s0 -> reach true true true s0 s -> stk (thr s t) = f :: r -> td (thr s t) = fd f ->
  In e (ents s) -> ew e = PList t (fd f) -> co s (ec e) = t /\ cd s (ec e) <= fd f.
Proof.
  intros I0 R. exact (T1_holds s t f r e (inv_reach true true true s0 s eq_refl eq_refl eq_refl I0 R)).
Qed.

(** C4 in the form of proofs/weakcells-forward, now derived from the deque's scope rule and
    the paths: a collection of thread t claims only depths below every fork that separates
    t from another running thread. *)
Theorem scope_below_forks s t m y :
  Inv true s -> gc (thr s t) = Some m -> act (thr s y) = true -> y <> t -> sepd s t y < m.
Proof. intros [I P]. exact (scope_sep s t m y I P). Qed.

(** Lemma S, for every thread's collection, at entry level: an entry into a chunk in the
    collection's from-space (its own chain, depth >= m) is in a list the collection walks
    (the collecting thread's, at depth >= m) or is shallower than m, so shallower than the
    chunk.  In particular no other thread's list has an entry into the chunk at a depth
    >= m. *)
Theorem lemma_S s t m c e k L :
  Inv true s -> gc (thr s t) = Some m -> live s c = true -> co s c = t -> m <= cd s c ->
  In e (ents s) -> ec e = c -> ew e = PList k L -> (k = t /\ m <= L) \/ L < m.
Proof. intros [I P]. exact (S_of s I P t m c e k L). Qed.

(** So the free premise of the multi model ("no list entry of any thread into the chunk")
    follows from the two this model keeps: isPinnedInFreedChunk (no entry of a walked list)
    and G (no list entry shallower than the chunk). *)
Theorem free_premise s t m c :
  Inv true s -> gc (thr s t) = Some m -> live s c = true -> co s c = t -> m <= cd s c ->
  (forall e L, In e (ents s) -> ec e = c -> ew e = PList t L -> m <= L -> False) ->
  (forall e k L, In e (ents s) -> ec e = c -> ew e = PList k L -> L < cd s c -> False) ->
  forall e, In e (ents s) -> ec e = c -> is_list (ew e) = false.
Proof.
  intros I Hm Hl Hco Hmc Hw HG e Hin Hec. destruct (ew e) as [k L| | |] eqn:Ew; try reflexivity.
  exfalso. destruct (lemma_S s t m c e k L I Hm Hl Hco Hmc Hin Hec Ew) as [[-> HmL]|HLm].
  - exact (Hw e L Hin Hec Ew HmL).
  - apply (HG e k L Hin Hec Ew). lia.
Qed.

(** No heap deeper than its thread, and the lists' depth discipline, in every reachable
    state. *)
Theorem chunk_depth s c :
  Inv true s -> live s c = true -> act (thr s (co s c)) = true /\ cd s c <= td (thr s (co s c)).
Proof. intros [_ P]. exact (p_chunk s P c). Qed.

Theorem list_discipline s e k L :
  Inv true s -> In e (ents s) -> ew e = PList k L -> co s (ec e) = k \/ L <= sepd s k (co s (ec e)).
Proof. intros [_ P]. exact (p_disc s P e k L). Qed.
