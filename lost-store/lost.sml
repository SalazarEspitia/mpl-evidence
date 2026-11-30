(* lost.sml: a store into an entangled array lost to the owner's local collection (see README.md).
 * Y makes an array d whose slots all hold one element y0 that Y allocated, and publishes it in a shared
 * ref. W reads d through that ref (an entangled read: d gets pinned) and stores a fresh ref into every
 * slot, while Y keeps allocating, so Y's local collections run at the same time: they copy y0 and write
 * its new address back into the slots that held it. A slot whose write-back lands after W's store loses
 * W's value. Arguments: [rounds (20)] [n (45000)]. *)
val par = ForkJoin.par
fun now () = Time.toMilliseconds (Time.now ())
fun spin ms = let val t0 = now () fun loop () = if now () - t0 >= ms then () else loop () in loop () end
val args = CommandLine.arguments ()
fun arg k d = if length args > k then valOf (Int.fromString (List.nth (args, k))) else d
val rounds = arg 0 20
val n = arg 1 45000

fun round r =
  let
    val shared : int ref array option ref = ref NONE
    val wdone = ref false
    fun taskY () =
      let
        val () = spin 20
        val y0 = ref ~1
        val d = Array.array (n, y0)
        val () = shared := SOME d
        (* allocate until W is done, so that Y's local collections overlap W's stores *)
        fun churn (k, acc) =
          if !wdone orelse k > 2000000 then length acc
          else churn (k + 1, if k mod 32 = 0 then [] else List.tabulate (20, fn i => i + k) :: acc)
        val _ = churn (0, [])
      in d end
    fun taskW () =
      let
        fun wait () = case !shared of SOME d => d | NONE => wait ()
        val d = wait ()
        fun go i = if i >= n then () else (Array.update (d, i, ref i); go (i + 1))
      in go 0; wdone := true end
    val (d, ()) = par (taskY, taskW)
    val lost = Array.foldli (fn (i, x, c) => if !x = i then c else c + 1) 0 d
  in
    if lost = 0 then 0 else (print ("round " ^ Int.toString r ^ ": " ^ Int.toString lost ^ " stores lost\n"); 1)
  end

fun loop (r, bad) = if r > rounds then bad else loop (r + 1, bad + round r)
val bad = loop (1, 0)
val () = print ("lost.sml: " ^ Int.toString bad ^ " of " ^ Int.toString rounds ^ " rounds lost stores" ^ (if bad = 0 then " ok" else " WRONG") ^ "\n")
