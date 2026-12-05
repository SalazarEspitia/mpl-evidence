(* Fork PR #8 (bytes allocated), upstream #228. The loop runs in the left
 * branch of a par, which main does collect, and keeps 200,000 pairs live, so
 * every local collection copies them. On main, the copies' to-space chunks
 * (and other runtime chunks) were counted as program allocation; fixed, the
 * count is what the program allocates, the same with or without collection. *)
fun build k = List.tabulate (k, fn i => (i, i * 2))
val rounds = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 20000
fun work () =
  let
    val keep = build 200000
    fun loop (0, acc) = acc
      | loop (r, acc) = loop (r - 1, acc + List.foldl (fn ((a, b), s) => s + a + b) 0 (build 1000))
  in loop (rounds, 0) + List.length keep end
val (r, _) = ForkJoin.par (work, fn () => 0)
val () = print (Int.toString r ^ "\n")
