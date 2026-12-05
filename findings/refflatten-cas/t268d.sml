(* v268/t268d.sml: the inner ref is a variable of its own, used only to build r and as the expected value. Expected "0 1". *)
val a = ref 0
val r = ref a
val old = MLton.Parallel.compareAndSwap r (a, ref 1)
val () = print (Int.toString (!old) ^ " " ^ Int.toString (! (!r)) ^ "\n")
