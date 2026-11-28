(* Array_cas whose result is discarded (ignore). *)
datatype st = A | B | C
fun show A = "A" | show B = "B" | show C = "C"
val a = Array.array (2, A)
val () = if CommandLine.arguments () = ["x"] then Array.update (a, 1, B) else ()
val () = ignore (MLton.Parallel.arrayCompareAndSwap (a, 0) (A, C))
val () = print (show (Array.sub (a, 0)) ^ " " ^ show (Array.sub (a, 1)) ^ "\n")
