"""Derives the cost, space and lift files of design S from design E's (SalazarEspitia/mpl-evidence,
proofs/depth0-optE-cost at origin/main), by replacing level 1's step relation with S's and the
few lemmas that look inside it.  Usage: python3 derive-cost.py   (from this folder; reads this
repository at 81e819316 with git show, writes SamCost.v SamSpace.v SamCostSanity.v
SamComplete.v here).  The outputs are kept in the folder; this script records how they were made."""
import subprocess,sys,re,os
here=os.path.dirname(os.path.abspath(__file__))+'/'
ev=os.path.join(here,'..','..')
out=here
BANNER='''(** DESIGN S (proofs/depth0-sam).  This file is design E's %s (SalazarEspitia/mpl-evidence,
    proofs/depth0-optE-cost, 81e819316) with level 1's step relation replaced by design S's
    ([SamModel.sstep], [sreachable]) and the lemmas that look inside a step re-proved for it;
    made by derive-cost.py.  The text below is E's: where it says "design E", "level 1" or
    "before the boot", read "design S", "S's model" and "in the collecting phase".  The theorem
    names are E's (the S8 and lift theorems), now statements about S's runs. *)

'''
def get(f): return subprocess.check_output(['git','-C',ev,'show','81e819316:proofs/depth0-optE-cost/'+f]).decode()
def common(s):
    s=s.replace('step P l ','sstep P l ').replace('step P LCollect','sstep P LCollect')
    s=re.sub(r'(?<![A-Za-z_])reachable P','sreachable P',s)
    s=s.replace('S4_collect_only_before_boot P HP','sam_collect_only_in_phase P HP')
    s=s.replace('J5 P HP','sam_J5 P HP')
    s=s.replace('Cost.policy','SamCost.policy').replace('CostSanity.hlink_s0','SamCostSanity.hlink_s0')
    return s
def rep(s,a,b,n=1):
    assert s.count(a)>=1, a
    return s.replace(a,b)
# ---- Cost
s=common(get('Cost.v'))
s=rep(s,'From D0E Require Import Model Invariant Preserve Theorems.','From D0E Require Import Model Invariant Preserve Theorems.\nFrom D0S Require Import SamModel SamSafety.')
s=rep(s,'- apply reach_init. exact (proj1 I).','- apply sreach_init. exact (proj1 I).')
s=rep(s,'eapply reach_step; eauto','eapply sreach_step; eauto')
s=rep(s,'Proof. intro St. inversion St; subst. reflexivity. Qed.','Proof. intro St. apply scollect_E in St. inversion St; subst. reflexivity. Qed.')
open(out+'SamCost.v','w').write(BANNER%'Cost.v'+s)
# ---- Space
s=common(get('Space.v'))
s=rep(s,'From D0C Require Import Cost.','From D0S Require Import SamModel SamSafety SamCost.')
old=s[s.index('Lemma gSurv_other l s s\''):s.index('(** ** Sums over lists of chunks *)')]
new='''Lemma gSurv_other_E l s s' : step P l s s' -> l <> LCollect -> beforeBoot s -> gSurv s' = gSurv s.
Proof.
  intros St N Bb. destruct St; try congruence.
  all: try (unfold gc_switch, sig_switch; rewrite gSurv_switch_to; split_all;
            rewrite ?gSurv_handover; reflexivity).
  all: try (cbn zeta; split_all; reflexivity).
  all: try (split_all; reflexivity).
  all: destruct Bb as [B1 B2].
  all: match goal with Hb : bootStarted _ = true \\/ procInit _ = true |- _ => destruct Hb; congruence end.
Qed.

Lemma gSurv_other l s s' : sstep P l s s' -> l <> LCollect -> beforeBoot s -> gSurv s' = gSurv s.
Proof.
  intros St N Bb. destruct St as [l s s' Sh St| | | | | | | | |];
    [exact (gSurv_other_E l s s' St N Bb)|..]; cbv zeta; split_all; reflexivity.
Qed.

'''
s=s.replace(old,new)
open(out+'SamSpace.v','w').write(BANNER%'Space.v'+s)
# ---- CostSanity
s=get('CostSanity.v')
s=rep(s,'From D0C Require Import Cost Space.','From D0S Require Import SamModel SamSafety SamCost SamSpace.')
s=s.replace('- apply (SExtend 1 s0 0 2 nA 1 tr0 H 0); try reflexivity; lia.','- apply MShared; [reflexivity|]. apply (SExtend 1 s0 0 2 nA 1 tr0 H 0); try reflexivity; lia.')
s=s.replace('+ apply (SExtend 1 s0 0 2 nA 1 tr0 H 0); try reflexivity; lia.','+ apply MShared; [reflexivity|]. apply (SExtend 1 s0 0 2 nA 1 tr0 H 0); try reflexivity; lia.')
s=rep(s,'''Lemma collect_s1 : step 1 LCollect s1 s2.
Proof.
  apply (SCollect''','''Lemma collect_s1 : sstep 1 LCollect s1 s2.
Proof.
  apply MShared; [reflexivity|].
  apply (SCollect''')
