(* compare-and-swap on a datatype from concurrent tasks, with fork-join loaded: PR 10's case and the scheduler's together *)
datatype st = Free | Taken of int | Done
val cas = MLton.Parallel.compareAndSwap
val cell = ref Free
val wins = ref 0
fun take i = case cas cell (Free, Taken i) of Free => ignore (MLton.Parallel.fetchAndAdd wins 1) | Taken _ => () | Done => ()
val () = ForkJoin.parfor 1 (0, 100) take
val s = case !cell of Free => "free" | Taken _ => "taken" | Done => "done"
val () = print (s ^ " " ^ Int.toString (!wins) ^ "\n")
