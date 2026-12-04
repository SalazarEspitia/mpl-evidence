(** * Change (b), second reading: the grain also holds back an object shallower than the clear.

    Added on 2026-12-03 (FIX-NOTES.md).  FixB.v reads change (b) as "clear an entry deeper
    than its object"; the model's runs show that is safe for the collection, but in the code it
    clears the suspect bit early (FIX-NOTES.md).  This file models the other reading, which
    keeps the suspect bit: in [clear_suspect_par_safe] an object is "not ready" when
    [(PIN_ANY && ud < D) || dX < D], and its entry goes to the output for [min(ud, dX)]
    ([dX] for an unpinned object).  The walk is as the code has it (entry at [u]).

    In the model: a grain output above the object stays as it was ([SGrainOut] with
    [ud <= dX]); an output at [ud > dX] is replaced by [B2_grainobj], an output at [dX].

    Result ([S_fails_b2]): without a premise on the scheduler, lemma S and [out_not_copied]
    are false under this reading.  The run is Walk.v's: after the walk, E joins, W takes its
    clear set at depth 2 and the grain holds X back to the output for its depth 1; with the
    output out, W collects depths 1..2 and copies X (unpinnable: its pin is at 2).  The
    output at [dX] does not keep X from being copied; only an output strictly above [dX]
    does (FixB.v's [depth_b]), and that is what change (a) gives (Fix.v). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From WCF Require Import Model FixB.
From WCF Require Cap Walk.

(** The grain steps this reading excludes: an output deeper than its object. *)
Definition grain_bad2 (s s' : state) : Prop :=
  exists l1 l2 t D e o ud,
    ents s = l1 ++ (mkloc KCS t D, e) :: l2 /\ wd s (ea e) = WObj o (Some ud) /\
    s' = set_ents s (l1 ++ (mkloc KOut t ud, e) :: l2) /\ cdep (chunk_of s (ea e)) < ud.

Definition held_back (pin : option nat) (dX : nat) : Prop :=
  match pin with None => True | Some ud => dX < ud end.

Inductive stepb2 : state -> state -> Prop :=
| B2_step s s' : step Cap.wb_none s s' -> ~ grain_bad2 s s' -> stepb2 s s'
| B2_WBE s t a o pin b u L :
    active s t -> wd s a = WObj o pin -> cst (chunk_of s a) = Live ->
    (cown (chunk_of s a) = t \/ cdep (chunk_of s a) <= fd s t (cown (chunk_of s a))) ->
    cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
    fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
    u = Cap.cap s t a (lca (clab (chunk_of s b)) (clab (chunk_of s a))) ->
    newpin pin u <= L -> L <= u ->
    stepb2 s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                   ((mkloc KList t L, mkent a o) :: ents s) (gc s) (fresh s))
| B2_walk s t r a o pin u :
    active s t -> cst (chunk_of s r) = Live -> cown (chunk_of s r) <> t ->
    fd s t (cown (chunk_of s r)) < cdep (chunk_of s r) ->
    u <= Cap.cap s t r (lca (path s t) (clab (chunk_of s r))) ->
    wd s a = WObj o pin -> cst (chunk_of s a) = Live -> Walk.in_chain s (cown (chunk_of s r)) a ->
    stepb2 s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                   ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s))
| B2_walkwb s t r b a o pin u :
    active s t -> cst (chunk_of s r) = Live -> Walk.in_chain s t r ->
    cst (chunk_of s b) = Live -> cown (chunk_of s b) <> t ->
    fd s t (cown (chunk_of s b)) < cdep (chunk_of s b) ->
    u <= Cap.cap s t r (lca (clab (chunk_of s b)) (clab (chunk_of s r))) ->
    wd s a = WObj o pin -> cst (chunk_of s a) = Live -> Walk.in_chain s (cown (chunk_of s r)) a ->
    stepb2 s (mkst (thr s) (chk s) (ach s) (upd (wd s) a (WObj o (Some (newpin pin u))))
                   ((mkloc KHeldE t u, mkent a o) :: ents s) (gc s) (fresh s))
| B2_grainobj s l1 l2 t D e o pin :
    (** not ready because the object is above the clear: to the output for its own depth *)
    ents s = l1 ++ (mkloc KCS t D, e) :: l2 -> wd s (ea e) = WObj o pin ->
    cdep (chunk_of s (ea e)) < D -> held_back pin (cdep (chunk_of s (ea e))) ->
    stepb2 s (set_ents s (l1 ++ (mkloc KOut t (cdep (chunk_of s (ea e))), e) :: l2)).

