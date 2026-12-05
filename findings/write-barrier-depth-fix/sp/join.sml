(* wb217b's next fork, with a forced collection on the left. The gates are
 * allocated before the bad write, in E's depth-2 heap. *)
val doWrite = (case CommandLine.arguments () of ["nowrite"] => false | _ => true)
val () =
  ignore (WB270.stolenPar
    (fn () =>
      let
        val started = ref false
        val collected = ref false
        val x = WB270.phases12 doWrite
        val n = 60000
        val lst = List.tabulate (n, fn i => i)
        val expected = (n div 2) * (n - 1)
        val ((), ()) =
          ForkJoin.par
            (fn () =>
              let
                val p = MLton.Parallel.processorNumber ()
                val gcs0 = MPL.GC.numLocalGCsOfProc p
                val () = WB270.await started
                val () = MLton.GC.collect ()
                val () = if MPL.GC.numLocalGCsOfProc p > gcs0 then ()
                         else raise Fail "left collection did not run"
              in
                collected := true
              end,
             fn () => (started := true; WB270.await collected))
      in
        if Array.length x = WB270.big andalso
           List.foldl op+ 0 lst = expected then print "end\n"
        else raise Fail "live data changed"
      end,
     fn () => ()))
