(* v268/t268k.sml: the CAS result stored into a fresh ref, then read through it. Expected "0 1". *)
val r = ref (ref 0)
val keep = ref (MLton.Parallel.compareAndSwap r (!r, ref 1))
val () = print (Int.toString (! (!keep)) ^ " " ^ Int.toString (! (!r)) ^ "\n")
