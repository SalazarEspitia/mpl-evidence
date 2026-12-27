(* b2.sml (2026-12-25): run B2 of proofs/joint-model/cc/NOTES.md. Two overlapping concurrent collections (CCs) of one
 * chain; the second frees an object o that only an object x of the first one's heap points to.
 *
 * Per round, T at depth 1:
 *   T:     a = a one-cell array, depth 1; par (LEFT, RIGHT), RIGHT stolen (both at depth 2)
 *   RIGHT: x = a one-cell array, and a chain of CELLS refs in shuffled order (slow to trace); a[0] := x;
 *            pars until its heap is split: CC 1 is registered, x and the chain are in its heap
 *   LEFT:  a large ballast array (the size policy wants the merged heap larger than CC 1's);
 *            x from a; o = an int array of N, filled with a pattern; x[0] := o; forgets o
 *   ORD 0: LEFT stores, then RIGHT registers.  ORD 1: RIGHT registers, then LEFT stores
 *   T:     after the join: pars until the merged heap is split: CC 2. Waits for both CCs to end. Allocates arrays of
 *            o's size with another content. Reads x[0] in full.
 * MODE 0: the case. MODE 1 (control): RIGHT waits, before it ends, until CC 1 is merged back.
 * MODE 2 (control): the same chain, but RIGHT makes o itself, after CC 1's registration, and stores it (a down
 *   pointer inside the chain, no entanglement); LEFT stores nothing.
 * Per round: missed-join (CC 1 already merged at the join), missed-reg (CC 1 merged by the time of CC 2's
 *   registration), missed-nocc2 (no CC 2, or not both ended in time), aborted; else kept or lost.
 *   lost = o's length or any element is wrong. freed = o's chunk was free or in other hands when both CCs had ended
 *   (chunk magic, heap record), before any filler; it is counted beside kept and lost.
 *   filler-elements = elements read through x[0], over all rounds, that hold the filler's value ~777.
 * Usage: b2 [ROUNDS] [MODE] [ORD] [SHOW] [CELLS] [N]. *)
open Common
val heapOf = _import "mh_heap" public: int array -> Word64.word;
val heapOfD = _import "mh_heap" public: int array array -> Word64.word;
val heapOfA = _import "mh_heap" public: int array array array -> Word64.word;
val stateOfD = _import "mh_state" public: int array array -> Word64.word;
val heapAt = _import "b2_heap" public: Word64.word -> Word64.word;
val stateAt = _import "b2_state" public: Word64.word -> Word64.word;
val magicAt = _import "b2_magic" public: Word64.word -> Word64.word;
val nsusAt = _import "b2_nsus" public: Word64.word -> Word64.word;
val rounds = arg 0 20
val mode = arg 1 0
val ord = arg 2 0
val show = arg 3 0
val cells = arg 4 1048576   (* a power of 2 *)
val size = arg 5 16384
val ballast = 8 * cells     (* ints: 64 bytes for each cell *)
val F_UP = 1 val F_PUB = 2 val F_STORED = 3 val F_SPLIT = 4
val dummy : int array = Array.array (8, ~1)
val dummyD : int array array = Array.array (2, dummy)
val oAddr : Word64.word array = Array.array (1, 0w0)
fun ccs () = IntInf.toInt (MPL.GC.numCCs ())
fun fresh () = heapOf (Array.array (8, 0))
fun forkSome () = ignore (ForkJoin.par (fn _ => garbage 2000, fn _ => garbage 2000))
fun tries (n, step, p) = p () orelse (n > 0 andalso (step (); tries (n - 1, step, p)))
fun until ms p = let val t0 = now () fun go () = p () orelse (now () - t0 < ms andalso go ()) in go () end
fun pat (r, i) = r * 1000003 + i * 7 + 1

datatype cell = Nil | C of cell ref
fun chain n =
  let val arr = Array.tabulate (n, fn _ => ref Nil)
      fun next i = Word.toInt (Word.andb (Word.fromInt i * 0w1664525 + 0w1013904223, Word.fromInt (n - 1)))
      fun go (k, i) = if k >= n then () else let val j = next i in Array.sub (arr, i) := C (Array.sub (arr, j)); go (k+1, j) end
  in go (1, 0); Array.sub (arr, 0) end

(* makes o, stores it in x and forgets it; only its address, as a number, is kept *)
fun __inline_never__ storeO (x : int array array, r : int) : unit =
  let val q = Array.tabulate (size, fn i => pat (r, i))
  in Array.update (oAddr, 0, Addr.ofArr q); Array.update (x, 0, q) end
