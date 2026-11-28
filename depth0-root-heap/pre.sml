(* Runs before the scheduler boots (boot.mlb loads fork-join.mlb after it):
 * allocates enough to trigger depth-0 collections and keeps a structure
 * that the code after the boot reads and the parallel code shares. *)
val preKept = Vector.tabulate (200000, fn i => [i, i + 1])
val preRef = ref [0]
fun preLoop 0 = ()
  | preLoop k = (preRef := List.tabulate (10, fn i => i + k); preLoop (k - 1))
val () = preLoop 3000000
val () = print ("pre: " ^ Int.toString (List.foldl (op +) 0 (!preRef)) ^ "\n")
