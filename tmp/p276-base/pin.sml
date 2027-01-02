(* pin.sml (2027-01-01): what one entangled read costs. One task makes the data and waits; the other, stolen, reads it,
 * so every read pins. Only the reader's loop is timed.
 *   single  N boxed objects in an array made before the fork: each read pins one object that reaches nothing
 *           (a datatype with two constructors, as the compiler stores plain pairs flat in the array: nothing to pin)
 *   mut     N refs: each read pins one mutable object (no walk)
 *   list    N / K lists of K cells: each read pins K objects (K small, as main's recursion overflows on long ones)
 *   again   the array of single objects read a second time: already pinned
 * Usage: pin [N (1000000)] [ROUNDS (5)] [K (100)]. Prints "MODE ns T1 T2 ... sum S entangled E", ns per object, one T a round; a round whose
 * second task wasn't stolen prints no T. Compile with -default-type int64. *)
fun arg k d = if length (CommandLine.arguments ()) <= k then d
              else valOf (Int.fromString (List.nth (CommandLine.arguments (), k)))
val n = arg 0 1000000
val rounds = arg 1 5
val k = arg 2 100
datatype obj = P of int * int | Q of int * int * int
fun first (P (x, _)) = x | first (Q (x, _, _)) = x
fun get fl i = MLton.Parallel.arrayCompareAndSwap (fl, i) (~1, ~1)
fun set fl i = ignore (MLton.Parallel.arrayCompareAndSwap (fl, i) (0, 1))
fun wait fl i = if get fl i <> 0 then () else wait fl i
fun waitSome fl i = (* false if nobody came within 2 s *)
  let val t0 = Time.now ()
      fun loop k = if get fl i <> 0 then true
                   else if k mod 4096 = 0 andalso Time.> (Time.- (Time.now (), t0), Time.fromSeconds 2) then false
                   else loop (k + 1)
  in loop 1 end
val res = List.map (fn m => (m, ref ([] : real list), ref 0, ref 0)) ["single", "mut", "list", "again"]
fun add m (t, s, e) = List.app (fn (m', ts, sum, ent) =>
  if m = m' then (ts := t :: !ts; sum := !sum + s; ent := !ent + e) else ()) res
fun ents () = IntInf.toInt (MPL.GC.numberEntanglements ())
fun time m f =
  let val e0 = ents () val t0 = Time.now () val s = f () val t1 = Time.now ()
  in add m (Time.toReal (Time.- (t1, t0)) * 1E9 / real n, s, ents () - e0) end
fun go (make : unit -> unit, read : unit -> unit) =
  let val fl = Array.array (3, 0)
      fun writer () = let val stolen = waitSome fl 0
                      in if stolen then make () else (); set fl 1; if stolen then wait fl 2 else () end
      fun reader () = (set fl 0; wait fl 1; read (); set fl 2)
  in ignore (ForkJoin.par (writer, reader)) end
fun upTo m f = let fun loop (i, s) = if i >= m then s else loop (i + 1, s + f i) in loop (0, 0) end
fun sumTo f = upTo n f
fun round r =
  let
    val a : obj array = Array.array (n, Q (0, 0, 0))
    val b : int ref array = Array.array (n, ref 0)
    val c : int list array = Array.array (n div k, [])
  in
    go (fn () => let fun loop i = if i >= n then () else (Array.update (a, i, if i mod 2 = 0 then P (i, r) else Q (i, r, 0)); loop (i + 1)) in loop 0 end,
        fn () => (time "single" (fn () => sumTo (fn i => first (Array.sub (a, i))));
                  time "again" (fn () => sumTo (fn i => first (Array.sub (a, i))))));
    go (fn () => let fun loop i = if i >= n then () else (Array.update (b, i, ref i); loop (i + 1)) in loop 0 end,
        fn () => time "mut" (fn () => sumTo (fn i => ! (Array.sub (b, i)))));
    go (fn () => let fun loop i = if i >= n div k then ()
                                  else (Array.update (c, i, List.tabulate (k, fn j => i + j)); loop (i + 1)) in loop 0 end,
        fn () => time "list" (fn () => upTo (n div k) (fn i => case Array.sub (c, i) of x :: _ => x | [] => ~1)))
  end
val () = List.app round (List.tabulate (rounds, fn r => r))
val () = List.app (fn (m, ts, s, e) =>
  print (m ^ " ns " ^ String.concatWith " " (List.map (Real.fmt (StringCvt.FIX (SOME 2))) (List.rev (!ts)))
         ^ " sum " ^ Int.toString (!s) ^ " entangled " ^ Int.toString (!e) ^ "\n")) res
val () = print ("entanglements " ^ IntInf.toString (MPL.GC.numberEntanglements ()) ^ "\n")
