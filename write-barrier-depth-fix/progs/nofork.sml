(* nofork: phase 3 with no fork at all: list; reader; churn (E's own local collections, at depth 2 with its head
 * heap at depth 3); reader again. Separates "E collects with a too-deep head heap" from anything about a fork. *)
open WB
val () = run "nofork" (fn () =>
  let
    val lst = mkList ()
    val () = say "list built"
    val r1 = reader lst 500
    val () = report r1
    val () = sayG "churn start"
    val () = churn 1500
    val () = sayG "churn done"
    val r2 = reader lst 500
  in report r2; check "list after churn" lst end)
