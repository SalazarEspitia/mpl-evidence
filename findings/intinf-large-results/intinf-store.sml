(* Fork PR #3 (IntInf results larger than a block), upstream #126: objects allocated right after an IntInf result larger than a block.
 * On main, the limit check for the product extends the thread into a
 * multi-block chunk that holds the result *and* the small objects allocated
 * after it, past the chunk's first block. Storing those objects into an array
 * makes the write barrier look up their chunk (HM_getChunkOf), which only
 * works in a chunk's first block. *)
fun fact n = let fun f (0, a) = a | f (k, a) = f (k - 1, a * IntInf.fromInt k) in f (n, 1) end
val a = fact 5000                          (* about 6.8 KB of limbs *)
val rounds = case CommandLine.arguments () of [s] => valOf (Int.fromString s) | _ => 200
val slots : int list array = Array.array (64, [])
fun round r =
  let
    val big = a * a * a                    (* about 20 KB: larger than a 16 KB block *)
    (* the list cells are boxed and allocated after big, in the same chunk *)
    val _ = List.tabulate (64, fn i => Array.update (slots, i, [r + i, IntInf.toInt (big mod 1000)]))
    val m = IntInf.toInt (big mod 1000)
  in
    Array.foldli (fn (i, l, acc) => acc andalso l = [r + i, m]) true slots
  end
fun loop r = r = rounds orelse (round r andalso loop (r + 1))
val () = print (if loop 0 then "intinf-store: ok\n" else "intinf-store: FAIL\n")
