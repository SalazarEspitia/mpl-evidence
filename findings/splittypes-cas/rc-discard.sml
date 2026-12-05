(* Ref_cas whose result is discarded (ignore): the statement keeps no variable. *)
datatype st = A | B | C
fun show A = "A" | show B = "B" | show C = "C"
val r = ref A
val () = if CommandLine.arguments () = ["x"] then r := B else ()
val () = ignore (MLton.Parallel.compareAndSwap r (A, C))
val () = print (show (!r) ^ "\n")
