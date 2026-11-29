(* Scheduler loaded, no par: a live table of lists, overwritten at random,
 * so the write barrier runs while concurrent collections are in progress. *)
val n = 100000
val tbl = Array.array (n, [] : int list)
val seed = ref 0w12345 : Word.word ref
fun rnd () = (seed := !seed * 0w1103515245 + 0w12345; Word.toInt (Word.>> (!seed, 0w8)) mod n)
fun step 0 = ()
  | step k =
      let val i = rnd ()
          val l = Array.sub (tbl, i)
      in Array.update (tbl, i, if length l > 20 then [k] else k :: l); step (k - 1) end
val steps = case CommandLine.arguments () of [a] => valOf (Int.fromString a) | _ => 30000000
val () = step steps
val sum = Array.foldl (fn (l, s) => s + length l) 0 tbl
val () = print ("procs " ^ Int.toString (MLton.Parallel.numberOfProcessors) ^ " " ^ Int.toString sum ^ "\n")
