(* cost.sml: the time per element of Array.copy and Array.vector (both GC_sequenceCopy), for an
 * array of pointers (int list) and, as a control, of ints (still a memmove with the fix).
 *
 * Also an Array.update per element (the write barrier from compiled code), for comparison.
 *
 * Cases: "root" copies within the top-level heap; "child-own" copies inside a forked task from an array it made
 * into one it made (the barrier finds both in the same heap); "child-up" copies inside a forked task from its
 * parent's array into one it made (up-pointers: the barrier's depth test). Each case: REPS copies of N elements,
 * best of 3; prints ns per element.
 *
 * Usage: cost N REPS [down]      e.g. cost 1000000 50; cost 1000000 5 down
 *)

fun now () = Time.toReal (Time.now ())

fun best3 f =
  let
    fun one () = let val t0 = now () in f (); now () - t0 end
    val a = one () val b = one () val c = one ()
  in
    Real.min (a, Real.min (b, c))
  end

val (n, reps, down) =
  case CommandLine.arguments () of
    [a, b] => (valOf (Int.fromString a), valOf (Int.fromString b), false)
  | [a, b, "down"] => (valOf (Int.fromString a), valOf (Int.fromString b), true)
  | _ => (print "usage: cost N REPS [down]\n"; OS.Process.exit OS.Process.failure)

fun report (name, secs) =
  print (name ^ ": " ^ Real.fmt (StringCvt.FIX (SOME 2)) (secs * 1e9 / Real.fromInt (n * reps))
         ^ " ns per element\n")

(* each rep's result is read at a slot that depends on the rep, so no copy is dead *)
fun loop (0, _) = ()
  | loop (k, f) = (f k; loop (k - 1, f))

fun slot k = (k * 7919) mod n

fun cases (where_, srcL : int list array, srcI : int array) =
  let
    val dstL : int list array = Array.array (n, [])
    val dstI : int array = Array.array (n, 0)
    val sink = ref 0
    fun hd0 l = case l of x :: _ => x | [] => 0
  in
    report (where_ ^ " Array.copy, int list", best3 (fn () => loop (reps, fn k =>
      (Array.copy {src = srcL, dst = dstL, di = 0}; sink := !sink + hd0 (Array.sub (dstL, slot k))))));
    report (where_ ^ " Array.update loop, int list", best3 (fn () => loop (reps, fn k =>
      (Array.appi (fn (i, x) => Array.update (dstL, i, x)) srcL;
       sink := !sink + hd0 (Array.sub (dstL, slot k))))));
    report (where_ ^ " Array.vector, int list", best3 (fn () => loop (reps, fn k =>
      sink := !sink + hd0 (Vector.sub (Array.vector srcL, slot k)))));
    report (where_ ^ " Array.copy, int", best3 (fn () => loop (reps, fn k =>
      (Array.copy {src = srcI, dst = dstI, di = 0}; sink := !sink + Array.sub (dstI, slot k)))));
    report (where_ ^ " Array.vector, int", best3 (fn () => loop (reps, fn k =>
      sink := !sink + Vector.sub (Array.vector srcI, slot k))));
    if !sink = 42 then print "" else ()
  end

val parentL = Array.tabulate (n, fn i => [i])
val parentI = Array.tabulate (n, fn i => i)

(* "down": a child copies pointers to its own fresh lists into its parent's array, the case the fix is for (each
 * pointer pinned, remembered, the array marked a suspect); against an Array.update loop doing the same. Each copy
 * adds a remembered-set entry per pointer, so keep N * REPS small. On main this is the bug: run it on the fix. *)
fun downCases () =
  let
    val dst : int list array = Array.array (n, [])
    fun child () =
      let
        val b = Array.tabulate (n, fn i => [i])
        val sink = ref 0
        fun hd0 l = case l of x :: _ => x | [] => 0
      in
        report ("child-down Array.copy, int list", best3 (fn () => loop (reps, fn k =>
          (Array.copy {src = b, dst = dst, di = 0}; sink := !sink + hd0 (Array.sub (dst, slot k))))));
        report ("child-down Array.update loop, int list", best3 (fn () => loop (reps, fn k =>
          (Array.appi (fn (i, x) => Array.update (dst, i, x)) b;
           sink := !sink + hd0 (Array.sub (dst, slot k))))));
        !sink
      end
  in
    ignore (ForkJoin.par (child, fn () => 0))
  end

val () = if down then (downCases (); OS.Process.exit OS.Process.success) else ()
val () = cases ("root", parentL, parentI)
val _ = ForkJoin.par (fn () => cases ("child-own", Array.tabulate (n, fn i => [i]), Array.tabulate (n, fn i => i)),
                      fn () => ())
val _ = ForkJoin.par (fn () => cases ("child-up", parentL, parentI), fn () => ())
