(* wcspace: a space test for suspect entries whose chunks die while the entries wait (weak cells, fork PR 36,
 * against the base and option 2, which keeps chunks for their suspects).
 *
 * Each level is a producer and a consumer under one par (their LCA is the level's depth, at least 1). The
 * parent allocates a mailbox M of n slots. For `rounds` rounds without a join:
 *   - the producer allocates a fresh message (a mutable int array) for every slot and stores it into M: a
 *     down-pointer, so the message is pinned at the LCA;
 *   - the consumer reads every slot: a message from its running sibling is an entangled read of a mutable
 *     object, so the runtime pins it (PIN_ANY at the LCA), marks it suspect and adds an entry to the LCA's
 *     suspect list, where it waits until the level's join;
 *   - the producer's next round overwrites the slot: the old message is garbage, and the collections of the
 *     producer's heap (concurrent ones at its pars, local ones below) can free its chunk while its entry waits.
 * Both sides allocate and run small pars between rounds (churn), so collections happen inside the round loop.
 * With levels > 1 the consumer side also runs the next level, concurrently: entries wait at every depth.
 * An epoch is one such tree; `epochs` epochs run one after another (each join clears its lists): over epochs
 * the memory must plateau.
 *
 * Arguments: shape epochs rounds n levels churn
 *   shape   small  messages of 4 words (many per chunk: weak cells' entries cost most against the base)
 *           big    messages of 2500 words (20 KB, one per chunk: option 2 keeps a whole chunk per entry)
 *   epochs  (4)    rounds (50)    n slots per level (2000)    levels (1)    churn: list cells per round (20000)
 * Output: "wcspace SHAPE epochs E rounds R n N levels L reads X bad B"; X counts reads of a producer's message
 * (timing-dependent), B must be 0. *)

val args = CommandLine.arguments ()
fun argi (i, d) = if i < List.length args then valOf (Int.fromString (List.nth (args, i))) else d
val shape = if null args then "small" else hd args
val epochs = argi (1, 4)
val rounds = argi (2, 50)
val n = argi (3, 2000)
val levels = argi (4, 1)
val churnN = argi (5, 20000)
val m = if shape = "big" then 2500 else 4

(* a message for slot i in round r: a[0] = i, a[1] = r, a[j] = 7 i + r + j *)
fun mkMsg (i, r) = Array.tabulate (m, fn 0 => i | 1 => r | j => 7 * i + r + j)
fun msgOk (i, a) =
  let val r = Array.sub (a, 1)
  in Array.length a = m andalso Array.sub (a, 0) = i
     andalso Array.sub (a, 2) = 7 * i + r + 2 andalso Array.sub (a, m - 1) = 7 * i + r + m - 1
  end

fun churn (0, acc) = acc
  | churn (k, acc) = churn (k - 1, acc + List.length [k, k + 1, k + 2])

(* allocation in a small par tree: the pars give heartbeats places to spawn (and CCs to start), the leaves
 * allocate garbage (local collections below the level) *)
fun parChurn (d, k) =
  if d = 0 then churn (k, 0)
  else
    let val (a, b) = ForkJoin.par (fn () => parChurn (d - 1, k div 2), fn () => parChurn (d - 1, k div 2))
    in a + b end

fun producer mb =
  let
    fun round r =
      if r >= rounds then ()
      else
        let
          fun put i = if i >= n then () else (Array.update (mb, i, mkMsg (i, r)); put (i + 1))
        in
          put 0; ignore (parChurn (3, churnN)); round (r + 1)
        end
  in round 0 end

(* returns (fresh reads, bad) *)
fun consumer mb =
  let
    fun round (r, fresh, bad) =
      if r >= rounds then (fresh, bad)
      else
        let
          fun get (i, f, b) =
            if i >= n then (f, b)
            else
              let val a = Array.sub (mb, i)
              in get (i + 1, if Array.sub (a, 1) >= 0 then f + 1 else f, if msgOk (i, a) then b else b + 1) end
          val (f, b) = get (0, 0, 0)
        in
          ignore (parChurn (3, churnN)); round (r + 1, fresh + f, bad + b)
        end
  in round (0, 0, 0) end

fun level u =
  let
    val mb = Array.tabulate (n, fn i => mkMsg (i, ~1))
    fun consumerSide () =
      if u >= levels then consumer mb
      else
        let val ((f1, b1), (f2, b2)) = ForkJoin.par (fn () => consumer mb, fn () => level (u + 1))
        in (f1 + f2, b1 + b2) end
    val ((), (f, b)) = ForkJoin.par (fn () => producer mb, consumerSide)
    (* every message must still be intact after the join *)
    val b' = Array.foldli (fn (i, a, acc) => if msgOk (i, a) then acc else acc + 1) 0 mb
  in (f, b + b') end

fun epoch () = level 1

(* time without allocation, so the heartbeat can promote the par below *)
fun spin (0, w: Word.word) = w
  | spin (k, w) = spin (k - 1, w * 0w1103515245 + 0w12345)

fun loop (e, fresh, bad) =
  if e >= epochs then (fresh, bad)
  else let val (f, b) = epoch () in loop (e + 1, fresh + f, bad + b) end
(* All epochs run in the left branch of one par, at depth 1 once the heartbeat has promoted it (spin gives it
 * the time), so each level's LCA is at depth 1 or below: at depth 0 the runtime does not mark entangled reads, and
 * what the epochs' joins merge into depth 0 is never collected (MPLLang/mpl#115), which would hide a plateau. *)
val ((fresh, bad), _) =
  ForkJoin.par (fn () => (ignore (spin (20000000, 0w1)); loop (0, 0, 0)), fn () => (0, 0))
val () = print ("wcspace " ^ shape ^ " epochs " ^ Int.toString epochs ^ " rounds " ^ Int.toString rounds
                ^ " n " ^ Int.toString n ^ " levels " ^ Int.toString levels ^ " reads " ^ Int.toString fresh
                ^ " bad " ^ Int.toString bad ^ "\n")
val () = TextIO.output (TextIO.stdErr,
  "stats entanglements " ^ IntInf.toString (MPL.GC.numberEntanglements ())
  ^ " CCs " ^ IntInf.toString (MPL.GC.numCCs ())
  ^ " LGCs " ^ IntInf.toString (MPL.GC.numLocalGCs ()) ^ "\n")
