(* After the scheduler boot: reads the depth-0 data from pre.sml, at the top
 * level and in parallel, and runs a sequential loop and a parallel loop. *)
fun sumRange (lo, hi) =
  if hi - lo <= 1000 then
    let fun go (i, a) = if i >= hi then a
          else go (i + 1, (a + List.foldl (op +) 0 (Vector.sub (preKept, i))) mod 1000003)
    in go (lo, 0) end
  else
    let val mid = lo + (hi - lo) div 2
        val (a, b) = ForkJoin.par (fn () => sumRange (lo, mid), fn () => sumRange (mid, hi))
    in (a + b) mod 1000003 end
fun seq (0, acc) = acc
  | seq (k, acc) = seq (k - 1, acc + length (List.tabulate (10, fn i => i + k)))
val r1 = sumRange (0, Vector.length preKept)
val r2 = seq (2000000, 0)
val r3 = List.foldl (op +) 0 (!preRef)
val () = print (String.concatWith " " (map Int.toString [r1, r2, r3]) ^ "\n")
