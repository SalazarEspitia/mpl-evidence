(* Issue 317's program. Prints "right 3000000", or "WRONG 3000000" when the array z holds was freed. *)
fun set (s, i) = ignore (MLton.Parallel.compareAndSwap s (i - 1, i))
fun await (s, i) = if MLton.Parallel.compareAndSwap s (i, i) = i then () else await (s, i)
fun list n = List.tabulate (n, fn i => i)
fun work () = length (list 40000)
(* k times: a large array, dropped at once, and a fork, where a CC can start *)
fun churn 0 = ()
  | churn k = if Array.sub (Array.array (1000000, k), k) + op+ (ForkJoin.par (work, work)) = 0
              then () else churn (k - 1)
val live = list 3000000                 (* makes CC 1 long *)
val z = Array.array (1, Array.array (1, 0))
val () = churn 40                       (* CC 1 starts, on the heap that has z *)
val a = Array.array (1, Array.array (1, 0))
val s = ref 0
val _ = ForkJoin.par
  (fn () => (await (s, 1); Array.update (a, 0, Array.array (8192, 7)); set (s, 2)),
   fn () => (set (s, 1); await (s, 2); Array.update (z, 0, Array.sub (a, 0))))
val () = churn 60                       (* CC 2 starts, on the heap that has a *)
val x = Array.sub (z, 0)
val ok = Array.length x = 8192 andalso Array.all (fn y => y = 7) x
         (* andalso Array.sub (a, 0) = x *)
val () = print ((if ok then "right " else "WRONG ") ^ Int.toString (length live) ^ "\n")
