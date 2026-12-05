(* The first allocation of the program is an IntInf result larger than a block:
 * 1 << n with n = 200,000 (25 KB of limbs), right after the scheduler boots
 * and before any par. n comes from the command line so that the compiler
 * can't compute the value. Then small boxed objects, stores, and more large
 * results, at the top level and in both branches of a par. *)
val n = 200000 + length (CommandLine.arguments ())
val big = IntInf.<< (1, Word.fromInt n)
val r : int list ref = ref []
val slots : int list array = Array.array (64, [])
val _ = List.tabulate (64, fn i => (r := [i, n]; Array.update (slots, i, [i, n])))
val ok1 = Array.foldli (fn (i, l, acc) => acc andalso l = [i, n]) true slots andalso !r = [63, n]
val ok2 = IntInf.log2 big = n andalso (big + 1) - big = 1
          andalso big * big = IntInf.<< (1, Word.fromInt (2 * n))
          andalso IntInf.~>> (big, Word.fromInt (n - 3)) = 8
val s = IntInf.toString big
val ok3 = IntInf.fromString s = SOME big
val (x, y) = ForkJoin.par (fn () => IntInf.<< (1, Word.fromInt n) = big,
                           fn () => IntInf.toString (big * 2 div 2) = s)
val () = print (if ok1 andalso ok2 andalso ok3 andalso x andalso y
                then "top-shift: ok " ^ Int.toString (size s) ^ " digits\n" else "top-shift: FAIL\n")
