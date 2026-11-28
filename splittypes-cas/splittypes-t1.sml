(* CAS on a bool ref, as structure One did before it switched to Word8. *)
val cas = MLton.Parallel.compareAndSwap
val flag = ref false
val a = cas flag (false, true)     (* should succeed: returns false *)
val b = cas flag (false, true)     (* should fail: returns true *)
val () = print (Bool.toString a ^ " " ^ Bool.toString b ^ " " ^ Bool.toString (!flag) ^ "\n")
