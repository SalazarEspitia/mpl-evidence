(** * Fork PR 5 (the boot thread's depth-0 chunk): the model.

    What is modelled: threads with a depth, a current chunk and a leaf-heap depth; chunks with the
    depth of their heap; objects with the chunk they are in; the scheduler's boot steps
    ([GC_HH_setDepth], [Thread.copy], thread switches); local collections (their choice of the
    chunk to resume in, and their moving and freeing of objects at depth 1 or deeper); and the
    places where a design may add "give this thread a fresh chunk at its own depth".

    A design is five flags ([Design]).  [main] has none; fork PR 5 has [fix1] and [fix2].
    Every step is [main]'s step ([base]) followed by the design's addition ([fixup]), so
    "the fix is [main] plus at most one [HM_HH_extend]" holds by construction.

    Code references are to MPLLang/mpl at ad125186b and to the branch fix-boot-depth0-chunk
    at a0d46dd85 (README.md has the table). *)

From Stdlib Require Import Arith Lia Bool PeanoNat List.
Import ListNotations.

Definition Tid := nat.
Definition Cid := nat.
Definition Oid := nat.

Definition upd {A : Type} (f : nat -> A) (k : nat) (v : A) : nat -> A :=
  fun x => if Nat.eqb x k then v else f x.

(** A thread.  [dep] is [currentDepth]; [chk] is [currentChunk]; [leaf] is the depth of
    [thread->hierarchicalHeap]; [run] says a processor is running it.
    Ghost: [win] is set when [setDepth] takes the thread off depth 0 while its chunk is at
    depth 0 (the thread's "window"), and cleared when it gets a chunk at depth 1 or deeper;
    [home] is the depth-0 chunk it last left while at depth 1 or deeper. *)
Record Th := mkTh {
  dep : nat; chk : Cid; leaf : nat; run : bool; win : bool; home : option Cid }.

(** What is recorded when an object is allocated: the thread, the chunk, the chunk's depth,
    the thread's depth and whether the thread was in its window. *)
Record Birth := mkBirth {
  b_by : Tid; b_chk : Cid; b_cd : nat; b_td : nat; b_win : bool }.

(** Counters (ghost).  [nsw], [ncol]: thread switches and local collections.  [tst1], [tst2]:
    the added tests executed at switches and at collections.  [f2]: extends added after a
    collection.  [fire1 t]: extends added for [t] at a switch, a [setDepth] or a [Thread.copy].
    [wins t]: how often [t] left depth 0.  [lft t]: the depth-0 chunks [t] abandoned while at
    depth 1 or deeper (the leftover blocks). *)
Record Ct := mkCt {
  nsw : nat; ncol : nat; tst1 : nat; tst2 : nat; f2 : nat;
  fire1 : Tid -> nat; wins : Tid -> nat; lft : Tid -> nat }.

Record St := mkSt {
  th : Tid -> option Th;
  cd : Cid -> option nat;      (* the depth of the chunk's heap; [None]: not allocated *)
  nc : Cid;                    (* the next fresh chunk *)
  loc : Oid -> option Cid;     (* where the object is; [None]: freed or not allocated *)
  no : Oid;                    (* the next fresh object *)
  birth : Oid -> option Birth;
  snap : Tid -> option (Tid * Oid);  (* for a [Thread.copy]: the source, and the objects that existed *)
  ct : Ct }.

Definition is0 (s : St) (c : Cid) : bool :=
  match cd s c with Some 0 => true | _ => false end.

(** The thread is at depth 1 or deeper and its current chunk is in a depth-0 heap: PR 5's test,
    [thread->currentDepth > 0 && HM_HH_getDepth(HM_getLevelHead(thread->currentChunk)) == 0]. *)
Definition exposed (s : St) (T : Th) : bool := (0 <? dep T) && is0 s (chk T).

(** The same test on the leaf heap instead: [thread->currentDepth > 0 &&
    HM_HH_getDepth(thread->hierarchicalHeap) == 0] (design A', no union-find walk). *)
Definition exposedL (s : St) (T : Th) : bool := (0 <? dep T) && (leaf T =? 0).

Definition home_is (h : option Cid) (c : Cid) : bool :=
  match h with Some x => x =? c | None => false end.

Inductive Why := ByNone | ByWin | ByCol.

Definition ct_mv (w : Why) (t : Tid) (lv : bool) (c : Ct) : Ct :=
  mkCt (nsw c) (ncol c) (tst1 c) (tst2 c)
       (match w with ByCol => S (f2 c) | _ => f2 c end)
       (match w with ByWin => upd (fire1 c) t (S (fire1 c t)) | _ => fire1 c end)
       (wins c)
       (if lv then upd (lft c) t (S (lft c t)) else lft c).

(** The thread gets a fresh chunk in a heap at depth [d]; its leaf heap is then at [lf].
    If it leaves a depth-0 chunk while at depth 1 or deeper, that chunk becomes its [home]. *)
Definition mv (w : Why) (t : Tid) (T : Th) (d lf : nat) (s : St) : St :=
  let leaving := exposed s T in
  mkSt (upd (th s) t
          (Some (mkTh (dep T) (nc s) lf (run T) false
                      (if leaving then Some (chk T) else home T))))
       (upd (cd s) (nc s) (Some d)) (S (nc s)) (loc s) (no s) (birth s) (snap s)
       (ct_mv w t (leaving && negb (home_is (home T) (chk T))) (ct s)).

(** [HM_HH_extend]: a fresh chunk in a heap at the thread's own depth. *)
Definition ext (w : Why) (t : Tid) (T : Th) (s : St) : St := mv w t T (dep T) (dep T) s.

Definition set_ct (s : St) (c : Ct) : St :=
  mkSt (th s) (cd s) (nc s) (loc s) (no s) (birth s) (snap s) c.

Definition ct_sw (c : Ct) : Ct :=
  mkCt (S (nsw c)) (ncol c) (tst1 c) (tst2 c) (f2 c) (fire1 c) (wins c) (lft c).
Definition ct_col (c : Ct) : Ct :=
  mkCt (nsw c) (S (ncol c)) (tst1 c) (tst2 c) (f2 c) (fire1 c) (wins c) (lft c).
Definition ct_t1 (c : Ct) : Ct :=
  mkCt (nsw c) (ncol c) (S (tst1 c)) (tst2 c) (f2 c) (fire1 c) (wins c) (lft c).
Definition ct_t2 (c : Ct) : Ct :=
  mkCt (nsw c) (ncol c) (tst1 c) (S (tst2 c)) (f2 c) (fire1 c) (wins c) (lft c).
Definition ct_win (t : Tid) (c : Ct) : Ct :=
  mkCt (nsw c) (ncol c) (tst1 c) (tst2 c) (f2 c) (fire1 c) (upd (wins c) t (S (wins c t))) (lft c).

Definition set_th (s : St) (t : Tid) (T : Th) : St :=
  mkSt (upd (th s) t (Some T)) (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct s).

(** What a local collection leaves as the thread's current chunk
    (hierarchical-heap-collection.c:843-855): the last chunk of the deepest non-empty heap on
    its path.  [CFresh d]: a chunk at depth [d >= 1].  [CRoot]: every heap from the thread's
    depth up to depth 1 is empty, so it is the root heap's chunk. *)
Inductive CRes := CFresh (d : nat) | CRoot.

Inductive Label :=
| LAlloc (t : Tid)
| LSetDepth (t : Tid) (d : nat)
| LExtend (t : Tid)
| LSwitch (t t' : Tid)
| LCollect (t : Tid) (r : CRes)
| LMove (o : Oid) (c : Cid)
| LFree (o : Oid)
| LRelabel (c : Cid) (d : nat)
| LCopy (t t' : Tid)
| LSpawn (t t' : Tid) (d : nat)
| LProc (t' : Tid)
| LMerge (t : Tid) (l : nat).

(** [main]'s steps. *)
Definition base (s : St) (l : Label) : option St :=
  match l with
  | LAlloc t =>
      match th s t with
      | Some T =>
          if run T then
            match cd s (chk T) with
            | Some k =>
                Some (mkSt (th s) (cd s) (nc s) (upd (loc s) (no s) (Some (chk T))) (S (no s))
                           (upd (birth s) (no s)
                                (Some (mkBirth t (chk T) k (dep T) (win T))))
                           (snap s) (ct s))
            | None => None
            end
          else None
      | None => None
      end
  | LSetDepth t d =>
      match th s t with
      | Some T =>
          if 1 <=? d then
            if dep T =? 0 then
              Some (mkSt (upd (th s) t
                            (Some (mkTh d (chk T) (leaf T) (run T) (is0 s (chk T)) (home T))))
                         (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct_win t (ct s)))
            else
              Some (set_th s t (mkTh d (chk T) (Nat.min (leaf T) d) (run T) (win T) (home T)))
          else None
      | None => None
      end
  | LExtend t =>
      match th s t with
      | Some T => if run T then Some (ext ByNone t T s) else None
      | None => None
      end
  | LSwitch t t' =>
      match th s t, th s t' with
      | Some T, Some T' =>
          if run T && negb (run T') && negb (t =? t') then
            Some (mkSt (upd (upd (th s) t
                                 (Some (mkTh (dep T) (chk T) (leaf T) false (win T) (home T))))
                            t' (Some (mkTh (dep T') (chk T') (leaf T') true (win T') (home T'))))
                       (cd s) (nc s) (loc s) (no s) (birth s) (snap s) (ct_sw (ct s)))
          else None
      | _, _ => None
      end
  | LCollect t r =>
      match th s t with
      | Some T =>
          if run T && (1 <=? dep T) then
            match r with
            | CFresh d =>
                if (1 <=? d) && (d <=? dep T) then
                  let s1 := mv ByNone t T d (Nat.max (leaf T) d) s in
                  Some (set_ct s1 (ct_col (ct s1)))
                else None
            | CRoot =>
                if is0 s (chk T) then Some (set_ct s (ct_col (ct s)))
                else
                  match home T with
                  | Some c =>
                      Some (mkSt (upd (th s) t
                                    (Some (mkTh (dep T) c (leaf T) (run T) (win T) (home T))))
                                 (cd s) (nc s) (loc s) (no s) (birth s) (snap s)
                                 (ct_col (ct s)))
                  | None => None
                  end
            end
          else None
      | None => None
      end
  | LMove o c =>
      match loc s o with
      | Some c0 =>
          match cd s c0, cd s c with
          | Some k0, Some k =>
              if (1 <=? k0) && (1 <=? k) then
                Some (mkSt (th s) (cd s) (nc s) (upd (loc s) o (Some c)) (no s) (birth s)
                           (snap s) (ct s))
              else None
          | _, _ => None
          end
      | None => None
      end
  | LFree o =>
      match loc s o with
      | Some c0 =>
          match cd s c0 with
          | Some k0 =>
              if 1 <=? k0 then
                Some (mkSt (th s) (cd s) (nc s) (upd (loc s) o None) (no s) (birth s)
                           (snap s) (ct s))
              else None
          | None => None
          end
      | None => None
      end
  | LRelabel c d =>
      match cd s c with
      | Some k =>
          if (1 <=? k) && (1 <=? d) then
            Some (mkSt (th s) (upd (cd s) c (Some d)) (nc s) (loc s) (no s) (birth s)
                       (snap s) (ct s))
          else None
      | None => None
      end
  | LCopy t t' =>
      match th s t, th s t' with
      | Some T, None =>
          if run T then
            Some (mkSt (upd (th s) t' (Some (mkTh 0 (nc s) 0 false false None)))
                       (upd (cd s) (nc s) (Some 0)) (S (nc s)) (loc s) (no s) (birth s)
                       (upd (snap s) t' (Some (t, no s))) (ct s))
          else None
      | _, _ => None
      end
  | LSpawn t t' d =>
      match th s t, th s t' with
      | Some T, None =>
          if run T && (1 <=? d) then
            Some (mkSt (upd (th s) t' (Some (mkTh (S d) (nc s) d false false None)))
                       (upd (cd s) (nc s) (Some d)) (S (nc s)) (loc s) (no s) (birth s)
                       (snap s) (ct s))
          else None
      | _, _ => None
      end
  | LProc t' =>
      match th s t' with
      | None =>
          Some (mkSt (upd (th s) t' (Some (mkTh 0 (nc s) 0 true false None)))
                     (upd (cd s) (nc s) (Some 0)) (S (nc s)) (loc s) (no s) (birth s)
                     (snap s) (ct s))
      | Some _ => None
      end
  | LMerge t l =>
      match th s t with
      | Some T =>
          if (leaf T <=? l) && (l <=? dep T) then
            Some (set_th s t (mkTh (dep T) (chk T) l (run T) (win T) (home T)))
          else None
      | None => None
      end
  end.

(** A design: where "extend if the thread is at depth 1 or deeper in a depth-0 chunk" is added.
    - [fix1]: at a thread switch, for the thread resumed, on the chunk's heap (PR 5's Fix 1);
    - [fix1leaf]: the same, on the leaf heap (design A');
    - [fix2]: after a local collection (PR 5's Fix 2);
    - [sdx]: in [GC_HH_setDepth], when the thread leaves depth 0;
    - [cpx]: in [GC_copyThread], for the calling thread. *)
Record Design := mkD {
  fix1 : bool; fix1leaf : bool; fix2 : bool; sdx : bool; cpx : bool }.

Definition fixT (w : Why) (cond : St -> Th -> bool) (t : Tid) (s : St) : St :=
  match th s t with
  | Some T => if cond s T then ext w t T s else s
  | None => s
  end.

Definition fixup (D : Design) (l : Label) (s : St) : St :=
  match l with
  | LSwitch _ t' =>
      let s1 := if fix1 D || fix1leaf D then set_ct s (ct_t1 (ct s)) else s in
      let s2 := if fix1 D then fixT ByWin exposed t' s1 else s1 in
      if fix1leaf D then fixT ByWin exposedL t' s2 else s2
  | LCollect t _ =>
      if fix2 D then fixT ByCol exposed t (set_ct s (ct_t2 (ct s))) else s
  | LSetDepth t _ =>
      if sdx D then fixT ByWin (fun _ T => win T) t s else s
  | LCopy t _ =>
      if cpx D then fixT ByWin exposed t s else s
  | _ => s
  end.

Definition step (D : Design) (s : St) (l : Label) : option St :=
  match base s l with
  | Some s1 => Some (fixup D l s1)
  | None => None
  end.

Definition ct0 : Ct := mkCt 0 0 0 0 0 (fun _ => 0) (fun _ => 0) (fun _ => 0).

(** The start: thread 0 is the original thread, running at depth 0 in chunk 0 of the root heap
    ([initWorld], init-world.c:157-185). *)
Definition init : St :=
  mkSt (upd (fun _ => None) 0 (Some (mkTh 0 0 0 true false None)))
       (upd (fun _ => None) 0 (Some 0)) 1
       (fun _ => None) 0 (fun _ => None) (fun _ => None) ct0.

Inductive reach (D : Design) : St -> Prop :=
| r_init : reach D init
| r_step s l s' : reach D s -> step D s l = Some s' -> reach D s'.

Fixpoint exec (D : Design) (s : St) (ls : list Label) : option St :=
  match ls with
  | [] => Some s
  | l :: ls' => match step D s l with Some s' => exec D s' ls' | None => None end
  end.

Lemma exec_reach D ls : forall s s', reach D s -> exec D s ls = Some s' -> reach D s'.
Proof.
  induction ls as [|l ls IH]; simpl; intros s s' R E.
  - inversion E; subst; exact R.
  - destruct (step D s l) eqn:S1; try discriminate.
    eapply IH; [eapply r_step; eauto | exact E].
Qed.

(** The designs. *)
Definition D_main  : Design := mkD false false false false false.
Definition D_pr5   : Design := mkD true  false true  false false.   (* fork PR 5 *)
Definition D_leaf  : Design := mkD false true  true  false false.   (* A': the leaf-heap test *)
Definition D_fix2  : Design := mkD false false true  false false.   (* Fix 2 only: the basis versions' runtime *)
Definition D_fix1  : Design := mkD true  false false false false.   (* Fix 1 without Fix 2 *)
Definition D_sdx   : Design := mkD false false true  true  false.   (* setDepth extends *)
Definition D_cpx   : Design := mkD false false true  false true.    (* Thread.copy extends the caller *)
