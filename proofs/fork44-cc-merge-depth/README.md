# `proofs/fork44-cc-merge-depth/`: the merge of finished CCs against the write barrier's push (upstream PR 292)

**Upstream (MPLLang/mpl):** issue 281; upstream PR 292 (open, "Part of issue 281"). **Fork PR
(SalazarEspitia/mpl):** [PR 44](https://github.com/SalazarEspitia/mpl/pull/44), branch
`fix-maybe-request-cc-merge-depth` at 787f69564 (two commits on 300aaf276; it merges into ad125186b without
conflict). **The crash itself, in an MPL program:** [`findings/write-barrier-cc-rootlist/`](../../findings/write-barrier-cc-rootlist/).

On upstream `main`, `HM_HH_maybeRequestCC` merges a thread's finished concurrent collections (CCs) and frees their
root lists whatever the thread's depth, so right after a spawn it can free a list that the stolen right side's
write barrier is pushing into. Fork PR 44 merges only when the leaf heap is at the thread's current depth. This
folder checks, in three models, that **with the fix no root list that the thread's own descendants can reach is
freed while they run** (Rocq, for any number of heaps, depths and nested pars: `fix_safe`), that **`main` fails**
(a 10-step run in the bounded model, a 3-step run in Rocq, and under every GenMC memory model), and what the fix
**does not close: a writer that reached the heap through entanglement** still finds the list freed, in 8 steps.
The fix rests on three premises, each built into the models' steps and each shown necessary by a failing
variant: the join waits for the right side, the deque push and the depth change are one step (no `GC_collect`
between them), and the merge's acquire load of `ccstate` from upstream PR 288 (needed under RC11, ARMv8 and IMM;
GenMC's TSO run also fails without it, but through its happens-before check, where the hardware would not reorder
the accesses).

The written proof is in the author's private notes (not published); this README gives its model-to-code table and
its conclusions. Marks: **[V]** checked by a tool (the commands are under "How to run") or read in the code at the
line given; **[I]** inferred, not checked by a tool.

## What is modelled, and how

Code: upstream `main` ad125186b, which has upstream PR 288. Files under `runtime/gc/`: `hh.c` =
`hierarchical-heap.c`, `cc.c` = `concurrent-collection.c`, `cs.c` = `concurrent-stack.c`, `assign.c`, `thread.c`,
`abp-deque.c`; `Sched` = `basis-library/schedulers/spork/Scheduler.sml`.

| model step (`model.py`; `genmc/ccmerge.c`; `rocq/MergeDepth.v`) | code (ad125186b) |
|---|---|
| T `GC_collect`: merge the leaf's finished CCs if it has a CC chain; the fix: and the leaf is at T's depth (`s_free`) | `garbage-collection.c:157` -> `HM_HH_maybeRequestCC` `hh.c:978-981`; the fix's condition: 787f69564 `hh.c:985` |
| ... then possibly a chunk at T's depth (`extend`, `s_new`) | `HM_HH_extend` `hh.c:616-630` (the new level `:627-633`) |
| T `registerCont`: ensure the level; `CC_initStack(leaf)`; merge; policy; `ccstate = REG`; split: placeholder (DONE), new leaf with its list | `Sched:565-578` (`HM_HH_getRoot` `hh.c:1072-1092`); `hh.c:1187-1191`, `:1203`, `:1250`; `splitHeapForCC` `hh.c:730-765`; `:1254` |
| merge: DONE subheaps to the completed chain; when none is left in progress, free each completed heap's list and link it in | `mergeCompletedCCs` `hh.c:768-852`: `:790` (acquire, upstream PR 288), `:802-807`, `:828`, `CC_freeStack` `:844`, `linkInto` `:845` |
| `CC_freeStack`: free the bags' chunks, `stacks`, the list; `rootList = NULL` | `cc.c:107-113`, `cs.c:150-156` |
| T spawn: push the right side, depth + 1 (one step: H-order; `--gap` and `gap_unsafe` split it) | `Sched:636-637` (`ABP_deque_push_bot` `abp-deque.c:8-29`, `GC_HH_setDepth` `thread.c:61-68`); the same in `doSpawnFunc` `Sched:736-737` |
| T join: only when the right side was never taken (`popDiscard`) or has finished; promote; depth - 1 (`s_join`) | `Sched:772-860`; `thread.c:250-270`, `:274-345` (the spin on `child->currentProcNum` `:296-303`, `HM_HH_merge` `:336`, `HM_HH_promoteChunks` `:340`) |
| promote: nothing if the leaf is shallower; depth - 1 if no heap just above; else merge, and either link the leaf into its parent (freeing the leaf's list) or put the parent, DONE, into the completed chain | `HM_HH_promoteChunks` `hh.c:364-513`: `:370`, `:380-387`, `:397`, `:400-411` (`CC_freeStack` `:403`), `:413-480` (`ccstate = CC_DONE` `:470`) |
| CC: claim (REG -> COLLECTING), close the list, DONE | `cc.c:507`, `CC_closeStack` -> `CC_stack_try_close` `cs.c:181-235`, `cc.c:559` (seq_cst) |
| barrier b0->b1: level head of the old value's chunk, same depth as the destination's, `ccstate != UNREG`, unmarked | `assign.c:144-151` (plain read of `ccstate`) |
| b1->b2: read `rootList` (NULL: return) | `hh.c:1396-1401`, `CC_addToStack` `cc.c:91-99` |
| b2->b3: read `allClosed` (TRUE: return) | `CC_stack_push` `cs.c:82-85` |
| b3->b0: lock `stacks[p].mutex`, `isClosed`?, store, unlock | `CC_stack_data_push` `cs.c:51-80` |
| a child's reachable heaps: T's heaps when it was forked (H-dis); the entangled writer E: any heap | disentanglement; with entanglement, `Assignable_readBarrier` hands out pointers into other heaps |

The other `CC_freeStack` sites are not modelled as steps: their heap is UNREG (the barrier never reads its list,
`assign.c:149`) and belongs to the joined child: `HM_HH_zip` `hh.c:235` and `HM_HH_merge` `hh.c:328` [V, code].

**Three models:**

- **`rocq/MergeDepth.v`** (Rocq): one thread T, its open pars (each with its fork depth and the set of heaps its
  right side could reach when it was forked) and its heaps, each live or freed, with a depth. Four steps: a heap
  appears (`s_new`), T frees a heap's list (`s_free`: on `main` at any depth up to T's, with the fix only at T's
  depth), a spawn (`s_spawn`), a join (`s_join`). Any number of heaps, any depths, any nesting. Safety: no list
  that an open par's right side can reach has been freed.
