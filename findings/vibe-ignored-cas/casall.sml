(* casall: a compare-and-swap whose result is unused, on a ref and on an array element, at every kind of type; one that
 * succeeds and one that fails; with other values live across it; and object pointers across collections and tasks.
 * Prints a line for each check that fails, then "casall ok" or "casall WRONG". *)
val refCas = _prim "Ref_cas": 'a ref * 'a * 'a -> 'a;
val bad = ref 0
fun check (name, b) = if b then () else (bad := !bad + 1; print ("wrong: " ^ name ^ "\n"))
val n = case CommandLine.arguments () of s :: _ => valOf (Int.fromString s) | _ => 5000

(* x, y differ; z is a third value. Objects compare by address, so the value read back is the expected one *)
fun one (name, eq, x, y, z) =
  let
    val p = {a = ref x, b = ref x, c = ref x}
    val t = Array.array (3, x)
    val () = ignore (refCas (#b p, !(#b p), y))
    val () = check (name, eq (!(#a p), x) andalso eq (!(#b p), y) andalso eq (!(#c p), x))
    val () = ignore (refCas (#b p, z, x))        (* fails: the ref holds y *)
    val () = check (name ^ " kept", eq (!(#b p), y))
    val () = ignore (MLton.Parallel.arrayCompareAndSwap (t, 1) (Array.sub (t, 1), y))
    val () = check (name ^ " array", eq (Array.sub (t, 0), x) andalso eq (Array.sub (t, 1), y) andalso eq (Array.sub (t, 2), x))
    val () = ignore (MLton.Parallel.arrayCompareAndSwap (t, 1) (z, x))
    val () = check (name ^ " array kept", eq (Array.sub (t, 1), y))
    (* the same with the result used, right after *)
    val old = refCas (#b p, !(#b p), x)
    val () = check (name ^ " used", eq (old, y) andalso eq (!(#b p), x))
  in () end
fun e (name, x, y, z) = one (name, op =, x, y, z)
fun types i =
  ( e ("word8", Word8.fromInt (i mod 100), 0wxAB, 0wxEE)
  ; e ("word16", Word16.fromInt (i mod 1000), 0wxABCD, 0wxEEEE)
  ; e ("word32", Word32.fromInt i, 0wxABCDEF01, 0wxEEEEEEEE)
  ; e ("word64", Word64.fromInt i, 0wx0123456789ABCDEF, 0wxEEEEEEEEEEEEEEEE)
  ; e ("int64", Int64.fromInt i, ~5, ~6)
  ; e ("int", i, ~7, ~8)
  ; e ("char", #"a", #"b", #"c")
  ; e ("string", "x", Int.toString i, "z")
  ; e ("list", [i], [i, i + 1], [i, i + 2])
  ; e ("option", NONE, SOME i, SOME (i + 1))
  ; e ("tuple", (i, "a", true), (i + 1, "b", false), (i + 2, "c", true))
  ; one ("real64", Real.==, Real.fromInt i, 1.5, 0.25)
  ; one ("real32", Real32.==, Real32.fromInt i, 2.5, 0.25)
  ; one ("array", fn (a, b) => Array.sub (a, 0) = Array.sub (b, 0), Array.array (1, i), Array.array (2, ~1), Array.array (1, ~2))
  )
(* many values live across the unused compare-and-swap *)
fun live (r, a, b, c, d, f, g, h) =
  let
    val x = a * b + c val y = d * f - g val z = h * a + d val w = b * g - h val v = c * d + f val u = f * h + a
    val () = ignore (refCas (r, a, x))
    val s = !r
    val () = ignore (refCas (r, x, u))
  in (s, !r, x + 2 * y + 3 * z + 4 * w + 5 * v + 6 * u + a + b + c + d + f + g + h) end
fun lives i =
  let
    val (a, b, c, d, f, g, h) = (i, i + 1, i + 2, i + 3, i + 4, i + 5, i + 6)
    val (s, t, k) = live (ref a, a, b, c, d, f, g, h)
    val x = a * b + c val y = d * f - g val z = h * a + d val w = b * g - h val v = c * d + f val u = f * h + a
  in check ("live", s = x andalso t = u andalso k = x + 2*y + 3*z + 4*w + 5*v + 6*u + a + b + c + d + f + g + h) end
val () = ForkJoin.parfor 100 (0, n) (fn i => (types i; lives i))

(* a counter whose winners don't look at the result: each task adds 1 by an unused compare-and-swap under its own turn *)
val turn = ref 0
fun take (me, 0) = ()
  | take (me, k) = if !turn mod 2 = me then (let val t = !turn in ignore (refCas (turn, t, t + 1)) end; take (me, k - 1)) else take (me, k)
(* skipped where it would spin for ever: a swap was already lost, or there is one processor *)
val () = if !bad > 0 orelse MLton.Parallel.numberOfProcessors < 2 then () else
           (ignore (ForkJoin.par (fn () => take (0, 20000), fn () => take (1, 20000)));
            check ("turns", !turn = 40000))

(* a task stores a fresh list into its parent's ref, then collects *)
fun down k =
  let
    val r = ref [0]
    fun garbage 0 = 0 | garbage j = length (List.tabulate (100, fn x => x + j)) + garbage (j - 1)
    val _ = ForkJoin.par (fn () => (ignore (refCas (r, !r, List.tabulate (50, fn x => x + k))); garbage 300), fn () => garbage 300)
  in check ("down", !r = List.tabulate (50, fn x => x + k)) end
val () = ForkJoin.parfor 1 (0, 200) down
val () = print (if !bad = 0 then "casall ok\n" else "casall WRONG\n")
