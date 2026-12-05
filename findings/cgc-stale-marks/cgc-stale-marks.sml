(* Regression test for CGC stale marks (fixed by "CGC: unmark exactly the
 * objects that were marked").
 *
 * Each round pushes a fresh list onto a list held in a top-level ref, then
 * forks a task that reads it. After `keep := l :: !keep` the previous list is
 * reachable only through the new cons cell; before the fix, a concurrent
 * collection running at that moment left it marked, and the next collection
 * freed the chunks of its strings while they were still reachable.
 *
 * The parallel result is checked against a sequential recomputation, so a
 * corrupted heap shows up as a crash or as "FAIL".
 *)

(* Force the top-level state below into the main thread's depth-1 heap. *)
val junk = List.length (List.tabulate (200000, fn i => i))

fun build k = List.tabulate (k, fn i => (i, Int.toString i))
fun sumL l = List.foldl (fn ((i, s), a) => a + i + size s) 0 l
fun garbage k = if k = 0 then 0 else (length [k, k, k] + garbage (k - 1))

fun run (par : (unit -> int) * (unit -> int) -> int * int) rounds =
  let
    val keep : (int * string) list list ref = ref []
    fun round r =
      let
        val l = build 2000
        val () = keep := l :: (if r mod 7 = 0 then [] else !keep)
        val g = garbage 20000
        val (a, b) =
          par (fn () => sumL l,
               fn () => List.foldl (fn (x, acc) => acc + sumL x) 0 (!keep))
      in
        g + a + b
      end
    fun loop (r, acc) = if r >= rounds then acc else loop (r + 1, acc + round r)
  in
    loop (0, 0)
  end

val rounds =
  case CommandLine.arguments () of
    [s] => valOf (Int.fromString s)
  | _ => 300

val parallel = run ForkJoin.par rounds
val sequential = run (fn (f, g) => (f (), g ())) rounds

val () =
  print (if parallel = sequential then "cgc-stale-marks: ok\n"
         else "cgc-stale-marks: FAIL " ^ Int.toString parallel ^ " <> "
              ^ Int.toString sequential ^ "\n")
