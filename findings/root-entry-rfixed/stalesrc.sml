(* stalesrc.sml (review of fix-root-entry-rfixed, 2026-12-04): can the debug assertion right after the root's
 * entry (decheck.c:434 on the branch, :429 on main ad125186b),
 *     assert (HM_HH_getDepth(HM_getLevelHead(chunk)) != 1);
 * fire on the branch in a case where main doesn't reach it?  Adapted from tests/fork50-root-src/rootsrc.sml.
 *
 * Main reaches it only on a pin-type change (tests/fork50-root-src: a fresh, unpinned source in the root
 * heap).  Here the source X is already PIN_ANY when the entangled write manages it, so on main pinChange is
 * false and the assertion is not reached; with RFixed the entry is added and the assertion runs.
 *
 *   phase 1: root --par--> P1 (path L, depth 2), P1 allocates cell1 and forks:
 *              A (path L.L, depth 3) allocates X, cell1 := X (a down pointer: X PIN_DOWN at 2)
 *              B (path L.R, depth 3, stolen) reads !cell1: entangled read, X managed at lca(A, B) = 2,
 *                X PIN_ANY at 2 (pin-type change: an entry in X's heap, depth 3: no assertion)
 *            joins: X ends in the root heap (depth 1), still PIN_ANY at 2 (stale: 2 >= 1)
 *   phase 2: root --par--> W (path L, depth 2) and T (path R, depth 2, stolen)
 *              T allocates D (an int array array) and publishes it in cell2
 *              W reads D and does D[0] := X: the write barrier's entangled branch (assign.c:213-217) manages
 *                X with reader label(D) = T: lcaHeapDepth(T, A) = 1 < 2, so X is managed (decheck.c:408),
 *                lowered 2 -> 1, PIN_ANY -> PIN_ANY (pinChange false).
 *                main: no entry, no assertion.  RFixed: entry in X's heap (depth 1), assertion fires.
 *
 * Arguments: write | nowrite (the control: W reads D and does not write).
 *)
val par = ForkJoin.par

fun now () = Time.toMilliseconds (Time.now ())
fun spin ms =
  let val t0 = now ()
      fun loop (i: int) = if now () - t0 >= Int.toLarge ms then i else loop (i+1)
  in ignore (loop 0) end

val doWrite = case CommandLine.arguments () of ["nowrite"] => false | _ => true
val n = 1000
val dummy = Array.array (1, ~1)

fun waitRef (r: int ref) t0 =
  if !r = 1 then true
  else if now () - t0 > 10000 then false
  else waitRef r t0

(* phase 1: returns X, pinned PIN_ANY at 2 by B's entangled read *)
fun phase1 () =
  let
    val () = spin 40
    val cell1 : int array ref = ref dummy
    val readDone = ref 0
    fun taskA () =
      let
        val () = spin 40
        val x = Array.array (n, 7)
        val () = cell1 := x
      in
        if waitRef readDone (now ()) then print "A: B read X\n" else print "A: timeout (B not stolen?)\n"
      end
    fun taskB () =
      let
        fun wait t0 =
          let val y = !cell1
          in if not (MLton.eq (y, dummy)) then SOME y
             else if now () - t0 > 10000 then NONE else wait t0
          end
      in
        case wait (now ()) of
          NONE => print "B: timeout (not concurrent with A)\n"
        | SOME y => (print ("B: read X, length " ^ Int.toString (Array.length y) ^ "\n"); readDone := 1)
      end
    val ((), ()) = par (taskA, taskB)
  in
    !cell1
  end

val (x, ()) = par (phase1, fn () => ())
val () = print "phase 1 done\n"

fun phase2 () =
  let
    val cell2 : int array array ref = ref (Array.array (1, dummy))
    val pub = ref 0
    val wDone = ref 0
    fun taskW () =
      let
        val () = spin 40
      in
        if not (waitRef pub (now ())) then print "W: timeout (not concurrent with T)\n"
        else
          let val d = !cell2
          in ( if doWrite then (Array.update (d, 0, x); print "W: wrote X into D\n")
               else print ("W: read D, length " ^ Int.toString (Array.length d) ^ "\n")
             ; wDone := 1 )
          end
      end
    fun taskT () =
      let
        val d = Array.array (n, dummy)
        val () = cell2 := d
        val () = pub := 1
      in
        if waitRef wDone (now ()) then print "T: W done\n" else print "T: timeout (W not stolen?)\n"
      end
    val ((), ()) = par (taskW, taskT)
  in
    ()
  end

val () = phase2 ()
val () = print "phase 2 done\n"
val _ = if Array.sub (x, 0) = 7 andalso Array.sub (x, n - 1) = 7 then () else print "WRONG: X changed\n"
val _ = print "end\n"
