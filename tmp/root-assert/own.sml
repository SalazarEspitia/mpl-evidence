val n = length (CommandLine.arguments ())
fun alloc k = length (List.tabulate (k, fn i => i))
val a = Array.array (1, Array.array (0, Array.array (0, 0)))
fun left () =
  let val d = Array.sub (a, 0)
  in if Array.length d = 0 then left ()     (* wait for right *)
     else Array.update (d, 0, (alloc 3000; Array.array (1000, n)))  (* an object of its own *)
  end
fun right () = Array.update (a, 0, Array.array (1, Array.array (0, 0)))
val _ = ForkJoin.par (left, right)
val _ = ForkJoin.par (fn () => alloc 3000000, fn () => alloc 3000000)
val y = Array.sub (Array.sub (a, 0), 0)
val () = print (if Array.length y = 1000 andalso Array.all (fn v => v = 0) y then "right\n" else "WRONG\n")
