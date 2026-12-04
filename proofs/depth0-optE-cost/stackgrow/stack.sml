(* Before the boot (basis only, no scheduler; a program can't make its own
 * threads there: MLton.Thread.switch is unsupported in MPL). K rounds; each
 * round, mode "deep" recurses D frames deep (not a tail call, no heap
 * allocation: the stack grows chunk by chunk) and then allocates a list of M
 * elements (counted allocation, garbage at once); mode "heap" only allocates
 * the list (the control). Arguments: K D M MODE. Prints the sum. *)
fun deep 0 = 0
  | deep n = 1 + deep (n - 1)
val (k, d, m, mode) =
  case CommandLine.arguments () of
    [a, b, c, x] => (valOf (Int.fromString a), valOf (Int.fromString b),
                     valOf (Int.fromString c), x)
  | _ => (10, 1000000, 1000000, "deep")
fun round () =
  (if mode = "deep" then deep d else 0) + length (List.tabulate (m, fn i => i))
fun loop (0, acc) = acc
  | loop (j, acc) = loop (j - 1, acc + round ())
val () = print (Int.toString (loop (k, 0)) ^ "\n")
