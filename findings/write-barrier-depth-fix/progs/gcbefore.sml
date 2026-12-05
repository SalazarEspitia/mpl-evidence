(* gcbefore: a forced local collection on E (MLton.GC.collect) right after phase 2, before anything else; then
 * base's phase 3. The collection at depth 2 frees the levels it collects, the depth-3 head heap included. *)
open WB
val () = run "gcbefore" (fn () =>
  let
    val () = sayG "collect"
    val () = MLton.GC.collect ()
    val () = sayG "collected"
    val lst = mkList ()
    val () = say "list built"
    val ((), rb) = par (fn () => churn 1500, fn () => reader lst 1500)
    val () = say "fork joined"
  in report rb; check "list after join" lst end)