- **`model.py`** (Python, an exhaustive breadth-first search over interleavings, sequentially consistent): T with
  its heap chain and CC chains as in `hh.c`, up to K right sides that may be stolen, CC workers, and optionally an
  entangled writer E (`--ent`). Each runtime call of T is one atomic step; a barrier is four steps (the table), so
  that T's merges can fall between them. It reports a use-after-free with a shortest trace; `--inv` also checks
  the invariant of `MergeDepth.v` in every state; `--reach` writes the reachable heap configurations.
- **`genmc/ccmerge.c`** (GenMC v0.20.0, under RC11, TSO, ARMv8 and IMM): one CC subheap H of T's leaf with its
  root list and one bag, T (register, spawn, `GC_collect` in the left side, join, `GC_collect` at the leaf's
  depth), the stolen right side R (the barrier, then the join flag) and the CC (claim, write, close, DONE). Under
  RC11 the plain locations are C non-atomic accesses (GenMC reports unordered conflicting pairs as races); under
  TSO, ARMv8 and IMM they are relaxed atomics (`-DHW`), since GenMC orders plain stores more than the hardware
  does (see [`../ebr-genmc/`](../ebr-genmc/), its calibration). The barrier's loads of `ccstate` and `allClosed`,
  plain in the code, are relaxed atomic loads by default, so that the errors reported are the ones the fix is
  about; `-DAC_PLAIN` shows the `allClosed` race.

## Results

Every model result below (Rocq, `model.py`, GenMC) was rerun from this folder on 2026-12-05 (fresh build, nothing
reused) and matched the first run of 2026-12-04: the same theorems, the same model output byte for byte, the same
GenMC verdicts and execution counts (see "Reruns"). The MPL program's results were not rerun.

### Rocq (`rocq/MergeDepth.v`) [V]

9 theorems, all "Closed under the global context" (no axioms; no `Admitted`, `admit`, `Axiom` or `Parameter` in
the sources); `rocqchk` passes ("Modules were successfully checked"). `results/rocq.txt`.

