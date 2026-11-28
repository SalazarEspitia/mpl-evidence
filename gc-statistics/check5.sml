(* check5 (issue 106, PRs 5 and 6): a run with local and concurrent
 * collections and data kept near the top level, using no new MPL.GC
 * function, so it compiles with main too. Builds a tree of n leaves in
 * parallel and keeps it while rounds of short-lived parallel allocation run,
 * then prints the tree's sum. Read its gc-summary.
 * Arguments: n (default 4000000), rounds (default 40). *)
val (n, rounds) = case CommandLine.arguments () of
    [a, b] => (valOf (Int.fromString a), valOf (Int.fromString b))
  | [a] => (valOf (Int.fromString a), 40) | _ => (4000000, 40)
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
val t = build 0 n
val () = print ("tree sum " ^ Int.toString (sum t) ^ "\n")
fun loop 0 acc = acc | loop i acc = loop (i-1) (acc + churn 0 64)
val c = loop rounds 0
val () = print ("churn " ^ Int.toString c ^ ", tree sum again " ^ Int.toString (sum t) ^ "\n")
