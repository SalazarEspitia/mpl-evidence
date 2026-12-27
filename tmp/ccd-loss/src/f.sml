(* f.sml (2026-12-25): run F of model/runf.py. Aimed at the rule "with other heaps in the chain keep only the entries of PIN_ANY objects".
 * Copied from ../e/e.sml (its FFI readers, its steps 1, 3 and 4); the fork differs. T is at depth 1:
 *   1  z = a one-cell array; T allocates until its heap is split: CC 1 has z's heap and lasts. a = a one-cell array in the fresh heap
 *   2  par (L, R); in L (depth 2): m = a one-cell array, par (LEFT, RIGHT) at depth 3, RIGHT stolen:
 *        LEFT:  o = an array of OSIZE words; m[0] := o                       o is PIN_DOWN at 2, entry {o,m}
 *        RIGHT: x = m[0]; z[0] := x                                         o becomes PIN_ANY at 2, entry {o,-}; the store adds nothing
 *        LEFT:  a[0] := o                                                    o goes back to PIN_DOWN, at 1 (pin.c:103); entry {o,a}
 *        LEFT:  allocates until it has made LGCS local collections           they drop {o,m} and {o,-}, keep {o,a}
 *   3  joins; nobody uses a or m. T allocates until the primary heap (a, o) is split: CC 2 drops {o,a}: a is in the same collection
 *   4  T waits until CC 2 is done, allocates arrays of o's size, and reads z[0]
 * MODE 0: run F.   MODE 1: LEFT stores a[0] := o before RIGHT's read (o stays PIN_ANY).   MODE 2: no local collection.
 * MODE 3: RIGHT stores an array of its own in z.   MODE 4: after the joins T waits until CC 1 is merged.
 * MODE 5: no entanglement: RIGHT reads and stores nothing; after the joins T does Array.copy from a to z (8 cells each), which has no
 *         write barrier on main (GC_sequenceCopy, sequence.c:77; fork PR 60 adds one).
 * MODE 6: as 5, but T copies the one cell with an ordinary store (the barrier adds {o,z}).
 * Counts as in e.sml. ud1down: rounds in which o was PIN_DOWN at 1 after the joins; lgcs: local collections LEFT waited for.
 * Usage: f [ROUNDS] [MODE] [CELLS of the list] [OSIZE in words] [SHOW] [PARS: how T grows its heap. 0: arrays of 1 MB, filled. 1: arrays of 8 MB, a par after each.
 * 2: arrays of 8 MB, no par (the default options want the second heap 8 times as large as the first)] *)
open Common
type arr = Int64.int array
val heapO = _import "mh_heap" public: arr -> Word64.word;
val heapZ = _import "mh_heap" public: arr array -> Word64.word;
val raw = _import "mh_raw" public: arr array -> Word64.word;
val rawset = _import "mh_rawset" public: arr array * arr -> unit;
val heapw = _import "mh_heapw" public: Word64.word -> Word64.word;
val statew = _import "mh_statew" public: Word64.word -> Word64.word;
val ccstate = _import "mh_ccstate" public: Word64.word -> Int32.int;
val chain = _import "mh_chain" public: Word64.word -> Int32.int;
val sizeOf = _import "mh_size" public: Word64.word -> Word64.word;
val nsus = _import "mh_nsus" public: Word64.word -> Int32.int;
val scan = _import "mh_scan" public: Word64.word * Int64.int * Int64.int -> Int64.int;
val first = _import "mh_first" public: Word64.word * Int64.int * Int64.int -> Int64.int;
val lenw = _import "mh_len" public: Word64.word -> Int64.int;

val rounds = arg 0 20
val mode = arg 1 0
val cells = arg 2 3000000
val osize = arg 3 8192
val show = arg 4 2
val pars = arg 5 0
val width = if mode >= 5 then 8 else 1
val FILL : Int64.int = ~7777
val BIG = 131072 (* words of a filler that only makes a heap grow: 1 MB *)

