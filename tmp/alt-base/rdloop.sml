(* rdloop.sml ITERS REPS: ns per barriered read of a ref to a boxed value, the refs in a loop's reach (64) and not (2^20) *)
val (iters, reps) = case List.map (valOf o Int.fromString) (CommandLine.arguments ()) of [a, b] => (a, b) | _ => (10000000, 3)
fun run (name, n) =
  let
    val a = Array.tabulate (n, fn i => ref [i, i])
    fun loop (i, s) = if i = iters then s
                      else case !(Array.sub (a, Word.toInt (Word.andb (Word.fromInt (i * 7919), Word.fromInt (n - 1))))) of
                             x :: _ => loop (i + 1, s + x) | [] => loop (i + 1, s)
    fun rep 0 = ()
      | rep k = let val t0 = Time.now () val s = loop (0, 0) val t = Time.toNanoseconds (Time.- (Time.now (), t0))
                in print (name ^ " ns " ^ Real.fmt (StringCvt.FIX (SOME 3)) (Real.fromLargeInt t / Real.fromInt iters) ^ " sum " ^ Int.toString s ^ "\n"); rep (k - 1) end
  in rep reps end
val () = #1 (ForkJoin.par (fn () => (run ("near", 64); run ("far", 1048576)), fn () => ()))