| theorem | says |
|---|---|
| `inv_init`, `inv_step`, `inv_reach` | the invariant `Inv`: the open pars' fork depths are consecutive and end just below T's depth; every heap an open par's right side can reach is live and at a depth <= that par's fork depth. It holds initially, is kept by every step of the fix, and so holds in every reachable state of the fix |
| `fix_free_not_reachable` | under `Inv`, a heap at T's depth (what the fix frees) is reachable by no open par's right side |
| `fix_safe` | with the fix, in every reachable state, no list an open par's right side can reach has been freed |
| `main_unsafe` | on `main` a three-step run (a heap, a spawn, a free) reaches a state where one has |
| `gap_unsafe` | in a state with the right side pushed and T's depth not yet raised (`push_only`, built from a reachable state), the fix's own condition allows such a free |
| `free_enabled_at_depth`, `join_brings_depth` | a postponed free is enabled once T is at the heap's depth; a join (under `Inv`) brings T, and the heaps at its depth, one level up |

Hypotheses, built into the model's steps: **H-dis** (`reachable_now`: a right side reaches the heaps T had at the
moment of the fork, all at T's depth or above: disentanglement), **H-fj** (`s_join` removes the par: its right side
acts no more after the join), **H-order** (`s_spawn` is one step: the right side cannot be taken before T's depth
has gone up). The model is coarser than `model.py`: no CCs, no barrier steps, a free is one step.

### The exhaustive check (`model.py`) [V]

`run-model.sh`: 13 rows and a comparison of reachable configurations, all as expected
(`results/model-summary.txt`; the shortest traces of the failing rows in `results/traces/`). Bounds: `--depth` is
T's maximum depth, `--kids` the number of open pars, `--ccs` the number of CCs; defaults depth <= 3, pars <= 2,
CCs <= 2. Every row is a complete search of its bounds (a witness stops at its first failure, which is the
shortest, since the search is breadth first).

| row | arguments | kind | result |
|---|---|---|---|
| `main-small` | `main --depth 2 --kids 1 --ccs 1` | witness (must fail) | use-after-free after 10 steps (174 states explored) |
| `main` | `main` | witness | use-after-free after 10 steps (13,741 states explored) |
| `fix-small` | `fix --depth 2 --kids 1 --ccs 1` | check (must pass) | no use-after-free; 162 states, 350 transitions |
| `fix` | `fix --inv` | check | no use-after-free, and the invariant in every state; 49,250 states, 173,745 transitions |
| `fix-d3k2c3` | `fix --inv --depth 3 --kids 2 --ccs 3` | check | the same; 612,577 states, 2,511,090 transitions |
| `fix-d4k3c2` | `fix --inv --depth 4 --kids 3 --ccs 2` | check | the same; 1,443,139 states, 6,327,131 transitions |
| `fix-d4k2c3` | `fix --inv --depth 4 --kids 2 --ccs 3` | check | the same states as `fix-d3k2c3` (two pars cannot reach depth 4): adds nothing |
| `main-continue` | `main --continue` | count (search completes) | 1,666 use-after-free transitions in 55,166 states, 195,663 transitions |
| `main-inv` | `main --continue --inv` | count | the same, and the invariant holds on `main` too: it is about the pars, not the merge |
| `fix-ent` | `fix --ent` | witness | use-after-free after 8 steps (11,405 states explored): the entangled writer |
| `fix-gap` | `fix --gap` | witness | use-after-free after 10 steps (7,909 states explored): a `GC_collect` between the push and the depth change |
| `main-gap` | `main --gap` | witness | use-after-free after 10 steps (8,001 states explored) |
| `fix-gap-inv` | `fix --gap --inv --continue` | witness | the invariant fails after 1 step (the push) |
| reach | `fix --reach` against `main --continue --reach` | comparison | 18,226 heap configurations each (barrier states projected away); none reached by the fix and not by `main`, none the other way |

The `main` trace: T registers a CC and spawns; the CC claims, closes and finishes the heap; the right side is
stolen and its barrier reads `ccstate` and `rootList`; T's `GC_collect` merges and frees the list; the barrier reads
`allClosed` of the freed list. The `fix-ent` trace is the same without the spawn: E, which holds a pointer into T's
heap, is in the barrier when T merges at the leaf's own depth, which the fix allows.

A larger run (depth <= 4, pars <= 3, CCs <= 3) was stopped at 4 GB of memory after 8 minutes on 2026-12-04: not
finished, no result [not in this folder].

### GenMC (`genmc/ccmerge.c`) [V]

`genmc/run.sh`: 9 configurations x 4 memory models = 36 runs, all as expected (`results/genmc-summary.txt`). A
witness must fail and a check must pass; a what-if row weakens one access of the code (the join's flag, `allClosed`)
to see what the change would do. "freed" = "Attempt to access freed memory"; "race" = "Non-atomic race" (RC11 only); "assert" = the merge read
`xdata` before the CC's write although it saw DONE. The model has no loops (the join's spin and the steal are
`__VERIFIER_assume`s), so a "no error" run explored every execution; an error run stops at its first error.

