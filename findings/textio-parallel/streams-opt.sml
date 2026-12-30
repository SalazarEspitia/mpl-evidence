(* streams-par.sml's writes with one change in the program:
 *   lock      a lock around each open and each close; the writes run in parallel
 *   outside   all 64 streams are opened before the parallel part and closed after it; the tasks only write
 * Usage: streams-opt lock|outside DIR *)
val (mode, dir) = case CommandLine.arguments () of [m, d] => (m, d) | _ => raise Fail "usage: streams-opt lock|outside DIR"
fun name i = dir ^ "/f" ^ Int.toString i
fun line (i, j) = "task " ^ Int.toString i ^ " line " ^ Int.toString j ^ "\n"
fun work () = ignore (length (List.tabulate (20000, fn k => k)))
fun put (i, os) = let fun loop j = if j = 10 then () else (TextIO.output (os, line (i, j)); work (); loop (j + 1)) in loop 0 end
val l = ref 0
fun take () = if MLton.Parallel.compareAndSwap l (0, 1) = 0 then () else take ()
fun locked f = let val () = take () val r = f () in ignore (MLton.Parallel.compareAndSwap l (1, 0)); r end
fun lockTask i =
  let val os = locked (fn () => TextIO.openOut (name i)) in put (i, os); locked (fn () => TextIO.closeOut os) end
val () =
  case mode of
    "lock" => ForkJoin.parfor 1 (0, 64) lockTask
  | _ => let val v = Vector.tabulate (64, fn i => TextIO.openOut (name i))
         in ForkJoin.parfor 1 (0, 64) (fn i => put (i, Vector.sub (v, i))); Vector.app TextIO.closeOut v end
val () = print "done\n"
