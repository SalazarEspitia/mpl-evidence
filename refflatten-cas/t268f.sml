(* v268/t268f.sml: three levels, the other way round. The contents' inner ref is flattenable; the new value's
 * inner ref z is read elsewhere. Expected "0 1 1". *)
val z = ref 1
val r = ref (ref (ref 0))
val old = MLton.Parallel.compareAndSwap r (!r, ref z)
val () = print (Int.toString (! (!old)) ^ " " ^ Int.toString (! (! (!r))) ^ " " ^ Int.toString (!z) ^ "\n")
