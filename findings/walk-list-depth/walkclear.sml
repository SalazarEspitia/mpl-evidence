(* walkclear.sml (2026-12-03): MPL, make_entangled's walk: "a suspect bit cleared too early"
 * (mpl-evidence proofs/weakcells-forward-walkfix/FIX-NOTES.md, "The hazard in the code today"; code lines: ad125186b).
 *
 * Per round, at depth 1 (runtime depths: the root heap is 1; a fork made at depth d puts both sides at d+1, and
 * its join clears the suspect list at depth d):
 *   X  = ref YE                       (depth 1, the victim holder)
 *   cell = ref (ref TE)               (depth 1)
 *   par (LEFT, R)                     the fork at depth 1; R is stolen (LEFT waits for it before going on)
 *   LEFT: par (LL, LR)                the fork at depth 2; LR is stolen (LL waits for it)
 *     LR (depth 3): o = ref (TN (r, X)); cell := o (a down pointer: o PIN_DOWN, cell a suspect);
 *        waits for LL's walk; z = Array.array (ZLEN, magic) (Z); garbage (Y in another chunk); y = YN (z, r);
 *        X := y (a down pointer from depth 1: y PIN_DOWN at 1; X already a suspect, so no add at depth 1,
 *        assign.c:208)
 *     LL (depth 3), WALK=1: !cell = o (entangled: o managed), !o = TN (r, X) (entangled: the walk from TN at
 *        unpin depth lca(LL, LR) = 2 reaches X, depth 1, pins it PIN_ANY at 2 and lists it at depth 2,
 *        decheck.c:448-451). WALK=0 (the control): LL doesn't read, X becomes a suspect at depth 1 through LR's
 *        write barrier.
 *   join at depth 2: the clear at depth 2 clears X's bit if X is listed there (entanglement-suspects.c:59,
 *     unpin depth 2 is not < 2), while the fork at depth 1 is open.
 *   R (depth 2, concurrent with all of LEFT): after the join, e0 = numberEntanglements; y = !X; e1 = ...;
 *     e1 = e0 means R's read of X took the fast path (X not a suspect): an unchecked read of y, allocated by LR,
 *     which is concurrent with R. z = y's array (an immutable field: no barrier). [probe builds: examine z]
 *   LEFT: MLton.GC.collect () (a local collection of depth 2: y stays, PIN_DOWN at 1; z is not pinned unless R's
 *     read went through the barrier, and is copied), then garbage (reuses freed blocks).
 *   R: reads z[1] (the old copy: stale), writes z[0] := 777, sets a flag. [probe: examine z again]
 *   LEFT: reads !X's array [0]: 777 if R wrote to the live z; anything else is a LOST WRITE.
 *
 * Usage: walkclear [ROUNDS (100)] [WALK (1)] [G (4000)] [ZLEN (8)] [CHURN (20000)] [WARM (200000)]
 * WARM (default 200000): list cells allocated before the first round. At boot the main thread is set to depth 1
 * but keeps allocating in the depth-0 root heap's current chunk until it fills (fork PR 5); without
 * the warm-up, round 0's objects can be at depth 0, where reads skip the barrier. WARM 0 keeps that case.
 * Output: one line per notable round, then a summary:
 *   "walkclear rounds N ok K aborted A unchecked U lost L stale S lgc-missed M moved V"
 *)
open Common

datatype ynode = YN of int array * int | YE
datatype tnode = TN of int * ynode ref | TE

val rounds = arg 0 100
val walk = arg 1 1 <> 0
val g = arg 2 4000
val zlen = arg 3 8
val churn = arg 4 20000
val warm = arg 5 200000
val () = garbage warm

val nOk = ref 0
val nAbort = ref 0
val nUnchecked = ref 0
val nLost = ref 0
val nStale = ref 0
val nNoLgc = ref 0
val nMoved = ref 0
val dummyZ = Array.array (1, ~1)

(* flag indices *)
val F_ABORT = 0 val F_RUP = 1 val F_LRUP = 2 val F_S1 = 3 val F_W = 4 val F_S2 = 5
val F_J2 = 6 val F_H = 7 val F_G = 8 val F_W2 = 9

