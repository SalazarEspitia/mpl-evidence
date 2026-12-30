(* The same gap in another list of the basis: a write through the list behind MLton.Exn.addExnMessager is lost. In each round:
 *   LEFT   makes an array d, puts a function over d in the list, and stores the array o in d
 *   RIGHT  calls exnMessage, which runs that function here: it takes o from d and keeps it
 *   LEFT   collects (MLton.GC.collect): o moves, as nothing records that RIGHT holds it
 *   RIGHT  writes 777 into o
 *   LEFT   reads d[0][0]: 777, or the write was lost
 * Usage: messager [ROUNDS (50)]. Prints "kept N" when every write was kept, else "LOST K of N". *)
val rounds = case CommandLine.arguments () of [a] => valOf (Int.fromString a) | _ => 50
fun set (s, i) = ignore (MLton.Parallel.compareAndSwap s (i - 1, i))
fun await (s, i) = if MLton.Parallel.compareAndSwap s (i, i) = i then () else await (s, i)
fun work n = ignore (length (List.tabulate (n, fn k => k)))
exception Give of int
val none : int array = Array.array (8, ~1)
val () = work 200000
fun round r =
  let
    val s = ref 0
    fun hold d = let val oh = Array.sub (d, 0) in set (s, 3); await (s, 4); Array.update (oh, 0, 777); set (s, 5) end
    fun left () =
      let val () = await (s, 1)
          val () = work 20000
          val d = Array.array (2, none)
          val () = MLton.Exn.addExnMessager (fn e => case e of Give k => if k = r then (hold d; SOME "") else NONE | _ => NONE)
          val () = Array.update (d, 0, Array.array (8, 1000 + r))
          val () = set (s, 2)
      in await (s, 3); work 4000; MLton.GC.collect (); set (s, 4); await (s, 5); Array.sub (Array.sub (d, 0), 0) = 777 end
    fun right () = (set (s, 1); await (s, 2); ignore (exnMessage (Give r)))
  in #1 (ForkJoin.par (left, right)) end
fun loop (r, lost) = if r = rounds then lost else loop (r + 1, if round r then lost else lost + 1)
val lost = loop (0, 0)
val () = print (if lost = 0 then "kept " ^ Int.toString rounds ^ "\n" else "LOST " ^ Int.toString lost ^ " of " ^ Int.toString rounds ^ "\n")
