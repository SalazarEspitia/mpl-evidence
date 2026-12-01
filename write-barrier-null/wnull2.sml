(* tests/cand-assign-null/wnull2.sml (2026-11-28): wnull.sml, but `work` first allocates a large array, which moves
 * the thread off the boot thread's depth-0 chunk (fork PR 5's problem), so r and kept are at depth 1 and the write
 * barrier's last branch gets a PIN_ANY src (reaching the NULL dereference) instead of finding 1b's PIN_DOWN one.
 * Original header of wnull.sml: the smallest program found to reach the write barrier's last branch,
 * `traverseAndCheck(s, &src, src, NULL)` (runtime/gc/assign.c:223 at 5677a3830), which the debug runtime's
 * traverseAndCheck dereferences (decheck.c:342 reads rawArgs as a pointer to a uint32_t).
 *
 * Shape: a ref r allocated at depth 1 (inside a par, so the read barrier doesn't skip it as a depth-0 object) and an
 * array `kept` beside it. The leaves of a parallel loop each read !r (written by a concurrent leaf: an entangled read,
 * so the read barrier pins the value), store it into their own slot of `kept` (the write barrier: dst `kept` is at
 * depth 1, src the leaf-allocated option is at depth >= 2, not in the writer's heap and not ordered with it, so
 * decheck is false and the barrier takes the `else`), then overwrite r with a fresh `SOME [i]`.
 *
 * Usage: wnull N [GRAIN]   (defaults 20000, 10)
 * Prints how many slots kept a value, whether each kept value is a list [j] with 0 <= j < N ("bad" counts the others;
 * must be 0), and the entanglement counter (must be > 0 for the test to mean anything). *)

fun parfor g (lo, hi) f =
  if hi - lo <= g then
    let fun loop i = if i >= hi then () else (f i; loop (i+1)) in loop lo end
  else
    let val mid = lo + (hi - lo) div 2
    in ForkJoin.par (fn () => parfor g (lo, mid) f, fn () => parfor g (mid, hi) f); ()
    end

val args = CommandLine.arguments ()
fun arg k d = if length args > k then valOf (Int.fromString (List.nth (args, k))) else d
val n = arg 0 20000
val g = arg 1 10

fun work () =
  let
    val big : int array = Array.array (131072, 0)   (* a large array: its own chunk, off the boot chunk *)
    val r : int list option ref = ref NONE
    val kept : int list option array = Array.array (n, NONE)
    val () = parfor g (0, n) (fn i => (Array.update (kept, i, !r); r := SOME [i]))
    fun chk (NONE, (k, bad)) = (k, bad)
      | chk (SOME [j], (k, bad)) = (k + 1, if j >= 0 andalso j < n then bad else bad + 1)
      | chk (SOME _, (k, bad)) = (k + 1, bad + 1)
  in (Array.sub (big, 0); Array.foldl chk (0, 0) kept) end

val ((k, bad), ()) = ForkJoin.par (work, fn () => ())
val () = print ("wnull2 n " ^ Int.toString n ^ " grain " ^ Int.toString g ^ ": kept " ^ Int.toString k
                ^ " bad " ^ Int.toString bad ^ (if bad = 0 then " ok" else " WRONG")
                ^ " entanglements " ^ IntInf.toString (MPL.GC.numberEntanglements ()) ^ "\n")
