val (a, b) = ForkJoin.par (fn () => 1, fn () => 2)
val () = print (Int.toString (a + b) ^ "\n")
