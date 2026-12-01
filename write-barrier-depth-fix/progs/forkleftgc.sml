(* forkleftgc: as forkpure, but the left branch spins with Time.now (it allocates, so the left's processor does
 * local collections) while the right branch counts (no allocation). With forkrightgc: is it a collection on the
 * left side (whose own level, after the fork, is the too-deep head heap) or on either side that loses the join? *)
open WB
val () = run "forkleftgc" (fn () =>
  let
    val () = say "fork start"
    val ((), ()) = par (side "left" (fn () => spinOnly 1500), side "right" countOnly)
  in say "fork joined" end)
