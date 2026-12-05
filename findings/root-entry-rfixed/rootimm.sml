(* rootimm.sml (2026-12-04): MPL, make_entangled's walk, bug 2 with an IMMUTABLE root (review finding S1 of the fork
 * branch fix-root-entry-rfixed): rootentry.sml with R's walk rooted at an immutable object P instead of the array Y.
 * Code lines: main ad125186b.
 *
 * Per round, at depth 1 (runtime depths: root heap 1; a fork made at depth d puts both sides at d+1):
 *   cellQ = ref (ref QE), cellM = ref (ref PE)   (depth 1)
 *   par (LEFT, R)                  fork at depth 1; R is stolen
 *   LEFT: par (LL, LR)             fork at depth 2; LR is stolen
 *     LR (depth 3): y = Array.array (YLEN, magic) (Y); p = PN (y, r) (immutable, P); q = QN (p, r) (immutable, Q);
 *        objQ = ref q; m = ref p (M); cellQ := objQ; cellM := m. Waits for R's read, then objQ := QE and m := PE,
 *        so that nothing in LEFT's heaps points to P or Y any more.
 *     LL (depth 3): o = !cellQ, q = !o: the walk from Q at lca(LL, LR) = 2 pins Q PIN_ANY at 2 with an entangled
 *        entry, and reaches P (Q's field) and Y (P's field): P and Y PIN_ANY at 2, no entries (children).
 *     R (depth 2), after LL's walk: m = !cellM; p = !m: P is the walk's root at lca(R, LR) = 1. P is immutable
 *        and already PIN_ANY: the walk lowers Y 2 -> 1 (a child, decheck.c:416-421 on main), then P 2 -> 1 with no
 *        pin-type change, so main adds no entry for P (decheck.c:425 on main, pinChange false).
 *   join at depth 2: Q, P and Y in LEFT's depth-2 heap; P and Y pinned at 1 < 2, below their depth, no entries.
 *   LEFT: MLton.GC.collect () (depth 2): Q's entry goes (Q unpinnable, 2 >= 2); if nothing else reaches P and Y,
 *     their chunks are freed while R holds Y. Then garbage.
 *   R: reads Y's elements (Y taken from P's field at its read): anything but magic is DAMAGE.
 *
 * Usage: rootimm [ROUNDS (100)] [REWALK (1)] [YLEN (65536)] [G (4000)] [CHURN (100000)] [WARM (200000)]
 *   as rootentry.sml; REWALK 0 is the control: R reads P before LL's walk, so P's first pin is a root's.
 * Output: notable rounds, then "rootimm rounds N ok K aborted A damaged D invalid I lgc-missed M".
 *)
open Common

datatype pnode = PN of int array * int | PE
datatype qnode = QN of pnode * int | QE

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
    val cellQ : qnode ref ref = ref (ref QE)
    val cellM : pnode ref ref = ref (ref PE)
    val magic = 1000 * r + 11

    fun lr () =
      ( setf fl F_LRUP
      ; garbage g
      ; let val y = Array.array (ylen, magic)
            val () = garbage g
            val p = PN (y, r)
            val q = QN (p, r)
            val objQ = ref q
            val m = ref p
        in cellQ := objQ
         ; cellM := m
         ; setf fl F_S1
         ; if not (waitf fl F_H) then ()
           else (objQ := QE; m := PE; setf fl F_S2)
        end )

    fun ll () =
      if not (waitf fl F_LRUP) orelse not (waitf fl F_S1) then ()
      else
        ( (if rewalk then () else ignore (waitf fl F_H))
        ; let val ob = !cellQ
              val q = !ob
          in case q of
               QN (PN (a, k), k') => (exLL := Probe.examine a; sink := !sink + k + k' + Array.length a)
             | _ => exLL := ~1
          end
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
            val p = !m
            val e1 = ent ()
            val y = case p of PN (a, _) => a | PE => dummy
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
val () = line ("rootimm rounds " ^ Int.toString rounds ^ " rewalk " ^ Bool.toString rewalk
               ^ " ok " ^ Int.toString (!nOk) ^ " aborted " ^ Int.toString (!nAbort)
               ^ " damaged " ^ Int.toString (!nDamaged) ^ " invalid " ^ Int.toString (!nInvalid)
               ^ " lgc-missed " ^ Int.toString (!nNoLgc) ^ " not-entangled " ^ Int.toString (!nNoEnt))
