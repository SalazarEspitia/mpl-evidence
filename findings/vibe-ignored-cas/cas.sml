val r = ref 0
val a = Array.array (1, 0)
val _ = MLton.Parallel.compareAndSwap r (0, 1)
val _ = MLton.Parallel.arrayCompareAndSwap (a, 0) (0, 1)
val () = print (Int.toString (!r) ^ " " ^ Int.toString (Array.sub (a, 0)) ^ "\n")
