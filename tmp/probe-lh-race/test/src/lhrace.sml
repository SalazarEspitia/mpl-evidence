(* tests/lh-race/src/lhrace.sml (2026-12-13): drives branch probe-lh-race (MPL_LH_RACE) into the race that
 * PR 71's last commit (a0504130c) closes: a path compression by A whose store lands after the chunk's owner B
 * has joined the heap A found and has kept the chunk in a local collection that retired that heap's node.
 * NOTE.md has the interleaving with file:line.
 *
 * Fork tree (run with @mpl procs 2: B = proc 0, A = proc 1; every par's left side waits until its fork is
 * promoted; A is busy in Y throughout, so no other right side is stolen):
 *
 *   root --par--> E on B (depth 2): r = ref (small array), in E's heap
 *     E --par--> X on B (depth 3): a3, a large array (makes B's heap H3)
 *                  X --par--> M (depth 4): a4 (H4)
 *                               M --par--> I (depth 5): o, a large array (its own chunk C, heap H5);
 *                                            r := o (down-pointer: o pinned, remembered in H5)
 *                               join: H5 linked into H4; stage 2
 *                  join: B's probe waits until A is parked, then H4 is linked into H3
 *                  MLton.GC.collect (): B's local collection at depth 3 keeps C (o is pinned, unpin depth 2),
 *                  sets C's levelHead to H3's node and retires H4's and H5's nodes; the probe then releases A,
 *                  waits for A's store and prints "lh-race: RESULT OK|STALE"
 *       \--> Y on A (depth 3, stolen): waits for stage 2; o' = !r (entangled read);
 *                  MLton.GC.collect (): A's local collection meets o' on its stack and path-compresses C
 *                  (start: H5's node, cursor: H4's node, a root then) before its scope check; the probe parks A
 *                  just before the store
 *
 * Arguments: [race|uaf] [N (300)]. "uaf": after the race both sides allocate large arrays (runtime entries, so
 * the heap-record EBR advances and B frees H4's node: the probe's "lh-race: FREED ... DANGLING|ok" line), B
 * allocating N of them; then B collects again (its collection reads C's levelHead) and both check o.
 * Output: "== ..." progress, "check A|B: ok|WRONG", "timeout: ..." if a step didn't happen in 10 s, "end" last.
 *)
val par = ForkJoin.par

val args = CommandLine.arguments ()
val mode = case args of [] => "race" | m :: _ => m
val churnN = case args of _ :: k :: _ => (case Int.fromString k of SOME k => k | NONE => 300) | _ => 300
val () = if mode = "race" orelse mode = "uaf" then ()
         else (TextIO.output (TextIO.stdErr, "mode must be race or uaf\n"); OS.Process.exit OS.Process.failure)

fun now () = Time.toMilliseconds (Time.now ())
fun line s =
  ignore (Posix.IO.writeVec (Posix.FileSys.stdout, Word8VectorSlice.full (Byte.stringToBytes (s ^ "\n"))))
fun say s = line ("== " ^ s)
fun proc () = Int.toString (MLton.Parallel.processorNumber ())

(* wait until f () holds, at most 10 s (the clock is read once per 4096 tries); true if it held *)
val TIMEOUT = 10000
fun waitFor f =
  let val t0 = now ()
      fun loop (i: int) =
        if f () then true
        else if i >= 4096 then (if now () - t0 > Int.toLarge TIMEOUT then false else loop 0)
        else loop (i+1)
  in loop 0 end

val timeouts = ref 0
fun timeout what = (timeouts := !timeouts + 1; line ("timeout: " ^ what))
fun promoted d what =
  if waitFor (fn () => ForkJoin.maxForkDepthSoFar () >= d) then () else timeout ("fork not promoted: " ^ what)

(* 160 KB: above half a block, so each one gets a chunk of its own, in the heap at the current depth *)
val LARGE = 20000
val sink = ref 0
fun keep (a: int array) = sink := !sink + Array.sub (a, 0)
fun sumOf (a: int array) = Array.foldl op+ 0 a
fun churn continue =
  let fun loop n = if continue n then (keep (Array.array (LARGE, n)); loop (n+1)) else n
  in loop 0 end
fun check who (a: int array) =
  line ("check " ^ who ^ ": " ^ (if Array.length a = LARGE andalso sumOf a = 7 * LARGE then "ok" else "WRONG"))

fun experiment () =
  let
    val () = promoted 1 "root"
    val r : int array ref = ref (Array.array (1, 0))
    val stage = ref 0
    val yStarted = ref false
    fun waitStage k what = if waitFor (fn () => !stage >= k) then () else timeout what

    fun innermost () =                                    (* I, on B, depth 5 *)
      let
        val () = promoted 4 "M's fork"
        val obj = Array.array (LARGE, 7)
      in
        r := obj; say ("B (proc " ^ proc () ^ "): o allocated at depth 5 and stored into r")
      end

    fun middle () =                                       (* M, on B, depth 4 *)
      let
        val () = promoted 3 "X's fork"
        val a4 = Array.array (LARGE, 4)
        val _ = par (innermost, fn () => ())
      in
        stage := 2; keep a4
      end

    fun left () =                                         (* X, on B, depth 3 *)
      let
        val () = promoted 2 "E's fork"
        val () = if waitFor (fn () => !yStarted) then () else timeout "Y not stolen"
        val a3 = Array.array (LARGE, 3)
        val _ = par (middle, fn () => ())
        val () = say "B: depth 4 joined into depth 3; B collects"
        val () = MLton.GC.collect ()
        val () = say "B: collection done"
        val () = stage := 3
        val () =
          if mode <> "uaf" then ()
          else ( say ("B: " ^ Int.toString (churn (fn n => n < churnN)) ^ " large allocations")
               ; stage := 4
               ; MLton.GC.collect ()
               ; say "B: second collection done" )
      in
        keep a3; check "B" (!r); stage := 5
      end

    fun right () =                                        (* Y, on A, depth 3 *)
      let
        val () = yStarted := true
        val () = say ("A (proc " ^ proc () ^ "): Y started")
        val () = waitStage 2 "B's depth 5 not joined"
        val obj = !r
        val () = say "A: read o through r; A collects"
        val () = MLton.GC.collect ()
        val () = say "A: collection done"
        val () = waitStage 3 "B's collection"
        val () =
          if mode <> "uaf" then ()
          else say ("A: " ^ Int.toString (churn (fn _ => !stage < 4)) ^ " large allocations")
        val () = waitStage 5 "B's check"
      in
        check "A" obj
      end
  in
    say ("start: mode " ^ mode ^ (if mode = "uaf" then ", N " ^ Int.toString churnN else ""));
    ignore (par (left, right))
  end

val _ = par (experiment, fn () => ())
val () = line ("summary: timeouts " ^ Int.toString (!timeouts) ^ " (sink " ^ Int.toString (!sink) ^ ")")
val () = line "end"
