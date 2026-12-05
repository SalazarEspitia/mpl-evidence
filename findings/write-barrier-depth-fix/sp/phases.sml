(* The allocation and write order of wb217. Each right branch must run before
 * the left continues, so the test does not depend on a timed spin. *)
structure WB270 =
struct
  val par = ForkJoin.par
  val big = 200000

  fun await r = while not (!r) do ignore (Time.now ())

  fun stolenPar (f, g) =
    let
      val started = ref false
    in
      par (fn () => (await started; f ()),
           fn () => (started := true; g ()))
    end

  fun phases12 doWrite =
    let
      val cell : int array array option ref = ref NONE
      val wrote = ref false
      val ((x, ()), ()) =
        stolenPar (fn () => stolenPar (fn () => Array.array (big, 0),
                                     fn () => ()),
                   fn () => ())
      fun taskT () =
        let
          val d = Array.array (big, Array.array (1, 0))
          val () = cell := SOME d
        in
          await wrote
        end
      fun taskW () =
        let
          fun get () =
            case !cell of
              SOME d => d
            | NONE => get ()
          val d = get ()
          val () = if doWrite then Array.update (d, 0, x) else ()
        in
          wrote := true
        end
      val _ = stolenPar (fn () => stolenPar (taskT, fn () => ()), taskW)
    in
      x
    end
end
