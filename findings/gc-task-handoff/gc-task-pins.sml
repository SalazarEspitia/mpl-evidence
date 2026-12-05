(* Many small parallel computations, one after another, from sequential code
 * at the top level (the pattern of upstream issue 236's paregex). Each round
 * builds an array whose cells are filled by nested par tasks. *)
fun build n =
  let
    val a = Array.array (n, (0, 0))
    fun fill (lo, hi) =
      if hi - lo <= 256 then
        let fun go i = if i < hi then (Array.update (a, i, (i, i + 1)); go (i + 1)) else ()
        in go lo end
      else
        let val mid = lo + (hi - lo) div 2
        in ignore (ForkJoin.par (fn () => fill (lo, mid), fn () => fill (mid, hi))) end
  in
    fill (0, n); a
  end

fun sum a = Array.foldl (fn ((x, y), s) => s + x + y) 0 a

val rounds = case CommandLine.arguments () of [r] => valOf (Int.fromString r) | _ => 2000
val n = 20000
fun loop (r, acc) = if r = rounds then acc else loop (r + 1, acc + sum (build n))
val total = loop (0, 0)
val expected = rounds * n * n   (* sum of i + (i + 1) over 0..n-1 is n * n *)
val () = print (if total = expected then "ok\n" else "WRONG " ^ Int.toString total ^ "\n")
