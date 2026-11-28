(* deps.sml (issue 229, tests/i229-failing): makes union-find dependants and has them freed.
 * R rounds of a binary-split parallel sum over N leaves; each leaf allocates a short list (garbage, so local
 * collections run). Each promoted par gets its own heap, which the join links into its parent's (linkInto): a
 * dependant. The next local or concurrent collection of that heap calls HM_HH_freeAllDependants on them.
 * Arguments: N R (defaults 200000 4). Prints the sum, which depends on N and R only. *)
val (n, r) =
  case List.mapPartial Int.fromString (CommandLine.arguments ()) of
    [n, r] => (n, r)
  | _ => (200000, 4)

fun leaf i = List.foldl op+ 0 (List.tabulate (8, fn j => i + j))

fun sum (lo, hi) =
  if hi - lo <= 1 then (if hi > lo then leaf lo else 0)
  else
    let
      val mid = lo + (hi - lo) div 2
      val (a, b) = ForkJoin.par (fn () => sum (lo, mid), fn () => sum (mid, hi))
    in
      a + b
    end

fun loop (i, acc) = if i >= r then acc else loop (i + 1, acc + sum (0, n))
val _ = print ("deps N=" ^ Int.toString n ^ " R=" ^ Int.toString r ^ " sum " ^ Int.toString (loop (0, 0)) ^ "\n")
