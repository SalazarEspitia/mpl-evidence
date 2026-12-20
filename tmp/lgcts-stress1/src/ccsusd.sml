(* ccsusd.sml (2026-12-20): ccsusn.sml with diagnostics. A wrong cell is reported on stderr with the round, the
 * phase that caught it (1: B's first read; 2: B's kept cells after A went on; 3: B's second read; 4: the kept cells
 * after the second read), the slot, A's progress, and what the cell held (its length up to 4 and its first values).
 * Otherwise the same as ccsusn.sml, whose header follows. *)
(* ccsusn.sml: ccsus.sml with its rounds run inside a par, so no round's ref is in the depth-0 heap (finding 1b,
 * the depth-0 hole). ccsus.sml (2026-12-19, tests/cc-chain-suspect-20261219): a cousin reads cells that the array's owner stores
 * while the owner's heap is under a concurrent collection (CC).
 *
 *   ccsus MODE N STEPS ROUNDS     MODE = early | late
 *
 * Each round forks A and B. A makes an array of N cells [i, i] in its own heap and publishes it through a ref made
 * before the fork, then stores fresh cells [s, s] into its slots (STEPS stores), allocating garbage every 64 stores
 * so that its heap is collected, locally and concurrently. B reads the ref (so the array is entangled for B), then
 * reads slots and keeps the cells it read in its own array, waits while A goes on (A overwrites those slots, so only
 * B holds the old cells, and A's collections run), and checks every kept cell again.
 *   early: B takes the array at once.
 *   late:  B takes it after A has made half its stores, many of them after a CC split A's heap: on upstream main
 *          those stores already marked the array a suspect; with fix-cc-chain-suspect only B's entangled read does.
 * A cell is right when it is [v, v] with 0 <= v < max (N, STEPS). A wrong cell, or a crash, means B got one of A's
 * cells without the read barrier managing it, and A's collection moved or freed it.
 * Run with low CC thresholds so CCs happen: @mpl procs 4 cc-threshold-ratio 1.1 cc-seq-threshold-ratio 1.1 --
 * Prints "rounds R exercised E wrong W", the GC counters, and "end". *)

val (mode, n, steps, rounds) =
  case CommandLine.arguments () of
    [m, a, b, c] => (m, valOf (Int.fromString a), valOf (Int.fromString b), valOf (Int.fromString c))
  | _ => (print "usage: ccsus early|late N STEPS ROUNDS\n"; OS.Process.exit OS.Process.failure)
val late = mode = "late"
val vmax = Int.max (n, steps)

fun nowMs () = Time.toMilliseconds (Time.now ())
fun cas (x: int ref) (a, b) = MLton.Parallel.compareAndSwap x (a, b)
fun get x = cas x (~1, ~1)
fun put (x, v) = let val old = get x in if cas x (old, v) = old then () else put (x, v) end
fun waitUntil (p, ms) =
  let val t = nowMs () + LargeInt.fromInt ms
      fun loop () = p () orelse (nowMs () < t andalso loop ())
  in loop () end

fun churn k = let fun go (0, acc) = List.length acc | go (i, acc) = go (i - 1, i :: acc) in go (k, []) end

fun ok (x: int list) = case x of [v, w] => v = w andalso v >= 0 andalso v < vmax | _ => false
fun describe (x: int list) =
  let fun go (_, [], acc) = (List.rev acc, "end")
        | go (0, _ :: _, acc) = (List.rev acc, "more")
        | go (k, v :: r, acc) = go (k - 1, r, Int.toString v :: acc)
      val (vs, tail) = go (4, x, [])
  in "[" ^ String.concatWith ", " vs ^ "] " ^ tail end
val reports = ref 0
fun report (k, phase, slot, prog, x) =
  if !reports >= 20 then () else
  ( reports := !reports + 1
  ; TextIO.output (TextIO.stdErr, "WRONG round " ^ Int.toString k ^ " phase " ^ Int.toString phase ^ " slot "
      ^ Int.toString slot ^ " prog " ^ Int.toString prog ^ " cell " ^ describe x ^ "\n") )

fun round k =
  let
    val box : int list array option ref = ref NONE
    val prog = ref 0      (* A's stores so far *)
    val adone = ref 0
    val bdone = ref 0
    val exercised = ref 0
    val wrong = ref 0
    fun a () =
      let
        val arr = Array.tabulate (n, fn i => [i, i])
        val () = box := SOME arr
        fun loop s =
          if s >= steps orelse get bdone <> 0 then ()
          else
            ( Array.update (arr, s mod n, [s, s])
            ; if s mod 64 = 0 then (ignore (churn 200); put (prog, s)) else ()
            ; loop (s + 1) )
      in
        loop 0; put (adone, 1)
      end
    fun b () =
      let
        val () = if late then ignore (waitUntil (fn () => get prog >= steps div 2 orelse get adone <> 0, 20000)) else ()
        val arr = case !box of SOME arr => arr | NONE => (ignore (waitUntil (fn () => isSome (!box), 2000));
                                                         case !box of SOME arr => arr | NONE => Array.array (0, []))
        val m = Array.length arr
        val kept : int list array = Array.array (Int.max (1, m), [])
        val phase = ref 1
        fun checkAt (slot, x) = if ok x then () else (wrong := !wrong + 1; report (k, !phase, slot, get prog, x))
      in
        if m = 0 orelse get adone <> 0 then ()
        else
          let
            val p0 = get prog
            fun readAll t = if t >= m then () else
              let val i = (t * 7919) mod m val x = Array.sub (arr, i) in checkAt (i, x); Array.update (kept, t, x); readAll (t + 1) end
            val () = readAll 0
            val () = if get adone = 0 then exercised := 1 else ()
            (* let A overwrite the slots and collect *)
            val () = ignore (waitUntil (fn () => get prog >= p0 + Int.max (2 * m, steps div 4) orelse get adone <> 0, 5000))
            val () = phase := 2
            val () = Array.appi (fn (t, x) => checkAt ((t * 7919) mod m, x)) kept
            val () = phase := 3
            val () = readAll 0
            val () = phase := 4
            val () = Array.appi (fn (t, x) => checkAt ((t * 7919) mod m, x)) kept
          in () end;
        put (bdone, 1)
      end
    val _ = ForkJoin.par (a, b)
  in
    (!exercised, !wrong)
  end

fun go (k, e, w) =
  if k >= rounds then (e, w)
  else let val (e', w') = round k in go (k + 1, e + e', w + w') end
val (e, w) = #1 (ForkJoin.par (fn () => go (0, 0, 0), fn () => ()))
val () = print ("rounds " ^ Int.toString rounds ^ " exercised " ^ Int.toString e ^ " wrong " ^ Int.toString w ^ "\n")
val () = print ("ccs " ^ IntInf.toString (MPL.GC.numCCs ())
                ^ " suspects_marked " ^ IntInf.toString (MPL.GC.numberSuspectsMarked ())
                ^ " entanglements " ^ IntInf.toString (MPL.GC.numberEntanglements ())
                ^ " local_gcs " ^ IntInf.toString (MPL.GC.numLocalGCs ()) ^ "\n")
val () = print "end\n"
