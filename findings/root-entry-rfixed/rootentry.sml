(* rootentry.sml (2026-12-03): MPL, make_entangled's walk: "a re-walked root with no remembered-set entry"
 * (mpl-evidence proofs/weakcells-pins-g/G-NOTES.md, run (b) `root_no_entry`; code lines: ad125186b).
 *
 * Per round, at depth 1 (runtime depths: root heap 1; a fork made at depth d puts both sides at d+1):
 *   cellP = ref (ref PE), cellM = ref (ref dummy)   (depth 1)
 *   par (LEFT, R)                  fork at depth 1; R ("thread 0") is stolen
 *   LEFT: par (LL, LR)             fork at depth 2; LL is "thread 1", LR (stolen) "thread 2"
 *     LR (depth 3): y = Array.array (YLEN, magic) (Y: large, so in a chunk of its own); p = PN (y, r)
 *        (immutable, P); objP = ref p; m = ref y (M); cellP := objP; cellM := m (down pointers from depth 1:
 *        objP and m PIN_DOWN at 1, with entries). Waits for R's read, then objP := PE and m := dummy, so that
 *        nothing in LEFT's heaps points to Y any more.
 *     LL (depth 3): o = !cellP (objP managed), p = !o: the walk from P at lca(LL, LR) = 2 pins P PIN_ANY at 2
 *        with an entangled entry, and reaches Y through P's field: Y PIN_ANY at 2, no entry (a child).
 *     R (depth 2), after LL's walk: m = !cellM (M managed at 1); y = !m: Y is the walk's root at
 *        lca(R, LR) = 1. It is already PIN_ANY, so its unpin depth goes 2 -> 1 with no pin-type change, and no
 *        entry is added (decheck.c:425, pinChange false, pin.c:118).
 *   join at depth 2: Y and P now in LEFT's depth-2 heap. Y is pinned at 1 < 2, below its depth.
 *   LEFT: MLton.GC.collect () (depth 2): P's entry goes (P unpinnable, 2 >= 2); objP and m are kept by their
 *     down-pointer entries but no longer point to Y. If nothing else reaches Y, its chunk is freed while R
 *     holds Y. Then garbage (reuses freed blocks; the debug runtime fills freed blocks with 0xBF).
 *   R: reads Y's elements: anything but magic is DAMAGE. [probe builds: examine y before and after]
 *
 * Usage: rootentry [ROUNDS (100)] [REWALK (1)] [YLEN (65536)] [G (4000)] [CHURN (100000)] [WARM (200000)]
 * WARM (default 200000): list cells allocated before the first round. At boot the main thread is set to depth 1
 * but keeps allocating in the depth-0 root heap's current chunk until it fills (fork PR 5); without
 * the warm-up, round 0's objects can be at depth 0, where reads skip the barrier. WARM 0 keeps that case.
 *   REWALK 0 is the control: R reads Y through M before LL's walk, so Y's first pin is R's (an entry is added).
 * Output: notable rounds, then "rootentry rounds N ok K aborted A damaged D invalid I lgc-missed M".
 *)
open Common

datatype pnode = PN of int array * int | PE

val rounds = arg 0 100
val rewalk = arg 1 1 <> 0
val ylen = arg 2 65536
val g = arg 3 4000
val churn = arg 4 100000
val warm = arg 5 200000
val () = garbage warm

val nOk = ref 0
val nAbort = ref 0
val nDamaged = ref 0
val nInvalid = ref 0
val nNoLgc = ref 0
val nNoEnt = ref 0
val dummy = Array.array (1, ~1)
val exLL : Int64.int ref = ref ~1

val F_ABORT = 0 val F_RUP = 1 val F_LRUP = 2 val F_S1 = 3 val F_W = 4 val F_H = 5
val F_S2 = 6 val F_G = 7 val F_RD = 8

