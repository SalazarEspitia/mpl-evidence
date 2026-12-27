(* tests/ent-holes/common/common.sml (2026-12-04): copied from tests/walk-suspects/common/common.sml (2026-12-03), unchanged otherwise. *)
structure Common =
struct
  val args = CommandLine.arguments ()
  fun arg k d = if length args > k then valOf (Int.fromString (List.nth (args, k))) else d

  fun now () = Time.toMilliseconds (Time.now ())
  val TIMEOUT = 5000

  fun line s = (print (s ^ "\n"); TextIO.flushOut TextIO.stdOut)
  val sink = ref 0
  fun garbage k = if k <= 0 then () else sink := !sink + length (List.tabulate (k, fn i => i))

  (* Flags: one int array per round, set and read with compareAndSwap (a full barrier, so that the plain writes
   * before a set are seen after the read that sees it, on arm64 too). Index 0 is "abort". *)
  fun newFlags n = Array.array (n, 0)
  fun getf fl i = MLton.Parallel.arrayCompareAndSwap (fl, i) (~424242, ~424242)
  fun setf fl i = ignore (MLton.Parallel.arrayCompareAndSwap (fl, i) (0, 1))
  (* wait until flag i is set; false on timeout or abort (then sets abort) *)
  fun waitf fl i =
    let val t0 = now ()
        fun loop (k: int) =
          if getf fl i <> 0 then true
          else if getf fl 0 <> 0 then false
          else if Int.rem (k, 4096) = 0 andalso now () - t0 > Int.toLarge TIMEOUT then (setf fl 0; false)
          else loop (k+1)
    in loop 1 end

  fun ent () = MPL.GC.numberEntanglements ()

  (* Probe.examine's packed result *)
  fun decode (e: Int64.int) =
    if e < 0 then "n/a"
    else
      let val w = Word64.fromLargeInt (Int64.toLarge e)
          fun bits sh m = Word64.toInt (Word64.andb (Word64.>> (w, Word.fromInt sh), Word64.fromInt m))
      in if bits 0 1 = 1 then "INVALID-HEADER(thrDepth=" ^ Int.toString (bits 24 255) ^ ")"
         else "pt=" ^ Int.toString (bits 1 3) ^ " susp=" ^ Int.toString (bits 3 1)
              ^ " ordered=" ^ Int.toString (bits 4 1) ^ " ud=" ^ Int.toString (bits 8 255)
              ^ " depth=" ^ Int.toString (bits 16 255) ^ " thrDepth=" ^ Int.toString (bits 24 255)
      end
  fun invalid (e: Int64.int) = e >= 0 andalso Int64.rem (e, 2) = 1
end
