(* v268/t268h.sml: Array_cas on an 'a ref array whose element is read afterwards. Expected "0 7". *)
val a = Array.tabulate (2, fn i => ref i)
val old = MLton.Parallel.arrayCompareAndSwap (a, 0) (Array.sub (a, 0), ref 7)
val () = print (Int.toString (!old) ^ " " ^ Int.toString (! (Array.sub (a, 0))) ^ "\n")