| configuration | kind | RC11 | TSO | ARMv8 | IMM |
|---|---|---|---|---|---|
| `main` | witness | race | freed | freed | freed |
| `fix` (`-DFIX`) | check | no error (17) | no error (15) | no error (16) | no error (17) |
| `main-open` (`-DOPEN`: a parent made DONE at a join, its list open) | witness | race | freed | freed | freed |
| `fix-open` | check | no error (1) | no error (1) | no error (1) | no error (1) |
| `main-noacq` (`-DNOACQ`: the merge's load of `ccstate` relaxed, as before upstream PR 288) | witness | race | freed | assert | assert |
| `fix-noacq` | witness | race | freed | assert | assert |
| `fix-join-rlx` (`-DJOIN_RLX`: the join's flag relaxed) | what-if | freed | freed | no error | freed |
| `fix-nojoin` (`-DNOJOIN`: T does not wait for R) | witness | race | freed | freed | freed |
| `fix-ac-plain` (`-DAC_PLAIN`: `allClosed` a plain location) | what-if | race | no error | no error | no error |

The numbers in brackets are GenMC's complete executions. In `fix`, R's assert that it does not read `ccstate` as
UNREG after the steal also holds under all four models. GenMC's "freed" is a happens-before check in every model:
it reports an access that nothing orders before the free, so `fix-noacq` and `fix-join-rlx` fail under TSO too,
where the hardware could not reorder them. The expectations of `fix-noacq` (a witness) and `fix-join-rlx` (a what-if) were set from the first run.

### The MPL program (`test/entwr.sml`): not rerun for this folder

`entwr` is the entangled writer in a real program: each pair is a par whose left side repeatedly allocates a table,
publishes it, does a par (which registers a CC of the table's heap) and merges at that depth after the join, as
the fix requires; the right side reads the table through an entangled read and keeps overwriting its cells, so
every overwrite's old value is in its sibling's heap. Built with `mpl -output entwr entwr.mlb segvbt.c`
(`segvbt.c` prints a backtrace on SIGSEGV) and run as
`entwr @mpl procs 8 cc-seq-threshold-ratio 1.1 cc-threshold-ratio 1.1 min-cc-size 64K collection-threshold-ratio 1.5 min-collection-size 64K max-cc-depth 5 -- 2 2 200 300`.

Recorded on macOS arm64, 2026-12-04, 10 runs per build, alternating (`results/entwr-run2.txt`) [V, those runs]:

| build | right | barrier crash (`CC_stack_push` <- `Assignable_writeBarrier`) | other |
|---|---|---|---|
| upstream `main` ad125186b | 0 | 8 | 2 (the CC's mark loop; `makeInitialElem: cannot handle tag`) |
| ad125186b + fork PR 44 | 0 | 10 | 0 |

An instrumented build of the fix (probe commits not published; `results/probe-excerpt.txt` has the build, the
command, the per-run counts and the log lines) logged, in 6 of 6 runs (3 with `BCC_DELAY=0`, 3 with 2000), a free
of a root list at `mergeCompletedCCs`' `CC_freeStack`, reached from `HM_HH_maybeRequestCC` with the thread and the
leaf at depth 4, overlapping a barrier on the same heap by another processor (35 such reports); in 5 of the 6 a
push found the list already freed (21 pushes in all), each into a heap outside the pushing thread's own chain. All
6 then died of another crash in the CC's mark loop (`tryMarkAndAddToWorkList` <- `markLoop` <-
`CC_collectWithRoots`), not investigated here. So the fix's own
argument holds (the frees are at the leaf's depth) and the crash that remains is the entangled writer's, as
`fix-ent` predicts [I: the link between the logged events and the model's trace is by reading].

H-order in compiled code: in the fix's `entwr` binary (macOS arm64), at both spawn sites `_ABP_deque_push_bot` is
followed by `_GC_HH_setDepth` with no call between (`objdump -d`, 2026-12-04) [V, that binary; the binary and the
disassembly are not in this folder].

## Assumptions

- **H-dis** (disentanglement): a stolen right side reaches only the heaps T had when it forked. Entanglement breaks
  it: `fix-ent` and the program above.
- **H-fj** (the join waits): T goes back to the leaf's depth only after the right side has finished
  (`thread.c:296-303`). Without it the fix fails (`fix-nojoin`).
- **H-order**: no `GC_collect` between the deque push and `setDepth` (`Sched:636-637`, `:736-737`). Without it the
  fix's condition allows the free (`gap_unsafe`, `fix-gap`). Checked in one compiled binary only (above).
- **Upstream PR 288's acquire** in `mergeCompletedCCs` (`hh.c:790`): without it the fix fails under RC11, ARMv8
  and IMM (`fix-noacq`); GenMC's TSO run fails too, through its happens-before check (above).
- GenMC's RC11, TSO, ARMv8 and IMM as GenMC v0.20.0 implements them.

## What the models leave out

- Objects, mark bits and the bags' contents; more than one bag (GenMC); a child's own heaps and CC chains; local
  collections.
- `model.py` is bounded (above) and sequentially consistent; `MergeDepth.v` is unbounded but coarser (no CCs and
  no barrier steps); GenMC has one heap, one right side and one CC.
- The entangled writer is not covered by the fix: an open hole of issue 281, which upstream PR 292 says it is only
  part of.
- The space cost of postponing a merge is not measured here. `free_enabled_at_depth` and `join_brings_depth` show
  that a postponed free becomes possible again once the thread is back at the heap's depth; that it then happens at
  the thread's next `GC_collect`, par or join there is read from the code [I].

## How to run

Python 3 (no packages), zsh, GenMC v0.20.0, Rocq 9.3.0 with its Stdlib.

```
zsh run-model.sh                 # model.py's 13 rows and the reach comparison: about 1 min; out/model-summary.txt
(cd genmc && zsh run.sh)         # 36 GenMC runs: a few seconds; out/summary.txt
(cd rocq && make)                # compiles, prints the assumptions of the 9 theorems, runs rocqchk: under 1 min
python3 model.py fix --inv --depth 4 --kids 3 --ccs 2    # one configuration (model.py -h is the docstring)
```

`GENMC` names the GenMC binary (default `genmc`); `F44_TIMEOUT` caps each run (default `5m`; needs `timeout` or
`gtimeout`). `ROCQ` and `ROCQCHK` name the Rocq commands (defaults `rocq compile`, `rocqchk`). Outputs go to `out/`
(not kept in the repository); compare them with `results/`.

### Reruns (2026-12-05)

From this folder, with nothing reused from the first run, on a shared machine (macOS arm64; the wall-time column
also gives the most cores other jobs used while it ran):

| command | result against the record of 2026-12-04 | wall time |
|---|---|---|
| `make` in `rocq/` (Rocq 9.3.0) | 9 of 9 closed under the global context; `rocqchk` OK: the same | 8 s (other jobs used up to 1 core) |
| `zsh run-model.sh` (Python 3.15.2) | all 13 rows and the reach line identical; every `out/model-*.txt` byte-identical | 56 s (other jobs used up to 6 cores) |
| `zsh genmc/run.sh` (GenMC v0.20.0, fab5bba) | 36 of 36 as expected; verdicts, execution and blocked counts identical | 4 s (other jobs used up to 2 cores) |

## Files

| File | What |
|---|---|
| `model.py`, `run-model.sh` | the exhaustive check and its 13 rows |
| `rocq/MergeDepth.v`, `rocq/Assumptions.v`, `rocq/Makefile` | the Rocq model, the assumption printout, the build and checks |
| `genmc/ccmerge.c`, `genmc/run.sh` | the GenMC model and its 36 runs |
| `test/entwr.sml`, `test/entwr.mlb`, `test/segvbt.c` | the MPL program and its SIGSEGV backtrace handler (not rerun for this folder) |
| `results/` | `model-summary.txt`, `traces/` (the failing rows' shortest traces), `genmc-summary.txt`, `rocq.txt`, `entwr-run2.txt`, `probe-excerpt.txt` (the instrumented runs, an excerpt) |

## Review status

- **Machine-checked:** the 9 Rocq theorems (`fix_safe` and the rest hold of the model as stated; no axioms,
  `rocqchk` passes), `model.py`'s 13 rows within their bounds and the 36 GenMC runs. The link between the models and
  the C code is the table above, read by hand. The MPL program's runs are records of those runs, not checks.
- **Independent review (2026-12-05):** the folder's claims were checked against its outputs and the code (every
  table cell against `results/`, the cited commits). The review rebuilt the Rocq model from a fresh copy (9 of 9
  closed, `rocqchk` OK). Its findings were applied the same day: the PR 288 acquire's necessity stated per model,
  the row labels made consistent, the probe log published as an excerpt, and the claims not backed by a file here
  marked.
- **Not reviewed by the maintainers.**

---

I used AI coding assistants (large language models) to help make the models and write this text. I've verified them myself and reviewed them.
