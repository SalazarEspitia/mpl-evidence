# NOTE: `tests/lh-race`

Tags: [V] read in the code at the cited lines (bb9f43dbe unless noted); [I] inferred, not run. Nothing here has been
built or run yet (runs on the Mac were on hold; the owner runs it on Linux).

- **What:** is the race that fork PR 71's last commit (a0504130c, "Path compression: CAS the chunk's levelHead from
  the value it started from") closes reachable in MaPLe, and a deterministic regression test for it. The claim
  checked: the second outside review of 2026-12-13 (README section 3 and `head.c` in
  `~/projects/MPL-Contributions/mpl-review-checks/pr-review-2026-12-13`).
- **Commits:** `bb9f43dbe` (PR 71 without its last commit: plain store), `a0504130c` (PR 71's head: CAS). Probe
  branch `probe-lh-race` = one commit `fe9104409` on bb9f43dbe ("PROBE (test only): ..."), worktree
  `~/Claude/mpl-gc/wt-probe-lh-race`, local, not pushed. It merges cleanly onto a0504130c (`git merge-tree
  --write-tree a0504130c probe-lh-race`: tree f13242174, the probe's hooks around the CAS).
- **Builds (to make):** `repro/build-variant.sh lhrace-plain-fe9104409 probe-lh-race` and
  `repro/build-variant.sh lhrace-cas-fe9104409 a0504130c probe-lh-race` (the second merges the probe onto PR 71's
  head). On CI: the same two recipes.
- **Superseded?** No.

## 1. Verdict: reachable under sequential consistency [V for each step; the whole is an argument, not yet run]

It needs entanglement: a chunk C of heap H can be path-compressed by a thread A that is not H's owner only if A
holds a pointer into C and C's heap is not A's ancestor. An ancestor can't be it: a heap is linked into its parent
only at a join, after every task below it (A included) has finished. A's own chunks are only compressed by A
(`hierarchical-heap.c:1313`, `garbage-collection.c:34`). The call that reaches a foreign chunk is the LGC's
`forwardHHObjptr`, which compresses every pointer it meets before its scope check
(`hierarchical-heap-collection.c:1755`, scope test `:1766`), for the stack (`:474`), deque, remembered sets.

The interleaving (B owns heaps H3 > H4 > H5 at depths 3-5, A is a stolen sibling at depth 3, r a ref at depth 2):

1. B, at depth 5, allocates o (a large array: its own chunk C, `levelHead` = H5's node) and stores it into r: a
   down-pointer, o pinned PIN_DOWN at unpin depth 2, entry {o, from r} in H5's remembered set (`assign.c:190`,
   `:201`).
2. B's join at depth 5: `HM_HH_promoteChunks` links H5 into H4 (`thread.c:265`, `hierarchical-heap.c:409`, `:413`
   carries the entry). C still names H5's node, which now points to H4's (a root).
3. A reads r (entangled: o becomes PIN_ANY, unpin depth 2, `decheck.c:428`) and runs an LGC with o on its stack.
   `forwardHHObjptr` -> `HM_getLevelHeadPathCompress(C)`: start = H5's node (`chunk.c:530`), the walk ends at
   cursor = H4's node. **A stops here**, before the store at `chunk.c:556`.
4. B's join at depth 4 links H4 into H3 (`hierarchical-heap.c:409`).
5. B's LGC at depth 3 (scope 3..3: the fork at 2 is stolen): the entry for o (`:421`, `tryUnpinOrKeepPinned`): o
   stays pinned (unpin depth 2 < 3), so `LGC_markAndScan` keeps C (`:1666`, `:1448-1461`): B's own compression
   (`:1448` -> `:1039`) and the normalization (`:1454-1456`) leave C on H3's node. Then
   `HM_HH_freeAllDependants(H3)` (`:749`) retires H4's and H5's nodes (`hierarchical-heap.c:1493`).
6. A resumes and stores H4's node into C (`chunk.c:556`). C survives B's collection and names a retired node.

What excludes it with a0504130c: A's CAS expects start (H5's node) and finds H3's: it fails, C keeps H3's node.