Inductive reachableb2 : state -> Prop :=
| rb2_init : reachableb2 s0
| rb2_step s s' : reachableb2 s -> stepb2 s s' -> reachableb2 s'.

(** The run: Walk.v's [w6], E joins ([y7]), W takes its clear set at depth 2, the grain holds X
    (depth 1, pinned at 2) back to the output for depth 1. *)
Definition z8 := set_ents y7 (map (take_ent 0 2) (ents y7)).
Definition z9 := set_ents z8 ([] ++ (mkloc KOut 0 (cdep (chunk_of z8 0)), mkent 0 0) :: []).

Lemma rz9 : reachableb2 z9.
Proof.
  assert (H1 : reachableb2 Walk.w1).
  { eapply rb2_step; [apply rb2_init | apply B2_step; [apply (SAlloc _ s0 0); b_act | b_ok]]. }
  assert (H2 : reachableb2 Walk.w2).
  { eapply rb2_step; [exact H1 | apply B2_step; [apply (SForkLocal _ Walk.w1 0 [] false); b_cmp | b_ok]]. }
  assert (H3 : reachableb2 Walk.w3).
  { eapply rb2_step; [exact H2 | apply B2_step; [apply (SForkSteal _ Walk.w2 0 1 [false]); b_cmp | b_ok]]. }
  assert (H4 : reachableb2 Walk.w4).
  { eapply rb2_step; [exact H3 | apply B2_step; [apply (SAlloc _ Walk.w3 1); b_act | b_ok]]. }
  assert (H5 : reachableb2 Walk.w5).
  { eapply rb2_step; [exact H4|]. apply (B2_walk Walk.w4 0 1 0 0 None 2).
    - b_act. - b_cmp. - vm_compute; discriminate. - b_ltc. - b_lec. - b_cmp. - b_cmp.
    - right. b_lec. }
  assert (H6 : reachableb2 Walk.w6).
  { eapply rb2_step; [exact H5 | apply B2_step; [apply (SEnt2 _ Walk.w5 [] [] 0 2 (mkent 0 0)); b_cmp | b_ok]]. }
  assert (H7 : reachableb2 y7).
  { eapply rb2_step; [exact H6 | apply B2_step; [apply (SJoinSteal _ Walk.w6 0 1 [false]) | b_ok]];
      [b_cmp | b_cmp | b_no_out]. }
  assert (H8 : reachableb2 z8).
  { eapply rb2_step; [exact H7 | apply B2_step; [apply STake | b_ok]]. }
  eapply rb2_step; [exact H8|]. apply (B2_grainobj z8 [] [] 0 2 (mkent 0 0) 0 (Some 2)).
  - b_cmp. - b_cmp. - b_ltc. - cbn [held_back]. b_ltc.
Qed.

Lemma z_only_thread_0 : forall x, x <> 0 -> thr z9 x = None.
Proof. intros [|[|x]] H; [contradiction | b_cmp | b_cmp]. Qed.

Lemma zpre9 : collect_pre z9 0 1 [0] [].
Proof.
  split; [b_act|]. split; [b_not_busy|]. split.
  - split; [lia|]. split; [b_lec|]. intros d _ _ x Hx Ha. exfalso. apply Ha. apply z_only_thread_0. exact Hx.
  - split; [|intros a []]. intros a [<-|[]]. unfold copyable.
    split; [b_cmp|]. split; [b_cmp|]. split; [b_lec|]. split; [b_lec|].
    exists 0, (Some 2). split; [b_cmp | cbn [unpinnable]; b_lec].
Qed.

(** Lemma S and [out_not_copied] fail under this reading, with no premise on the scheduler:
    the collection copies X while its entry is in a grain's output (at X's own depth). *)
Theorem S_fails_b2 : exists s T m cp up a l e,
  reachableb2 s /\ collect_pre s T m cp up /\ In a cp /\ In (l, e) (ents s) /\ ea e = a /\
  lk l = KOut /\ lL l = cdep (chunk_of s a) /\ walkedb T m l = false.
Proof.
  exists z9, 0, 1, [0], [], 0, (mkloc KOut 0 1), (mkent 0 0).
  split; [exact rz9|]. split; [exact zpre9|]. split; [left; reflexivity|].
  split; [vm_compute; left; reflexivity|]. split; [reflexivity|]. split; [reflexivity|].
  split; b_cmp.
Qed.
