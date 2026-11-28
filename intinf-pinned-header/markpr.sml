val big = IntInf.pow (2, 100)
fun build r k = List.tabulate (k, fn i => big + IntInf.fromInt (r * k + i))
fun sumL l = List.foldl (fn (x, a) => a + (x - big)) (0 : IntInf.int) l
fun garbage k = if k = 0 then 0 else (length [k, k, k] + garbage (k - 1))
fun right keep = sumL (List.hd keep) + sumL (List.last keep) - sumL (List.last keep)
fun loop (r, keep, s) =
  if r >= 300 then s else
  let
    val l = build r 2000
    val keep = l :: (if r mod 7 = 0 then [] else keep)
    val _ = garbage 20000
    val (x, y) = ForkJoin.par (fn () => right [l], fn () => right keep)
  in
    loop (r + 1, keep, s + x - y)
  end
val () = print (IntInf.toString (loop (0, [], 0)) ^ "\n")
