(* wk.sml (2027-01-01): an entangled read of weak objects. One task builds a list of K weak objects and publishes it;
 * the other, stolen, reads it while the first still waits, so make_entangled walks the list and goes into each weak
 * object (the compiler marks them as having no identity). Nothing collects while they are entangled.
 * Usage: wk [ROUNDS (20)] [K (50)]. Prints "wk rounds R ok O late L bad B entangled yes|no": ok + late = R and bad 0
 * are right; late counts rounds whose second task wasn't stolen in time. *)
fun arg k d = if length (CommandLine.arguments ()) <= k then d
              else valOf (Int.fromString (List.nth (CommandLine.arguments (), k)))
val rounds = arg 0 20
val k = arg 1 50
fun get fl i = MLton.Parallel.arrayCompareAndSwap (fl, i) (~1, ~1)
fun set fl i = ignore (MLton.Parallel.arrayCompareAndSwap (fl, i) (0, 1))
fun now () = Time.toMilliseconds (Time.now ())
fun wait fl i =
  let val t0 = now ()
      fun loop n = if get fl i <> 0 then true
                   else if n mod 4096 = 0 andalso now () - t0 > 3000 then false
                   else loop (n + 1)
  in loop 1 end
val ok = ref 0 and late = ref 0 and bad = ref 0
fun round r =
  let
    val fl = Array.array (3, 0)
    val cell : int list MLton.Weak.t list ref = ref []
    fun writer () =
      let val keep = List.tabulate (k, fn i => [r, i])
          val started = wait fl 0
      in cell := List.map MLton.Weak.new keep; set fl 1;
         if started then ignore (wait fl 2) else ();
         (started, length keep, keep)
      end
    fun reader () =
      (set fl 0;
       if not (wait fl 1) then ~1
       else
         let val ws = !cell
             fun chk (w, (i, n)) =
               (i + 1, case MLton.Weak.get w of SOME [a, b] => if a = r andalso b = i then n + 1 else n | _ => n)
             val (_, n) = List.foldl chk (0, 0) ws
         in set fl 2; n end)
    val ((started, _, keep), n) = ForkJoin.par (writer, reader)
    val () = if List.foldl (fn (l, s) => s + length l) 0 keep = 2 * k then () else bad := !bad + 1
  in
    if n = k then (if started then ok := !ok + 1 else late := !late + 1) else bad := !bad + 1
  end
val () = List.app round (List.tabulate (rounds, fn i => i))
val () = print ("wk rounds " ^ Int.toString rounds ^ " ok " ^ Int.toString (!ok) ^ " late " ^ Int.toString (!late)
                ^ " bad " ^ Int.toString (!bad) ^ " entangled " ^ (if MPL.GC.numberEntanglements () > 0 then "yes" else "no") ^ "\n")
