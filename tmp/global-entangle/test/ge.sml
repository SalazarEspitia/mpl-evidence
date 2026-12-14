(* Entanglement through a global ref.
 *
 *   ge MODE N C R   MODE = global | local | noread | alone; N cells;
 *                   C churn steps; R rounds
 *
 * Task A makes an array of N cells [i, i] and publishes it in a ref; its
 * sibling B (stolen) reads the ref, keeps every cell, and tells A. A then
 * overwrites the slots, so only B holds the old cells, and allocates C steps
 * to trigger local collections of its heap. B finally checks its cells.
 * global: the ref is a top-level val (depth 0); local: made per round.
 * noread: local, and B takes no cells; alone: A's steps only, no B.
 * Progress lines on stderr ("ge: round K STAGE").
 * Prints "rounds R exercised E wrong W" and "end". *)
val (mode, n, c, r) =
  case CommandLine.arguments () of
    [m, n, c, r] => (m, valOf (Int.fromString n), valOf (Int.fromString c),
                     valOf (Int.fromString r))
  | _ => (print "usage: ge global|local N C R\n"; OS.Process.exit OS.Process.failure)

fun nowMs () = Time.toMilliseconds (Time.now ())
fun cas (x: int ref) (a, b) = MLton.Parallel.compareAndSwap x (a, b)
fun get x = cas x (~1, ~1)
fun set x = ignore (cas x (0, 1))
fun waitFor (x, ms) =
  let val t = nowMs () + LargeInt.fromInt ms
      fun loop () = get x <> 0 orelse (nowMs () < t andalso loop ())
  in loop () end

fun say (k, what) =
  (TextIO.output (TextIO.stdErr, "ge: round " ^ Int.toString k ^ " " ^ what ^ "\n");
   TextIO.flushOut TextIO.stdErr)

fun churn steps =
  let fun go (0, acc) = acc
        | go (k, acc) = go (k - 1, acc + length (List.tabulate (64, fn j => j)))
  in go (steps, 0) end

val gshared : int list array option ref = ref NONE

(* One round: SOME wrong-count if B checked cells, NONE if not exercised. *)
fun round (k, shared : int list array option ref) =
  let
    val _ = shared := NONE
    val bStarted = ref 0
    val grabbed = ref 0
    val aDone = ref 0
    fun taskA () =
      if not (waitFor (bStarted, 5000)) then (set grabbed; 0)
      else
        let
          val a = Array.tabulate (n, fn i => [i, i])
          val _ = shared := SOME a
          val _ = say (k, "published")
          val ok = waitFor (grabbed, 10000)
          val _ = Array.modify (fn _ => [~1]) a
          val _ = say (k, "modified")
          val s = if ok then churn c else 0
          val _ = say (k, "churned")
        in
          set aDone; s
        end
    fun taskB () =
      ( set bStarted
      ; let
          val t = nowMs () + 10000
          fun await () =
            case !shared of
              SOME a => SOME a
            | NONE => if nowMs () < t then await () else NONE
        in
          case await () of
            NONE => (set grabbed; NONE)
          | SOME a =>
              let
                val held =
                  if mode = "noread" then []
                  else List.tabulate (n, fn i => (i, Array.sub (a, i)))
                val _ = say (k, "grabbed")
                val _ = set grabbed
                val _ = waitFor (aDone, 60000)
                fun bad (i, [x, y]) = x <> i orelse y <> i
                  | bad _ = true
              in
                SOME (List.length (List.filter bad held))
              end
        end )
    val b =
      if mode = "alone" then
        (set bStarted; set grabbed; ignore (taskA ()); SOME 0)
      else #2 (ForkJoin.par (taskA, taskB))
  in
    say (k, "checked"); b
  end

fun loop (k, ex, wr) =
  if k = r then (ex, wr)
  else
    let
      val sh = if mode = "global" then gshared else ref NONE
    in
      case round (k, sh) of
        NONE => loop (k + 1, ex, wr)
      | SOME w => loop (k + 1, ex + 1, wr + w)
    end

val (ex, wr) = loop (0, 0, 0)
val () = print ("rounds " ^ Int.toString r ^ " exercised " ^ Int.toString ex
                ^ " wrong " ^ Int.toString wr ^ "\nend\n")
