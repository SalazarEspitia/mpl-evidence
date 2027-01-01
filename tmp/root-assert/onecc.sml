val n = 60000
fun alloc k = length (List.tabulate (k, fn i => i))
val a = Array.array (1, Array.array (0, ""))
fun left () =
  let val x = Array.sub (a, 0)
  in
    if Array.length x = 0 then left () else    (* wait for right *)
    ( Array.modifyi (fn (i, _) => Int.toString i) x
    ; ignore (ForkJoin.par (ignore, ignore))   (* a CC starts, on left's heap *)
    ; 0 (* + alloc 3000000 *) )
  end
fun right () = (Array.update (a, 0, Array.array (n, "")); 0)
val _ = ForkJoin.par (left, right)
val _ = ForkJoin.par (fn () => alloc 3000000, fn () => alloc 3000000)  (* reuse freed memory *)
fun count (i, y, bad) = if y = Int.toString i then bad else bad + 1
val bad = Array.foldli count 0 (Array.sub (a, 0))
val () = print (if bad = 0 then "right\n" else "WRONG " ^ Int.toString bad ^ "\n")
