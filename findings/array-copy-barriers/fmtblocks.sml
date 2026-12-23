(* fmtblocks.sml: Array.copy's missing write barrier, in code written the ordinary way.
 *
 * The task: turn n records into n lines of text (CSV-style), in parallel, into one output array. The output is
 * allocated once; a parallel loop over blocks calls a sequential helper that formats one block into a fresh array,
 * and copies that block into its place in the output with ArraySlice.copy (mode "slice") or Array.copy (mode
 * "array"). Mode "update" writes the same strings with an Array.update each (through the write barrier): the
 * control. Nothing here forces collections: the formatting itself allocates.
 *
 * Each round formats all n records, then checks every line against a fresh, sequential formatting.
 *
 * Usage: fmtblocks MODE ROUNDS N BLOCK      e.g. fmtblocks slice 10 1000000 1000
 * Prints one line per round (ok, or WRONG with the count of bad lines and the first), the local collections
 * counted during the run, then "end: ok", or "end: WRONG" if a round was wrong.
 *)

fun record i = (i, Real.fromInt i / 7.0)

fun formatRow (i, x) = Int.toString i ^ "," ^ Real.fmt (StringCvt.FIX (SOME 3)) x

(* a sequential helper: lines lo .. hi-1 in a fresh array *)
fun formatBlock (lo, hi) = Array.tabulate (hi - lo, fn j => formatRow (record (lo + j)))

fun formatAll (mode, n, block) =
  let
    val out = Array.array (n, "")
    val nb = (n + block - 1) div block
  in
    ForkJoin.parfor 1 (0, nb) (fn b =>
      let
        val lo = b * block
        val hi = Int.min (n, lo + block)
        val lines = formatBlock (lo, hi)
      in
        case mode of
          "slice" => ArraySlice.copy {src = ArraySlice.full lines, dst = out, di = lo}
        | "array" => Array.copy {src = lines, dst = out, di = lo}
        | "update" => Array.appi (fn (j, s) => Array.update (out, lo + j, s)) lines
        | _ => raise Fail ("unknown mode " ^ mode)
      end);
    out
  end

fun check (out, n) =
  let
    fun loop (i, bad, first) =
      if i >= n then (bad, first)
      else if Array.sub (out, i) = formatRow (record i) then loop (i + 1, bad, first)
      else loop (i + 1, bad + 1, if first < 0 then i else first)
  in
    loop (0, 0, ~1)
  end

val (mode, rounds, n, block) =
  case CommandLine.arguments () of
    [m, r, n, b] => (m, valOf (Int.fromString r), valOf (Int.fromString n), valOf (Int.fromString b))
  | _ => (print "usage: fmtblocks MODE ROUNDS N BLOCK\n"; OS.Process.exit OS.Process.failure)

fun loop (r, allOk) =
  if r > rounds then allOk
  else
    let
      val out = formatAll (mode, n, block)
      val (bad, first) = check (out, n)
    in
      if bad = 0 then print ("round " ^ Int.toString r ^ ": ok\n")
      else print ("round " ^ Int.toString r ^ ": WRONG " ^ Int.toString bad ^ " of " ^ Int.toString n
                  ^ " lines, first " ^ Int.toString first ^ "\n");
      loop (r + 1, allOk andalso bad = 0)
    end

val allOk = loop (1, true)
val () = print ("local collections: " ^ IntInf.toString (MPL.GC.numLocalGCs ()) ^ "\n")
val () = print (if allOk then "end: ok\n" else "end: WRONG\n")
