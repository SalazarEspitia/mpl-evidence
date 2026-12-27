(* a2.sml (2026-12-25): run A2 of proofs/joint-model/cc/NOTES.md, with pieces of ../../b2/b2.sml. ONE concurrent collection.
 *   T:     a = a one-cell array, depth 1; par (LEFT, RIGHT), RIGHT stolen
 *   RIGHT: x = a one-cell array; a[0] := x; waits until LEFT's heap has been split
 *   LEFT:  x from a; o = an int array; x[0] := o (o is pinned PIN_ANY at 1, entry {o,BOGUS} in LEFT's heap); forgets o;
 *          a ballast and pars until its heap is split: the CC is registered at depth 2, with an empty chain
 *   join, before the CC's filter (the probe build's CCF_DELAY sees to it). T waits for the CC's end, allocates arrays of o's
 *   size with another content, reads x[0].
 * MODE 1 (control): LEFT waits until the CC has ended and been merged before it ends; no delay. MODE 2: the case with no delay, to see
 *   how often the window is met by itself. Both skip quiesce, and T waits 100 ms for the CC.
 * missed: no registration, or no CC ended. freed: o's chunk was free or in other hands after the CC. 
 * CELLS > 0: LEFT also makes a live list of that many cells, so that the CC takes longer from its claim to its filter (it relabels every chunk).
 * Usage: a2 [ROUNDS] [MODE] [SHOW] [CELLS] *)
open Common
val heapOf = _import "mh_heap" public: int array -> Word64.word;
val heapAt = _import "b2_heap" public: Word64.word -> Word64.word;
val stateAt = _import "b2_state" public: Word64.word -> Word64.word;
val magicAt = _import "b2_magic" public: Word64.word -> Word64.word;
val rounds = arg 0 20 val mode = arg 1 0 val show = arg 2 1 val cells = arg 3 0
val size = 16384
val dummy : int array = Array.array (8, ~1)
val dummyD : int array array = Array.array (2, dummy)
val oAddr : Word64.word array = Array.array (1, 0w0)
fun ccs () = IntInf.toInt (MPL.GC.numCCs ())
fun fresh () = heapOf (Array.array (8, 0))
fun forkSome () = ignore (ForkJoin.par (fn _ => garbage 2000, fn _ => garbage 2000))
fun tries (n, step, p) = p () orelse (n > 0 andalso (step (); tries (n - 1, step, p)))
fun until ms p = let val t0 = now () fun go () = p () orelse (now () - t0 < ms andalso go ()) in go () end
fun pat (r, i) = r * 1000003 + i * 7 + 1
fun __inline_never__ storeO (x : int array array, r : int) : unit =
  let val q = Array.tabulate (size, fn i => pat (r, i))
  in Array.update (oAddr, 0, Addr.ofArr q); Array.update (x, 0, q) end
fun __inline_never__ checkO (x : int array array, r : int) : bool =
  let val q = Array.sub (x, 0)
      fun ok i = i >= size orelse (Array.sub (q, i) = pat (r, i) andalso ok (i + 1))
  in Array.length q = size andalso ok 0 end
fun fill d = if d = 0 then ignore (List.tabulate (8, fn _ => Array.array (size, ~777)))
             else ignore (ForkJoin.par (fn _ => fill (d-1), fn _ => fill (d-1)))
fun quiesce () =
  let fun once () = let val m = Array.array (8, 0) val _ = Array.array (1500000, 0)
        in forkSome (); ignore (tries (100000, fn () => garbage 100, fn () => heapOf m = fresh ())) end
      fun still k = if k = 0 then () else let val c = ccs () in ignore (until 40 (fn () => false)); forkSome (); still (if ccs () = c then k - 1 else 3) end
  in if mode = 1 then () else (once (); once ()); still 3 end
val nAb = ref 0 val nMiss = ref 0 val nKept = ref 0 val nLost = ref 0 val nFreed = ref 0
fun inc r = r := !r + 1
fun round r =
  let
    val () = if mode = 0 then quiesce () else ()
    val fl = newFlags 6
    val a : int array array array = Array.array (2, dummyD)
    val n0 = ccs ()
    val () = Array.update (oAddr, 0, 0w0)
    fun left () =
      if not (waitf fl 1) then () else
      let val l = List.tabulate (cells, fn i => i)
          val () = storeO (Array.sub (a, 0), r)
          val b = Array.array (1000000, 1)
          val () = sink := !sink + Array.sub (b, 5)
          val split = tries (3000, forkSome, fn () => heapAt (Array.sub (oAddr, 0)) <> fresh ())
      in setf fl (if split then 2 else 0)
       ; sink := !sink + (case l of [] => 0 | h :: _ => h)
       ; if mode = 1 then ignore (until 3000 (fn () => (forkSome (); heapAt (Array.sub (oAddr, 0)) = fresh ()))) else () end
    fun right () =
      let val x : int array array = Array.array (2, dummy)
      in Array.update (a, 0, x); setf fl 1; (waitf fl 2, x) end
    val ((), (ok, x)) = ForkJoin.par (left, right)
    val w = Array.sub (oAddr, 0)
    val s1 = Addr.show (stateAt w)
  in
    if not ok then inc nAb else
    let val ended = if mode = 0 then until 3000 (fn () => ccs () > n0) else (ignore (until (Int.toLarge (100 + cells div 10000)) (fn () => false)); true)
        val m = magicAt w
        val () = fill 5
        val good = checkO (x, r)
    in if r < show then line ("round " ^ Int.toString r ^ ": o after the join: " ^ s1 ^ "; after the CC its chunk is "
                              ^ (case m of 0w0 => "in use" | 0w1 => "FREED" | _ => "REUSED") ^ "; x[0] " ^ (if good then "right" else "WRONG")) else ()
     ; if m <> 0w0 then inc nFreed else ()
     ; if not ended then inc nMiss else if good then inc nKept else inc nLost end
  end
fun loop r = if r >= rounds then () else (round r; loop (r + 1))
val () = loop 0
val () = line ("a2 rounds " ^ Int.toString rounds ^ " mode " ^ Int.toString mode ^ " aborted " ^ Int.toString (!nAb) ^ " missed " ^ Int.toString (!nMiss)
               ^ " kept " ^ Int.toString (!nKept) ^ " lost " ^ Int.toString (!nLost) ^ " freed " ^ Int.toString (!nFreed) ^ " CCs " ^ Int.toString (ccs ()))