fun round r =
  let
    val fl = newFlags 9
    val cellP : pnode ref ref = ref (ref PE)
    val cellM : int array ref ref = ref (ref dummy)
    val magic = 1000 * r + 11

    fun lr () =
      ( setf fl F_LRUP
      ; garbage g
      ; let val y = Array.array (ylen, magic)
            val () = garbage g
            val p = PN (y, r)
            val objP = ref p
            val m = ref y
        in cellP := objP
         ; cellM := m
         ; setf fl F_S1
         ; if not (waitf fl F_H) then ()
           else (objP := PE; m := dummy; setf fl F_S2)
        end )

    fun ll () =
      if not (waitf fl F_LRUP) orelse not (waitf fl F_S1) then ()
      else
        ( (if rewalk then () else ignore (waitf fl F_H))
        ; let val ob = !cellP
              val p = !ob
          in case p of PN (a, k) => (exLL := Probe.examine a; sink := !sink + k + Array.length a) | PE => exLL := ~1 end
        ; setf fl F_W
        ; ignore (waitf fl F_S2) )

    fun left () =
      if not (waitf fl F_RUP) then NONE
      else
        let
          val ((), ()) = ForkJoin.par (ll, lr)
          val lg0 = MPL.GC.numLocalGCs ()
          val () = MLton.GC.collect ()
          val lg1 = MPL.GC.numLocalGCs ()
          val () = garbage churn
          val () = setf fl F_G
        in
          if not (waitf fl F_RD) then NONE else SOME (lg1 > lg0)
        end

    fun right () =
      ( setf fl F_RUP
      ; if not ((not rewalk orelse waitf fl F_W) andalso waitf fl F_S1) then NONE
        else
          let
            val m = !cellM
            val e0 = ent ()
            val y = !m
            val e1 = ent ()
            val ex1 = Probe.examine y
            val () = setf fl F_H
          in
            if MLton.eq (y, dummy) then (setf fl F_ABORT; NONE)
            else if not (waitf fl F_G) then NONE
            else
              let
                val ex2 = Probe.examine y
                fun count i bad = if i >= Array.length y then bad
                                  else count (i + 1) (if Array.sub (y, i) <> magic then bad + 1 else bad)
                val bad = count 0 0
                val first = Array.sub (y, 0)
                val () = setf fl F_RD
              in SOME (e1 > e0, ex1, ex2, bad, first) end
          end )

    val (lres, rres) = ForkJoin.par (left, right)
  in
    case (lres, rres) of
      (SOME lgc, SOME (entangled, ex1, ex2, bad, first)) =>
        ( nOk := !nOk + 1
        ; if bad > 0 then nDamaged := !nDamaged + 1 else ()
        ; if invalid ex2 then nInvalid := !nInvalid + 1 else ()
        ; if not lgc then nNoLgc := !nNoLgc + 1 else ()
        ; if not entangled then nNoEnt := !nNoEnt + 1 else ()
        ; if bad > 0 orelse invalid ex2 orelse (r < 3 andalso Probe.available) then
            line ("round " ^ Int.toString r ^ " bad-elements " ^ Int.toString bad ^ " y[0] " ^ Int.toString first
                  ^ " (magic " ^ Int.toString magic ^ ") lgc " ^ Bool.toString lgc
                  ^ " entangled-read " ^ Bool.toString entangled
                  ^ (if Probe.available then " | y after LL's walk: " ^ decode (!exLL) ^ " | y at R's read: " ^ decode ex1 ^ " | y after GC: " ^ decode ex2 else ""))
          else () )
    | _ => (nAbort := !nAbort + 1; line ("round " ^ Int.toString r ^ " aborted (a wait timed out)"))
  end

fun loop r = if r >= rounds then () else (round r; loop (r+1))
val () = loop 0
val () = line ("rootentry rounds " ^ Int.toString rounds ^ " rewalk " ^ Bool.toString rewalk
               ^ " ok " ^ Int.toString (!nOk) ^ " aborted " ^ Int.toString (!nAbort)
               ^ " damaged " ^ Int.toString (!nDamaged) ^ " invalid " ^ Int.toString (!nInvalid)
               ^ " lgc-missed " ^ Int.toString (!nNoLgc) ^ " not-entangled " ^ Int.toString (!nNoEnt))
