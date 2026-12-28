(* tests/rb-repro/rbrepro.sml (2026-12-01): the read barrier's inlined fast path at the MPL level
 * (notes/investigations/rb-fastpath-order/NOTE.md, open question 2; this folder's NOTE.md).
 *
 * The fast path of `!r` (and Array.sub on a pointer array) loads r's field, then r's header, and skips the
 * barrier when r's suspect bit is clear. A down-pointer store `r := c` marks r suspect (ES_add, an RMW on r's
 * header) and only then stores the field. A reader that sees the new field with the old header (hardware load
 * reordering, or a C compiler that loads the header first) gets c without managing it: c is not pinned PIN_ANY,
 * not made a suspect, not remembered for the reader.
 *
 * Shape, per batch (a fresh par of WRITER and READER under a task T at depth d >= 1):
 *   T allocates rs = N fresh refs, each holding dummyC (depth d: shallower than WRITER's heap)
 *   WRITER (depth d+1): for round k: waits until READER is spinning on rs[k]; c = Array.array (1, p0) with a
 *           fresh payload p0 (its own heap); a small random delay; rs[k] := c (a down-pointer: c PIN_DOWN, rs[k]
 *           marked suspect, then the field store). In dmg mode it then M times: G garbage cells, a fresh payload
 *           p, c[0] := p (same heap: no barrier work), and with FORCE MLton.GC.collect () (a local collection
 *           of its heap: the old payloads are now unreachable).
 *   READER (depth d+1, stolen): for round k: e0 = numberEntanglements; spins on GET rs[k] until it isn't dummyC;
 *           e1 = numberEntanglements. e1 = e0 means the read that returned c did not go through the barrier's
 *           entangled path (decheck fails for c, allocated by a concurrent task, so a barriered read counts):
 *           a SKIP. In dmg mode it then reads p = c[0] and checks p HOLD times, again and again, until WRITER's
 *           replacements are done (the entanglement count over these reads tells whether c was a suspect: in a
 *           skip round they also take the fast path). Then it CONFIRMS: GET rs[k] again (repeated until the
 *           count rises, at most 2^20 times): the count rising shows rs[k] is a suspect and c entangled, so the
 *           first read really skipped a barrier it needed (and wasn't, say, a same-heap store that marks nothing).
 *   GET 0: !r (the inlined fast path); GET 1: a failing compareAndSwap (always the runtime's check: the control,
 *   no fast path).
 *
 * A payload is Array.array (W, v) with v = gk*1000 + j (gk the global round, j the replacement); READER checks
 * the length, that all W elements are equal and that v belongs to its round. Freed and reused memory shows up as
 * a bad payload (or a crash).
 *
 * Usage: rbrepro MODE [BATCHES (10)] [N (1000)] [GET (0)] [M (3)] [G (1000)] [FORCE (1)] [W (8)] [HOLD (200)]
 *                [JIT (64)]
 *   MODE wit (witness only) | dmg (witness and damage)
 *   JIT  WRITER spins a pseudo-random 0..JIT-1 iterations before the store
 * Output: "skip ..." lines (one per skipped round, flushed), "bad ..." lines for a bad payload in a round that
 * didn't skip, then "rbrepro ... rounds R skips S confirmed C ... bad-skip B1 bad-noskip B2 ok|WRONG".
 *)

val args = CommandLine.arguments ()
fun arg k d = if length args > k then valOf (Int.fromString (List.nth (args, k))) else d
val mode = if null args then "wit" else hd args
val dmg = mode = "dmg"
val batches = arg 1 10
val n = arg 2 1000
val useCas = arg 3 0 <> 0
val m = arg 4 3
val g = arg 5 1000
val force = arg 6 1 <> 0
val w = arg 7 8
val hold = arg 8 200
val jit = arg 9 64

fun now () = Time.toMilliseconds (Time.now ())
val TIMEOUT = 20000
fun waitFor f =
  let val t0 = now ()
      fun loop (i: int) =
        if f () then true
        else if Int.rem (i, 4096) = 0 andalso now () - t0 > Int.toLarge TIMEOUT then false
        else loop (i+1)
  in loop 1 end

fun line s = (print (s ^ "\n"); TextIO.flushOut TextIO.stdOut)
val sink = ref 0
fun garbage k = if k <= 0 then () else sink := !sink + length (List.tabulate (k, fn i => i))
fun ent () = MPL.GC.numberEntanglements ()

(* the payload check: NONE if p is a payload of global round gk *)
fun check gk (p: int array) =
  let val len = Array.length p
  in if len <> w then SOME ("length " ^ Int.toString len)
     else
       let val v = Array.sub (p, 0)
       in if v div 1000 <> gk orelse v mod 1000 > m then SOME ("p[0] = " ^ Int.toString v)
          else case Array.findi (fn (_, x) => x <> v) p of
                 NONE => NONE
               | SOME (j, x) => SOME ("p[" ^ Int.toString j ^ "] = " ^ Int.toString x ^ " <> p[0] = " ^ Int.toString v)
       end
  end

val tot_rounds = ref 0
val tot_skips = ref 0
val tot_conf = ref 0
val tot_bad_skip = ref 0
val tot_bad_noskip = ref 0
val tot_notstolen = ref 0
val tot_noconf = ref 0

fun batch b =
  let
    val dummyP = Array.array (w, ~1)
    val dummyC = Array.array (1, dummyP)
    val neverC = Array.array (1, dummyP)        (* the CAS's expected value: never stored *)
    val rs = Array.tabulate (n, fn _ => ref dummyC)
    val ctl = Array.array (3, ~1)    (* 0: the round READER spins on; 1: the round WRITER finished; 2: READER up *)
    fun get r = if useCas then MLton.Parallel.compareAndSwap r (neverC, neverC) else !r
    fun writer () =
      let
        val stolen = waitFor (fn () => Array.sub (ctl, 2) = 1)
        (* after the wait, move off T's chunk: Spork's promotion only raises the depth, so WRITER first allocates
         * in its parent's current chunk (tests/src-acq/NOTE.md section 3, item 2) *)
        val () = garbage g
        val seed = ref (b * 7919 + 17)
        fun rand k = (seed := Int.rem (!seed * 75 + 74, 65537); if k <= 0 then 0 else Int.rem (!seed, k))
        fun spinDelay i = if i <= 0 then () else (sink := !sink + 1; spinDelay (i-1))
        fun round k =
          if k >= n then ()
          else
            let
              val gk = b * n + k
              val c = Array.array (1, Array.array (w, gk * 1000))
              val ok = waitFor (fn () => Array.sub (ctl, 0) = k)
              val () = spinDelay (rand jit)
              val () = Array.sub (rs, k) := c
              fun repl j =
                if j > m then ()
                else (garbage g; Array.update (c, 0, Array.array (w, gk * 1000 + j));
                      if force then MLton.GC.collect () else (); repl (j+1))
              (* then drop the last payload too (an up-pointer to T's dummy), so that WRITER's later collections
               * don't trace every earlier round's payload through the kept c's *)
              val () = if dmg then (repl 1; Array.update (c, 0, dummyP)) else ()
              val () = Array.update (ctl, 1, k)
            in if ok then round (k+1) else line ("batch " ^ Int.toString b ^ " round " ^ Int.toString k ^ ": WRITER gave up waiting")
            end
      in
        if stolen then round 0 else (line ("batch " ^ Int.toString b ^ ": READER not stolen in time"); tot_notstolen := !tot_notstolen + 1)
      end
    fun reader () =
      let
        val () = Array.update (ctl, 2, 1)
        (* the spin count steps by 4242 (0x1092), so that the loop can be found in the generated code (a word: no
         * overflow check) *)
        fun spin r (i: Word32.word) =
          let val x = get r in if MLton.eq (x, dummyC) then spin r (i + 0w4242) else (x, Word32.toInt (i div 0w4242)) end
        fun round k =
          if k >= n then ()
          else
            let
              val gk = b * n + k
              val r = Array.sub (rs, k)
              val e0 = ent ()
              val () = Array.update (ctl, 0, k)
              val (c, spins) = spin r 0w0
              val e1 = ent ()
              val skip = e1 = e0
              val () = if skip then line ("skip batch " ^ Int.toString b ^ " round " ^ Int.toString k ^ " spins " ^ Int.toString spins) else ()
              (* dmg: hold and check the payloads read through c until WRITER is done with this round *)
              fun hold_check p h bad first =
                if h <= 0 then (bad, first)
                else case check gk p of
                       NONE => hold_check p (h-1) bad first
                     | SOME msg => hold_check p (h-1) (bad+1) (case first of NONE => SOME msg | s => s)
              fun dloop (reads, bad, first) =
                if Array.sub (ctl, 1) >= k then (reads, bad, first)
                else
                  let val p = Array.sub (c, 0)
                      val (bad', first') = if MLton.eq (p, dummyP) then (bad, first) else hold_check p hold bad first
                  in dloop (reads+1, bad', first') end
              val e2 = ent ()
              val (reads, bad, first) = if dmg then dloop (0, 0, NONE) else (0, 0, NONE)
              val e3 = ent ()
              (* confirm: rs[k] is a suspect and c entangled once the count rises on a read of rs[k] *)
              (* (the result is used, so that the read isn't dropped as dead code) *)
              fun conf i = if i >= 1048576 then false
                           else let val x = get r
                                in if ent () > e3 andalso MLton.eq (x, c) then true else conf (i+1) end
              val confirmed = conf 0
              val () = while Array.sub (ctl, 1) < k do ()
            in
              tot_rounds := !tot_rounds + 1;
              (if skip then (tot_skips := !tot_skips + 1;
                             if confirmed then tot_conf := !tot_conf + 1 else ();
                             if bad > 0 then tot_bad_skip := !tot_bad_skip + 1 else ())
               else if bad > 0 then tot_bad_noskip := !tot_bad_noskip + 1 else ());
              (if not confirmed then tot_noconf := !tot_noconf + 1 else ());
              (if skip orelse bad > 0 then
                 line ((if skip then "skip-end" else "bad") ^ " batch " ^ Int.toString b ^ " round " ^ Int.toString k
                       ^ " confirmed " ^ Bool.toString confirmed
                       ^ " dmg-reads " ^ Int.toString reads ^ " dmg-entangled " ^ IntInf.toString (e3 - e2)
                       ^ " bad " ^ Int.toString bad ^ (case first of NONE => "" | SOME s => " first bad: " ^ s))
               else ());
              round (k+1)
            end
      in round 0 end
  in
    ForkJoin.par (writer, reader); ()
  end

fun batches_ b = if b >= batches then () else (batch b; batches_ (b+1))

(* the left side waits for the right side to be taken, so that this par is promoted and the batches run at
 * depth >= 1 (an object at depth 0 is never checked by the read barrier, assign.c:47) *)
val outer = ref 0
val ((), ()) =
  ForkJoin.par (fn () => (if waitFor (fn () => !outer = 1) then () else line "outer par not stolen in time";
                          batches_ 0),
                fn () => outer := 1)

val bad = !tot_bad_skip + !tot_bad_noskip
val () = line ("rbrepro " ^ mode ^ " batches " ^ Int.toString batches ^ " n " ^ Int.toString n
               ^ " get " ^ (if useCas then "cas" else "deref") ^ " m " ^ Int.toString m ^ " g " ^ Int.toString g
               ^ " force " ^ Bool.toString force ^ " w " ^ Int.toString w ^ " hold " ^ Int.toString hold
               ^ " jit " ^ Int.toString jit
               ^ ": rounds " ^ Int.toString (!tot_rounds) ^ " skips " ^ Int.toString (!tot_skips)
               ^ " confirmed " ^ Int.toString (!tot_conf) ^ " unconfirmed-rounds " ^ Int.toString (!tot_noconf)
               ^ " not-stolen " ^ Int.toString (!tot_notstolen)
               ^ " bad-skip " ^ Int.toString (!tot_bad_skip) ^ " bad-noskip " ^ Int.toString (!tot_bad_noskip)
               ^ (if bad = 0 then " ok" else " WRONG"))
val () = line ("entanglements " ^ IntInf.toString (MPL.GC.numberEntanglements ())
               ^ " checks " ^ IntInf.toString (MPL.GC.numberDisentanglementChecks ())
               ^ " local-gcs " ^ IntInf.toString (MPL.GC.numLocalGCs ()))
