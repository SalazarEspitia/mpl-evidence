(* tests/issue268-269/t268.sml: the program of MPLLang/mpl#268 (Sam Westrick, 2026-11-26), as given there.
 * A pointer CAS on an 'a ref ref whose inner ref is read afterwards; on main, refFlatten makes the compiler fail
 * with an SSA2 type error. Here: does fork PR 10 (splitTypes models Ref_cas and Array_cas) happen to change that? *)
val r = ref (ref 0)
val () = print (Int.toString (! (MLton.Parallel.compareAndSwap r (!r, ref 1))))
