(* wrloop.sml (2026-12-27): ns per barriered pointer store, one mode for each way through Assignable_writeBarrier.
 * TASKS copies of a loop run under ForkJoin.par, each on arrays of its own; each result is wall time / stores of one
 * task. Run with @mpl procs TASKS.
 *   int      control: a plain int array, no barrier
 *   nil      a[i] := [] (not a pointer: the barrier's first exit)
 *   same     a[i] := x, x in the array's own heap (the second exit)
 *   dense    the same, 8 stores of consecutive elements per loop iteration (ns per store)
 *   up       a[i] := x, x in an ancestor's heap: past the entanglement check, no pin (needs a heap below the root's)
 *   rw       same's store, then a barriered read of another array and its contents: on vibe-arm64 an ldar after an stlr
 *   sort     an insertion sort of 64 boxed ints, over and over (a read, a test and a store per step)
 *   down     a[i] := x, x in the task's heap and the array the root's: pin and remember (few: each adds an entry)
 * Usage: wrloop TASKS ITERS REPS DOWN_ITERS;  prints "MODE ns NS1 NS2 ... sum CHECKSUM". *)
val args = List.map (valOf o Int.fromString) (CommandLine.arguments ())
fun arg k d = if length args > k then List.nth (args, k) else d
val tasks = arg 0 1
val iters = arg 1 40000000
val reps = arg 2 5
val downIters = arg 3 400000

val n = 1024
val mask = 0w1023 : word
val sub = Unsafe.Array.sub
val update = Unsafe.Array.update
fun ix (i: word) = Word.toInt (Word.andb (i, mask))
fun hd0 l = case l of [] => 0 | x :: _ => x
(* two-element lists: a one-element list may be unboxed *)
fun cell i = [i, i + 1]
fun total a = Array.foldl (fn (l, s) => s + hd0 l) 0 a

val rootCells = Array.tabulate (n, cell)
val rootArrs = Array.tabulate (tasks, fn _ => Array.tabulate (n, cell))

fun intL (a, i: word, m: word) = if i = m then () else (update (a, ix i, Word.toInt i); intL (a, i + 0w1, m))
fun nilL (a: int list array, i: word, m: word) = if i = m then () else (update (a, ix i, []); nilL (a, i + 0w1, m))
fun storeL (a, x, y, i: word, m: word) =
  if i = m then () else (update (a, ix i, if Word.andb (i, 0w1024) = 0w0 then x else y); storeL (a, x, y, i + 0w1, m))
fun denseL (a, x, i: word, m: word) =
  if i >= m then ()
  else
    let fun p k = update (a, ix (i + k), x)
    in p 0w0; p 0w1; p 0w2; p 0w3; p 0w4; p 0w5; p 0w6; p 0w7; denseL (a, x, i + 0w8, m) end
fun rwL (a, b, x, i: word, m: word, s) =
  if i = m then s else (update (a, ix i, x); rwL (a, b, x, i + 0w1, m, s + hd0 (sub (b, ix (i + 0w512)))))
(* sorts a[0..63] from descending order: 2016 steps, each one store; and 63 stores of the key *)
val sortStores = 2016 + 63 + 64
fun sortOnce (a, src) =
  let
    fun fill i = if i = 64 then () else (update (a, i, sub (src, 63 - i)); fill (i + 1))
    fun ins (k, key, j) =
      if j > 0 andalso hd0 (sub (a, j - 1)) > k then (update (a, j, sub (a, j - 1)); ins (k, key, j - 1))
      else update (a, j, key)
    fun go i = if i = 64 then () else let val key = sub (a, i) in ins (hd0 key, key, i); go (i + 1) end
  in fill 0; go 1 end
fun sortL (a, src, k) = if k = 0 then () else (sortOnce (a, src); sortL (a, src, k - 1))

fun fan (lo, hi, f) =
  if hi - lo = 1 then f lo
  else let val mid = lo + (hi - lo) div 2
           val (a, b) = ForkJoin.par (fn () => fan (lo, mid, f), fn () => fan (mid, hi, f))
       in a + b end

fun measure (name, k, f) =
  let
    val sum = ref 0
    fun one _ =
      let val t0 = Time.now ()
          val s = fan (0, tasks, f)
          val t1 = Time.now ()
      in sum := !sum + s; Real.fromLargeInt (Time.toNanoseconds (Time.- (t1, t0))) / Real.fromInt k end
    val _ = one 0                                       (* a warm-up, not reported *)
    val ts = List.tabulate (reps, one)
  in print (name ^ " ns" ^ String.concat (List.map (fn t => " " ^ Real.fmt (StringCvt.FIX (SOME 3)) t) ts)
            ^ " sum " ^ Int.toString (!sum) ^ "\n")
  end

val m = Word.fromInt iters
(* f runs one level down, so what it allocates is below the root's heap even with one task *)
fun below f = #1 (ForkJoin.par (f, fn () => ()))
fun own f _ = below (fn () => let val a = Array.tabulate (n, cell) in f a end)
val () = measure ("int", iters, own (fn _ => let val a = Array.array (n, 0) in intL (a, 0w0, m); Array.foldl op+ 0 a end))
val () = measure ("nil", iters, own (fn a => (nilL (a, 0w0, m); total a)))
val () = measure ("same", iters, own (fn a => (storeL (a, sub (a, 3), sub (a, 7), 0w0, m); total a)))
val () = measure ("dense", iters, own (fn a => (denseL (a, sub (a, 3), 0w0, m); total a)))
val () = measure ("up", iters, own (fn a => (storeL (a, sub (rootCells, 3), sub (rootCells, 7), 0w0, m); total a)))
val () = measure ("rw", iters, own (fn a => let val s = rwL (a, rootCells, sub (a, 3), 0w0, m, 0) in s + total a end))
val rounds = iters div sortStores
val () = measure ("sort", rounds * sortStores, own (fn src =>
           let val a = Array.tabulate (64, cell) in sortL (a, src, rounds); total a end))
val () = measure ("down", downIters, fn t => below (fn () =>
           let val a = sub (rootArrs, t) val x = cell t
           in storeL (a, x, cell (t + 1), 0w0, Word.fromInt downIters); total a end))
