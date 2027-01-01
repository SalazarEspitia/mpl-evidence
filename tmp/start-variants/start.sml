fun fib n = if n < 20 then seq n else let val (a, b) = ForkJoin.par (fn () => fib (n - 1), fn () => fib (n - 2)) in a + b end
and seq n = if n < 2 then n else seq (n - 1) + seq (n - 2)
val () = print (Int.toString (fib 24) ^ "\n")