open(out+'SamCostSanity.v','w').write(BANNER%'CostSanity.v'+s)
# ---- Complete
s=common(get('Complete.v'))
s=rep(s,'From D0C Require Import Cost Space CostSanity.','From D0S Require Import SamModel SamSafety SamCost SamSpace SamCostSanity.')
s=rep(s,'  match l with LExtend | LAllocLarge | LCopyEnd | LGrowStack => true | _ => false end.','  match l with LExtend | LAllocLarge | LGrowStack => true | _ => false end.')
s=rep(s,'  match l with LExtend | LAllocLarge | LCopyEnd => true | _ => false end.','  match l with LExtend | LAllocLarge => true | _ => false end.')
s=rep(s,'  match l with LAlloc | LExtend | LAllocLarge | LCopyEnd | LCopyCurrent => true | _ => false end.','  match l with LAlloc | LExtend | LAllocLarge | LCopyCurrent => true | _ => false end.')
open(out+'SamComplete.v','w').write(s)
# ---- Complete, second pass: the Monotone section and the lift's uses of level 1
s=open(out+'SamComplete.v').read()
a=s.index('Section Monotone.'); b=s.index('Corollary chunks_monotone_keep')
new='''Section Monotone.
Variable P : nat.
Hypothesis HP : 0 < P.

(** The chunk-monotonicity lemma for the steps S shares with E (E's proof, without the cases S
    doesn't share: the copy, the switches, the handler's enter and leave). *)
Lemma chunks_monotone_shared l s s' :
  Inv P s -> beforeBoot s -> step P l s s' -> shared l = true -> l <> LCollect ->
  exists nl, mono_ok l s s' nl.
Proof.
  intros I Bb St Sh Nl.
  assert (HH : hlive s H = true) by exact (proj1 (i_hH _ _ I)).
  assert (Hold : forall tr, thr s (cur s 0) = Some tr -> th_heap tr = Some H /\\ th_depth tr = Some 0).
  { intros tr T. destruct (i_holder _ _ I) as (tr' & c & T' & Hh & Hd & _). rewrite T in T'.
    injection T' as <-. auto. }
  Local Ltac same := exists []; apply mono_same; [reflexivity| |];
    [ intro; cbn zeta; split_all; cbn; tauto
    | let Hc := fresh in intro Hc; try (simpl in Hc; discriminate Hc); cbn zeta; split_all; cbn; reflexivity ].
  Local Ltac one := match goal with C : chk _ ?c = None |- _ =>
      exists [c]; apply (mono_one _ _ _ c); [reflexivity|exact C|intro; reflexivity|
        let Hc := fresh in intro Hc; first [simpl in Hc; discriminate Hc | reflexivity]] end.
  Local Ltac at0 I Bb := match goal with R0 : running _ ?p = true |- _ =>
      first [constr_eq p 0 | pose proof (inv_p0 P _ I p Bb R0); subst p] end.
  destruct St; try discriminate Sh.
  - (* SAlloc *) same.
  - (* SExtend *) at0 I Bb.
    match goal with T : thr s (cur s 0) = Some ?tr, Hh : th_heap ?tr = Some ?h, Hd : th_depth ?tr = Some ?d |- _ =>
      destruct (Hold _ T) as [Hh' Hd']; rewrite Hh in Hh'; rewrite Hd in Hd';
      injection Hh' as ->; injection Hd' as -> end.
    replace (Nat.ltb (hdepth s Model.H) 0) with false by (destruct (hdepth s Model.H); reflexivity).
    one.
  - (* SAllocLarge *) at0 I Bb.
    match goal with T : thr s (cur s 0) = Some ?tr, Hh : th_heap ?tr = Some ?h |- _ =>
      destruct (Hold _ T) as [Hh' _]; rewrite Hh in Hh'; injection Hh' as -> end.
    one.
  - (* SWrite *) same.
  - (* SSetGlobal *) same.
  - (* SSetSlot *) same.
  - (* SReadSlot *) same.
  - (* SCopyBegin *) same.
  - (* SCopyCurrent *) same.
  - (* SGrowStack *) at0 I Bb.
    match goal with T : thr s (cur s 0) = Some ?tr, Hs : hof s (th_stack ?tr) = Some ?hs |- _ =>
      destruct (stack_facts P s I tr T) as (Ls & _ & Qs);
      rewrite (i_inH _ _ I _ Ls Qs) in Hs; injection Hs as <- end.
    one.
  - (* SSetDepth *) same.
  - (* SParallelInit *) same.
  - (* SProcStart *) same.
  - (* SRegisterDeque *) same.
  - (* SCollect *) congruence.
  - (* SAfterBoot *) exfalso. destruct Bb as [B1 B2].
    match goal with X : bootStarted s = true \\/ procInit s = true |- _ => destruct X; congruence end.
Qed.

(** For every step of S: the copy's two chunks are in the new thread's own heap, not in H, and
    it counts nothing; a switch and the handler's enter and leave touch no chunk. *)
Theorem chunks_monotone l s s' :
  sreachable P s -> beforeBoot s -> sstep P l s s' -> l <> LCollect ->
  exists nl, mono_ok l s s' nl.
Proof.
  intros R Bb St Nl. destruct (sam_invariant P HP s R Bb) as [I K].
  destruct St as [l s s' Sh St
                 | s p vb o so cs ct h' src trs tr Pp Rp V Sl Ts Tc Fo Fso Nso Fcs Fct Ncs Fh
                 | | | | | | | |].
  - exact (chunks_monotone_shared l s s' I Bb St Sh Nl).
  - assert (Nh : h' <> H).
    { intro E. rewrite E in Fh. rewrite (proj1 (i_hH _ _ I)) in Fh. discriminate. }
    exists []. apply mono_same; [reflexivity| |intros _; cbv zeta; split_all; reflexivity].
    intro c. cbv zeta. destruct (bb_view s vb); cbn; unfold upd;
      (destruct (Nat.eqb_spec c ct) as [->|]; [rewrite Fct; split; intro X; congruence|]);
      (destruct (Nat.eqb_spec c cs) as [->|]; [rewrite Fcs; split; intro X; congruence|]); tauto.
  - same.
  - same.
  - same.
  - same.
  - same.
  - same.
  - same.
  - same.
Qed.

'''
s=s[:a]+new+s[b:]
s=rep(s,"induction 1; [apply reach_init; auto|eapply reach_step; eauto|eapply reach_step; eauto]","induction 1; [apply sreach_init; auto|eapply sreach_step; eauto|eapply sreach_step; eauto]")
s=rep(s,"destruct (i_holder _ _ (S1_invariant P HP _ R1 Bb)) as (tr & _ & T & _). eauto.","destruct (i_holder _ _ (proj1 (sam_invariant P HP _ R1 Bb))) as (tr & _ & T & _). eauto.")
open(out+'SamComplete.v','w').write(BANNER%'Complete.v'+s)
