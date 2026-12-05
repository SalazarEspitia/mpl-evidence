(* realref-tmp/realcas.sml (2026-12-02; from the owner's tests of fork PR 47): a CAS on a real array, Real64 and Real32 (ArrayR64_cas,
 * ArrayR32_cas): a successful and a failing CAS each, then a parallel CAS-loop add of 1.0, 4000 times, into one
 * element of each, which must end at 4000. *)
val a = Array.array (4, 1.5 : real)
val old = MLton.Parallel.arrayCompareAndSwap (a, 2) (1.5, 2.5)
val oldf = MLton.Parallel.arrayCompareAndSwap (a, 2) (1.5, 9.5)
val b = Array.array (4, 1.5 : Real32.real)
val old32 = MLton.Parallel.arrayCompareAndSwap (b, 1) (1.5, 3.5)
val old32f = MLton.Parallel.arrayCompareAndSwap (b, 1) (1.5, 9.5)
val () = print (String.concatWith " " [Real.toString old, Real.toString (Array.sub (a, 2)), Real.toString oldf,
                                       Real32.toString old32, Real32.toString (Array.sub (b, 1)),
                                       Real32.toString old32f, Real.toString (Array.sub (a, 1))] ^ "\n")
val c = Array.array (2, 0.0 : real)
fun add i = let val x = Array.sub (c, i)
            in if Real.== (MLton.Parallel.arrayCompareAndSwap (c, i) (x, x + 1.0), x) then () else add i end
val d = Array.array (2, 0.0 : Real32.real)
fun add32 i = let val x = Array.sub (d, i)
              in if Real32.== (MLton.Parallel.arrayCompareAndSwap (d, i) (x, x + 1.0), x) then () else add32 i end
val () = ForkJoin.parfor 1 (0, 4000) (fn _ => (add 1; add32 0))
val () = print (Real.toString (Array.sub (c, 1)) ^ " " ^ Real32.toString (Array.sub (d, 0)) ^ " "
                ^ Real.toString (Array.sub (c, 0)) ^ "\n")
