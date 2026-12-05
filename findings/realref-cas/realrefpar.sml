(* realref-tmp/realrefpar.sml (2026-12-02; from the owner's tests of the real-ref CAS fix): a CAS-loop add of 1.0 into a real ref and a Real32.real ref,
 * 4000 times in parallel (RefR64_cas, RefR32_cas). Whatever order the tasks' CASes land in, the sums must end at
 * 4000 (exact in both types); a lost update would show as less. *)
val r = ref (0.0 : real)
fun add () = let val x = !r
             in if Real.== (MLton.Parallel.compareAndSwap r (x, x + 1.0), x) then () else add () end
val s = ref (0.0 : Real32.real)
fun add32 () = let val x = !s
               in if Real32.== (MLton.Parallel.compareAndSwap s (x, x + 1.0), x) then () else add32 () end
val () = ForkJoin.parfor 1 (0, 4000) (fn _ => (add (); add32 ()))
val () = print (Real.toString (!r) ^ " " ^ Real32.toString (!s) ^ "\n")
