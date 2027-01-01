(* num.sml ITERS: ns per Int.toString, Word.toString and Real.toString call (each uses the basis's One buffers) *)
val n = valOf (Int.fromString (hd (CommandLine.arguments ())))
fun time (name, k, f) =
  let fun loop (i, s) = if i = k then s else loop (i + 1, s + size (f i))
      val t0 = Time.now ()
      val s = loop (0, 0)
      val t = Time.toNanoseconds (Time.- (Time.now (), t0))
  in print (name ^ " ns " ^ Real.fmt (StringCvt.FIX (SOME 2)) (Real.fromLargeInt t / Real.fromInt k) ^ " sum " ^ Int.toString s ^ "\n") end
val () = time ("int", n, fn i => Int.toString (i + 1000000))
val () = time ("word", n, fn i => Word.toString (Word.fromInt (i + 1000000)))
val () = time ("real", n div 10, fn i => Real.toString (Real.fromInt i + 0.5))