Consequences:
- **Debug runtime:** if the store lands before B's loop over the kept chunks, `assert(levelHead ==
  HM_HH_getUFNode(fromSpaceLevel))` fails (`hierarchical-heap-collection.c:798-799`). The commented-out stronger
  assertion at `:1685` says why it matters: "needed for safe freeing of hh dependants after LGC completes".
- **Stale node, not freed yet:** A is safe while it walks: it is inside its HH EBR critical section (every runtime
  entry announces, `enter_leave.c:25`; B retires after that, so nothing B retires is freed until A announces again,
  `ebr.c:113-133`). Until reclamation, H4's node still points up to H3's, so lookups give the right heap and depth.
- **Use after free:** B frees its limbo bag three epochs later (`ebr.c:119`, `:68`), freeing the node and its heap
  record (`hierarchical-heap-ebr.c:17-18`), while C still names it. Any later lookup of C's heap then reads freed
  memory: barriers and `make_entangled` (`HM_getLevelHead`), the next LGC's compression (`:1039`, `:1755`). After
  reuse of the node (`HM_HH_new` takes from the same allocator, LIFO) C appears to belong to an unrelated heap, with a
  wrong depth: e.g. B's next LGC can see o "in to-space", skip keeping C, and free it while r still points to o
  [I]. B's next LGC that keeps C before the free heals it (compression from the stale node reaches H3).
- **How likely in real programs:** the window is a few instructions in A between the walk and the store, and B's
  join plus LGC must fit in it: under SC that needs A descheduled there (preemption, page fault). Rare, but a plain
  interleaving, not a weak-memory effect.

Other `levelHead` writers, under SC:
- CC normalization (`concurrent-collection.c:869`): the target is a root for the whole CC, so a concurrent
  compression's cursor is the same node the CC writes. Undoing it changes nothing.
- LGC relocation of a single-object chunk (`hierarchical-heap-collection.c:1096`): the owner moves only unpinned
  objects, so a foreign compressor needs the issue-260-style window (a reader pinning an object the LGC is moving). In
  that window a plain store would put the from-space node back on a chunk now in to-space; within the same LGC,
  `isObjptrInToSpace` would then be wrong. Not tested here.

## 2. The probe (`fe9104409`, off unless `MPL_LH_RACE` is set)

- `chunk.c`: A's hook before the store, `probeLhBeforeStore`: the first compression whose cursor is a heap deeper
  than the compressing thread's depth (so not its own or an ancestor), with cursor != start, records the chunk,
  prints `lh-race: A ... parked`, and spins until released; after the store (or CAS), `lh-race: A done` and the
  state "stored". Waits are spins on a shared state (`sched_yield`), 20 s limit each.
- `hierarchical-heap.c` (`HM_HH_promoteChunks`, before `linkInto`): B waits at its first join of a leaf that has
  dependants until A is parked. This puts A's walk between B's two joins.
- `hierarchical-heap-collection.c` (after the dependants are retired, before the kept chunks are put back): if A is
  parked and this collection kept A's chunk, B prints whether A's cursor is in its HH EBR limbo bags (retired),
  releases A, waits for A's store, and prints `lh-race: RESULT OK` (levelHead unchanged) or `lh-race: RESULT STALE`.
  The debug assertion at `:799-800` (probe build) runs right after.
- `hierarchical-heap-ebr.c` (`freeUnionFind`): when EBR frees A's cursor node, `lh-race: FREED node ...; chunk ...
  levelHead ...: DANGLING|ok`.

## 3. The program and the runner

- `src/lhrace.sml` (+ `.mlb`): its header has the fork tree. `@mpl procs 2`: B = proc 0, A = proc 1. Every par's
  left side waits until `ForkJoin.maxForkDepthSoFar` shows its fork promoted; A is in Y throughout, so the inner
  right sides stay unstolen (fast joins). Large arrays (160 KB) at depths 3, 4, 5 create B's heaps H3, H4, H5 (a
  large allocation makes the heap at the current depth, `sequence-allocate.c:78-121`). Settings `max-cc-depth 0
  min-collection-size 1G`: no CC and no policy LGC, so only the two forced ones (`MLton.GC.collect`) touch C.
  Mode `race` (default); mode `uaf N`: after the race both sides make runtime entries (large allocations) so EBR
  frees the node, then B collects again and both check o.
- `run.sh` (bash): compiles with `MPL_PLAIN` and `MPL_CAS` (defaults: the two variants above), release and
  `-debug-runtime true`, runs the rows one at a time (under `repro/out/.lock` when it exists), 120 s limit, and
  prints one line per run with the expected verdict. `out/runs.tsv`, `out/runs/TAG.txt`.

```
cd ~/Claude/mpl-gc/tests/lh-race
./run.sh                                      # on the Mac: through heavy-run, see run.sh's header
MPL_PLAIN=/path/plain/bin/mpl MPL_CAS=/path/cas/bin/mpl ./run.sh     # elsewhere (CI)
```

## 4. Expected results [I]

| build | runtime | mode | expected |
|---|---|---|---|
| plain (bb9f43dbe + probe) | release | race | `RESULT STALE`, program ends, checks ok (C's node retired, not freed yet) |
| plain | debug | race | `RESULT STALE`, then the assertion at `hierarchical-heap-collection.c:799-800`, SIGABRT |
| cas (a0504130c + probe) | release / debug | race | `RESULT OK`, `end`, `check A: ok`, `check B: ok`, no timeouts |
| plain | release | uaf | `RESULT STALE`, `FREED ... DANGLING`, then likely a crash or a WRONG check in B's second collection (not deterministic) |
| cas | release / debug | uaf | `RESULT OK`, `FREED ... ok` (if the epochs advance in time), `end`, checks ok |

`run.sh` counts a plain row as expected when it shows STALE (and, in debug, the assertion in that file), a cas row
when it shows OK, `end`, both checks ok and no timeouts; it exits 1 if any row differs. `NOWINDOW` (no RESULT line)
means the window wasn't reached: the `lh-race: ... timed out` lines and the `== ...` progress say where.

## 5. Doubts

- Not run. The program's assumptions most likely to fail: the deque's local scope at the two forced collections
  (an LGC skips when the deque's bottom differs from the depth, `hierarchical-heap-collection.c:233`), and the
  promotions (each left side waits up to 10 s). Either shows as NOWINDOW, not as a wrong verdict.
- A's hook fires on the first foreign compression with cursor != start; in this program o is the only foreign
  pointer A holds.
- `FREED` needs three epoch advances seen by B during the uaf phase (A must keep entering the runtime, which its
  allocation loop does); if it doesn't come, the column shows `-`.
- No row yet in `notes/investigations/artifacts-260-261.md`.
- Made: 2026-12-13.
