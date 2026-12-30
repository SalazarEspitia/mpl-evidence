(* The order that breaks the list of open streams, forced with flags. In each of ROUNDS rounds:
 *   A  opens a file of its own and writes "first;"
 *   B  opens and closes another file: the close stores a filtered copy of the list, which points at A's entry
 *   A  collects (MLton.GC.collect), which moves its entry, writes "second;" and closes the file
 * MODE bad: this order. MODE ok, the control: B opens and closes before A opens.
 * Right: the program ends, and every file of A's holds "first;second;". Usage: forced bad|ok ROUNDS DIR *)
val (mode, rounds, dir) = case CommandLine.arguments () of [m, r, d] => (m, valOf (Int.fromString r), d) | _ => raise Fail "usage: forced bad|ok ROUNDS DIR"
fun set (s, i) = ignore (MLton.Parallel.compareAndSwap s (i - 1, i))
fun await (s, i) = if MLton.Parallel.compareAndSwap s (i, i) = i then () else await (s, i)
fun work n = ignore (length (List.tabulate (n, fn k => k)))
fun write (f, s) = let val os = TextIO.openOut f in TextIO.output (os, s); os end
fun round r =
  let
    val s = ref 0
    fun other () = TextIO.closeOut (write (dir ^ "/b" ^ Int.toString r, "b;"))
    fun a () =
      ( await (s, 1)
      ; if mode = "ok" then await (s, 2) else ()
      ; work 4000
      ; let val os = write (dir ^ "/a" ^ Int.toString r, "first;")
        in if mode = "ok" then () else (set (s, 2); await (s, 3))
         ; MLton.GC.collect (); work 4000
         ; TextIO.output (os, "second;"); TextIO.closeOut os end )
    fun b () = (set (s, 1); work 4000; if mode = "ok" then () else await (s, 2); other (); set (s, if mode = "ok" then 2 else 3))
  in ignore (ForkJoin.par (a, b)) end
fun loop r = if r = rounds then () else (round r; loop (r + 1))
val () = loop 0
val () = print "done\n"
