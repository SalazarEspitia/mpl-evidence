(* A large live structure at depth 1 (after a large array, as top-ref-late), then sequential garbage: N fresh
 * 100-element lists through a ref. Version B makes the thread wait for each concurrent collection, which traces the
 * live structure; this measures what that costs (TEMPORARY, branch tmp-seqb-more). Arguments: LIVE_MB N. *)
val pad = Array.array (100000, 0)
val (liveMB, n) =
  case CommandLine.arguments () of
    [a, b] => (valOf (Int.fromString a), valOf (Int.fromString b))
  | _ => (64, 1000000)
val cells = liveMB * 1048576 div 2400
val live = Array.tabulate (cells, fn i => List.tabulate (100, fn j => i + j))
val r : int list ref = ref []
fun loop 0 = () | loop k = (r := List.tabulate (100, fn i => i + k); loop (k - 1))
val () = loop n
val sum = Array.foldl (fn (l, a) => a + List.foldl op+ 0 l) 0 live
val () = print (Int.toString (sum + List.foldl op+ 0 (!r) + Array.sub (pad, 0)) ^ "\n")
fun mb x = IntInf.toString (IntInf.div (x, 1048576))
fun us t = LargeInt.toString (Time.toMicroseconds t)
val () = print ("STATS allocMB=" ^ mb (MPL.GC.bytesAllocated ())
                ^ " cc=" ^ IntInf.toString (MPL.GC.numCCs ())
                ^ " ccMB=" ^ mb (MPL.GC.ccBytesReclaimed ())
                ^ " ccscopeMB=" ^ mb (MPL.GC.bytesInScopeForCC ())
                ^ " ccus=" ^ us (MPL.GC.ccTime ()) ^ "\n")
