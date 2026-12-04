(** * Concrete runs of Protocol.v.

    On main ([fx] = false): an add lands on a forwarding pointer (the collection forwarded the
    copy the reader pinned), and, in issue 287's shape, the reader's decheck, pin and add land
    on a freed chunk.  With PR 52 ([fx] = true): runs that show the theorems are not vacuous
    (the reader follows a forwarding pointer written in the window and adds on the copy; issue
    287's schedule waits and keeps o). *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From A1W Require Import Protocol.

Lemma reach_front fx s0 s1 s : step fx s0 s1 -> reach fx s1 s -> reach fx s0 s.
Proof.
  intros H R. induction R.
  - eapply RS; [apply R0 | exact H].
  - eapply RS; eauto.
Qed.

(** o (object 7) at address 0, in r's field; the owner's root holds it or not. *)
Definition o0 := 7.
Definition s_init (rt : option addr) : st :=
  mkSt (fun c => c =? 0) (fun c => if c =? 0 then WObj o0 false None else WNone)
       (fun _ => false) (fun _ => false) (fun _ => false) (fun _ => 0)
       (Some 0) rt [] 0 RIdle GIdle 0 false.

Lemma s_init_ok rt : rt = None \/ rt = Some 0 -> Init o0 (s_init rt).
Proof.
  intros Hrt. constructor; cbn; auto.
  all: try (exists false, None; split; [reflexivity | congruence]).
  all: try (intros y Hy; destruct (Nat.eqb_spec y 0); [lia | reflexivity]).
  all: try (destruct Hrt; subst; auto).
Qed.

(** One step forward, the premises checked by computation. *)
Tactic Notation "go" uconstr(c) :=
  eapply reach_front; [eapply c; cbn; first [reflexivity | exact I | discriminate | auto] |].

(** Main: the reader pins o between the root relocation's header read and its plain store of
    the forwarding pointer; the add then lands on the forwarding pointer.  (check.py finds the
    same run.) *)
Theorem main_add_on_forwarded :
  exists s, reach false (s_init (Some 0)) s /\ rp s = RAdd 0 /\ wd s 0 = WFwd 1 0 /\ cur s = 1 /\
            ~ (exists b pn, wd s 0 = WObj o0 b pn).
Proof.
  eexists. split.
  { go (R_enter false).
    go (R_load false _ 0).
    go (R_decheck false _ 0).
    go (R_hdr_manage false _ 0).
    go (R_racy_pin false _ 0 0).
    go (R_pin_read false _ 0).
    go (O_clear false).
    go (G_begin false).
    go (G_walk false).
    go (G_trace_skip false).
    go (G_root_read false _ 0).
    go (G_rrel_read false _ 0).
    go (R_cas_ok false _ 0 (WObj o0 false None) 1).
    go (R_rem false _ 0).
    go (R_test false _ 0).
    go (G_rcopy false _ 0 (WObj o0 false None) 1).
    go (G_rstore false _ 0 1).
    apply R0. }
  cbn. repeat split. intros [b [pn H]]. discriminate H.
Qed.

(** Main, issue 287: o is not rooted; the owner overwrites r's field and collects between the
    reader's load and its decheck.  The chunk is freed; decheck, the pin's CAS and the add then
    work on the freed chunk. *)
Theorem main_decheck_on_freed :
  exists s, reach false (s_init None) s /\ rp s = RLoaded 0 /\ live s 0 = false.
Proof.
  eexists. split.
  { go (R_enter false).
    go (R_load false _ 0).
    go (O_clear false).
    go (G_begin false).
    go (G_walk false).
    go (G_trace_skip false).
    go (G_root_skip false).
    go (G_free false).
    apply R0. }
  cbn. split; reflexivity.
Qed.

Theorem main_add_on_freed :
  exists s, reach false (s_init None) s /\ rp s = RAdd 0 /\ live s 0 = false.
Proof.
  eexists. split.
  { go (R_enter false).
    go (R_load false _ 0).
    go (O_clear false).
    go (G_begin false).
    go (G_walk false).
    go (G_trace_skip false).
    go (G_root_skip false).
    go (G_free false).
    go (R_decheck false _ 0).
    go (R_hdr_manage false _ 0).
    go (R_racy_pin false _ 0 0).
    go (R_pin_read false _ 0).
    go (R_cas_ok false _ 0 WNone 1).
    go (R_rem false _ 0).
    go (R_test false _ 0).
    apply R0. }
  cbn. split; reflexivity.
Qed.

(** PR 52: the collection relocates o (concurrent phase, CAS) while the reader is in a window
    that began after the collection's read of the counter; the reader follows the forwarding
    pointer, pins the copy and adds on it. *)
Theorem fix_add_after_forwarding :
  exists s, reach true (s_init None) s /\ rp s = RAdd 1 /\ cur s = 1 /\ wd s 0 = WFwd 1 0 /\
            wd s 1 = WObj o0 false (Some 1) /\ live s 1 = true.
Proof.
  eexists. split.
  { go (G_begin true).
    go (G_walk true).
    go (G_trace_read true _ 0).
    go (R_enter true).
    go (R_load true _ 0).
    go (R_decheck true _ 0).
    go (R_hdr_manage true _ 0).
    go (G_ccopy true _ 0 (WObj o0 false None) 1).
    go (G_ccas_ok true _ 0 (WObj o0 false None) 1).
    go (R_racy_fwd true _ 0 0 1 0).
    go (R_racy_pin true _ 0 1).
    go (R_pin_fwd true _ 0 1 0).
    go (R_pin_read true _ 1).
    go (R_cas_ok true _ 1 (WObj o0 false None) 1).
    go (R_rem true _ 1).
    go (R_test true _ 1).
    apply R0. }
  cbn. repeat split.
Qed.

(** PR 52, issue 287's schedule: the reader has loaded o when the owner overwrites r's field
    and begins a collection; the collection reads an odd counter and waits; the reader pins,
    remembers and adds, and leaves; the walk then keeps o's chunk, and the free leaves it. *)
Theorem fix_issue287_schedule :
  exists s, reach true (s_init None) s /\ gp s = GIdle /\ live s 0 = true /\
            wd s 0 = WObj o0 true (Some 1) /\ rem s = [0].
Proof.
  eexists. split.
  { go (R_enter true).
    go (R_load true _ 0).
    go (O_clear true).
    go (G_begin true).
    go (R_decheck true _ 0).
    go (R_hdr_manage true _ 0).
    go (R_racy_pin true _ 0 0).
    go (R_pin_read true _ 0).
    go (R_cas_ok true _ 0 (WObj o0 false None) 1).
    go (R_rem true _ 0).
    go (R_test true _ 0).
    go (R_add true _ 0).
    go (R_leave true).
    go (G_wait true _ 1).
    go (G_walk true).
    go (G_trace_skip true).
    go (G_root_skip true).
    go (G_free true).
    apply R0. }
  cbn. repeat split.
Qed.

(** In that schedule the collection is at [GWait 1] with the reader in its window: G_wait is
    not enabled until the reader leaves (its premise is [cnt s <> 1]). *)
Theorem fix_waits :
  exists s, reach true (s_init None) s /\ gp s = GWait 1 /\ cnt s = 1 /\ rp s = RLoaded 0.
Proof.
  eexists. split.
  { go (R_enter true).
    go (R_load true _ 0).
    go (O_clear true).
    go (G_begin true).
    apply R0. }
  cbn. repeat split.
Qed.
