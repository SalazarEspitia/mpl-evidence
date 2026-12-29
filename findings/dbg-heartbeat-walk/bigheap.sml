(* Keep MB megabytes of small objects live, then compute (parallel fib, little allocation). With the debug runtime
 * every heartbeat walks the live heap's chunks. Usage: bigheap MB FIB *)
val (mb, n) =
  case CommandLine.arguments () of
    [a, b] => (valOf (Int.fromString a), valOf (Int.fromString b))
  | _ => (100, 36)
val count = mb * 1024 * 1024 div 24
fun build (0, acc) = acc | build (k, acc) = build (k - 1, k :: acc)
fun fib n = if n < 2 then n else fib (n - 1) + fib (n - 2)
fun pfib n =
  if n < 20 then fib n
  else let val (a, b) = ForkJoin.par (fn () => pfib (n - 1), fn () => pfib (n - 2)) in a + b end
val t0 = Time.now ()
val live = build (count, [])
val t1 = Time.now ()
fun ms (a, b) = LargeInt.toString (Time.toMilliseconds (Time.- (b, a)))
val () = TextIO.output (TextIO.stdErr, "built " ^ ms (t0, t1) ^ " ms\n")
val r = pfib n
val t2 = Time.now ()
val len = List.length live
val () = print ("bigheap mb " ^ Int.toString mb ^ " fib " ^ Int.toString r ^ " len "
                ^ (if len = count then "ok" else "WRONG") ^ " build_ms " ^ ms (t0, t1) ^ " fib_ms " ^ ms (t1, t2) ^ "\n")
