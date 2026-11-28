(* v268/t268i.sml: Array_cas on an 'a ref ref array. The elements' inner ref z is read elsewhere; the new value's
 * inner ref is flattenable. Expected "0 1 0". *)
val z = ref 0
val a = Array.array (1, ref z)
val old = MLton.Parallel.arrayCompareAndSwap (a, 0) (Array.sub (a, 0), ref (ref 1))
val () = print (Int.toString (! (!old)) ^ " " ^ Int.toString (! (! (Array.sub (a, 0)))) ^ " " ^ Int.toString (!z) ^ "\n")
