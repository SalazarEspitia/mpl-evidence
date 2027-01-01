(* The same gap in another list of the basis: a write through the list behind OS.Process.atExit is lost.
 *   LEFT   makes an array d that holds the array o, and registers an exit function over d
 *   RIGHT  calls OS.Process.exit, which runs that function here: it takes o from d and keeps it
 *   LEFT   collects (MLton.GC.collect): o moves, as nothing records that RIGHT holds it
 *   RIGHT  writes 777 into o
 *   LEFT   reads d[0][0]: 777, or the write was lost
 * Prints "the write was kept" or "the write was LOST". *)
fun set (s, i) = ignore (MLton.Parallel.compareAndSwap s (i - 1, i))
fun await (s, i) = if MLton.Parallel.compareAndSwap s (i, i) = i then () else await (s, i)
fun work n = ignore (length (List.tabulate (n, fn k => k)))
val none : int array = Array.array (8, ~1)
val () = work 200000
val s = ref 0
val kept = ref 0
fun say () = print ("the write was " ^ (if MLton.Parallel.compareAndSwap kept (1, 1) = 1 then "kept" else "LOST") ^ "\n")
fun hold d = let val oh = Array.sub (d, 0) in set (s, 3); await (s, 4); Array.update (oh, 0, 777); set (s, 5) end
fun left () =
  let val () = await (s, 1)
      val () = work 20000
      val d = Array.array (2, none)
      val () = OS.Process.atExit (fn () => (hold d; await (s, 6); say ()))
      val () = Array.update (d, 0, Array.array (8, 1000))
  in set (s, 2); await (s, 3); work 20000; MLton.GC.collect (); work 20000; set (s, 4); await (s, 5)
   ; if Array.sub (Array.sub (d, 0), 0) = 777 then ignore (MLton.Parallel.compareAndSwap kept (0, 1)) else ()
   ; set (s, 6)
   ; await (s, 7) end       (* RIGHT ends the program *)
fun right () = (set (s, 1); await (s, 2); OS.Process.exit OS.Process.success)
val _ = ForkJoin.par (left, right)
