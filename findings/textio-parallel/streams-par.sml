(* Each of 64 tasks opens its own file, writes (or reads) 10 lines with some allocation between them, and closes it.
 * write, read: with TextIO; posix: the same writes on a file descriptor, with no stream. *)
val (mode, dir) =
  case CommandLine.arguments () of
    [m, d] => (m, d)
  | _ => raise Fail "usage: streams-par write|read|posix DIR"

fun name i = dir ^ "/f" ^ Int.toString i
fun line (i, j) = "task " ^ Int.toString i ^ " line " ^ Int.toString j ^ "\n"
fun work () = ignore (length (List.tabulate (20000, fn k => k)))
fun repeat f = let fun loop j = if j = 10 then () else (f j; work (); loop (j + 1)) in loop 0 end

fun writeTask i =
  let val os = TextIO.openOut (name i)
  in repeat (fn j => TextIO.output (os, line (i, j))); TextIO.closeOut os end

fun readTask i =
  let val is = TextIO.openIn (name i)
  in repeat (fn _ => ignore (TextIO.inputLine is)); TextIO.closeIn is end

fun posixTask i =
  let
    open Posix.FileSys
    val fd = createf (name i, O_WRONLY, O.trunc, S.flags [S.irusr, S.iwusr])
    fun put j = ignore (Posix.IO.writeVec (fd, Word8VectorSlice.full (Byte.stringToBytes (line (i, j)))))
  in repeat put; Posix.IO.close fd end

val task = case mode of "write" => writeTask | "read" => readTask | _ => posixTask
val () = ForkJoin.parfor 1 (0, 64) task
val () = print "done\n"
