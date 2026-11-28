(* splitTypes and Array_copyVector: C reaches dst only through Array.copyVec. *)
datatype t = A | B | C of int
val n = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 10
val vsrc = Vector.tabulate (n, fn i => if i = 3 then C i else A)
val dst = Array.array (n, B)
val () = Array.copyVec {src = vsrc, dst = dst, di = 0}
fun show A = "A" | show B = "B" | show (C i) = "C" ^ Int.toString i
val () = print (String.concatWith " " (List.tabulate (Array.length dst, fn i => show (Array.sub (dst, i)))) ^ "\n")
