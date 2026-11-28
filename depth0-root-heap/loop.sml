(* Sequential, no fork-join: each iteration allocates a short list and drops it. *)
fun loop (0, acc) = acc
  | loop (k, acc) = loop (k - 1, acc + length (List.tabulate (10, fn i => i + k)))
val () = print (Int.toString (loop (10000000, 0)) ^ "\n")
