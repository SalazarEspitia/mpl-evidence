(* common.sml: phases 1-2 of repro/cases/wb270/wb217b.sml, unchanged, as a function, and the pieces the variants
 * build phase 3 from.  Every variant runs  WB.run NAME phase3 : the top-level par of wb217b, whose left side (E)
 * runs phases 1-2 and then the variant's phase 3.
 *
 * After phase 2 (with the write), E's thread is at depth 2 and its chain's head heap is at depth 3 (the heap
 * HM_HH_getHeapAtDepth made for W, merged one level only by HM_HH_promoteChunks at the join).
 *
 * Argument: "nowrite" for the control (W reads D but doesn't write X into it); anything else, or nothing, writes.
 * Output: progress markers "== ..." on stdout (print flushes), "check ...: ok" or "check ...: WRONG ...", and
 * "end" last.
 *)
structure WB =
struct
  val par = ForkJoin.par
  val doWrite = (case CommandLine.arguments () of ["nowrite"] => false | _ => true)

  fun now () = Time.toMilliseconds (Time.now ())
  fun spin ms =
    let val t0 = now ()
        fun loop (i: int) = if now () - t0 >= Int.toLarge ms then i else loop (i+1)
    in ignore (loop 0) end

  (* one write(2) per marker, unbuffered: TextIO's buffer is not safe for two threads printing at once (the first
   * runs, with print, showed lines duplicated and lost in the fork variants). *)
  fun say s =
    ignore (Posix.IO.writeVec (Posix.FileSys.stdout, Word8VectorSlice.full (Byte.stringToBytes ("== " ^ s ^ "\n"))))
  (* this processor, and its count of local collections so far (MPL.GC.numLocalGCsOfProc; a running task stays on
   * its processor until it forks or joins, and only it runs there meanwhile) *)
  fun proc () = MLton.Parallel.processorNumber ()
  fun lgcs p = MPL.GC.numLocalGCsOfProc p
  fun sayG s = let val p = proc () in
    say (s ^ " (proc " ^ Int.toString p ^ ", local GCs on it so far " ^ IntInf.toString (lgcs p) ^ ")") end
  (* a fork branch that says when it starts and ends, on which processor, and how many local collections that
   * processor did while the branch ran *)
  fun side name f () =
    let val p = proc () val g0 = lgcs p
        val () = say (name ^ ": start (proc " ^ Int.toString p ^ ")")
        val () = f ()
        val p' = proc ()
    in say (name ^ ": done (proc " ^ Int.toString p' ^ ", "
            ^ (if p' = p then IntInf.toString (lgcs p - g0) ^ " local GCs during the branch"
               else "moved from proc " ^ Int.toString p) ^ ")")
    end

  val big = 200000

  (* phases 1 and 2 of wb217b.sml, line for line (the body of experiment up to "phase 2 done") *)
  fun phases12 () =
    let
      val () = spin 40
      val cell : int array array option ref = ref NONE
      val flag = ref 0
      val ((x, ()), ()) =
        par (fn () => par (fn () => (spin 40; Array.array (big, 0)), fn () => ()),
             fn () => ())
      fun waitFlag t0 =
        if !flag = 1 then true
        else if now () - t0 > 10000 then false
        else waitFlag t0
      fun taskT () =
        let
          val () = spin 40
          val x0 = Array.array (1, 0)
          val d = Array.array (big, x0)
          val () = cell := SOME d
        in
          if waitFlag (now ()) then () else print "T: timeout (W not stolen?)\n"
        end
      fun taskW () =
        let
          fun wait t0 =
            case !cell of
              SOME d => SOME d
            | NONE => if now () - t0 > 10000 then NONE else wait t0
        in
          case wait (now ()) of
            NONE => print "W: timeout (not concurrent with T)\n"
          | SOME d => ((if doWrite then Array.update (d, 0, x) else ()); flag := 1)
        end
      val _ = par (fn () => par (taskT, fn () => ()), taskW)
      val () = print "phase 2 done\n"
    in
      ()
    end

  (* phase 3 pieces, as in wb217b *)
  val n = 60000   (* keeps the sum within a 32-bit Int *)
  fun mkList () = List.tabulate (n, fn i => i)
  fun sum l = List.foldl op+ 0 l
  val expect = (n div 2) * (n - 1)   (* 1799970000 < 2^31; n even *)

  (* wb217b's reader: sums lst for ms milliseconds; returns (rounds, wrong sums) *)
  fun reader lst ms =
    let
      val t0 = now ()
      val bad = ref 0
      val rounds = ref 0
      fun loop () =
        if now () - t0 > ms then () else
        ( (if sum lst <> expect then bad := !bad + 1 else ())
        ; rounds := !rounds + 1
        ; loop () )
    in loop (); (!rounds, !bad) end

  (* wb217b's churn: allocates lists of 50000 for ms milliseconds (local allocation; local collections) *)
  fun churn ms =
    let
      val () = spin 40
      val t0 = now ()
      fun loop (acc: int) =
        if now () - t0 > ms then acc
        else loop (acc + List.length (List.tabulate (50000, fn i => i + acc)))
    in ignore (loop 0) end

  (* counts to 10^9 in an Int loop: no allocation, so no local collection (forkpure showed 0 during a branch) *)
  fun count (i: int) = if i >= 1000000000 then i else count (i + 1)
  fun countOnly () = ignore (count 0)

  (* spins only: no allocation beyond what Time.now itself does *)
  fun spinOnly ms = spin ms

  fun check what lst =
    let val s = sum lst in
      if s = expect then say ("check " ^ what ^ ": ok")
      else say ("check " ^ what ^ ": WRONG (sum " ^ Int.toString s ^ ")")
    end

  fun report (rounds, bad) =
    if bad = 0 then say ("check reader: ok (" ^ Int.toString rounds ^ " rounds)")
    else say ("check reader: WRONG (" ^ Int.toString bad ^ " wrong sums of " ^ Int.toString rounds ^ ")")

  fun run name phase3 =
    ( say (name ^ " " ^ (if doWrite then "write" else "nowrite"))
    ; ignore (par (fn () => (phases12 (); say "phase 3 start"; phase3 (); say "phase 3 done"), fn () => ()))
    ; print "end\n" )
end
