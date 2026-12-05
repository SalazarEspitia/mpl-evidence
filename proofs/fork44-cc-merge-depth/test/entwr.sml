(* entwr: an entangled writer against the owner's merge of finished concurrent collections (CCs).
 *
 * The question (MPLLang/mpl issue 281, PR 292): with the merge in HM_HH_maybeRequestCC limited to the leaf's
 * depth, can a write barrier still push into a CC root list that a merge frees? PR 292 says a pusher "in
 * another thread's heap" (through entanglement) "hasn't been seen". This program is that pusher.
 *
 * Each pair is a par of an owner (left) and a writer (right):
 *  - the owner, again and again: allocates a table of cells (and enough else for its heap to be due for a CC),
 *    publishes the table in the pair's slot, does a par (which registers a CC of the heap that holds the
 *    table and splits it off), and after the join allocates sequentially at that same depth, so that its
 *    GC_collect, and its next par, merge the finished CC: at the leaf's depth, as PR 292 requires;
 *  - the writer reads the table from the slot (an entangled read: the table is in its sibling's heap) and
 *    keeps overwriting its cells with other cells of the same table. Every overwrite's old value is in the
 *    owner's heap, at the table's depth: the barrier pushes it into that heap's root list when the heap has
 *    a CC registered or finished.
 *
 * Arguments: rounds, pair depth (2^d pairs), owner iterations, work per branch. Output: "entwr ... done" and
 * the number of overwrites the writers made (it varies from run to run). *)

val (rounds, pd, iters, work) =
  case CommandLine.arguments () of
    [a, b, c, d] => (valOf (Int.fromString a), valOf (Int.fromString b), valOf (Int.fromString c), valOf (Int.fromString d))
  | _ => (2, 2, 200, 300)

val n = 256
fun next (s: Word.word) = s * 0w1103515245 + 0w12345
fun pick (s: Word.word, k) = Word.toInt (Word.>> (s, 0w8)) mod k

datatype cell = C of {tag: int, l: int list ref}
fun mk i = C {tag = i, l = ref (List.tabulate (i mod 5 + 1, fn j => i + j))}

fun spin (k, acc) =
  if k = 0 then acc
  else spin (k - 1, acc + List.length (List.tabulate (8 + k mod 8, fn t => t + k)))

fun owner (slot: cell array option ref, stop: int ref) =
  let
    fun loop (r, acc) =
      if r = 0 then acc
      else
        let
          val a = Array.tabulate (n, mk)
          val junk = List.tabulate (3000, mk)
          val () = slot := SOME a
          val (x, y) = ForkJoin.par (fn () => spin (work, 0), fn () => spin (work, 0))
          val z = spin (work, 0)
          (* read every field, so that the compiler keeps the cells as heap objects (a cell whose list is
           * never read becomes a bare integer, and the writer's updates then need no write barrier) *)
          fun live (C {tag, l}, s) = s + (case !l of x :: _ => (if x = tag then 1 else 0) | [] => 0)
          val la = Array.foldl live 0 a
          val lj = List.foldl live 0 junk
        in
          loop (r - 1, acc + x + y + z + la + lj)
        end
    val res = loop (iters, 0)
  in
    stop := 1; res
  end

fun writer (seed: Word.word, slot: cell array option ref, stop: int ref) =
  let
    fun loop (s, cnt) =
      if !stop = 1 then cnt
      else
        case !slot of
          NONE => loop (s, cnt)
        | SOME a =>
            let
              val s = next s
              val i = pick (s, n)
              val j = pick (next s, n)
            in
              Array.update (a, i, Array.sub (a, j));
              loop (s, cnt + 1)
            end
  in
    loop (seed, 0)
  end

fun pairs (d, seed) : int * int =
  if d = 0 then
    let
      val slot = ref NONE
      val stop = ref 0
      val (a, b) = ForkJoin.par (fn () => owner (slot, stop), fn () => writer (seed, slot, stop))
    in
      (a, b)
    end
  else
    let val ((a, w), (b, v)) = ForkJoin.par (fn () => pairs (d - 1, next seed), fn () => pairs (d - 1, next (next seed)))
    in (a + b, w + v) end

fun go (r, acc, w) =
  if r = 0 then (acc, w)
  else let val (a, v) = pairs (pd, Word.fromInt r) in go (r - 1, acc + a, w + v) end
val (total, writes) = go (rounds, 0, 0)
val () = print ("entwr rounds " ^ Int.toString rounds ^ " pairs 2^" ^ Int.toString pd
                ^ " iters " ^ Int.toString iters ^ " work " ^ Int.toString work
                ^ (if total > 0 then " done" else " ?")
                ^ " (the writers' overwrites: " ^ Int.toString writes ^ ")\n")
