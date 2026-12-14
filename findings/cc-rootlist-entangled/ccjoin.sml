(* ccjoin: a write into a heap whose concurrent collection has finished,
 * right after a join, under the probe-cc-join runtime (MPL_CCJ_DEPTH),
 * which forces that collection. See README.md.
 *
 *   ccjoin same  N D K   the parent is at depth 1 (main); main overwrites
 *                        its array right after the join (MPL_CCJ_DEPTH=1)
 *   ccjoin other N D K   the parent is at depth 2 (task A); A's sibling B,
 *                        entangled, overwrites A's array after A's join
 *                        (MPL_CCJ_DEPTH=2)
 *
 * N array slots, D par depth of the work, K steps per leaf.
 * Prints "ccjoin MODE ... wrong W" and "end"; W must be 0. *)

val (mode, n, d, k) =
  case CommandLine.arguments () of
    [m, a, b, c] =>
      (m, valOf (Int.fromString a), valOf (Int.fromString b),
       valOf (Int.fromString c))
  | [m] => (m, 1000, 6, 20000)
  | _ => ("same", 1000, 6, 20000)

fun nowMs () = Time.toMilliseconds (Time.now ())

(* Flags go through CAS (a full fence), so B sees what A wrote first. *)
fun cas (r: int ref) (x, y) = MLton.Parallel.compareAndSwap r (x, y)
fun get r = cas r (~1, ~1)
fun set r = ignore (cas r (0, 1))

(* Spins until r is set or ms pass; true if set. *)
fun waitFor (r, ms) =
  let
    val t = nowMs () + LargeInt.fromInt ms
    fun loop () = get r <> 0 orelse (nowMs () < t andalso loop ())
  in
    loop ()
  end

(* Allocation-heavy steps; returns the number of steps. *)
fun churn steps =
  let
    fun go (0, c) = c
      | go (i, c) =
          go (i - 1, c + (if length (List.tabulate (8, fn t => t + i)) = 8
                          then 1 else 0))
  in
    go (steps, 0)
  end

(* Nested pars, long enough for heartbeats to promote pars at several
 * depths: the first at the parent's depth (its registration is skipped),
 * one at the next depth (the probe registers it and holds its CC). *)
fun work 0 = churn k
  | work dd =
      let
        val (x, y) =
          ForkJoin.par (fn () => work (dd - 1), fn () => work (dd - 1))
      in
        x + y
      end

fun mkArr () = Array.tabulate (n, fn i => [i])
fun target i = (7 * i + 3) mod n

(* Slot i := slot (target i), in order. Each old value is a cell of the
 * array's own heap, so after the join the write barrier pushes it onto that
 * heap's root list. *)
fun writes a =
  let
    fun go i =
      if i = n then ()
      else (Array.update (a, i, Array.sub (a, target i)); go (i + 1))
  in
    go 0
  end

fun wrong a =
  let
    val t = Array.tabulate (n, fn i => i)
    fun sim i =
      if i = n then ()
      else (Array.update (t, i, Array.sub (t, target i)); sim (i + 1))
    val _ = sim 0
    fun ok (i, x) = case x of v :: _ => v = Array.sub (t, i) | [] => false
  in
    Array.foldli (fn (i, x, c) => if ok (i, x) then c else c + 1) 0 a
  end

fun runSame () =
  let
    val a = mkArr ()      (* depth 1: the parent heap *)
    val w = work d        (* its join stores CC_DONE into the parent *)
    val _ = writes a      (* pushes onto the parent's root list *)
    val c = churn k       (* GC_collect: the merge frees that list *)
  in
    (wrong a, w + c, "")
  end

fun runOther () =
  let
    val shared : int list array option ref = ref NONE
    val bStarted = ref 0
    val joined = ref 0
    val bDone = ref 0
    fun taskA () =
      if not (waitFor (bStarted, 5000)) then (set joined; (NONE, 0))
      else
        let
          val a = mkArr ()          (* depth 2: A's heap, the parent *)
          val _ = shared := SOME a
          val w = work d            (* its join stores CC_DONE into A's heap *)
          val _ = set joined
          (* allocate until B is done: GC_collect merges and frees the list *)
          val t = nowMs () + 8000
          fun loop c =
            if get bDone <> 0 orelse nowMs () >= t then c
            else loop (c + churn 1000)
        in
          (SOME a, w + loop 0)
        end
    fun taskB () =
      ( set bStarted
      ; if not (waitFor (joined, 10000)) then 0
        else
          case !shared of
            NONE => 0
          | SOME a => (writes a; set bDone; 1) )
    val ((ao, w), b) = ForkJoin.par (taskA, taskB)
  in
    case ao of
      NONE => (0, w, " (B not stolen: not exercised)")
    | SOME a =>
        (wrong a, w + b, if b = 0 then " (B saw no join: not exercised)" else "")
  end

val (bad, sum, note) =
  case mode of
    "same" => runSame ()
  | "other" => runOther ()
  | _ => raise Fail ("unknown mode " ^ mode)

val () =
  print ("ccjoin " ^ mode ^ " procs "
         ^ Int.toString MLton.Parallel.numberOfProcessors
         ^ " n " ^ Int.toString n ^ " sum " ^ Int.toString sum
         ^ " wrong " ^ Int.toString bad ^ note ^ "\nend\n")
