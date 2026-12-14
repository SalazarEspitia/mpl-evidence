(* lostcas-stress.sml (tests/fork-f1-cas, 2026-12-04): proofs/fork43-lgc-writeback/mpl-test/lostcas.sml with a
 * longer array and a delay in W, to hit finding F1's window more often. F1 needs W's first read of the array to
 * land while one of Y's local collections has forwarded y0 and not yet written its new address into every slot
 * (y0 is pinned by W's first read, after which it can't move). W waits (r mod maxdelay) ms after it sees the array,
 * so the rounds spread W's start over Y's collections.
 * Arguments: [rounds (100)] [n (200000)] [maxdelay ms (10)].
 * After the review of fix-cas-forwarded (2026-12-04, S1): a third count, done-refused: the slot holds W's ref (the
 * swap was done) but the result was not the expected value, so the ML code took the done swap as refused (the
 * review's C2; from its spot check, notes/reviews/fork-f1-cas-review-2026-12-04/prog/lostcas-dr.sml).
 *
 * lostcas.sml: lost.sml (upstream issue 285) with the store replaced by a compare-and-swap.
 * Y makes an array d whose slots all hold one element y0 that Y allocated, and publishes it. W reads each
 * slot (an entangled read) and swaps a fresh ref into it with arrayCompareAndSwap, expecting the value it
 * just read, while Y keeps allocating, so Y's local collections run at the same time. W is the only task
 * that writes d, so every compare-and-swap should succeed and leave W's ref in the slot.
 * Per round it counts, over the slots:
 *   claimed-lost: the primitive returned the expected value (success, by the documented test
 *                 "result = old"), but the slot doesn't hold W's ref afterwards;
 *   refused:      the primitive returned another value (failure), and the slot doesn't hold W's ref.
 * Arguments: [rounds (20)] [n (45000)]. *)
val par = ForkJoin.par
fun now () = Time.toMilliseconds (Time.now ())
fun spin ms = let val t0 = now () fun loop () = if now () - t0 >= ms then () else loop () in loop () end
val args = CommandLine.arguments ()
fun arg k d = if length args > k then valOf (Int.fromString (List.nth (args, k))) else d
val rounds = arg 0 100
val n = arg 1 200000
val maxdelay = arg 2 10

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
        fun churn (k, acc) =
          if !wdone orelse k > 2000000 then length acc
          else churn (k + 1, if k mod 32 = 0 then [] else List.tabulate (20, fn i => i + k) :: acc)
        val _ = churn (0, [])
      in d end
    fun taskW () =
      let
        fun wait () = case !shared of SOME d => d | NONE => wait ()
        val d = wait ()
        val () = spin (LargeInt.fromInt (r mod maxdelay))
        val claims = Array.array (n, false)
        fun go i =
          if i >= n then ()
          else
            let
              val old = Array.sub (d, i)
              val new = ref i
              val res = MLton.Parallel.arrayCompareAndSwap (d, i) (old, new)
            in
              Array.update (claims, i, res = old);
              go (i + 1)
            end
      in go 0; wdone := true; claims end
    val (d, claims) = par (taskY, taskW)
    val (cl, rf, dr) =
      Array.foldli
        (fn (i, x, (cl, rf, dr)) =>
           if !x = i then (if Array.sub (claims, i) then (cl, rf, dr) else (cl, rf, dr + 1))
           else if Array.sub (claims, i) then (cl + 1, rf, dr) else (cl, rf + 1, dr))
        (0, 0, 0) d
  in
    if cl = 0 andalso rf = 0 andalso dr = 0 then (0, 0, 0)
    else (print ("round " ^ Int.toString r ^ ": claimed-lost " ^ Int.toString cl ^ ", refused "
                 ^ Int.toString rf ^ ", done-refused " ^ Int.toString dr ^ "\n");
          (if cl > 0 then 1 else 0, if rf > 0 then 1 else 0, if dr > 0 then 1 else 0))
  end

fun loop (r, a, b, c) =
  if r > rounds then (a, b, c)
  else let val (x, y, z) = round r in loop (r + 1, a + x, b + y, c + z) end
val (a, b, c) = loop (1, 0, 0, 0)
val () = print ("lostcas-stress.sml: " ^ Int.toString a ^ " of " ^ Int.toString rounds
                ^ " rounds with a claimed-lost swap, " ^ Int.toString b ^ " with a refused swap, "
                ^ Int.toString c ^ " with a done-refused swap"
                ^ (if a = 0 andalso b = 0 andalso c = 0 then " ok" else " WRONG") ^ "\n")
