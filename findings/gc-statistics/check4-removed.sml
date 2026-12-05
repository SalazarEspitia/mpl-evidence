(* check4-removed (issue 106, PR 4): uses one of the dropped functions; it
 * should compile on main and not with PR 4. *)
val () = print (IntInf.toString (MLton.GC.Statistics.bytesPromoted ()) ^ "\n")
