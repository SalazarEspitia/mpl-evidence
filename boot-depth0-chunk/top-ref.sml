(* A top-level ref, updated in a loop with fresh data; old values are garbage. *)
val r : int list ref = ref []
val n = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 100000
fun loop 0 = () | loop k = (r := List.tabulate (100, fn i => i + k); loop (k - 1))
val () = loop n
val () = print (Int.toString (List.foldl op+ 0 (!r)) ^ "\n")
