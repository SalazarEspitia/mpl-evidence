(* Fork PR #6 (stale bytesNeeded). Compiled with -debug-runtime true: IntInf results of 4-9 KB, all of which fit in a
 * 16 KB block (so no request is oversized), in both branches of a par. *)
fun fact n = let fun f (0, a) = a | f (k, a) = f (k - 1, a * IntInf.fromInt k) in f (n, 1) end
val (rounds, n) =
  case CommandLine.arguments () of
    [r, k] => (valOf (Int.fromString r), valOf (Int.fromString k))
  | [r] => (valOf (Int.fromString r), 3000)
  | _ => (3, 3000)
(* n = 3000 for 16 KB blocks; run.sh picks n = 1000 for 4 KB ones *)
val f3000 = fact n
val s3000 = IntInf.toString f3000          (* 9,131 chars for n = 3000 *)
fun check r =
  let val a = fact n
      val b = a * a                          (* about 7.6 KB *)
  in a = f3000 andalso b div a = a andalso IntInf.toString a = s3000 end
fun loop r = r = rounds orelse
  (let val (x, y) = ForkJoin.par (fn () => check r, fn () => check (r + 1)) in x andalso y andalso loop (r + 1) end)
val () = print (if loop 0 then "stale-bytes-needed: ok\n" else "stale-bytes-needed: FAIL\n")
