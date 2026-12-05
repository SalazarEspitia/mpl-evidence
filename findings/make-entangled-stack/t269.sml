(* tests/issue268-269/t269.sml: the program of MPLLang/mpl#269 (Sam Westrick, 2026-11-26), as given there.
 * Two concurrent copies of a racy list build (r := i :: !r) under entanglement detection. On main, make_entangled
 * recurses once per list cell and overflows the worker's C stack at n = 500000 (n = 100000: 1 of 3 crashed).
 * Here: a natural entanglement stress for our stale-suspect bugs (#260/#261) and for weak cells. *)
fun parfor (lo, hi) f =
  if hi - lo <= 1000 then
    let fun loop i = if i >= hi then () else (f i; loop (i+1)) in loop lo end
  else
    let val mid = lo + (hi - lo) div 2
    in ForkJoin.par (fn () => parfor (lo, mid) f, fn () => parfor (mid, hi) f); ()
    end
fun test n =
  let val r : int list ref = ref []
  in parfor (0, n) (fn i => r := i :: !r); List.length (!r) end
val n = valOf (Int.fromString (hd (CommandLine.arguments ())))
val (a, b) = ForkJoin.par (fn () => test n, fn () => test n)
val () = print (Int.toString a ^ " " ^ Int.toString b ^ "\n")
