(* Issue 310's program: one collection, then a top-level ref given a fresh 100-element list N times. Prints 5050. *)
val () = MLton.GC.collect ()
val r : int list ref = ref []
val n = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 100000
fun loop 0 = () | loop k = (r := List.tabulate (100, fn i => i + k); loop (k - 1))
val () = loop n
val () = print (Int.toString (List.foldl op+ 0 (!r)) ^ "\n")
