(* forkpure: a fork right after phase 2 whose branches don't allocate: each counts to 10^9 in an Int loop (no
 * Time.now, which allocates: the spinning branches of forknogc did hundreds of local collections, even in the
 * nowrite control). Added after the first runs: with forknogc it separates "the fork itself loses the join" from
 * "a collection on the left side, between the spawn and the join, loses it". *)
open WB
fun count (i: int) = if i >= 1000000000 then i else count (i + 1)
val () = run "forkpure" (fn () =>
  let
    val () = say "fork start"
    val (a, b) = par (fn () => let val r = ref 0 in side "left" (fn () => r := count 0) (); !r end,
                      fn () => let val r = ref 0 in side "right" (fn () => r := count 0) (); !r end)
  in say ("fork joined: " ^ Int.toString a ^ " " ^ Int.toString b) end)
