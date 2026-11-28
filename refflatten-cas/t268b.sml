(* v268/t268b.sml: #268's program, also printing the ref's contents after the CAS. Expected "0 1":
 * compareAndSwap returns the old contents (the inner ref holding 0) and leaves the new ref (holding 1) in r. *)
val r = ref (ref 0)
val old = MLton.Parallel.compareAndSwap r (!r, ref 1)
val () = print (Int.toString (!old) ^ " " ^ Int.toString (! (!r)) ^ "\n")
