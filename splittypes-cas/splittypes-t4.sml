(* splitTypes and Array_copyArray: the constructor C reaches the vector v only
 * through Array.vector, which copies with the Array_copyArray primitive. *)
datatype t = A | B | C of int
val n = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 10
val src = Array.tabulate (n, fn i => if i = 3 then C i else if i = 4 then B else A)
val v = Array.vector src
fun show A = "A" | show B = "B" | show (C i) = "C" ^ Int.toString i
val () = print (String.concatWith " " (List.tabulate (Vector.length v, fn i => show (Vector.sub (v, i)))) ^ "\n")
