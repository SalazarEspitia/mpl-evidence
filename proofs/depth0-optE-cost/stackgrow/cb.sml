(* Before the boot (basis only): C calls the exported function N times; each
 * call recurses D frames deep (not a tail call, no heap allocation) on the
 * C-call thread. Arguments: N D. Prints the sum. *)
fun deep 0 = 0
  | deep n = 1 + deep (n - 1)
val total = ref 0
val d = ref 0
val e = _export "mlDeep" : (int -> unit) -> unit;
val () = e (fn _ => total := !total + deep (!d))
val callN = _import "callN" reentrant : int -> unit;
val (n, dd) =
  case CommandLine.arguments () of
    [a, b] => (valOf (Int.fromString a), valOf (Int.fromString b))
  | _ => (100, 100000)
val () = d := dd
val () = callN n
val () = print (Int.toString (!total) ^ "\n")
