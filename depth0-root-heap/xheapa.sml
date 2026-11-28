(* Scenario A (stale remembered-set entry across depth-0 heaps), before any
 * scheduler: the C-call worker (its own depth-0 heap Hw) stores main-heap (H0)
 * objects into refs it allocated. On the draft before the fix, the barrier
 * remembers each stored H0 object in Hw's remembered set; a collection of H0
 * then moves it, and the next collection of Hw reads the old address. *)
val mainData = Array.tabulate (1000, fn i => [i, i + 1])
val holder : int list ref list ref = ref []
fun garbage n = length (List.tabulate (n, fn i => i))
val e = _export "mlCallback" : (int -> unit) -> unit;
val () = e (fn i =>
  let
    val r = ref []
    val () = r := Array.sub (mainData, i mod 1000)   (* store H0 -> Hw *)
    val () = if i mod 100 = 0 then holder := r :: !holder else ()
  in
    ignore (garbage 100)                              (* Hw allocation *)
  end)
val callN = _import "callN" reentrant : int -> unit;
fun outer 0 = ()
  | outer k =
      ( callN 1000                                    (* worker: stores, Hw collections *)
      ; ignore (garbage 100000)                       (* main: H0 collections move mainData *)
      ; outer (k - 1) )
val () = outer 200
fun addm (x, a) = (a + x) mod 1000003
val s = List.foldl (fn (r, a) => List.foldl addm a (!r)) 0 (!holder)
val () = print (Int.toString (length (!holder)) ^ " " ^ Int.toString s ^ "\n")
