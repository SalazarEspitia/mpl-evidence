# NOTE: `tests/cc-join-publish` (2026-12-13): the join's CC_DONE into a parent with a skipped registration

**What.** A test of the path behind fork PR 70's last commit (ade6213b3, the join's release store of `CC_DONE`),
from the second outside review of 2026-12-13. `ccjoin.sml` with the runtime probe `probe-cc-join`
(f9329f760, on d02d6f952) forces the path every time; `run.sh` runs it per build and mode.
Written, not built or run (runs on the Mac are on hold; for Linux CI). Weak-memory part: GenMC models
`notes/investigations/memory-model/genmc-cc-state/rootlist-join*.{h,c}` (that folder's NOTE.md).

## The path (lines at ade6213b3; d02d6f952 is the same, one line earlier after `hierarchical-heap.c:470`)

1. At a heartbeat spawn at depth d <= maxCCDepth, `trySpawnGC` (`Scheduler.sml:553-584`) calls
   `HM_HH_registerCont` on the leaf P: `CC_initStack(P)` (`hierarchical-heap.c:1192`) mallocs and sets up a
   `CC_stack` (`concurrent-stack.c:14-30`) and stores the pointer in `P->rootList`; then the policy check
   (`:1206`) usually skips (a heap under `min-cc-size`), so P stays `CC_UNREG` with an open list. (A leaf made by a
   registration that did not skip also gets one: `:1257`.) This is the common case at every spawn.
2. A CC registered at depth d+1 in the child subtree is still running at the join. `HM_HH_promoteChunks`
   (`:364`): `mergeCompletedCCs(hh)` (`:397`) leaves it in `hh->subHeapForCC`, so the outstanding-CC branch
   (`:414-504`) links P into hh's completed chain and stores `CC_DONE` into P (`:472`). P's chunks keep P as
   level head until the merge.
3. Any later write barrier whose destination and old value are both in P (`assign.c:150-153`: same depth,
   `ccstate != CC_UNREG`, old value unmarked) calls `HM_HH_addRootForCollector` -> `CC_addToStack`
   (`concurrent-collection.c:91-99`), which pushes onto P's list. Who: the joined task itself (any overwrite of
   a pointer into P in a P object, right after the join: no other processor needed); a child stolen after the
   join (ordered after the store by the deque: `abp-deque.c:24` release, `:131` acquire); an entangled task from
   an older fork (no edge from the joiner: the only reader the release/acquire pair is for). At the moment of
   the store, only the last kind can be running.
4. No CC reads P's list: P never becomes `CC_REG`, so `claimHeap`'s CAS (`concurrent-collection.c:507`) never
   takes it. When hh's CCs have all finished, `mergeCompletedCCs` frees it (`CC_freeStack`, `:847`, then
   `linkInto`, `:848`). Not leaked; the pushes are wasted work and space until then. The other frees (`:235`
   zip, `:328` merge, `:403` promote) are of CC_UNREG heaps in the main chain, not P.
5. Under SC the same-task and stolen-child pushes are safe (the stolen child's free race is issue 281's, closed
   by fork PR 44 for children). An entangled writer's push can race with step 4's free: it passes the NULL test,
   the owner frees the list (no lock: `concurrent-stack.c:150-156`), the push uses it
   (`notes/investigations/barrier-cc-stack-uaf.md` §6, upstream PR 292's note). Neither order fixes that.

**Weak memory.** The barrier that reads `CC_DONE` without the init visible sees either `rootList == NULL` (it
returns: harmless here) or the pointer with the `CC_stack`'s fields unset: `allClosed`, `stacks` (garbage or
NULL: `pthread_mutex_lock` on a wild address, as in issue 281's crash) or uninitialized mutexes and chunk-list
heads (heap corruption). ade6213b3's release with 04e9e7aa4's acquire rules it out. At 04e9e7aa4 the joiner
already ran a seq_cst fence before the relaxed store on both join paths (`thread.c:304` before
`HM_HH_merge`/`promoteChunks`; `popDiscard`'s `ABP_deque_try_pop_bot`, `abp-deque.c:59`, before
`GC_HH_joinIntoParentBeforeFastClone`), which by C11's fence rule synchronizes with the barrier's acquire, so
ade6213b3 makes the edge local rather than closing a hole seen in practice. The acquire (04e9e7aa4) holds without
fork PR 44: PR 44 is about the list's lifetime (frees), not its publication, and stolen children are already
ordered by the deque.

## The probe (`probe-cc-join`, f9329f760 on d02d6f952; merges cleanly onto 04e9e7aa4 and ade6213b3)

Off unless `MPL_CCJ_DEPTH` is set. With D >= 1: every registration skips after `CC_initStack` (as the policy
does), except the first at depth D+1, which registers; that CC holds its `CC_DONE` until a push onto a join
parent's list (`MPL_CCJ_WANT=other`: from a processor other than the joiner's) or `MPL_CCJ_HOLD_MS` (3000)
pass. `MPL_CCJ_UAF=1`: the first other-processor push waits after its NULL test until `mergeCompletedCCs` has
freed the list. D = 0 only counts (for natural programs, e.g. ccscope). At exit, stderr:
`ccj-probe: depth D want W uaf U skipped S forced F joins J pushes P other O freed R timeouts T uafwaits W`
(pushes: onto a `CC_DONE` list never closed, i.e. one no CC reads).

