(* The filter's other case: the entry has no holder, since it comes from an entangled access. In each round:
 *   RIGHT  makes x and a long linked chain in its heap, and a collection of that heap (CC 1) starts. Then it publishes x in a[0].
 *   LEFT   stores a new array q in x[0], through a: an entangled store, so q's entry has no holder. The two tasks join.
 *   then   a second collection (CC 2) starts on the merged heap while CC 1 is still running. CC 2's filter drops q's entry, and CC 2
 *          doesn't scan x, which is in CC 1's heap: q is freed, though x[0] points to it.
 *   last   new arrays are filled with ~777 to reuse freed memory, and every element of x[0] is checked.
 * Usage: filter [ROUNDS (3)]. Prints "right N" when all N rounds kept q's contents, else "WRONG K of N". *)
val rounds = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 3
val cells = 1048576      (* the chain's length: makes CC 1 long *)
val size = 16384         (* the length of q *)
fun set (s, i) = ignore (MLton.Parallel.compareAndSwap s (i - 1, i))
fun await (s, i) = if MLton.Parallel.compareAndSwap s (i, i) = i then () else await (s, i)
fun repeat 0 _ = () | repeat n f = (f (); repeat (n - 1) f)
fun list n = length (List.tabulate (n, fn i => i))
fun fork () = ignore (ForkJoin.par (fn _ => list 2000, fn _ => list 2000))    (* a fork is where a collection can start *)
fun ccs () = IntInf.toInt (MPL.GC.numCCs ())                                 (* how many collections have ended *)
fun now () = Time.toMilliseconds (Time.now ())
fun waitFor (ms, p) = let val t = now () fun go () = if p () orelse now () - t >= ms then () else go () in go () end
(* until no collection has ended in the last 20 ms *)
fun settle () =
  let fun go (0, _) = ()
        | go (k, c) = (OS.Process.sleep (Time.fromMilliseconds 5); fork (); let val c' = ccs () in go (if c' = c then k - 1 else 4, c') end)
  in go (4, ccs ()) end
datatype cell = Nil | C of cell ref
fun chain () =
  let val v = Array.tabulate (cells, fn _ => ref Nil)
      fun next i = Word.toInt (Word.andb (Word.fromInt i * 0w1664525 + 0w1013904223, Word.fromInt (cells - 1)))
      fun go (k, i) = if k >= cells then () else let val j = next i in Array.sub (v, i) := C (Array.sub (v, j)); go (k + 1, j) end
  in go (1, 0); Array.sub (v, 0) end
fun len (c : cell ref, k) = case !c of Nil => k + 1 | C d => len (d, k + 1)
fun fill 0 = ignore (List.tabulate (8, fn _ => Array.array (size, ~777)))
  | fill d = ignore (ForkJoin.par (fn _ => fill (d - 1), fn _ => fill (d - 1)))
fun elem (r, i) = r * 1000003 + i * 7 + 1
val none : int array = Array.array (8, ~1)
val sink = ref 0
fun round r =
  let
    val () = settle ()
    val s = ref 0
    val a = Array.array (1, Array.array (1, none))
    val n0 = ccs ()
    fun left () =
      ( await (s, 1)
      ; let val big = Array.array (24 * cells, 1) in sink := !sink + Array.sub (big, 5) end    (* so that CC 2 starts beside CC 1 *)
      ; await (s, 2)
      ; Array.update (Array.sub (a, 0), 0, Array.tabulate (size, fn i => elem (r, i)))
      ; set (s, 3) )
    fun right () =
      let val () = set (s, 1)
          val x = Array.array (1, none)
          val head = chain ()
          val () = repeat 40 fork                                                              (* CC 1 starts *)
      in Array.update (a, 0, x); set (s, 2); await (s, 3); (x, head) end
    val ((), (x, head)) = ForkJoin.par (left, right)
    val () = repeat 40 fork                                                                    (* CC 2 starts *)
    val () = waitFor (1500, fn () => ccs () - n0 >= 2)
    val () = fill 5
    val q = Array.sub (x, 0)
    val ok = Array.length q = size andalso Array.foldli (fn (i, v, b) => b andalso v = elem (r, i)) true q
  in if len (head, 0) = cells then ok else false end
fun loop (r, bad) = if r = rounds then bad else loop (r + 1, if round r then bad else bad + 1)
val bad = loop (0, 0)
val () = print (if bad = 0 then "right " ^ Int.toString rounds ^ "\n" else "WRONG " ^ Int.toString bad ^ " of " ^ Int.toString rounds ^ "\n")
