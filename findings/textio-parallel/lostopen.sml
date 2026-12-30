(* Lost output: N tasks each open a file, write one line and leave the stream open, for the exit to flush. A file that is empty after a
 * normal exit had its stream dropped from the list of open streams. Usage: lostopen N DIR *)
val (n, dir) = case CommandLine.arguments () of [a, d] => (valOf (Int.fromString a), d) | _ => raise Fail "usage: lostopen N DIR"
val () = ForkJoin.parfor 1 (0, n) (fn i =>
  let val os = TextIO.openOut (dir ^ "/f" ^ Int.toString i)
  in TextIO.output (os, "line " ^ Int.toString i ^ "\n"); ignore (length (List.tabulate (20000, fn k => k))) end)
val () = print "done\n"
