(* datatypes, options, exceptions and refs that cross between tasks *)
datatype tree = Leaf | Node of tree * int * tree
exception Odd of int
fun build (lo, hi) =
  if lo >= hi then Leaf
  else
    let
      val m = (lo + hi) div 2
      val (l, r) = if hi - lo < 64 then (build (lo, m), build (m + 1, hi)) else ForkJoin.par (fn () => build (lo, m), fn () => build (m + 1, hi))
    in Node (l, m, r) end
fun sum Leaf = 0
  | sum (Node (l, x, r)) = let val (a, b) = if x mod 7 = 0 then ForkJoin.par (fn () => sum l, fn () => sum r) else (sum l, sum r) in a + x + b end
fun try i = SOME (if i mod 2 = 1 then raise Odd i else i) handle Odd _ => NONE
val slots : int option array = Array.array (1000, NONE)
val () = ForkJoin.parfor 10 (0, 1000) (fn i => Array.update (slots, i, try i))
val some = Array.foldl (fn (SOME x, a) => a + x | (NONE, a) => a) 0 slots
val caught = (ignore (ForkJoin.par (fn () => sum (build (0, 1000)), fn () => raise Odd 3)); "no") handle Odd k => "Odd " ^ Int.toString k
val () = print (Int.toString (sum (build (0, 20000))) ^ " " ^ Int.toString some ^ " " ^ caught ^ "\n")