val nFill = ref 0   (* elements read through x[0] that hold the filler's value *)
fun __inline_never__ checkO (x : int array array, r : int) : bool * Word64.word * int =
  let val q = Array.sub (x, 0)
      val w = Addr.ofArr q
      fun bad (i, k) = if i >= size then k else bad (i + 1, if Array.sub (q, i) = pat (r, i) then k else k + 1)
      val n = Array.length q
      fun fillers (i, k) = if i >= size then k else fillers (i + 1, if Array.sub (q, i) = ~777 then k + 1 else k)
  in if n <> size then (false, w, ~1) else let val k = bad (0, 0) in nFill := !nFill + fillers (0, 0); (k = 0, w, k) end end
fun fill d = if d = 0 then ignore (List.tabulate (8, fn _ => Array.array (size, ~777)))
             else ignore (ForkJoin.par (fn _ => fill (d-1), fn _ => fill (d-1)))

val nAb = ref 0 val nMJ = ref 0 val nMR = ref 0 val nM2 = ref 0 val nKept = ref 0 val nLost = ref 0 val nFreed = ref 0
fun inc r = r := !r + 1

fun quiesce () =
  let fun once () =
        let val m = Array.array (8, 0)
            val _ = Array.array (1500000, 0)
        in forkSome (); ignore (tries (100000, fn () => garbage 100, fn () => heapOf m = fresh ())) end
  in once (); once (); once () end

fun round r =
  let
    val fl = newFlags 6
    val a : int array array array = Array.array (2, dummyD)
    val () = Array.update (oAddr, 0, 0w0)
    val n0 = ccs ()
    fun left () =
      if not (waitf fl F_UP) then () else
      let val b = Array.array (ballast, 1)
          val () = sink := !sink + Array.sub (b, 5)
      in
        if not (waitf fl F_PUB) then () else
        if ord = 1 andalso not (waitf fl F_SPLIT) then () else
        ( if mode = 2 then () else storeO (Array.sub (a, 0), r)
        ; if mode = 2 then () else setf fl F_STORED
        ; ignore (waitf fl F_SPLIT) )
      end
    fun right () =
      let
        val () = setf fl F_UP
        val x : int array array = Array.array (2, dummy)
        val head = chain cells
        val () = Array.update (a, 0, x)
        val () = setf fl F_PUB
        val go = mode = 2 orelse ord = 1 orelse waitf fl F_STORED
        val split = go andalso tries (3000, forkSome, fn () => heapOfD x <> fresh ())
        val () = if mode = 2 andalso split then storeO (x, r) else ()
        val () = if split then setf fl F_SPLIT else setf fl 0
        val ok = split andalso (mode = 2 orelse ord = 0 orelse waitf fl F_STORED)
        val ok = ok andalso (mode <> 1 orelse until 5000 (fn () => (forkSome (); heapOfD x = fresh ())))
        val () = case !head of Nil => print "?" | _ => ()
      in (ok, x) end
    val ((), (ok, x)) = ForkJoin.par (left, right)
    val nj = ccs () - n0
    val w = Array.sub (oAddr, 0)
    val said : string list ref = ref []   (* also printed for a round of MODE 0 that kept o *)
    fun say s = let val t = "  " ^ s () in said := t :: !said; if r < show then line t else () end
    fun hs () = "x in " ^ Addr.hex (heapOfD x) ^ ", o in " ^ Addr.hex (heapAt w) ^ ", new objects in " ^ Addr.hex (fresh ())
  in
    if r < show then line ("round " ^ Int.toString r) else ();
    if not ok orelse w = 0w0 then inc nAb else
    let
      val () = say (fn () => "after the join: CCs ended " ^ Int.toString nj ^ "; " ^ hs ())
      val () = say (fn () => "  o at " ^ Addr.hex w ^ ": " ^ Addr.show (stateAt w) ^ ", suspects in its chunk "
                              ^ Word64.toString (nsusAt w) ^ "; x: " ^ Addr.show (stateOfD x))
      val say = say
      val apart = heapOfD x <> heapAt w
      val reg = tries (20000, forkSome, fn () => heapAt w <> fresh ())
      val apart2 = heapOfD x <> heapAt w
      val () = say (fn () => "after CC 2's registration (" ^ Bool.toString reg ^ "): CCs ended " ^ Int.toString (ccs () - n0) ^ "; " ^ hs ())
      val ended = reg andalso until 5000 (fn () => ccs () - n0 >= 2)
      val m = magicAt w
      val () = say (fn () => "suspects in o's chunk " ^ Word64.toString (nsusAt w))
      val () = say (fn () => "CCs ended " ^ Int.toString (ccs () - n0) ^ "; o's chunk: "
                              ^ (case m of 0w0 => "in use, " ^ Addr.show (stateAt w) | 0w1 => "FREED" | _ => "not a chunk's start: REUSED"))
      val () = fill 5
      val (good, w', k) = checkO (x, r)
      val () = say (fn () => "x[0] at " ^ Addr.hex w' ^ ": " ^ (if good then "right" else "WRONG in " ^ Int.toString k ^ " of " ^ Int.toString size))
      val () = if good then () else inc nLost
      val () = if m <> 0w0 then inc nFreed else ()
    in
      if mode <> 1 andalso not apart then inc nMJ
      else if mode <> 1 andalso not apart2 then inc nMR
      else if not ended then inc nM2
      else if good then
        ( inc nKept
        ; if mode = 0 andalso r >= show then (line ("round " ^ Int.toString r ^ " kept"); app line (rev (!said))) else () )
      else ()
    end
  end
fun loop r = if r >= rounds then () else (quiesce (); round r; loop (r + 1))
val () = loop 0
val () = line ("b2 rounds " ^ Int.toString rounds ^ " mode " ^ Int.toString mode ^ " ord " ^ Int.toString ord
               ^ " aborted " ^ Int.toString (!nAb) ^ " missed-join " ^ Int.toString (!nMJ) ^ " missed-reg " ^ Int.toString (!nMR)
               ^ " missed-nocc2 " ^ Int.toString (!nM2) ^ " kept " ^ Int.toString (!nKept) ^ " lost " ^ Int.toString (!nLost)
               ^ " freed " ^ Int.toString (!nFreed) ^ " filler-elements " ^ Int.toString (!nFill) ^ " CCs " ^ Int.toString (ccs ())
               ^ " LGCs " ^ IntInf.toString (MPL.GC.numLocalGCs ()))
