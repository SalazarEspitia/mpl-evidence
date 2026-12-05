(* Fork PR #3: the bitwise IntInf operations whose GMP routine needs one limb
 * more than the largest operand (notb of a non-negative number, andb/orb of
 * two negative ones, xorb of operands with different signs). With operands
 * larger than a block, #3's first version built their results in a buffer of
 * exactly the reserved size, and GMP's realloc of it aborted. Some results
 * also carry into that extra limb (notb of n limbs of ones, andb of two
 * negatives with all-ones low limbs), which main's debug runtime catches in
 * setFrontier. Checks each result against an arithmetic identity, at several
 * sizes. *)
fun check (n: int) =
  let
    val p = IntInf.pow (2, 64 * n)
    val a = p - 1                     (* n limbs, all ones *)
    val b = p div 3 + 12345           (* n limbs *)
    val na = ~ (p - 12345)            (* negative, n limbs *)
    val nb = ~ (p div 5 + 999)
    val ok =
      IntInf.notb a = ~ a - 1
      andalso IntInf.notb b = ~ b - 1
      andalso IntInf.notb (IntInf.pow (2, 64 * n - 3)) = ~ (IntInf.pow (2, 64 * n - 3)) - 1
      andalso IntInf.orb (na, nb) + IntInf.andb (na, nb) = na + nb
      andalso IntInf.xorb (a, na) = IntInf.orb (a, na) - IntInf.andb (a, na)
      andalso IntInf.xorb (b, nb) = IntInf.orb (b, nb) - IntInf.andb (b, nb)
      andalso IntInf.andb (na, nb) < 0 andalso IntInf.orb (na, nb) < 0
      (* andb of ~(p - 1) and ~(p - 2) carries into limb n + 1 *)
      andalso IntInf.andb (~ a, ~ (p - 2)) + IntInf.orb (~ a, ~ (p - 2)) = ~ a + ~ (p - 2)
      andalso IntInf.andb (~ a, ~ (p - 2)) < ~ a
  in
    if ok then () else (print ("intinf-bitops: WRONG at " ^ Int.toString n ^ " limbs\n"); OS.Process.exit OS.Process.failure)
  end
val () = List.app check [1, 2, 100, 500, 2000, 2050, 3000, 20000]
val () = print "intinf-bitops: ok\n"
