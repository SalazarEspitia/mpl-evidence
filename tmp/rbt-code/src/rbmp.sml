(* rb-fastpath-order: the writer/reader pair of the read barrier's fast path.
 *
 * Inside one child of an outer par (so the shared ref `r` lives in a heap at depth >= 1, not depth 0), a
 * writer task allocates a fresh list cell in its own (deeper) heap and stores it into `r`: a down-pointer,
 * so Assignable_writeBarrier pins the cell (PIN_DOWN) and marks `r` suspect (ES_add -> __sync_fetch_and_or on
 * r's header, assign.c:208-210) BEFORE the compiled code stores the field. A sibling reader task loops on `!r`
 * (the inlined fast path: load r's field, then r's header, test bit 30), which is an entangled read once it
 * sees the writer's cell.
 *
 * This file is for code inspection (-keep g, the generated C and the object's assembly). Running it is not
 * part of the investigation (see NOTE.md).
 *)

val n = case CommandLine.arguments () of
          [s] => (case Int.fromString s of SOME k => k | NONE => 1000)
        | _ => 1000

fun writer (r: int list ref) i =
  if i >= n then 0
  else (r := [i + 777777]; writer r (i + 1))

fun reader (r: int list ref) i acc =
  if i >= n then acc
  else (case !r of
          [] => reader r (i + 1) acc
        | x :: _ => reader r (i + 1) (acc + x + 424242))

fun inner () =
  let
    val r : int list ref = ref []
    val (a, b) = ForkJoin.par (fn () => writer r 0, fn () => reader r 0 0)
  in
    a + b + List.length (!r)
  end

val (x, y) = ForkJoin.par (inner, fn () => 0)
val () = print (Int.toString (x + y) ^ "\n")
