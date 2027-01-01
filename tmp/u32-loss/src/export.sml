(* Sequential, no fork-join, with calls from C: the exported function runs
 * on the C-call worker thread, which allocates in a depth-0 heap of its own,
 * and stores what it allocates in a global ref of the main heap. *)
val store : int list ref = ref []
val total = ref 0
val e = _export "mlCallback" : (int -> unit) -> unit;
val () = e (fn i =>
  let val l = List.tabulate (10, fn j => i + j)
  in store := l; total := !total + length l end)
val callN = _import "callN" reentrant : int -> unit;
fun outer 0 = ()
  | outer k =
      ( callN 10000
      ; ignore (List.tabulate (100, fn i => i + k))
      ; outer (k - 1) )
val () = outer 1000
val () = print (Int.toString (!total) ^ " " ^ Int.toString (List.foldl (op +) 0 (!store)) ^ "\n")
