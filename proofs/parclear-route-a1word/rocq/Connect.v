(** * The protocol's adds and pins as steps of P2's model (P2Model.v = parclear-route-p2's Model.v).

    Mechanized here: with PR 52, from any reachable protocol state in which the reader is about
    to add (or its pin's CAS is about to succeed), P2's [SAdd] (or [SHdr]) step is enabled from
    the protocol's memory seen as a P2 state ([proj]), and it writes the same word the
    protocol writes.  On main, the add of [Runs.main_add_on_forwarded] has no P2 counterpart:
    the word there is not a header.

    Not mechanized (NOTES.md, "Connection to P2"): that the protocol's other steps are P2 steps
    (the collection's copy as [SGcCopy] needs P2's [gc], [tosp] and lemma-S premises, which this
    model does not have), so that a whole protocol run projects to a P2 run. *)

From Stdlib Require Import List Arith Lia Bool PeanoNat.
Import ListNotations.
From A1W Require Import Protocol Inv Runs.
From A1W Require P2Model.

(** The protocol's memory as P2's: address c is chunk c, slot 0; P2's other fields, and the
    other slots, are those of any P2 state [t]. *)
Definition proj (s : st) (t : P2Model.state) : P2Model.state :=
  P2Model.mkS (live s) (P2Model.gen t) (P2Model.cnt t) (P2Model.cd t) (P2Model.tosp t)
              (P2Model.ents t) (P2Model.stk t) (P2Model.floor t) (P2Model.gc t)
              (fun c a => if a =? 0 then wd s c else P2Model.wd t c a) (P2Model.gp t) (P2Model.gcn t)
              (P2Model.fw t).

(** The state after the reader's add (R_add) and after its pin's CAS (R_cas_ok). *)
Definition add_res (s : st) (p : addr) : st := set_rp (set_wd s (upd (wd s) p (mark (wd s p)))) RLeave.
Definition cas_res (s : st) (p : addr) (h : word) (u : nat) : st :=
  set_rp (set_wd s (upd (wd s) p (pinw u h))) (RRem p).

Theorem add_is_SAdd o s0 s p route keep t k L :
  Init o s0 -> reach true s0 s -> rp s = RAdd p ->
  step true s (add_res s p) /\
  exists u,
    P2Model.step route keep (proj s t) (P2Model.add_st (proj s t) o p k L 0 (Some u)) /\
    (forall c a, P2Model.wd (P2Model.add_st (proj s t) o p k L 0 (Some u)) c a =
                 P2Model.wd (proj (add_res s p) t) c a).
Proof.
  intros Hi Hr Hp.
  destruct (A1_add o s0 s p Hi Hr Hp) as [_ [Hl [u Hw]]].
  split; [apply R_add; exact Hp |].
  exists u. split.
  - apply (P2Model.SAdd route keep (proj s t) o p k L 0 false (Some u)); cbn; [exact Hl | exact Hw | reflexivity].
  - intros c a. unfold P2Model.add_st, P2Model.updw, proj, add_res, set_rp, set_wd, upd; cbn.
    destruct (Nat.eqb_spec c p), (Nat.eqb_spec a 0); subst; cbn; try reflexivity.
    rewrite Hw. reflexivity.
Qed.

Theorem pin_is_SHdr o s0 s p h u route keep t :
  Init o s0 -> reach true s0 s -> rp s = RCas p h -> wd s p = h ->
  step true s (cas_res s p h u) /\
  exists b, h = WObj o b None /\
    P2Model.step route keep (proj s t) (P2Model.hdr_st (proj s t) p 0 o b (Some u)) /\
    (forall c a, P2Model.wd (P2Model.hdr_st (proj s t) p 0 o b (Some u)) c a =
                 P2Model.wd (proj (cas_res s p h u) t) c a).
Proof.
  intros Hi Hr Hp Hw.
  destruct (A1_pin o s0 s p h Hi Hr Hp Hw) as [_ [Hl [b Hh]]].
  split; [apply R_cas_ok; assumption |].
  exists b. split; [exact Hh |]. split.
  - apply (P2Model.SHdr route keep (proj s t) p 0 o b None b (Some u)); cbn; [exact Hl | congruence | auto].
  - subst h. intros c a. unfold P2Model.hdr_st, P2Model.updw, proj, cas_res, set_rp, set_wd, upd; cbn.
    destruct (Nat.eqb_spec c p), (Nat.eqb_spec a 0); subst; cbn; try reflexivity.
    first [rewrite Hh | rewrite Hw]; reflexivity.
Qed.

(** On main, the add of [main_add_on_forwarded] is not a P2 [SAdd]: the word at its address,
    in any projection, is a forwarding pointer. *)
Theorem main_add_not_SAdd :
  exists s, reach false (s_init (Some 0)) s /\ rp s = RAdd 0 /\
            forall t b pn, P2Model.wd (proj s t) 0 0 <> WObj o0 b pn.
Proof.
  destruct main_add_on_forwarded as [s [Hr [Hp [Hw _]]]].
  exists s. split; [exact Hr |]. split; [exact Hp |].
  intros t b pn. cbn. rewrite Hw. discriminate.
Qed.
