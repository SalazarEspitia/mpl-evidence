(* CAS on int ref and int array: contents are not a datatype (Unchanged in SplitTypes). *)
val r = ref 1
val a = Array.array (2, 5)
val x = MLton.Parallel.compareAndSwap r (1, 2)
val y = MLton.Parallel.arrayCompareAndSwap (a, 1) (5, 6)
val z = MLton.Parallel.fetchAndAdd r 10
val () = print (String.concatWith " " (map Int.toString [x, y, z, !r, Array.sub (a, 0), Array.sub (a, 1)]) ^ "\n")
