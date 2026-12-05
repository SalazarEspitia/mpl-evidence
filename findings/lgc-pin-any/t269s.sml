(* tests/issue269-wide/t269s.sml (2026-11-27): entangled reads that pin immutable SEQUENCES, so that #269's fix
 * (make_entangled with an explicit stack and a field cursor, ME_pushExpanded/ME_nextField) walks the sequence branch,
 * which #269's own program (lists only) never reaches.
 *
 * The entanglement is #269's own pattern (repro/cases/issue269/t269.sml), with no spin loop: two concurrent copies of
 * a racy list build, r := (i, mk i) :: !r, from the leaves of a parallel for loop. A leaf that reads !r while a
 * concurrent leaf's cell is there makes an entangled read, and make_entangled pins that cell, its payload mk i (a
 * vector) and whatever else it reaches that isn't pinned yet. The race loses updates, so the lists' lengths vary
 * from run to run; the payloads that are in them must not change.
 *
 * Usage: t269s MODE N W [GRAIN] [CHURN] [PATTERN]
 *   MODE   the payload's layout, mk i:
 *          vlist   int list vector: W elements, every 4th []          (a sequence of pointers only; nil isn't one)
 *          vtup    (int * string) vector                              (per element: a non-pointer, then a pointer)
 *          vtup2   (int list * int * string option * char) vector     (per element: non-pointers, then 2 pointers)
 *          vvec    int list vector vector: element j has j mod 5 lists (nested; empty inner vectors)
 *          vvec1   int list vector vector: element j has 1 + j mod 4 lists (nested; no empty inner vector, since the
 *                  empty one is a shared static object at depth 0, which trips the debug check: see NOTE.md)
 *          vref    (int ref * int list) vector                        (mutable objects inside the sequence)
 *          weak    int list MLton.Weak.t vector                       (weak objects inside the sequence)
 *   N      leaves' iterations per copy (each copy is parfor (0, N))
 *   W      the payload's width
 *   GRAIN  parfor's leaf size (default 100)
 *   CHURN  garbage list cells allocated per iteration (default 0), so local collections run during the race
 *   PATTERN l (default): the racy list build; d: direct, the entangled object is the payload itself (see run)
 * Prints: the number of payloads kept by each copy (l: the list's length), the number of payloads that differ from a fresh mk i ("bad", must be 0),
 * the checksum of every payload reachable and the expected one (equal unless bad > 0), then the entanglement
 * counters. *)

fun parfor g (lo, hi) f =
  if hi - lo <= g then
    let fun loop i = if i >= hi then () else (f i; loop (i+1)) in loop lo end
  else
    let val mid = lo + (hi - lo) div 2
    in ForkJoin.par (fn () => parfor g (lo, mid) f, fn () => parfor g (mid, hi) f); ()
    end

(* checksums: Word64 arithmetic wraps *)
fun mix (h : Word64.word, x : int) = h * 0w1000003 + Word64.fromInt x
fun hList (h, l) = List.foldl (fn (x, h) => mix (h, x)) (mix (h, length l)) l
fun hStr (h, s) = CharVector.foldl (fn (c, h) => mix (h, ord c)) (mix (h, size s)) s
fun hVec f (h, v) = Vector.foldl (fn (x, h) => f (h, x)) (mix (h, Vector.length v)) v

val churnSink = ref 0
fun churn c i =
  if c <= 0 then ()
  else churnSink := !churnSink + length (List.tabulate (c, fn k => k + i))

(* run (mk, hash, idx) MODE N W GRAIN CHURN PATTERN
 * PATTERN "l": the list pattern above. PATTERN "d": direct; each iteration reads a shared ref that holds a payload
 * (so the entangled object, the root of make_entangled's traversal, is the vector itself), stores it into its own
 * slot of an array, and overwrites the ref with its own payload; idx recovers a payload's i. *)
fun run (mk : int -> int -> 'a, hash : Word64.word * 'a -> Word64.word, idx : int -> 'a -> int) mode n w g c pat =
  let
    fun one (i, x, (bad, got, want)) =
      let val hx = hash (mix (0w0, i), x) and he = hash (mix (0w0, i), mk w i)
      in (if hx = he then bad else bad + 1, got + hx, want + he) end
    fun copyL () =
      let val r : (int * 'a) list ref = ref []
      in parfor g (0, n) (fn i => (churn c i; r := (i, mk w i) :: !r));
         (length (!r), fn acc => List.foldl (fn ((i, x), acc) => one (i, x, acc)) acc (!r))
      end
    fun copyD () =
      let val r : 'a option ref = ref NONE
          val kept : 'a option array = Array.array (n, NONE)
          fun keep (k, NONE) = k | keep (k, SOME x) = k + 1
          fun chk (SOME x, acc) = one (idx w x, x, acc) | chk (NONE, acc) = acc
      in parfor g (0, n) (fn i => (churn c i; Array.update (kept, i, !r); r := SOME (mk w i)));
         (Array.foldl (fn (x, k) => keep (k, x)) 0 kept,
          fn acc => chk (!r, Array.foldl chk acc kept))
      end
    val copy = if pat = "d" then copyD else copyL
    val ((la, ca), (lb, cb)) = ForkJoin.par (copy, copy)
    val (bad, got, want) = cb (ca (0, 0w0, 0w0))
  in
    print (mode ^ " pattern " ^ pat ^ " n " ^ Int.toString n ^ " w " ^ Int.toString w ^ " grain " ^ Int.toString g
           ^ " churn " ^ Int.toString c ^ ": kept " ^ Int.toString la ^ " " ^ Int.toString lb
           ^ " bad " ^ Int.toString bad ^ " checksum " ^ Word64.toString got ^ " expect " ^ Word64.toString want
           ^ (if bad = 0 andalso got = want then " ok" else " WRONG") ^ "\n")
  end

val vlist = (fn w => fn i => Vector.tabulate (w, fn j => if j mod 4 = 0 then [] else [i, j, i + j]),
             hVec hList, fn _ => fn v => hd (Vector.sub (v, 1)))
val vtup = (fn w => fn i => Vector.tabulate (w, fn j => (i * w + j, Int.toString (i + j))),
            hVec (fn (h, (x, s)) => hStr (mix (h, x), s)), fn w => fn v => #1 (Vector.sub (v, 0)) div w)
val vtup2 = (fn w => fn i => Vector.tabulate (w, fn j =>
               (if j mod 3 = 0 then [] else [i, j], i - j,
                if j mod 2 = 0 then NONE else SOME (Int.toString j), chr (97 + j mod 26))),
             hVec (fn (h, (l, x, so, ch)) =>
               let val h = hList (mix (h, x), l)
                   val h = case so of NONE => mix (h, ~1) | SOME s => hStr (h, s)
               in mix (h, ord ch) end), fn _ => fn v => #2 (Vector.sub (v, 0)))
val vvec = (fn w => fn i => Vector.tabulate (w, fn j => Vector.tabulate (j mod 5, fn m => [i, j, m])),
            hVec (hVec hList), fn _ => fn v => hd (Vector.sub (Vector.sub (v, 1), 0)))
val vvec1 = (fn w => fn i => Vector.tabulate (w, fn j => Vector.tabulate (1 + j mod 4, fn m => [i, j, m])),
             hVec (hVec hList), fn _ => fn v => hd (Vector.sub (Vector.sub (v, 1), 0)))
val vref = (fn w => fn i => Vector.tabulate (w, fn j => (ref (i + j), if j mod 2 = 0 then [] else [i, j])),
            hVec (fn (h, (rf, l)) => hList (mix (h, !rf), l)), fn _ => fn v => ! (#1 (Vector.sub (v, 0))))
val weak = (fn w => fn i => Vector.tabulate (w, fn j => MLton.Weak.new [i, j]),
            hVec (fn (h, wk) => case MLton.Weak.get wk of NONE => mix (h, ~2) | SOME l => hList (h, l)),
            fn _ => fn v => case MLton.Weak.get (Vector.sub (v, 0)) of SOME (i :: _) => i | _ => ~1)

val args = CommandLine.arguments ()
fun arg k d = if length args > k then valOf (Int.fromString (List.nth (args, k))) else d
val mode = hd args
val n = arg 1 1000
val w = arg 2 16
val g = arg 3 100
val c = arg 4 0
val pat = if length args > 5 then List.nth (args, 5) else "l"
val () =
  case mode of
    "vlist" => run vlist mode n w g c pat
  | "vtup" => run vtup mode n w g c pat
  | "vtup2" => run vtup2 mode n w g c pat
  | "vvec" => run vvec mode n w g c pat
  | "vvec1" => run vvec1 mode n w g c pat
  | "vref" => run vref mode n w g c pat
  | "weak" => run weak mode n w g c pat
  | _ => (print ("unknown mode " ^ mode ^ "\n"); OS.Process.exit OS.Process.failure)
val () = print ("entanglements " ^ IntInf.toString (MPL.GC.numberEntanglements ())
                ^ " pinned-bytes " ^ IntInf.toString (MPL.GC.bytesPinnedEntangled ()) ^ "\n")
