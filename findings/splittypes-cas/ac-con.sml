(* Array_cas: constructor C reaches the array only through the CAS's new operand. *)
datatype st = A | B | C
fun show A = "A" | show B = "B" | show C = "C"
val cas = MLton.Parallel.arrayCompareAndSwap
val a = Array.array (4, A)
val () = if CommandLine.arguments () = ["x"] then Array.update (a, 1, B) else ()
val old = cas (a, 0) (A, C)
val () = print (show old ^ " " ^ String.concatWith " " (List.tabulate (4, fn i => show (Array.sub (a, i)))) ^ "\n")
