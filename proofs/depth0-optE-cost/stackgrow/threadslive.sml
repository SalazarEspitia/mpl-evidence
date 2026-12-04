(* threadslive.sml (2026-12-04): threads.sml with live data. A list of L elements is made before the rounds
 * and kept live to the end (its length is printed), so the heap holds L elements' worth of live data throughout.
 * With L large enough that four times one thread's grown stack is less than the heap, a thread's own count of its
 * stack growth can't start a collection by itself (HM_HH_desiredCollectionScope skips while the heap is over 4x
 * the count): the heap is collected only if the counts of successive threads add up, which E's hand-over of the
 * counters with the one heap before the boot does (handOverHeapBeforeBoot). Written to tell the fix with that
 * carry (variant sc) from the probe without it (nc).
 * Arguments: K D M MODE L. Prints the rounds run, the sum and the live list's length. *)
structure B = MLton.Thread.Basic

fun deep 0 = 0
  | deep n = 1 + deep (n - 1)

val (k, d, m, mode, live) =
  case CommandLine.arguments () of
    [a, b, c, x, l] => (valOf (Int.fromString a), valOf (Int.fromString b),
                     valOf (Int.fromString c), x, valOf (Int.fromString l))
  | _ => (10, 1000000, 1000000, "deep", 4000000)

val liveList = ref (List.tabulate (live, fn i => i))

val back : B.t option ref = ref NONE
val sum = ref 0
val ran = ref 0

val amOriginal = ref true
val () = B.copyCurrent ()
val proto : B.p =
  if !amOriginal then (amOriginal := false; B.savedPre ())
  else
    (* a copy, switched to *)
    ( sum := !sum + (if mode = "deep" then deep d else 0)
    ; ran := !ran + 1
    ; B.atomicBegin ()
    ; B.switchTo (valOf (!back))
    ; raise Fail "a finished copy was switched to" )

fun run t =
  ( B.atomicBegin ()
  ; back := SOME (B.current ())
  ; B.switchTo t )

fun loop 0 = ()
  | loop j =
      ( run (B.copy proto)
      ; sum := !sum + length (List.tabulate (m, fn i => i))
      ; loop (j - 1) )

val () = loop k
val () = print (Int.toString (!ran) ^ " " ^ Int.toString (!sum) ^ " "
                ^ Int.toString (length (!liveList)) ^ "\n")
