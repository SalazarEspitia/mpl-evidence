(* Array_cas result scrutinized by a case; a constructor with an argument. *)
datatype st = Idle | Busy of int | Done
val cas = MLton.Parallel.arrayCompareAndSwap
val a = Array.array (2, Idle)
val mine = Busy 7
val p1 = cas (a, 1) (Idle, mine)
val p2 = cas (a, 1) (mine, Done)
fun show Idle = "Idle" | show (Busy n) = "Busy " ^ Int.toString n | show Done = "Done"
val () = print (show p1 ^ ", " ^ show p2 ^ ", " ^ show (Array.sub (a, 1)) ^ ", " ^ show (Array.sub (a, 0)) ^ "\n")
