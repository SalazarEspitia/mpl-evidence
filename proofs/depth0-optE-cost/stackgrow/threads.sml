(* threads.sml (2026-12-04): stack growth in many threads before the boot. The first version of this test
 * (stack.sml) assumed a program has one thread before the boot, because MLton.Thread.switch is unsupported in
 * MPL; but MLton.Thread.Basic.copy and switchTo make and run threads there.
 * K rounds; each round makes a fresh copy of a prototype thread and switches to it. Mode "deep": the copy
 * recurses D frames deep (not a tail call, no heap allocation: its stack grows chunk by chunk), stores the
 * result and switches back; the copy is then dead, with its grown stack. Mode "heap": the copy doesn't recurse
 * (the control). After each switch back, the main thread allocates a list of M elements (counted allocation,
 * garbage at once). Basis only, no scheduler: everything runs before the boot, at depth 0.
 * Arguments: K D M MODE. Prints the rounds run and the sum. *)
structure B = MLton.Thread.Basic

fun deep 0 = 0
  | deep n = 1 + deep (n - 1)

val (k, d, m, mode) =
  case CommandLine.arguments () of
    [a, b, c, x] => (valOf (Int.fromString a), valOf (Int.fromString b),
                     valOf (Int.fromString c), x)
  | _ => (10, 1000000, 1000000, "deep")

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
val () = print (Int.toString (!ran) ^ " " ^ Int.toString (!sum) ^ "\n")