fun round r =
  let
    val fl = newFlags 10
    val X : ynode ref = ref YE
    val cell : tnode ref ref = ref (ref TE)
    val magic = 1000 * r + 7

    fun lr () =
      ( setf fl F_LRUP
      ; garbage g
      ; let val ob = ref (TN (r, X))
        in cell := ob
         ; setf fl F_S1
         ; if not (waitf fl F_W) then ()
           else
             let val z = Array.array (zlen, magic)
                 val () = garbage g
                 val y = YN (z, r)
             in X := y; setf fl F_S2 end
        end )

    fun ll () =
      if not (waitf fl F_LRUP) orelse not (waitf fl F_S1) then ()
      else
        ( (if walk then
             let val ob = !cell
                 val t = !ob
             in case t of TN (k, x) => sink := !sink + k + (case !x of YE => 0 | YN (_, j) => j) | TE => () end
           else ())
        ; setf fl F_W
        ; ignore (waitf fl F_S2) )

    fun left () =
      if not (waitf fl F_RUP) then NONE
      else
        let
          val ((), ()) = ForkJoin.par (ll, lr)
          val () = setf fl F_J2
        in
          if not (waitf fl F_H) then NONE
          else
            let
              val lg0 = MPL.GC.numLocalGCs ()
              val () = MLton.GC.collect ()
              val lg1 = MPL.GC.numLocalGCs ()
              val () = garbage churn
              val () = setf fl F_G
            in
              if not (waitf fl F_W2) then NONE
              else
                let val v = case !X of YN (z, _) => Array.sub (z, 0) | YE => ~2
                in SOME (v, lg1 > lg0) end
            end
        end

    fun right () =
      ( setf fl F_RUP
      ; if not (waitf fl F_J2) then NONE
        else
          let
            val e0 = ent ()
            val y = !X
            val e1 = ent ()
            val z = case y of YN (z, _) => z | YE => (setf fl F_ABORT; dummyZ)
            val ex1 = Probe.examine z
            val () = setf fl F_H
          in
            if MLton.eq (z, dummyZ) orelse not (waitf fl F_G) then NONE
            else
              let
                val ex2 = Probe.examine z
                val stale = if Array.length z >= 2 then Array.sub (z, 1) else ~3
                val () = Array.update (z, 0, 777)
                val () = setf fl F_W2
              in SOME (e1 = e0, ex1, ex2, stale) end
          end )

    val (lres, rres) = ForkJoin.par (left, right)
  in
    case (lres, rres) of
      (SOME (v, lgc), SOME (unchecked, ex1, ex2, stale)) =>
        let val lost = v <> 777
            val bad = stale <> magic
        in
          nOk := !nOk + 1;
          if unchecked then nUnchecked := !nUnchecked + 1 else ();
          if lost then nLost := !nLost + 1 else ();
          if bad then nStale := !nStale + 1 else ();
          if not lgc then nNoLgc := !nNoLgc + 1 else ();
          if invalid ex2 then nMoved := !nMoved + 1 else ();
          if unchecked orelse lost orelse bad orelse (r < 3 andalso Probe.available) then
            line ("round " ^ Int.toString r ^ " unchecked " ^ Bool.toString unchecked
                  ^ " lost " ^ Bool.toString lost ^ " (left read " ^ Int.toString v ^ ")"
                  ^ " stale-read " ^ Int.toString stale ^ (if bad then " BAD" else "")
                  ^ " lgc " ^ Bool.toString lgc
                  ^ (if Probe.available then " | z at R's read: " ^ decode ex1 ^ " | z after GC: " ^ decode ex2 else ""))
          else ()
        end
    | _ => (nAbort := !nAbort + 1; line ("round " ^ Int.toString r ^ " aborted (a wait timed out)"))
  end

fun loop r = if r >= rounds then () else (round r; loop (r+1))
val () = loop 0
val () = line ("walkclear rounds " ^ Int.toString rounds ^ " walk " ^ Bool.toString walk
               ^ " ok " ^ Int.toString (!nOk) ^ " aborted " ^ Int.toString (!nAbort)
               ^ " unchecked " ^ Int.toString (!nUnchecked) ^ " lost " ^ Int.toString (!nLost)
               ^ " stale " ^ Int.toString (!nStale) ^ " lgc-missed " ^ Int.toString (!nNoLgc)
               ^ " moved " ^ Int.toString (!nMoved)
               ^ " entanglements " ^ IntInf.toString (ent ()))
