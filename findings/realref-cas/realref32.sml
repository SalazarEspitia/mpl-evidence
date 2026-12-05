(* realref-tmp/realref32.sml (2026-12-02; from the owner's tests of the real-ref CAS fix): a CAS on a Real32 ref
 * (RefR32_cas in the C codegen). *)
val r = ref (0.5 : Real32.real)
val oldr = MLton.Parallel.compareAndSwap r (0.5, 4.5)
val () = print (Real32.toString oldr ^ " " ^ Real32.toString (!r) ^ "\n")
