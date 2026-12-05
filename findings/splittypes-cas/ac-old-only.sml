(* Array_cas: constructor C appears only as the expected (old) operand; never stored. *)
datatype st = A | B | C
fun show A = "A" | show B = "B" | show C = "C"
val cas = MLton.Parallel.arrayCompareAndSwap
val a = Array.array (2, A)
val () = if CommandLine.arguments () = ["x"] then Array.update (a, 0, B) else ()
val old = cas (a, 0) (C, B)
val () = print (show old ^ " " ^ show (Array.sub (a, 0)) ^ " " ^ show (Array.sub (a, 1)) ^ "\n")
