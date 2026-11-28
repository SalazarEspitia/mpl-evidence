(* v268/t268l.sml: a ref holding a ref inside a tuple, CAS'd from a function (not at top level). Expected "3 4". *)
fun go n =
  let val r = ref (ref n)
      val old = MLton.Parallel.compareAndSwap r (!r, ref (n + 1))
  in (!old, ! (!r))
  end
val (x, y) = go (valOf (Int.fromString "3"))
val () = print (Int.toString x ^ " " ^ Int.toString y ^ "\n")
