(* Fork PR #3, upstream #126: IntInf results larger than a block (16 KB on macOS arm64, 4 KB on
 * most Linux machines). Each round computes 5000! (16,326 digits, about
 * 6.8 KB of limbs), its square (13.6 KB) and cube (20 KB), their decimal
 * strings (up to 49 KB), and a quotient, in both branches of a par, and
 * checks them against identities and against values computed at startup.
 * Large results must not share a chunk with objects allocated after them. *)
fun fact n = let fun f (0, a) = a | f (k, a) = f (k - 1, a * IntInf.fromInt k) in f (n, 1) end
val f5000 = fact 5000
val s5000 = IntInf.toString f5000
fun check r =
  let
    val a = fact 5000
    val b = a * a * a                   (* about 20 KB *)
    val c = b div (a * a)               (* = a *)
    val d = IntInf.~ b + b * 2          (* = b *)
    val s = IntInf.toString a
    val sq = IntInf.toString b          (* about 49 KB *)
    val l = List.tabulate (100, fn i => [i, r])  (* boxed objects allocated after them *)
  in
    a = f5000 andalso c = a andalso d = b andalso s = s5000
    andalso IntInf.fromString sq = SOME b
    andalso List.all (fn x => x) (List.tabulate (100, fn i => List.nth (l, i) = [i, r]))
    andalso (r mod 2 = 0 orelse IntInf.pow (IntInf.fromInt 3, 20000) div IntInf.pow (IntInf.fromInt 3, 19999) = 3)
  end
val rounds = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 20
fun loop r = if r = rounds then true
             else let val (x, y) = ForkJoin.par (fn () => check r, fn () => check (r + 1))
                  in x andalso y andalso loop (r + 1) end
val () = print (if loop 0 then "intinf-par: ok " ^ Int.toString (String.size s5000) ^ "\n" else "intinf-par: FAIL\n")
