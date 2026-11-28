(* ccscope: stress for the CC scope test (MPLLang/mpl issue 137).
 *
 * Aims at the pointers a concurrent collection (CC) tests for scope while
 * other collections free and reuse chunks:
 *  - deep pars, each level with its own table of cells that point up to the
 *    parent's cells (up-pointers into heaps other CCs collect);
 *  - children write fresh cells into their parent's table ("w": down-pointers,
 *    remembered-set entries whose "from" is the parent's table);
 *  - children read the slots their siblings write ("e": entanglement);
 *  - between its two pars a level rebuilds its table, keeping half the cells
 *    ("r": old tables and cells die while CCs that snapshotted them still
 *    run and while entries from children still name them);
 *  - every leaf step allocates short-lived lists (LGCs free chunks all the
 *    time, so blocks are reused while CCs run).
 * Every cell is checked against its slot. Output: "procs P ... steps S bad B";
 * S is deterministic, B must be 0.
 *
 * Arguments: rounds, max par depth, steps per leaf, features (default "ewr"). *)

val (rounds, maxD, steps, feats) =
  case CommandLine.arguments () of
    [a, b, c] => (valOf (Int.fromString a), valOf (Int.fromString b), valOf (Int.fromString c), "ewr")
  | [a, b, c, f] => (valOf (Int.fromString a), valOf (Int.fromString b), valOf (Int.fromString c), f)
  | _ => (4, 6, 2000, "ewr")
fun feat c = CharVector.exists (fn x => x = c) feats

val n = 256
fun next (s: Word.word) = s * 0w1103515245 + 0w12345
fun pick (s: Word.word, k) = Word.toInt (Word.>> (s, 0w8)) mod k

datatype cell = C of {tag: int, up: cell option, l: int list ref}
fun mk (i, up) = C {tag = i, up = up, l = ref (List.tabulate (i mod 5 + 1, fn j => i + j))}
fun ok (i, C {tag, up, l}) =
  tag = i
  andalso (case !l of x :: _ => x = i | [] => false)
  andalso (case up of NONE => true | SOME (C {tag = t, ...}) => t = i)

fun leaf (seed, parent: cell array, grand: cell array) =
  let
    fun loop (k, s, bad, keep) =
      if k = 0 then bad + (if List.all (fn (j, x) => ok (j, x)) keep then 0 else 1)
      else
        let
          val s = next s
          val i = pick (s, n)
          val _ = if feat #"w" then Array.update (parent, i, mk (i, SOME (Array.sub (grand, i)))) else ()
          val j = pick (next s, n)
          val x = if feat #"e" then Array.sub (parent, j) else mk (j, NONE)
          val g = List.tabulate (8 + i mod 8, fn t => t + i)
          val bad = if ok (j, x) andalso List.length g >= 8 then bad else bad + 1
          val keep = if k mod 64 = 0 then [] else (j, x) :: keep
        in
          loop (k - 1, s, bad, keep)
        end
  in
    loop (steps, seed, 0, [])
  end

fun level (d, seed, parent: cell array, grand: cell array) : int =
  if d = 0 then leaf (seed, parent, grand)
  else
    let
      val t = ref (Array.tabulate (n, fn i => mk (i, SOME (Array.sub (parent, i)))))
      val tab = !t
      fun child s () = level (d - 1, s, tab, parent)
      val (a, b) = ForkJoin.par (child (next seed), child (next (next seed)))
      val _ =
        if feat #"r" then
          t := Array.tabulate (n, fn i => if i mod 2 = 0 then Array.sub (tab, i) else mk (i, NONE))
        else ()
      val tab2 = !t
      fun child2 s () = level (d - 1, s, tab2, parent)
      val (c, e) = ForkJoin.par (child2 (seed + 0w7), child2 (seed + 0w13))
      val bad = Array.foldli (fn (i, x, acc) => if ok (i, x) then acc else acc + 1) 0 tab2
    in
      a + b + c + e + bad
    end

val root = Array.tabulate (n, fn i => mk (i, NONE))
fun rounds' (r, bad) =
  if r = 0 then bad
  else rounds' (r - 1, bad + level (maxD, Word.fromInt r, root, root))
val bad = rounds' (rounds, 0)
fun pow2 d = if d = 0 then 1 else 4 * pow2 (d - 1)
val () =
  print ("procs " ^ Int.toString (MLton.Parallel.numberOfProcessors) ^ " ccscope " ^ feats
         ^ " steps " ^ Int.toString (rounds * pow2 maxD * steps)
         ^ " bad " ^ Int.toString bad ^ "\n")
