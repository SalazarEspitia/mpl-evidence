(* check1 (issue 106, PR 1): MPL.GC.currentHeapSize and currentHeapMapped
 * against what the program keeps. Builds a tree of n leaves in parallel
 * (about 100 bytes each with headers), prints the two figures in MiB, then
 * drops the tree, allocates short-lived data, and prints them again.
 * Arguments: n (default 4000000). *)
val n = case CommandLine.arguments () of [a] => valOf (Int.fromString a) | _ => 4000000
datatype tree = Leaf of real * int array | Node of tree * tree
fun build lo hi =
  if hi - lo = 1 then Leaf (Real.fromInt lo, Array.array (4, lo))
  else let val mid = lo + (hi - lo) div 2
           val (l, r) = if hi - lo > 4096 then ForkJoin.par (fn () => build lo mid, fn () => build mid hi)
                        else (build lo mid, build mid hi)
       in Node (l, r) end
fun sum (Leaf (x, a)) = Real.floor x + Array.sub (a, 3)
  | sum (Node (l, r)) = sum l + sum r
fun churn1 k = let fun mk 0 acc = acc | mk i acc = mk (i-1) ((i, i+1) :: acc)
               in List.foldl (fn ((a, b), s) => s + a - b) 0 (mk k []) end
fun churn lo hi = if hi - lo <= 1 then churn1 20000
  else let val mid = lo + (hi - lo) div 2
           val (a, b) = ForkJoin.par (fn () => churn lo mid, fn () => churn mid hi) in a + b end
fun mib x = Real.fmt (StringCvt.FIX (SOME 1)) (Real.fromLargeInt x / 1048576.0)
fun report label = print (label ^ ": current " ^ mib (MPL.GC.currentHeapSize ())
                          ^ " MiB, mapped " ^ mib (MPL.GC.currentHeapMapped ()) ^ " MiB\n")
val () = report "start"
val t = ref (SOME (build 0 n))
val s = case !t of SOME x => sum x | NONE => 0
val () = print ("tree sum " ^ Int.toString s ^ "\n")
val () = report "built"
val () = t := NONE
fun loop 0 acc = acc | loop i acc = loop (i-1) (acc + churn 0 64)
val c = loop 20 0
val () = report "dropped, churned"
val () = print ("churn " ^ Int.toString c ^ "\n")
