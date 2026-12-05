(** * Runs, by computation: the boot under each design, the corners, and every kind of step. *)

From Stdlib Require Import Arith List.
Import ListNotations.
From F5 Require Import Model.

(** For an object: the depth of the chunk it was born in, its thread's depth then, and
    whether the thread was in its window. *)
Definition bcd (s : St) (o : Oid) :=
  option_map (fun B => (b_cd B, b_td B, b_win B)) (birth s o).

(** The depth of a thread's current chunk. *)
Definition tcd (s : St) (t : Tid) :=
  match th s t with Some T => cd s (chk T) | None => None end.

(** After the run: objects [o1] and [o2]; the depth of thread 0's current chunk; the tests at
    switches; for thread 0, the window-ending extends and the depth-0 chunks left behind; for
    thread 1, the window-ending extends. *)
Definition q (D : Design) (ls : list Label) (o1 o2 : Oid) :=
  match exec D init ls with
  | Some s => Some (bcd s o1, bcd s o2, tcd s 0, tst1 (ct s), fire1 (ct s) 0, lft (ct s) 0,
                    fire1 (ct s) 1)
  | None => None
  end.

(** The boot (Scheduler.sml:1406-1440 at ad125186b).  Thread 0 is the original thread, thread
    1 the scheduler thread.  Objects: 0, allocated before the boot; 1, [amOriginal] (line
    1420); 2, the thread and stack that [Thread.copyCurrent] makes (line 1421); 3, what the
    scheduler thread allocates in [setupSchedLoop]; 4, the program's first object. *)
Definition boot_std :=
  [LAlloc 0; LSetDepth 0 1; LAlloc 0; LAlloc 0; LCopy 0 1; LSwitch 0 1;
   LSetDepth 1 1; LAlloc 1; LSwitch 1 0; LAlloc 0].

(** The first version of PR 5: [HH.forceLeftHeap] after the boot. *)
Definition boot_basis :=
  [LAlloc 0; LSetDepth 0 1; LAlloc 0; LAlloc 0; LCopy 0 1; LSwitch 0 1;
   LSetDepth 1 1; LAlloc 1; LSwitch 1 0; LExtend 0; LAlloc 0].

(** [setDepth] moved after [Thread.copy]. *)
Definition boot_reorder :=
  [LAlloc 0; LAlloc 0; LAlloc 0; LCopy 0 1; LSetDepth 0 1; LSwitch 0 1;
   LSetDepth 1 1; LAlloc 1; LSwitch 1 0; LAlloc 0].

(** The original thread's chunk fills right after [setDepth]. *)
Definition boot_fill :=
  [LAlloc 0; LSetDepth 0 1; LExtend 0; LAlloc 0; LAlloc 0; LCopy 0 1; LSwitch 0 1;
   LSetDepth 1 1; LAlloc 1; LSwitch 1 0; LAlloc 0].

(** The same fill with [setDepth] moved after [Thread.copy]: the chunk fills at depth 0. *)
Definition boot_reorder_fill :=
  [LAlloc 0; LExtend 0; LAlloc 0; LAlloc 0; LCopy 0 1; LSetDepth 0 1; LSwitch 0 1;
   LSetDepth 1 1; LAlloc 1; LSwitch 1 0; LAlloc 0].

(** After the boot, a local collection that leaves every heap at depth 1 or deeper empty,
    then an allocation (object 5). *)
Definition after_collect := boot_std ++ [LCollect 0 CRoot; LAlloc 0].

(** After the boot, the scheduler thread is resumed and allocates (object 5). *)
Definition sched_resume := boot_std ++ [LSwitch 0 1; LAlloc 1].

(** A thread joins inside its window, is switched away from and resumed, and allocates
    (object 0). *)
Definition merge_window :=
  [LSetDepth 0 1; LMerge 0 1; LCopy 0 1; LSwitch 0 1; LSwitch 1 0; LAlloc 0].

(** Every kind of step: a second processor, a task thread, a move, a relabel, a free, a
    collection, a join. *)
Definition all_labels :=
  [LProc 2; LSetDepth 2 1; LSpawn 2 3 1; LSwitch 2 3; LAlloc 3; LExtend 3; LAlloc 3;
   LMove 0 3; LRelabel 3 1; LFree 0; LCollect 3 (CFresh 1); LMerge 3 2].

(** [main]: the program's first object is born at depth 0, like [amOriginal]. *)
Example run_main_std :
  q D_main boot_std 1 4 = Some (Some (0, 1, true), Some (0, 1, true), Some 0, 0, 0, 0, 0).
Proof. vm_compute. reflexivity. Qed.

(** PR 5: [amOriginal] at depth 0, the program's first object at depth 1; two tests (two
    switches), one extend, one chunk left behind. *)
Example run_pr5_std :
  q D_pr5 boot_std 1 4 = Some (Some (0, 1, true), Some (1, 1, false), Some 1, 2, 1, 1, 0).
Proof. vm_compute. reflexivity. Qed.

(** A': the same. *)
Example run_leaf_std :
  q D_leaf boot_std 1 4 = Some (Some (0, 1, true), Some (1, 1, false), Some 1, 2, 1, 1, 0).
Proof. vm_compute. reflexivity. Qed.

(** The scheduler call: the same births, no test at a switch. *)
Example run_basis :
  q D_fix2 boot_basis 1 4 = Some (Some (0, 1, true), Some (1, 1, false), Some 1, 0, 0, 1, 0).
Proof. vm_compute. reflexivity. Qed.

(** [setDepth] extends, on the boot as it is: [amOriginal] is born at depth 1. *)
Example run_sdx_std :
  q D_sdx boot_std 1 4 = Some (Some (1, 1, false), Some (1, 1, false), Some 1, 0, 1, 1, 1).
Proof. vm_compute. reflexivity. Qed.

(** [Thread.copy] extends the caller: as PR 5, no test at a switch. *)
Example run_cpx_std :
  q D_cpx boot_std 1 4 = Some (Some (0, 1, true), Some (1, 1, false), Some 1, 0, 1, 1, 0).
Proof. vm_compute. reflexivity. Qed.

(** [setDepth] after the copy: [amOriginal] is allocated at depth 0, by a thread at depth 0. *)
Example run_sdx_reorder :
  q D_sdx boot_reorder 1 4 = Some (Some (0, 0, false), Some (1, 1, false), Some 1, 0, 1, 1, 1).
Proof. vm_compute. reflexivity. Qed.

Example run_pr5_reorder :
  q D_pr5 boot_reorder 1 4 = Some (Some (0, 0, false), Some (1, 1, false), Some 1, 2, 1, 1, 0).
Proof. vm_compute. reflexivity. Qed.

(** The chunk fills inside the window: [amOriginal] is born at depth 1, with PR 5 and on
    [main] alike. *)
Example run_pr5_fill :
  q D_pr5 boot_fill 1 4 = Some (Some (1, 1, false), Some (1, 1, false), Some 1, 2, 0, 1, 0).
Proof. vm_compute. reflexivity. Qed.

Example run_main_fill :
  q D_main boot_fill 1 4 = Some (Some (1, 1, false), Some (1, 1, false), Some 1, 0, 0, 1, 0).
Proof. vm_compute. reflexivity. Qed.

(** With [setDepth] after the copy the same fill happens at depth 0. *)
Example run_pr5_reorder_fill :
  q D_pr5 boot_reorder_fill 1 4 =
  Some (Some (0, 0, false), Some (1, 1, false), Some 1, 2, 1, 1, 0).
Proof. vm_compute. reflexivity. Qed.

(** Fix 1 without Fix 2: after the collection the next object is born at depth 0, outside any
    window. *)
Example run_fix1_collect :
  q D_fix1 after_collect 4 5 =
  Some (Some (1, 1, false), Some (0, 1, false), Some 0, 2, 1, 1, 0).
Proof. vm_compute. reflexivity. Qed.

Example run_pr5_collect :
  q D_pr5 after_collect 4 5 =
  Some (Some (1, 1, false), Some (1, 1, false), Some 1, 2, 1, 1, 0).
Proof. vm_compute. reflexivity. Qed.

Example run_main_collect :
  q D_main after_collect 4 5 =
  Some (Some (0, 1, true), Some (0, 1, true), Some 0, 0, 0, 0, 0).
Proof. vm_compute. reflexivity. Qed.

(** The scheduler thread: what it allocates before its first resume is at depth 0 (object 3,
    in its window); after the resume, at depth 1 (object 5).  Three switches, three tests. *)
Example run_pr5_sched :
  q D_pr5 sched_resume 3 5 =
  Some (Some (0, 1, true), Some (1, 1, false), Some 1, 3, 1, 1, 1).
Proof. vm_compute. reflexivity. Qed.

Example run_main_sched :
  q D_main sched_resume 3 5 =
  Some (Some (0, 1, true), Some (0, 1, true), Some 0, 0, 0, 0, 0).
Proof. vm_compute. reflexivity. Qed.

(** A join inside the window: the leaf-heap test misses the thread; PR 5's test doesn't. *)
Example run_leaf_merge :
  q D_leaf merge_window 0 0 =
  Some (Some (0, 1, true), Some (0, 1, true), Some 0, 2, 0, 0, 0).
Proof. vm_compute. reflexivity. Qed.

Example run_pr5_merge :
  q D_pr5 merge_window 0 0 =
  Some (Some (1, 1, false), Some (1, 1, false), Some 1, 2, 1, 1, 0).
Proof. vm_compute. reflexivity. Qed.

(** Every kind of step is enabled somewhere. *)
Example run_all_labels :
  q D_pr5 all_labels 0 1 =
  Some (Some (1, 2, false), Some (2, 2, false), Some 0, 1, 0, 0, 0).
Proof. vm_compute. reflexivity. Qed.
