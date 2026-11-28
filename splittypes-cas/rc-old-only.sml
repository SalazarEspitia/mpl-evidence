(* Ref_cas: constructor C appears only as the expected (old) operand; never stored. *)
datatype st = A | B | C
fun show A = "A" | show B = "B" | show C = "C"
val cas = MLton.Parallel.compareAndSwap
val r = ref A
val () = if CommandLine.arguments () = ["x"] then r := B else ()
val old = cas r (C, B)
val () = print (show old ^ " " ^ show (!r) ^ "\n")
