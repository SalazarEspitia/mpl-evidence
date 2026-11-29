structure Main =
struct
  fun check (name, cond) =
    if cond then ()
    else raise Fail ("FAILED: " ^ name)

  fun run () =
    let
      val nprocs = MLton.Parallel.numberOfProcessors
      val p0 = MLton.Parallel.processorNumber ()
      val () = check ("nprocs >= 1", nprocs >= 1)
      val () = check ("0 <= p0 < nprocs", p0 >= 0 andalso p0 < nprocs)

      (* Exercise Parallel.Deprecated.lockInit / takeLock / releaseLock under contention *)
      val lock = ref (0w0 : Word32.word)
      val () = MLton.Parallel.Deprecated.lockInit lock
      val counter = ref 0

      fun workerLoop 0 = ()
        | workerLoop k =
            let
              val pid = MLton.Parallel.processorNumber ()
              val () = check ("pid in range", pid >= 0 andalso pid < nprocs)
              val () = MLton.Parallel.Deprecated.takeLock lock
              val v = !counter
              val () = counter := v + 1
              val () = MLton.Parallel.Deprecated.releaseLock lock
            in
              workerLoop (k - 1)
            end

      val tasks = 32
      val iters = 2000
      val () =
        ForkJoin.parfor 1 (0, tasks) (fn _ => workerLoop iters)

      val expected = tasks * iters
      val actual = !counter
      val () = check ("locked counter == expected", actual = expected)

      (* Also exercise GC + allocation + remembered set + downpointers under par *)
      val refs = Array.tabulate (256, fn i => ref (Int.toString i))
      val () =
        ForkJoin.parfor 1 (0, 256) (fn i =>
          let
            val xs = List.tabulate (200, fn j => Int.toString (i * 1000 + j))
          in
            Array.sub (refs, i) := String.concatWith "," xs
          end)
      val () =
        let
          fun checkRefs i =
            if i = 256 then ()
            else
              let
                val s = !(Array.sub (refs, i))
              in
                check ("ref non-empty", String.size s > 100);
                checkRefs (i + 1)
              end
        in
          checkRefs 0
        end
    in
      print ("PASS: nprocs=" ^ Int.toString nprocs
             ^ " counter=" ^ Int.toString actual ^ "\n")
    end
end

val () = Main.run ()
