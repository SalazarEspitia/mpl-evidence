(* tests/src-acq/srcacq.sml (2026-11-30): the source-acquisition window (NOTE.md).
 *
 * Per round, under a task T at depth d >= 1 (the rounds run in the left side of a promoted par, so d >= 1):
 *
 *   T allocates dummy = mk ~1 and c = ref (ref dummy)                                  (depth d)
 *   T --par--> OWNER  (depth d+1, T's processor)
 *          \-> READER (depth d+1, stolen)
 *
 *   OWNER: waits for READER; r = ref dummy (depth d+1); c := r (a down-pointer: r PIN_DOWN, c a suspect);
 *          then ITERS times: G2 garbage cells; x = mk i; r := x  (same heap: the write barrier does nothing, x is
 *          not pinned); G1 garbage cells; r := dummy (an up-pointer: x is now unreachable); and with FORCE,
 *          MLton.GC.collect () (a local collection of depth d+1). (x is the o below.)
 *   READER: reads r = !c once (entangled: r is pinned PIN_ANY and becomes a suspect), then loops:
 *          o = !r  (the read barrier: r is a suspect; o is OWNER's, so decheck fails and manage_entangled pins o),
 *          checks o (CAS mode: o = the result of a CAS on r that always fails), until OWNER is done.
 *
 * The suspected race: READER loads o; OWNER overwrites r and collects before READER's pin; the collection traces
 * r's current fields only, so o's chunk is freed while READER is still between the load and the pin.
 *
 * Usage: srcacq MODE [ROUNDS (5)] [ITERS (2000)] [G1 (700)] [G2 (1000)] [FORCE (1)] [W (8)] [CAS (0)] [DOWN (0)]
 *   MODE  arr   o = Array.array (W, i)             (mutable: one pin CAS)
 *         list  o = [i, i+1, ..., i+W-1]           (immutable: make_entangled pins the whole list first)
 *   CAS   1: READER acquires o through a failing compareAndSwap on r (the pointer-CAS result path)
 *   DOWN  1: r is allocated before OWNER's par is promoted, so it lives in T's heap (depth d) and r := x is a
 *         down-pointer (the control: the remembered entry keeps x; see the comment in owner)
 * Output: per round "round K: reads R objs O dummies D bad B" and the first bad object; the last line is
 * "srcacq ... ok" or "srcacq ... WRONG", then the entanglement counters.
 *)

val args = CommandLine.arguments ()
fun arg k d = if length args > k then valOf (Int.fromString (List.nth (args, k))) else d
val mode = if null args then "arr" else hd args
val rounds = arg 1 5
val iters = arg 2 2000
val g1 = arg 3 700
val g2 = arg 4 1000
val force = arg 5 1 <> 0
val w = arg 6 8
val useCas = arg 7 0 <> 0
val down = arg 8 0 <> 0

fun now () = Time.toMilliseconds (Time.now ())
val TIMEOUT = 20000
(* wait until f () holds, at most TIMEOUT ms *)
fun waitFor f =
  let val t0 = now ()
      fun loop (i: int) =
        if f () then true
        else if Int.rem (i, 4096) = 0 andalso now () - t0 > Int.toLarge TIMEOUT then false
        else loop (i+1)
  in loop 1 end

val sink = ref 0
fun garbage g = if g <= 0 then () else sink := !sink + length (List.tabulate (g, fn k => k))

fun line s = print (s ^ "\n")

(* check (x) returns NONE if x is a well-formed payload (mk i for some i in [~1, iters)), else a description *)
fun run (mk : int -> 'a, check : 'a -> string option) =
  let
    fun round k =
      let
        val dummy = mk ~1
        val never = mk ~2              (* the CAS's expected value: never stored *)
        val init0 = ref dummy
        val c = ref init0
        val started = ref 0
        val done = ref 0
        fun owner () =
          let
            (* Spork promotes this par lazily, and the promotion only raises the thread's depth
             * (Scheduler.sml:737, thread.c:61-68): OWNER goes on allocating in its current chunk, which belongs to
             * T's heap (depth d), until that chunk is full. So with DOWN 0 (the default), r is allocated after the
             * wait and after G2 garbage cells (more than a block), in a chunk of OWNER's own heap (depth d+1), and
             * r := x is a same-heap store. With DOWN 1, r is allocated first, at depth d: r := x is then a
             * down-pointer (x pinned PIN_DOWN, a remembered entry from r), the control. *)
            val r0 = if down then SOME (ref dummy) else NONE
            val stolen = waitFor (fn () => !started = 1)
            val r = case r0 of SOME r => r | NONE => (garbage g2; ref dummy)
            val () = c := r
            fun loop i =
              if i >= iters then ()
              else
                let
                  (* G2 first: right after a collection the thread allocates in the last chunk of its heap, which
                   * is a chunk kept because it holds a pinned object (hierarchical-heap-collection.c:805, :843-855);
                   * an object allocated there is never freed while that pin lasts. G2 cells move the frontier on to
                   * a fresh chunk. *)
                  val () = garbage g2
                  val x = mk i
                in r := x; garbage g1; r := dummy;
                   if force then MLton.GC.collect () else ();
                   loop (i+1)
                end
          in
            (if stolen then loop 0 else line ("round " ^ Int.toString k ^ ": READER not stolen in time"));
            done := 1
          end
        fun reader () =
          let
            val () = started := 1
            val _ = waitFor (fn () => not (MLton.eq (!c, init0)) orelse !done = 1)
            val r = !c
            fun get () = if useCas then MLton.Parallel.compareAndSwap r (never, never) else !r
            fun loop (reads, objs, dums, bad, first) =
              if !done = 1 then (reads, objs, dums, bad, first)
              else
                let val x = get ()
                in
                  if MLton.eq (x, dummy) then loop (reads+1, objs, dums+1, bad, first)
                  else
                    case check x of
                      NONE => loop (reads+1, objs+1, dums, bad, first)
                    | SOME msg =>
                        loop (reads+1, objs+1, dums, bad+1, case first of NONE => SOME msg | s => s)
                end
          in loop (0, 0, 0, 0, NONE) end
        val ((), (reads, objs, dums, bad, first)) = ForkJoin.par (owner, reader)
      in
        line ("round " ^ Int.toString k ^ ": reads " ^ Int.toString reads ^ " objs " ^ Int.toString objs
              ^ " dummies " ^ Int.toString dums ^ " bad " ^ Int.toString bad
              ^ (case first of NONE => "" | SOME m => " first bad: " ^ m));
        bad
      end
    fun rounds_ k acc = if k > rounds then acc else rounds_ (k+1) (acc + round k)
    (* the left side waits for the right side to be taken, so that this par is promoted and the rounds run at
     * depth >= 1 (an object at depth 0 is never checked by the read barrier, assign.c:47) *)
    val outer = ref 0
    val (bad, ()) =
      ForkJoin.par (fn () => (if waitFor (fn () => !outer = 1) then () else line "outer par not stolen in time";
                              rounds_ 1 0),
                    fn () => outer := 1)
  in
    line ("srcacq " ^ mode ^ " rounds " ^ Int.toString rounds ^ " iters " ^ Int.toString iters
          ^ " g1 " ^ Int.toString g1 ^ " g2 " ^ Int.toString g2 ^ " force " ^ Bool.toString force
          ^ " w " ^ Int.toString w ^ " cas " ^ Bool.toString useCas ^ " down " ^ Bool.toString down ^ ": bad " ^ Int.toString bad
          ^ (if bad = 0 then " ok" else " WRONG"))
  end

fun inRange i = i = ~1 orelse (0 <= i andalso i < iters)

val arr =
  (fn i => Array.array (w, i),
   fn a =>
     let val n = Array.length a
     in if n <> w then SOME ("length " ^ Int.toString n)
        else
          let val x0 = Array.sub (a, 0)
          in if not (inRange x0) then SOME ("a[0] = " ^ Int.toString x0)
             else case Array.findi (fn (_, x) => x <> x0) a of
                    NONE => NONE
                  | SOME (j, x) => SOME ("a[" ^ Int.toString j ^ "] = " ^ Int.toString x ^ " <> a[0] = "
                                        ^ Int.toString x0)
          end
     end)

val lst =
  (fn i => List.tabulate (w, fn k => i + k),
   fn l =>
     case l of
       [] => SOME "empty"
     | x0 :: _ =>
         if not (inRange x0) then SOME ("hd = " ^ Int.toString x0)
         else
           (* walk at most w cells, so that a corrupted (cyclic) list still ends *)
           let fun walk (_, 0, []) = NONE
                 | walk (_, 0, _) = SOME "longer than w"
                 | walk (_, n, []) = SOME ("shorter by " ^ Int.toString n)
                 | walk (e, n, y :: ys) =
                     if y <> e then SOME ("cell " ^ Int.toString (w - n) ^ " = " ^ Int.toString y ^ ", expected "
                                          ^ Int.toString e)
                     else walk (e+1, n-1, ys)
           in walk (x0, w, l) end)

val () =
  case mode of
    "arr" => run arr
  | "list" => run lst
  | _ => (line ("unknown mode " ^ mode); OS.Process.exit OS.Process.failure)
val () = line ("entanglements " ^ IntInf.toString (MPL.GC.numberEntanglements ())
               ^ " local-gcs " ^ IntInf.toString (MPL.GC.numLocalGCs ())
               ^ " pinned-bytes " ^ IntInf.toString (MPL.GC.bytesPinnedEntangled ()))
