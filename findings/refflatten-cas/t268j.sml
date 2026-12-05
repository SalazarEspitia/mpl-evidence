(* v268/t268j.sml: a CAS retry loop, the result compared with MLton.eq (the usual lock-free pattern). Expected "10". *)
val cell = ref (ref 0)
fun incr () =
  let val cur = !cell
      val nxt = ref (!cur + 1)
  in if MLton.eq (MLton.Parallel.compareAndSwap cell (cur, nxt), cur) then () else incr ()
  end
fun loop 0 = () | loop k = (incr (); loop (k - 1))
val () = loop 10
val () = print (Int.toString (! (!cell)) ^ "\n")
