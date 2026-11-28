(* CAS where the contents type ends up with a single constructor: a datatype with one
 * constructor, and a bool ref that only ever holds true (splitTypesBool "smart" gives it its own tycon). *)
datatype u = U
val r = ref U
val x = MLton.Parallel.compareAndSwap r (U, U)
val b = ref true
val y = MLton.Parallel.compareAndSwap b (true, true)
val a = Array.array (2, true)
val z = MLton.Parallel.arrayCompareAndSwap (a, 0) (true, true)
val () = print ((case x of U => "U") ^ " " ^ Bool.toString y ^ " " ^ Bool.toString z ^ " " ^ Bool.toString (!b) ^ "\n")
