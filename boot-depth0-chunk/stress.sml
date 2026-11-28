(* Correctness stress for top-level (depth-1) collection: keeps a growing live
 * structure at the top level, mutates top-level refs/arrays to point at fresh
 * data, interleaves par phases that read and build on it, and checks results. *)
val n = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 200

fun build k = List.tabulate (k, fn i => (i, Int.toString i))
fun sumL l = List.foldl (fn ((i, s), a) => a + i + size s) 0 l

val keep : (int * string) list list ref = ref []
val arr = Array.array (64, [] : int list)
val total = ref 0
fun garbage k = if k = 0 then 0 else (length [k, k, k] + garbage (k - 1))

fun round r =
  let
    val l = build 2000                       (* live: kept in `keep` *)
    val () = keep := l :: (if r mod 7 = 0 then [] else !keep)
    val () = Array.update (arr, r mod 64, List.tabulate (100, fn i => i + r))
    val g = garbage 20000                    (* garbage at depth 1 *)
    val (a, b) =
      ForkJoin.par (fn () => sumL l + garbage 5000,
                    fn () => List.foldl (fn (x, acc) => acc + sumL x) 0 (!keep))
    val c = Array.foldl (fn (x, acc) => acc + List.foldl op+ 0 x) 0 arr
  in
    total := !total + g + a + b + c
  end

fun loop r = if r >= n then () else (round r; loop (r + 1))
val () = loop 0

(* recompute expected from scratch *)
val () =
  let
    val ok = sumL (hd (!keep)) = sumL (build 2000)
    val ok = ok andalso List.all (fn x => sumL x = sumL (build 2000)) (!keep)
    val ok = ok andalso Array.foldli (fn (i, x, acc) => acc andalso
               (case x of [] => true | y :: _ => length x = 100 andalso (y - i) mod 64 = 0)) true arr
  in
    print ((if ok then "OK " else "BAD ") ^ Int.toString (!total) ^ " " ^ Int.toString (length (!keep)) ^ "\n")
  end
