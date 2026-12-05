(* realref-tmp/realref.sml (2026-12-02; from the owner's tests of the real-ref CAS fix): a CAS on a real ref
 * (RefR64_cas in the C codegen). *)
val r = ref (0.5 : real)
val oldr = MLton.Parallel.compareAndSwap r (0.5, 4.5)
val () = print (Real.toString oldr ^ " " ^ Real.toString (!r) ^ "\n")
