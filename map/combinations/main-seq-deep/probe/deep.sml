(* A recursion that isn't a tail call, DEPTH frames deep, done REPS times; then how many stack frames the runtime
 * walked at most at a heartbeat (it only counts them with assertions on) (TEMPORARY, branch tmp-f5s-upstream). *)
val (depth, reps) =
  case CommandLine.arguments () of
    [d, r] => (valOf (Int.fromString d), valOf (Int.fromString r))
  | _ => (20000, 100)
fun f 0 = 0 | f n = 1 + f (n - 1)
fun loop (0, acc) = acc | loop (k, acc) = loop (k - 1, acc + f depth)
val () = print (Int.toString (loop (reps, 0)) ^ "\n")
val () = print ("WALKED " ^ IntInf.toString (MPL.GC.maxStackFramesWalkedForHeartbeat ()) ^ "\n")
