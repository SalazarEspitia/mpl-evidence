(* cas-con.sml: constructor C reaches the ref only through CAS *)
datatype st = A | B | C
fun show A = "A" | show B = "B" | show C = "C"
val cas = MLton.Parallel.compareAndSwap
val r = ref A
val () = if CommandLine.arguments () = ["x"] then r := B else ()
val old = cas r (A, C)
val () = print (show old ^ " " ^ show (!r) ^ "\n")