## Builds (`repro/build-variant.sh`; on this Mac through heavy-run, when runs resume)

```
repro/build-variant.sh probe-ccj-d02 probe-cc-join                # d02d6f952 + probe
repro/build-variant.sh probe-ccj-acq 04e9e7aa4 probe-cc-join      # + barrier acquire
repro/build-variant.sh probe-ccj-rel ade6213b3 probe-cc-join      # + join release (PR 70 head)
```

## Run

`BUILDS="d02=$V/probe-ccj-d02/build/bin/mpl acq=$V/probe-ccj-acq/build/bin/mpl rel=$V/probe-ccj-rel/build/bin/mpl" DEBUG=1 ./run.sh`
(`V=~/Claude/mpl-gc/variants`). Settings in `run.sh`'s header (RUNS 5, PROCS 4, N 1000, D 6, K 20000). Modes:
`off` (probe off), `same` (`ccjoin same`, D=1), `other` (`ccjoin other`, D=2, `min-collection-depth 3` so
local collections leave A's depth-2 heap alone), `uaf`. Output `out/runs.tsv`, `out/runs/`.

## Expected (the same on all three builds and their `-dbg` builds: SC can't tell the orders apart)

| mode | outcome | probe |
|---|---|---|
| off | right (`wrong 0`, `end`) | no line |
| otheroff | right (`ccjoin other`, probe off: the control for other and uaf) | no line |
| same | right | forced 1, joins 1, pushes >= 1, other 0, freed 1, timeouts 0 (verdict `hit`) |
| other | right | forced 1, joins 1, other >= 1, freed 1, timeouts 0 (`hit`); `not exercised` if B was not stolen |
| uaf | SIGSEGV after `uaf push resumes, list freed 1` (`crash-after-free`): `CC_stack_push` on the NULL `rootList` | none (crash) |

No assertion expected in `-dbg`. A `miss` (joins 0, or a hold timeout) means the heartbeats did not promote the
pars in time: not a failure of the builds; raise K. The ordering fix is checked by the GenMC models only: in
`same`/`other` the init precedes the store by the whole child computation and fences (the probe's own seq_cst
counters add more), so no hardware run can show the reordering; an aarch64 stress would only be meaningful for
the registration path (04e9e7aa4, a reader racing `HM_HH_registerCont` itself), and even there it is a rare
MP+ctrl shape.

## Doubts

- `ccjoin other` relies on the outer par being promoted while A waits for B (5 s) and on B being stolen; the
  promotion of a depth-3 par inside A's work is heartbeat-timed (not forced).
- The probe's `atexit` report assumes MPL exits through `exit()`.
- In the outstanding-CC branch the CC chain keeps its depth (no `setCCChainDepth`, `:414-504`) while hh's
  drops: a barrier in hh over an old value in that chain then fails the depth test. Not studied.

## First CI run (2026-12-13, mpl-evidence `tmp-review3`, x86-64 49214850573, aarch64 49214853157; builds pccjd, pccj)

Same on both builds (as expected under SC): off 20 of 20 right per platform; same right and `hit` in every release
run (debug: aarch64 10 of 10, x86-64 HUNG at the 60 s limit, 10 of 10); uaf: SIGSEGV after the free in 20 of 20 per
platform (the entangled writer's push against `mergeCompletedCCs`'s free: the hazard is real). **other: unexpected**
crashes on both builds: release SIGSEGV with no output (x86-64 6 of 10, aarch64 9 of 10), debug every run but one
`HM_updateChunkFrontierInList: Assertion HM_getChunkStart(chunk) <= newFrontier` (`chunk.c:601`), all `miss`. Off
ran the `same` program, so the `other` program had no control; added mode `otheroff` (the `other` program, probe
off) and a debug time limit (TLIM_DBG, 3 x TLIM) for a second run.
