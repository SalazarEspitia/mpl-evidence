(* Array_cas on a bool array (the Array_cas analogue of splittypes-t1). *)
val cas = MLton.Parallel.arrayCompareAndSwap
val a = Array.array (3, false)
val x = cas (a, 1) (false, true)   (* succeeds: false *)
val y = cas (a, 1) (false, true)   (* fails: true *)
val () = print (Bool.toString x ^ " " ^ Bool.toString y ^ " " ^ String.concatWith " " (List.tabulate (3, fn i => Bool.toString (Array.sub (a, i)))) ^ "\n")
