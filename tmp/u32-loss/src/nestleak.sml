(* tests/nest-leak-main: ../depth0-opt1/nest.sml with the round count from the command line and without the final raise. *)
(* Nested calls from C before any scheduler (no fork-join), and a callback
 * that raises. C calls mlOuter; each outer callback allocates a list that
 * stays live in its frame, calls C again (callInner), which calls mlInner
 * 100 times; the inner callbacks allocate enough to collect the main heap
 * many times while the outer callback waits. The outer one then checks its
 * list and keeps every tenth one in a global. Between rounds the main thread
 * allocates too. At the end an inner callback raises, two levels down. *)
fun garbage n = length (List.tabulate (n, fn i => i))
fun addm (x, a) = (a + x) mod 1000003

val innerSum = ref 0
val raiseAt = ref ~1
val eIn = _export "mlInner" : (int -> unit) -> unit;
val () = eIn (fn i =>
  let
    val l = List.tabulate (20, fn j => i + j)
  in
    if i = !raiseAt then raise Fail "inner callback raised" else ();
    innerSum := !innerSum + List.foldl (op +) 0 l;
    ignore (garbage 200)
  end)
val callInner = _import "callInner" reentrant : int -> unit;

val outerOk = ref 0
val kept : int list list ref = ref []
val eOut = _export "mlOuter" : (int -> unit) -> unit;
val () = eOut (fn i =>
  let
    val mine = List.tabulate (50, fn j => i * 1000 + j)  (* live across the nested call *)
    val () = callInner 100                                (* C -> ML -> C -> ML *)
  in
    if List.foldl (op +) 0 mine = 50000 * i + 1225
      then outerOk := !outerOk + 1 else ();
    if i mod 10 = 0 then kept := mine :: !kept else ()
  end)
val callOuter = _import "callOuter" reentrant : int -> unit;

fun rounds 0 = ()
  | rounds k = (callOuter 100; ignore (garbage 100000); rounds (k - 1))
val () = rounds (valOf (Int.fromString (hd (CommandLine.arguments ()))))
val s = List.foldl (fn (l, a) => List.foldl addm a l) 0 (!kept)
val () = print (String.concatWith " "
  (map Int.toString [!outerOk, !innerSum, length (!kept), s]) ^ "\n")
val () = TextIO.flushOut TextIO.stdOut

