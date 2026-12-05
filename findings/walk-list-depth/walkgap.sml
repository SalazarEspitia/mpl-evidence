(* walkgap.sml (2026-12-04): walkclear.sml with a gap of two between X's depth and the walk's.
 * Same helpers (common.sml, probe-stub.sml).
 *
 * Per round, at depth 1 (runtime depths: root heap 1; a fork made at depth d puts both sides at d+1, and its join
 * clears the suspect list at depth d):
 *   X = ref YE (depth 1); cell = ref (ref TE) (depth 1)
 *   par (LEFT, R)            fork at depth 1, R stolen (LEFT waits for R's flag)
 *   LEFT (d2): par (MID, R2) fork at depth 2, R2 stolen (MID waits for R2's flag)
 *   MID (d3): par (LL, LR)   fork at depth 3, LR stolen; LL's read of !ob walks TN at u = 3 and reaches X (depth 1)
 *     main: X pinned at 3 and listed at 3; (a): listed at 1.
 *     LR then writes X := YN (z, r) (X already a suspect: no add at depth 1).
 *   join at depth 3 (MID): main clears X's bit while the forks at depths 1 and 2 are open.
 *   The reader is R (RD = 1, across the fork at depth 1) or R2 (RD = 2, across the fork at depth 2): it reads !X and
 *     z, MID runs MLton.GC.collect () (a local collection of depth 3, where z now is), the reader writes z[0] := 777,
 *     MID reads !X's z[0]: anything but 777 is a lost write.
 * Usage: walkgap [ROUNDS (100)] [WALK (1)] [RD (2)] [G (4000)] [ZLEN (8)] [CHURN (20000)] [WARM (200000)]
 *)
open Common

datatype ynode = YN of int array * int | YE
datatype tnode = TN of int * ynode ref | TE

val rounds = arg 0 100
val walk = arg 1 1 <> 0
val rd = arg 2 2
val g = arg 3 4000
val zlen = arg 4 8
val churn = arg 5 20000
val warm = arg 6 200000
val () = garbage warm

val nOk = ref 0
val nAbort = ref 0
val nUnchecked = ref 0
val nLost = ref 0
val nStale = ref 0
val nNoLgc = ref 0
val dummyZ = Array.array (1, ~1)

val F_ABORT = 0 val F_RUP = 1 val F_LRUP = 2 val F_S1 = 3 val F_W = 4 val F_S2 = 5
val F_J3 = 6 val F_H = 7 val F_G = 8 val F_W2 = 9 val F_R2UP = 10

fun round r =
  let
    val fl = newFlags 11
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

    fun mid () =
      if not (waitf fl F_R2UP) then NONE
      else
        let
          val ((), ()) = ForkJoin.par (ll, lr)
          val () = setf fl F_J3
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

    (* the reader's part, run by R (rd = 1) or R2 (rd = 2) *)
    fun reader () =
      if not (waitf fl F_J3) then NONE
      else
        let
          val e0 = ent ()
          val y = !X
          val e1 = ent ()
          val z = case y of YN (z, _) => z | YE => (setf fl F_ABORT; dummyZ)
          val () = setf fl F_H
        in
          if MLton.eq (z, dummyZ) orelse not (waitf fl F_G) then NONE
          else
            let
              val stale = if Array.length z >= 2 then Array.sub (z, 1) else ~3
              val () = Array.update (z, 0, 777)
              val () = setf fl F_W2
            in SOME (e1 = e0, stale) end
        end

    fun r2 () = (setf fl F_R2UP; if rd = 2 then reader () else SOME (false, magic))

    fun left () =
      if not (waitf fl F_RUP) then (NONE, NONE)
      else ForkJoin.par (mid, r2)

    fun right () = (setf fl F_RUP; if rd = 1 then reader () else SOME (false, magic))

    val ((mres, r2res), rres) = ForkJoin.par (left, right)
    val readerRes = if rd = 1 then rres else r2res
    val otherOk = (if rd = 1 then r2res else rres) <> NONE
  in
    case (mres, readerRes, otherOk) of
      (SOME (v, lgc), SOME (unchecked, stale), true) =>
        let val lost = v <> 777
            val bad = stale <> magic
        in
          nOk := !nOk + 1;
          if unchecked then nUnchecked := !nUnchecked + 1 else ();
          if lost then nLost := !nLost + 1 else ();
          if bad then nStale := !nStale + 1 else ();
          if not lgc then nNoLgc := !nNoLgc + 1 else ();
          if (unchecked orelse lost orelse bad) andalso r < 3 then
            line ("round " ^ Int.toString r ^ " unchecked " ^ Bool.toString unchecked
                  ^ " lost " ^ Bool.toString lost ^ " (mid read " ^ Int.toString v ^ ")"
                  ^ " stale-read " ^ Int.toString stale ^ " lgc " ^ Bool.toString lgc)
          else ()
        end
    | _ => (nAbort := !nAbort + 1; line ("round " ^ Int.toString r ^ " aborted (a wait timed out)"))
  end

fun loop r = if r >= rounds then () else (round r; loop (r+1))
val () = loop 0
val () = line ("walkgap rounds " ^ Int.toString rounds ^ " walk " ^ Bool.toString walk ^ " rd " ^ Int.toString rd
               ^ " ok " ^ Int.toString (!nOk) ^ " aborted " ^ Int.toString (!nAbort)
               ^ " unchecked " ^ Int.toString (!nUnchecked) ^ " lost " ^ Int.toString (!nLost)
               ^ " stale " ^ Int.toString (!nStale) ^ " lgc-missed " ^ Int.toString (!nNoLgc)
               ^ " entanglements " ^ IntInf.toString (ent ()))
