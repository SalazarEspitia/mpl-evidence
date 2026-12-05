(* Scenario B, the mirror: the main thread stores objects allocated by the
 * C-call worker (heap Hw) into a main-heap (H0) ref. On the draft before the
 * fix, the barrier remembers each such Hw object in H0's remembered set; a
 * collection of Hw then moves it, and the next collection of H0 reads the old
 * address. *)
val store : int list ref = ref []
val kept : int list ref = ref []
fun garbage n = length (List.tabulate (n, fn i => i))
val e = _export "mlCallback" : (int -> unit) -> unit;
val () = e (fn i =>
  ( store := List.tabulate (5, fn j => i + j)          (* Hw object into H0 *)
  ; ignore (garbage 100) ))                            (* Hw allocation *)
val callN = _import "callN" reentrant : int -> unit;
fun outer 0 = ()
  | outer k =
      ( callN 1                                        (* worker allocates an Hw object *)
      ; kept := !store                                 (* main: store Hw -> H0, remembered in H0 *)
      ; callN 1000                                     (* worker: Hw collections move it *)
      ; ignore (garbage 100000)                        (* main: H0 collections read the entry *)
      ; outer (k - 1) )
val () = outer 200
val () = print (Int.toString (List.foldl (op +) 0 (!kept)) ^ "\n")
