(* top-ref.sml, then MPL's own collection counters on a second line (TEMPORARY, branch tmp-f5s-harness).
 * allocMB    bytes allocated
 * lgc, lgcMB, lgcus   local collections, the bytes they reclaimed, their time in microseconds
 * cc, ccMB, ccscopeMB, ccus   concurrent collections that finished, the bytes they reclaimed, the sizes of the
 *            heaps they were given (summed), and their time in microseconds
 * ccprocs, ccmaxproc   how many processors finished at least one concurrent collection, and the most by one
 * susp, suspclr   suspects marked and cleared
 * (MPL.GC.currentHeapSize isn't here: it raises NotYetImplemented.) *)
val r : int list ref = ref []
val n = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 100000
fun loop 0 = () | loop k = (r := List.tabulate (100, fn i => i + k); loop (k - 1))
val () = loop n
val () = print (Int.toString (List.foldl op+ 0 (!r)) ^ "\n")
fun mb x = IntInf.toString (IntInf.div (x, 1048576))
fun us t = LargeInt.toString (Time.toMicroseconds t)
(* numCCsOfProc raises for a processor number that isn't there *)
fun ccsFrom p = (case SOME (MPL.GC.numCCsOfProc p) handle _ => NONE of
                   NONE => []
                 | SOME c => c :: ccsFrom (p + 1))
val byProc = ccsFrom 0
val ccprocs = List.length (List.filter (fn c => c > 0) byProc)
val ccmaxproc = List.foldl IntInf.max 0 byProc
val () = print ("STATS allocMB=" ^ mb (MPL.GC.bytesAllocated ())
                ^ " lgc=" ^ IntInf.toString (MPL.GC.numLocalGCs ())
                ^ " lgcMB=" ^ mb (MPL.GC.localBytesReclaimed ())
                ^ " lgcus=" ^ us (MPL.GC.localGCTime ())
                ^ " cc=" ^ IntInf.toString (MPL.GC.numCCs ())
                ^ " ccMB=" ^ mb (MPL.GC.ccBytesReclaimed ())
                ^ " ccscopeMB=" ^ mb (MPL.GC.bytesInScopeForCC ())
                ^ " ccus=" ^ us (MPL.GC.ccTime ())
                ^ " ccprocs=" ^ Int.toString ccprocs
                ^ " ccmaxproc=" ^ IntInf.toString ccmaxproc
                ^ " susp=" ^ IntInf.toString (MPL.GC.numberSuspectsMarked ())
                ^ " suspclr=" ^ IntInf.toString (MPL.GC.numberSuspectsCleared ()) ^ "\n")
