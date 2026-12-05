(* forkrightgc: as forkleftgc with the branches swapped: the left counts (no allocation), the right spins with
 * Time.now (the right's processor collects). *)
open WB
val () = run "forkrightgc" (fn () =>
  let
    val () = say "fork start"
    val ((), ()) = par (side "left" countOnly, side "right" (fn () => spinOnly 1500))
  in say "fork joined" end)
