(* v268/t268c.sml: the expected value isn't read from r, so the CAS fails. Expected "0 0". *)
val r = ref (ref 0)
val old = MLton.Parallel.compareAndSwap r (ref 5, ref 1)
val () = print (Int.toString (!old) ^ " " ^ Int.toString (! (!r)) ^ "\n")
