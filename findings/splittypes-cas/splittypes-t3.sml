(* CAS result scrutinized by a case; values flow both ways. *)
datatype st = Idle | Busy of int | Done
val cas = MLton.Parallel.compareAndSwap
val r = ref Idle
val mine = Busy 7
val prev = cas r (Idle, mine)
val () = case prev of Idle => print "claimed " | Busy n => print ("busy " ^ Int.toString n ^ " ") | Done => print "done "
val prev2 = cas r (mine, Done)
val () = case prev2 of Idle => print "idle\n" | Busy n => print ("swapped from busy " ^ Int.toString n ^ "\n") | Done => print "done\n"
val () = case !r of Done => print "final Done\n" | _ => print "final other\n"