val nMissed = ref 0 val nKept = ref 0 val nLost = ref 0 val nFreed = ref 0 val nAbort = ref 0 val nRunning = ref 0 val nDoneB = ref 0 val nIntact = ref 0
val nDown = ref 0
val dummy : arr = Array.array (4, ~1)
val keepLen = ref 0
fun hex w = "0x" ^ Word64.toString w
fun pin (w: Word64.word) =
  let fun bits sh m = Word64.toInt (Word64.andb (Word64.>> (w, Word.fromInt sh), Word64.fromInt m))
  in "pin type " ^ Int.toString (bits 1 3) ^ " at " ^ Int.toString (bits 8 255) ^ " heap depth " ^ Int.toString (bits 16 255)
     ^ (if bits 3 1 = 1 then " suspect" else "") end
val st = Int32.toString o ccstate

fun fresh () = heapO (Array.array (4, 0))
fun filler n = let val x = Array.array (n, FILL) in keepLen := Array.length x; heapO x end
(* allocate until the heap of new objects isn't h; false if it takes too long *)
fun untilSplit h =
  let val t0 = now ()
      fun step () = if pars = 0 then filler BIG else
        let val x : arr = ForkJoin.alloc 1048576 val () = keepLen := Array.length x
            val _ = if pars = 2 then () else ignore (ForkJoin.par (fn _ => garbage 40000, fn _ => garbage 40000)) in fresh () end
      fun go () = if step () <> h then true else if now () - t0 > 5000 then false else go ()
  in go () end
fun pause () = (garbage 200; OS.Process.sleep (Time.fromMicroseconds 200))
fun waitFor p =
  let val t0 = now ()
      fun go () = p () orelse (now () - t0 <= 10000 andalso (pause (); go ()))
  in go () end

val nLgc = ref 0
val stO = _import "mh_state" public: arr -> Word64.word;
val stA = _import "mh_state" public: arr array -> Word64.word;
val seen = Array.array (8, 0w0 : Word64.word)
fun note (i, w) = if show > 0 then Array.update (seen, i, w) else ()
fun lgcs () = IntInf.toInt (MPL.GC.numLocalGCs ())
(* allocate until n more local collections were made by anyone; a worker other than LEFT is idle or waits on a flag *)
fun untilLgc n =
  let val g0 = lgcs () val t0 = now ()
      fun go () = if lgcs () - g0 >= n then true else if now () - t0 > 4000 then false else (garbage 20000; go ())
  in go () end
(* after the promotion L goes on allocating in its old chunk, at depth 1, until that is full *)
fun cellAt (d, k) : arr array =
  let val m = Array.array (1, dummy)
  in if Word64.toInt (Word64.andb (Word64.>> (stA m, 0w16), 0w255)) = d orelse k > 10000 then m else (garbage 100; cellAt (d, k + 1)) end
fun fork (r, z: arr array, a: arr array) =
  let
    val fl = newFlags 6
    fun left (m: arr array) =
      if not (waitf fl 1) then () else
      let val oo : arr = Array.array (osize, Int64.fromInt (1000 + r))
          val () = Array.update (m, 0, oo)
          val () = (note (0, stO oo); note (1, stA m))
          val () = if mode = 1 then Array.update (a, 0, oo) else ()
          val _ = filler osize
          val () = setf fl 2
          val ok = waitf fl 3
          val () = note (2, stO oo)
          val () = if mode = 1 then () else Array.update (a, 0, oo)
          val () = note (3, stO oo)
          val ok2 = mode = 2 orelse untilLgc 2
          val () = note (4, stO oo)
      in if ok andalso ok2 then (if mode = 2 then () else nLgc := !nLgc + 1; setf fl 4) else setf fl 0 end
    fun right (m: arr array) =
      ( setf fl 1
      ; if not (waitf fl 2) then () else
        ( if mode >= 5 then () else
          let val x = Array.sub (m, 0)
          in if mode = 3 then ( keepLen := Array.length x
                              ; Array.update (z, 0, Array.array (osize, Int64.fromInt (1000 + r))) )
             else Array.update (z, 0, x)
          end
        ; setf fl 3; ignore (waitf fl 4) ) )
    fun l () = if not (waitf fl 5) then () else (* a par is promoted lazily: without this m would be made at depth 1 *)
      let val m = cellAt (2, 0) in ignore (ForkJoin.par (fn _ => left m, fn _ => right m)) end
    val _ = ForkJoin.par (l, fn _ => (setf fl 5; ignore (waitf fl 4)))
  in getf fl 4 <> 0 end

fun fillers k = if k = 0 then () else (ignore (filler osize); fillers (k - 1))
(* o's chunk goes back to the worker that owns its superblock, so let every worker allocate. ms of work per task, so that they spread *)
fun spread () = ForkJoin.parfor 1 (0, 32) (fn _ => fillers 8)

fun round r =
  let
    val r0 = waitFor (fn () => chain (fresh ()) = 0)
    val z : arr array = Array.array (width, dummy)
    val hz = heapZ z
    val s1 = untilSplit hz
    val t1 = now ()
    val ch1 = chain (fresh ())
    val a : arr array = Array.array (width, dummy)
    val ha = heapZ a
    val ok = fork (r, z, a)
    val () = if mode = 5 then Array.copy {src = a, dst = z, di = 0} else if mode = 6 then Array.update (z, 0, Array.sub (a, 0)) else ()
    (* what T keeps to the end: a only in mode 3. (Using a itself down there, under an if, would keep it in T's frame in every mode.) *)
    val held : arr array = Array.array (1, dummy)
    val w = raw z
    val pinned = statew w
    val hoJoin = heapw w
    val () = if Word64.andb (Word64.>> (pinned, 0w1), 0w3) = 0w2 andalso Word64.andb (Word64.>> (pinned, 0w8), 0w255) = 0w1 then nDown := !nDown + 1 else ()
    val bad0 = scan (w, Int64.fromInt osize, Int64.fromInt (1000 + r))   (* o after the join: must be whole *)
    val () = if mode = 4 then ignore (waitFor (fn () => heapZ z = fresh ())) else ()
    val prim = fresh ()
    val c1a = ccstate hz
    val ch2 = chain prim
    val hzJoin = heapZ z
    val apartBefore = heapZ z <> prim
    val s2 = untilSplit prim
    val apart = heapZ z <> prim   (* CC 1's heap still isn't merged, after the second registration *)
    val c1b = ccstate hz
    val prim2 = fresh ()
    val t2 = now ()
    val ch3 = chain prim2
    val hzReg = heapZ z
    val sus = nsus w
    val done2 = waitFor (fn () => ccstate prim = 3 orelse heapw w = fresh () orelse chain (fresh ()) = 0)
    val c1c = if heapZ z = hz then ccstate hz else 9
    val ho2 = heapw w
    val freed = ho2 <> prim andalso ho2 <> fresh ()   (* o's chunk is in neither the collected heap nor the primary *)
    val t3 = now ()
    fun reuse k = if k = 0 orelse scan (w, Int64.fromInt osize, Int64.fromInt (1000 + r)) > 0 then () else (spread (); reuse (k - 1))
    val () = reuse 4
    val w' = raw z
    val bad = scan (w', Int64.fromInt osize, Int64.fromInt (1000 + r))
    val v = first (w', Int64.fromInt osize, Int64.fromInt (1000 + r))
    val ho3 = heapw w
    val missed = if mode = 4 then apart else not apart
    val () = keepLen := Array.length (Array.sub (held, 0))
    val () =
      if r < show orelse bad > 0 andalso !nLost < 5 then
        ( line ("o: stored in m: " ^ pin (Array.sub (seen, 0)) ^ " (m: " ^ pin (Array.sub (seen, 1)) ^ "); after RIGHT: " ^ pin (Array.sub (seen, 2))
                ^ "; stored in a: " ^ pin (Array.sub (seen, 3)) ^ "; after the local collections: " ^ pin (Array.sub (seen, 4)))
        ; line ("round " ^ Int.toString r ^ ": z's heap " ^ hex hz ^ " a's " ^ hex ha ^ " o " ^ hex w ^ " in " ^ hex hoJoin ^ ", " ^ pin pinned)
        ; line ("  second registration: primary was " ^ hex prim ^ " now " ^ hex prim2 ^ "; z apart " ^ Bool.toString apart ^ "; CC 1's state before "
                ^ Int32.toString c1a ^ " after " ^ Int32.toString c1b ^ ", when CC 2 was done " ^ Int32.toString c1c
                ^ "; suspects in o's chunk " ^ Int32.toString sus)
        ; line ("  CCs in the chain after the first registration " ^ Int32.toString ch1 ^ ", before the second " ^ Int32.toString ch2 ^ ", after " ^ Int32.toString ch3
                ^ "; z's heap after the join " ^ hex hzJoin ^ ", after the second registration " ^ hex hzReg ^ "; ms from first to second "
                ^ LargeInt.toString (t2 - t1) ^ ", to CC 2 done " ^ LargeInt.toString (t3 - t1))
        ; line ("  o's heap after CC 2 " ^ hex ho2 ^ ", at the read " ^ hex ho3 ^ "; words of o changed " ^ Int64.toString bad
                ^ " of " ^ Int.toString osize ^ ", first " ^ Int64.toString v ^ ", length word " ^ Int64.toString (lenw w')) )
      else ()
  in
    if not (r0 andalso s1 andalso ok andalso bad0 = 0) then nAbort := !nAbort + 1
    else if missed orelse not s2 orelse not done2 then nMissed := !nMissed + 1
    else
      ( if c1a = 3 then nDoneB := !nDoneB + 1 else ()
      ; if c1c = 1 orelse c1c = 2 then nRunning := !nRunning + 1 else ()
      ; if freed then nFreed := !nFreed + 1 else ()
      ; if bad > 0 then
          let
            (* the same through ordinary ML reads *)
            val x = Array.sub (z, 0)
            val xl = Array.length x handle _ => ~1   (* Fail when the length word is negative *)
            val len = Int.min (xl, osize)   (* the length can be garbage too *)
            fun count (i, k) = if i >= len then k else count (i + 1, if Array.sub (x, i) = Int64.fromInt (1000 + r) then k else k + 1)
            val m = count (0, 0)
          in
            nLost := !nLost + 1;
            if !nLost <= 5 then line ("  LOST: ML reads z[0]: length " ^ Int.toString xl ^ ", wrong elements " ^ Int.toString m
                                      ^ ", element 0 " ^ (Int64.toString (Array.sub (x, 0)) handle _ => "?")) else ()
          end
        else if freed then nIntact := !nIntact + 1 else nKept := !nKept + 1 );
    if bad > 0 orelse freed then rawset (z, dummy) else ()  (* so that a later collection doesn't follow it *)
  end

fun mk (0, l) = l | mk (n, l) = mk (n - 1, n :: l)
fun loop (r, l: int list) = if r >= rounds then length l else (round r; loop (r + 1, l))
val start = now ()
val n = loop (0, mk (cells, []))
val () = line ("f rounds " ^ Int.toString rounds ^ " mode " ^ Int.toString mode ^ " missed " ^ Int.toString (!nMissed) ^ " aborted "
               ^ Int.toString (!nAbort) ^ " kept " ^ Int.toString (!nKept) ^ " lost " ^ Int.toString (!nLost) ^ " freed-not-overwritten " ^ Int.toString (!nIntact) ^ " | freed-by-record "
               ^ Int.toString (!nFreed) ^ ", CC 1 still running when CC 2 was done " ^ Int.toString (!nRunning)
               ^ ", CC 1 done before the second registration " ^ Int.toString (!nDoneB) ^ ", ms " ^ LargeInt.toString (now () - start) ^ " ud1down " ^ Int.toString (!nDown) ^ " lgcs " ^ Int.toString (!nLgc) ^ " (list " ^ Int.toString n ^ ")")
