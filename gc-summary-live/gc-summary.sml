(* Fork PR #9 (gc-summary). A par whose left branch allocates; run with
 * `@mpl procs 2 gc-summary`. On main the human-readable summary prints
 * always-0 MLton counters (bytes scanned, max HH LC size, ...); fixed, it
 * prints the local and concurrent collection counters MPL maintains. *)
fun loop (0, acc) = acc
  | loop (n, acc) = let val l = [n, n+1, n+2] in loop (n-1, acc + List.length l) end
val n = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 10000000
val (r, _) = ForkJoin.par (fn () => loop (n, 0), fn () => ())
val () = print (Int.toString r ^ "\n")
