(* A top-level ref, created after a large array, given a fresh 100-element list N times. Only the last list is
 * live; the others are garbage in the program's own heap (TEMPORARY, branch tmp-f5s-upstream). *)
val big = Array.array (100000, 0)
val r : int list ref = ref []
val n = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 100000
fun loop 0 = () | loop k = (r := List.tabulate (100, fn i => i + k); loop (k - 1))
val () = loop n
val () = print (Int.toString (List.foldl op+ 0 (!r) + Array.sub (big, 0)) ^ "\n")
