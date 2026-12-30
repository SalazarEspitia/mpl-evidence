(* Memory: opens /dev/null N times, one stream at a time, and closes it each time. Sequential.
 * KIND out: output streams; in: input streams; posix, the control: Posix.IO, with no stream. Usage: leak out|in|posix N *)
val (kind, n) = case CommandLine.arguments () of [k, a] => (k, valOf (Int.fromString a)) | _ => raise Fail "usage: leak out|in|posix N"
fun out () = let val os = TextIO.openOut "/dev/null" in TextIO.output (os, "x"); TextIO.closeOut os end
fun inp () = let val is = TextIO.openIn "/dev/null" in ignore (TextIO.inputAll is); TextIO.closeIn is end
fun posix () =
  let open Posix.FileSys
      val fd = openf ("/dev/null", O_WRONLY, O.flags [])
  in ignore (Posix.IO.writeVec (fd, Word8VectorSlice.full (Byte.stringToBytes "x"))); Posix.IO.close fd end
fun loop (i, f) = if i = n then () else (f (); loop (i + 1, f))
val () = loop (0, case kind of "out" => out | "in" => inp | _ => posix)
val () = print "done\n"
