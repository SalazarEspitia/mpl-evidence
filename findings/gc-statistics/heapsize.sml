(* heapsize: checks MPL.GC.currentHeapSize, maxHeapSize and currentHeapMapped
 * (issue 106 prototype, branch gc-stats-106) against what the program keeps.
 *
 * Phase 1 builds a tree of n leaves in parallel (each leaf a pair of a real
 * and a 4-element int array: about 88 bytes with headers) and keeps it live.
 * Phase 2 churns: rounds of short-lived parallel allocation, so local and
 * concurrent collections run, while the tree is still live. Phase 3 drops
 * the tree and churns again. After each phase it prints the three figures in
 * MiB. While phase 2 runs, one branch reads currentHeapSize 200,000 times,
 * to read it while the other processors allocate and collect, and prints the
 * smallest and largest value it saw. (The reader makes a fixed number of
 * reads: a reader that waits for a flag set by the other branch hangs when
 * that branch is never stolen. And the tree's sum is printed right after
 * it's built: with the sum only at the end, the "built" line showed a few
 * MiB, as if the tree had not been built yet.)
 *
 * Arguments: n (leaves, default 4000000), rounds (default 20). *)

val (n, rounds) =
  case CommandLine.arguments () of
    [a, b] => (valOf (Int.fromString a), valOf (Int.fromString b))
  | [a] => (valOf (Int.fromString a), 20)
  | _ => (4000000, 20)

datatype tree = Leaf of real * int array | Node of tree * tree

fun build lo hi =
  if hi - lo = 1 then Leaf (Real.fromInt lo, Array.array (4, lo))
  else
    let val mid = lo + (hi - lo) div 2
        val (l, r) =
          if hi - lo > 4096 then ForkJoin.par (fn () => build lo mid, fn () => build mid hi)
          else (build lo mid, build mid hi)
    in Node (l, r) end

fun sum (Leaf (x, a)) = Real.floor x + Array.sub (a, 3)
  | sum (Node (l, r)) = sum l + sum r

(* short-lived allocation: a list of k pairs, summed and dropped *)
fun churn1 k =
  let fun mk 0 acc = acc | mk i acc = mk (i-1) ((i, i+1) :: acc)
  in List.foldl (fn ((a, b), s) => s + a - b) 0 (mk k []) end

fun churn lo hi =
  if hi - lo <= 1 then churn1 20000
  else let val mid = lo + (hi - lo) div 2
           val (a, b) = ForkJoin.par (fn () => churn lo mid, fn () => churn mid hi)
       in a + b end

fun mib x = Real.fmt (StringCvt.FIX (SOME 1)) (Real.fromLargeInt x / 1048576.0)

fun report label =
  print (label ^ ": current " ^ mib (MPL.GC.currentHeapSize ())
         ^ " MiB, peak " ^ mib (MPL.GC.maxHeapSize ())
         ^ " MiB, mapped " ^ mib (MPL.GC.currentHeapMapped ()) ^ " MiB\n")

val () = report "start"
val t = ref (SOME (build 0 n))
val s = case !t of SOME x => sum x | NONE => 0
val () = print ("tree sum " ^ Int.toString s ^ "\n")
val () = report "built"

fun reader (lo, hi, k) =
  if k >= 200000 then (lo, hi, k)
  else
    let val x = MPL.GC.currentHeapSize ()
    in reader (IntInf.min (lo, x), IntInf.max (hi, x), k + 1) end

val ((lo, hi, reads), c) =
  ForkJoin.par
    ( fn () => reader (MPL.GC.currentHeapSize (), 0, 0)
    , fn () =>
        let fun loop 0 acc = acc
              | loop i acc = loop (i-1) (acc + churn 0 64)
        in loop rounds 0 end )
val () = print ("reader during churn: " ^ Int.toString reads ^ " reads, min "
                ^ mib lo ^ " MiB, max " ^ mib hi ^ " MiB\n")
val () = report "churned, tree live"
val s2 = case !t of SOME x => sum x | NONE => 0
val () = t := NONE
fun loop 0 acc = acc | loop i acc = loop (i-1) (acc + churn 0 64)
val c2 = loop rounds 0
val () = report "tree dropped, churned"
val () = print ("checksum " ^ Int.toString s2 ^ " " ^ Int.toString (c + c2) ^ "\n")
