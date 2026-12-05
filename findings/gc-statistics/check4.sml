(* check4 (issue 106, PR 4): the MLton.GC.Statistics functions that stay
 * still compile and run. *)
structure S = MLton.GC.Statistics
val l = List.tabulate (1000000, fn i => (i, i))
val () = print ("length " ^ Int.toString (length l) ^ "\n")
fun pr (name, x) = print (name ^ " " ^ IntInf.toString x ^ "\n")
val () = List.app pr
  [ ("bytesAllocated", S.bytesAllocated ()), ("lastBytesLive", S.lastBytesLive ())
  , ("numCopyingGCs", S.numCopyingGCs ()), ("numMarkCompactGCs", S.numMarkCompactGCs ())
  , ("numMinorGCs", S.numMinorGCs ()), ("maxBytesLive", S.maxBytesLive ()) ]
val () = print ("localGCTimeOfProc 0 " ^ Time.toString (S.localGCTimeOfProc 0) ^ "\n")
val () = print ("promoTimeOfProc 0 " ^ Time.toString (S.promoTimeOfProc 0) ^ "\n")
