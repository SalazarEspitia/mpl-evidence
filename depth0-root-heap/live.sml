(* Sequential, no fork-join. Live data kept at depth 0 across collections:
 * a 1M-element list in a global, an array of refs updated in the loop (the
 * write barrier at depth 0), a forced MLton.GC.collect, then a checksum. *)
val kept = List.tabulate (1000000, fn i => i)
val cells = Array.tabulate (1000, fn i => ref [i])
fun loop (0, acc) = acc
  | loop (k, acc) =
      let
        val l = List.tabulate (10, fn i => i + k)
        val c = Array.sub (cells, k mod 1000)
        val () = c := l
      in
        loop (k - 1, acc + length l)
      end
val n = loop (10000000, 0)
val () = MLton.GC.collect ()
fun addm (x, a) = (a + x) mod 1000003
val s1 = List.foldl addm 0 kept
val s2 = Array.foldl (fn (r, a) => List.foldl addm a (!r)) 0 cells
val () = print (String.concatWith " " (map Int.toString [n, s1, s2]) ^ "\n")
