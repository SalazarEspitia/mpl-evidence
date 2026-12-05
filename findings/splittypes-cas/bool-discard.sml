(* CAS on a bool ref with both constructors, result discarded (the scheduler's flag pattern). *)
val flag = ref false
val () = ignore (MLton.Parallel.compareAndSwap flag (false, true))
val () = print (Bool.toString (!flag) ^ "\n")
