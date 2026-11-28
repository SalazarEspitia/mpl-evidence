(* v268/t268e.sml: three levels. The contents' inner ref z is read elsewhere (not flattenable); the new value's
 * inner ref is (flattenable). Expected "0 1 0". *)
val z = ref 0
val r = ref (ref z)
val old = MLton.Parallel.compareAndSwap r (!r, ref (ref 1))
val () = print (Int.toString (! (!old)) ^ " " ^ Int.toString (! (! (!r))) ^ " " ^ Int.toString (!z) ^ "\n")
