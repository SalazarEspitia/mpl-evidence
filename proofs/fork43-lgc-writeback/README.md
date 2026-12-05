# `proofs/fork43-lgc-writeback/`: the local collection's first-phase write-back as a compare-and-swap (upstream PR 291)

In its first phase a local collection forwards an object and then writes the object's new address back into the
field it was found in with a plain store (`markAndAdd`). A store that another task made into that field between
the collector's load and the write-back is overwritten: upstream issue 285, reproduced in
[`../../findings/lost-store/`](../../findings/lost-store/). Fork PR 43
([SalazarEspitia/mpl PR 43](https://github.com/SalazarEspitia/mpl/pull/43), branch `lgc-cas-writeback`, head
6e2b26f9f; upstream PR 291, the same commits) makes both first-phase write-backs a compare-and-swap that writes
the new address only if the field still holds the old one.

This folder models that write-back against the stores, entangled reads and compare-and-swaps of another task, on
`main` and with the fix, two ways: a GenMC model under four memory models (`genmc/wb.c`) and an exhaustive
sequentially consistent checker of one whole collection, searched depth-first (`check-depth.py`) and breadth-first
(`check-breadth.py`). They model the protocol, not the C code; the
link is the table in "The model against the code". The models also found a second, separate bug next to this one
(F1, the ML compare-and-swap's false success); its repair is fork PR 57 and its program is
[`../../findings/cas-forwarded/`](../../findings/cas-forwarded/).

Code: upstream MPLLang/mpl `main` at ad125186b; files under `runtime/gc/`, with `hhc.c` for
`hierarchical-heap-collection.c`. Line numbers are `main`'s. Fork PR 43 merges onto ad125186b without conflict.

Marks: **[V]** checked by a tool here, or read in the code at the line given; **[I]** an argument, not checked.

## What is shown

1. **The bug is in the model on `main`, under RC11, TSO, ARMv8 and IMM [V].** GenMC rows `main-store`,
   `main-store-site1`, `main-store2`, `main-copyfield` (witnesses: they must fail, and do): the field's final
   value is not the value the other task stored. The checker: on `main` every configuration has states with
   a lost store; the shortest run is 6 steps.
2. **With fork PR 43 no store is lost when no read is in flight [V, within the bounds below].** The same GenMC
   rows with `-DFIX` (checks: they must pass, and do) under all four models. The checker: 0 states with a lost
   store with the fix, for K = 2 and K = 3 operations of the other task, in the 12 configurations that start with no
   read in flight.
   **With a read in flight, a store is still lost, with the fix too [V].** In the two `midread` configurations
   (the other task has loaded an address and not yet pinned it when the collection starts: upstream issue 287's
   window) the copying phase's plain write-back (`hhc.c:1884`) can overwrite a store the other task made into a
   copy: 733 lost-store states with the fix (K = 3, root holding A), and as many with the ideal collector. The fix
   doesn't change the copying phase. In that window the fix, like `main` and the ideal collector, also ends in
   states with dangling pointers (`dangling_field`, `dangling_held`, `dangling_root`, `uaf`), overwritten or
   unkept pins (`pin_overwritten`, `pinned_not_kept`) and stores into a copy made by the copying phase
   (`store_into_phase2_copy`): at K = 3 the same counts of terminal states with each of these flags for the three
   collectors (`results/check-*-k3.log`, the `midread` lines). With the root holding nothing, the three end in
   dangling pointers only (`dangling_field`, `dangling_held`, `uaf`), and the fix and the ideal collector lose no
   store. Fork PR 52 (issue 287) is meant to close that window; that is not modelled here [I].
3. **The fix's final states are within `main`'s, and exactly an ideal collector's [V].** In every configuration of
   the checker without the ML compare-and-swap, every terminal state of the fix is a terminal state of `main`, and
   the fix's terminal states are the same set as those of a collector whose load, relocation and write-back of one
   field are one atomic step (`ideal`). The fix has intermediate states `main` has not (12 at K = 2, 24 at
   K = 3): a store that survives although the storing task then saw the object not yet forwarded.
4. **A failed compare-and-swap leaves nothing more to do [V, in the model].** In the 12 configurations that start
   with no read in flight, the fix has no terminal state with a dangling field, a dangling held pointer, an
   overwritten pin or a lost store (K = 2 and 3).
5. **ABA is harmless [V].** If the field holds the old address again when the compare-and-swap runs, it stores
   the same object's new address (`fix-aba`, `fix-aba-two`). A task that stored a raw forwarded address, with no
   barrier, leaves it in the field on `main` and with the fix alike (`main-rawaba`, `fix-rawaba`: both witnesses).
6. **Weak memory [V].** The lost-store property needs only atomicity: a relaxed compare-and-swap passes it
   (`fix-store-casrlx`). Publishing the copy does need ordering under RC11 and IMM: a reader that loads the copy's
   address from the field finds the header uninitialised on `main` (`main-read`: error under RC11 and IMM, none
   under TSO and ARMv8) and with a relaxed compare-and-swap (`fix-read-casrlx`), and never with the fix's
   sequentially consistent `__sync` compare-and-swap (`fix-read`, `fix-read-two`). Under TSO and ARMv8 `main`'s
   plain store is already ordered after the copy by the header's compare-and-swap between them (`hhc.c:1138`).
7. **The plain accesses in the model are relaxed atomics; in the C code they are plain [V].** In every row except
   the two `*-store-na` rows, the collector's load of the field (`foreach.c:11`, a plain load in C), its header
   loads and its copy, and the ML store are modelled as **relaxed atomic** accesses, so RC11's race detector
   doesn't fire on them and the rows check values only. With them as C non-atomic accesses (`-DPLAIN_NA`),
   RC11 reports a data race between the collector's plain load of the field and the other task's store, on `main`
   and with the fix alike (`main-store-na`, `fix-store-na`). So in RC11's terms **a race remains with the fix**:
   fork PR 43 removes the store-store race of the write-back, not the race of the collector's plain load. The
   RC11 "ok" cells of the table below mean "no wrong value, with the plain accesses taken as relaxed atomics".
8. **Every write-back site [V, code read].** The compiled runtime has five stores of a moved object's address
   into a field: `hhc.c:1264` and `:1302` (first phase; the fix's two), `:1801` and `:1884` (copying phase;
   plain), and `decheck.c:445` (the reader's own store in `make_entangled`). `deferred-promote.c` has four more and
   is not compiled (`gc.c:65`). The concurrent collector writes no object field. `decheck.c:445` writes a local
   or a field of an immutable object, with the value the collector writes (`main-help`, `fix-help`,
   `fix-help-two`). The copying phase's fields are private to the collecting task unless a read is in flight
   across the first phase (point 2).
9. **F1, a separate bug next to this one, on `main` and with fork PR 43 alike [V].** The ML compare-and-swap on a
   pointer field (`RefP_cas`, `ArrayP_cas`, `include/c-chunk.h:87-107`) compares addresses and returns the value
   found after `Assignable_decheckObjptr`, which follows forwarding pointers (`assign.c:28`, `decheck.c:433`,
   `pin.c:86-91`). Between the forwarding of an object (`hhc.c:1138`) and the write-back into a field, a task that
   read the field through the barrier got the new address, the field still holds the old one, the hardware
   compare-and-swap fails, and the value returned is the new address again: equal to the expected value, which the
   ML code takes as success. GenMC `*-mcas-claim`, `*-mcas-sole` fail under all four models (witnesses);
   the checker with `cas` flags `cas_false_success` on `main`, the fix and the ideal collector, in 6, 6 and 7
   steps at the shortest.
10. **F1's repair, and its dependence on fork PR 43 [V].** The repair (swap again over the older address while the
    value found resolves to the expected one; fork PR 57, folded into fork PR 52's `Assignable_casObjptr`) passes
    in the model at both write-back sites, with a second writer too (`fix-mcasr-*`, `fix-mcasf-*`), and fails on
    `main`'s plain write-back, which undoes the second swap (`main-mcasr-*`, `main-mcasf-*`, witnesses). So the
    repair needs fork PR 43. With a raw read (no barrier), the only writer's swap can be refused while the field
    holds the same object under its new address (`fix-mcasf-raw-sole`, a witness): the repair reports it truthfully
    as not done.

## The GenMC model (`genmc/`)

GenMC v0.20.0, under `--rc11`, `--tso`, `--arm8` and `--imm`, `--disable-estimation`. One collector thread and
one or two other tasks, one object graph (D, the collector's entangled object, scanned in place, with one or two
fields; O and O2, unpinned from-space objects; their copies; X, X2 the other tasks' own objects). The
compare-and-swaps are sequentially consistent (`__sync_bool_compare_and_swap`) unless `-DCAS_RLX`. Reader header
loads are acquire (`-DRH_ACQ`) in the rows marked (a): that leaves out the reader's own race (following a
forwarding pointer read with a plain load), which is `../parclear-route-a1word/`'s subject. GenMC explores every
execution of each program, so each row is complete for its program; the program itself is the bound (one
collection, one or two fields, one or two other tasks, one copy per object).

The first 118 runs (29 rows on the first-phase write-back and F1, plus the two `-na` rows under RC11 only); then
13 rows for F1's first repair (170 runs); then 25 rows for the repair folded into fork PR 52 (270 runs). `run.sh`
runs all 270; `results/genmc-summary.txt` has one line per run (model, row, expected, result, executions).

| Row | Scenario | RC11 | TSO | ARMv8 | IMM |
|---|---|---|---|---|---|
| `main-store` | the other task stores X into the field the collector is processing; assert the field holds X at the end | error | error | error | error |
| `fix-store` | | ok | ok | ok | ok |
| `main-store-site1` | the same at site 1 (the object was forwarded through D's other field) | error | error | error | error |
| `fix-store-site1` | | ok | ok | ok | ok |
| `main-store2` | two tasks store X and X2; assert the field holds one of them | error | error | error | error |
| `fix-store2`, `fix-store2-site1` | | ok | ok | ok | ok |
| `main-copyfield` (a) | a task reads the field, then stores into a field of what it got (the copy, or the object in place), which the collector is scanning | error | error | error | error |
| `fix-copyfield` (a) | | ok | ok | ok | ok |
| `fix-copyfield-rhplain` | the same with the reader's plain header loads | error | ok | ok | error |
| `main-aba` (a) | a task reads p, stores X, stores p back; assert the field holds p, and p is not a forwarded address | error | ok | ok | error |
| `fix-aba`, `fix-aba-two` (a) | | ok | ok | ok | ok |
| `main-rawaba`, `fix-rawaba` | a task stores X then the raw old address, no barrier; assert no forwarded address is left | error | error | error | error |
| `main-read` | a task reads the field; if it got the copy's address from the field, assert the copy's header and field are initialised | error | ok | ok | error |
| `fix-read`, `fix-read-two` | | ok | ok | ok | ok |
| `fix-read-casrlx` | the write-back's compare-and-swap made relaxed | error | ok | ok | error |
| `fix-store-casrlx` | `fix-store` with the relaxed compare-and-swap | ok | ok | ok | ok |
| `main-help`, `fix-help`, `fix-help-two` (a) | the reader's helping store against the collector's write-back; assert the field holds the copy iff the object was forwarded | ok | ok | ok | ok |
| `main-mcas-hw` (a) | the ML compare-and-swap, expecting the value read; assert a swap that was done stays | error | ok | ok | error |
| `fix-mcas-hw` (a) | | ok | ok | ok | ok |
| `main-mcas-claim`, `fix-mcas-claim` (a) | assert a swap the ML code takes as done is in the field (F1) | error | error | error | error |
| `main-mcas-sole`, `fix-mcas-sole` (a) | assert the only writer's swap is done (F1) | error | error | error | error |
| `main-store-na`, `fix-store-na` | `store` with the plain accesses as C non-atomic accesses | race | - | - | - |

- `main-aba` and `main-mcas-hw` under RC11 and IMM fail on `main-read`'s assert (the copy's header read
  uninitialised), not on their own. Their expectations were corrected after the first runs; `genmc/run.sh`'s
  header says how.
- The F1 repair rows (`*-mcas-*-site1`, `*-mcasr-*`, `fix-mcas-w2`, `*-mcasf-*`, `fix-mcasr-both`,
  `fix-mcasr-raw-both`, `fix-mcas-raw-both`) are listed with their expectations in `genmc/run.sh`; every one ran
  as expected (point 10).
- Every RC11 "ok" above is under relaxed-atomic plain accesses (point 7).

## The checker (`check-depth.py`, `check-breadth.py`)

One model in two files that differ only in the order of the search: `check-depth.py` explores depth-first (a stack),
`check-breadth.py` breadth-first (a queue, with each state's depth recorded when it is first visited). Both visit the
same states, so every count and every verdict below is the same in both (checked: the logs agree line for line
apart from the example runs). The example runs differ: a depth-first search tree can reach a state by a longer path
than the shortest, so its step counts are upper bounds; the breadth-first counts are the shortest runs.

Every interleaving of one local collection (both phases and the free) of task Y with one other task W doing up to
K operations, chosen freely among an entangled read of a field of an object it holds, a store of a value it holds
(or its own X) into such a field, and with the argument `cas` the ML compare-and-swap. Three collectors: `main`,
`fix` and `ideal`. 14 configurations: the read barrier in steps or as one step; D's fields (A, A) or (A, B); Y's
root holding nothing, A or B (12 configurations); and two `midread` ones that start with a read in flight.
Sequentially consistent steps, one shared access per step. Each exploration is **complete**: it enumerates every
reachable state (no state limit).

| Run | Explorations | States: main / fix / ideal | Result |
|---|---|---|---|
| `check-*.py 2` | 42 | 47,174 / 38,035 / 35,290 | all checks passed |
| `check-*.py 2 cas` | 42 | 49,120 / 39,981 / 37,051 | all checks passed; `cas_false_success` in 14, 14 and 13 of the 14 configurations |
| `check-*.py 3` | 42 | 280,244 / 212,400 / 195,043 | all checks passed |

What the script checks in each configuration (it exits 1 if one fails):
- `main` has states with a lost store (a witness); `fix` and `ideal` have none, **except in runs that carry a flag
  of issue 287's window** (the `midread` configurations);
- terminal states: fix within main; fix within ideal and ideal within fix (without `cas`; with `cas` the fix has
  terminal states the ideal collector has not, the false success on the field being processed, so that comparison
  is reported and not required);
- read barrier as one step: no terminal state of the fix has a hole flag or a lost store.

Shortest runs (from `results/check-breadth-*.log`; the depth-first search's upper bounds from
`results/check-depth-*.log` in brackets):
- `main`'s lost store, 6 steps (6): `C:rem-scan D ; C:load D.0=A ; W:store D.0:=X ; C:hdr unpinned ; C:copy+cas ok ;
  C:wb D.0:=A'` (the depth-first log's run; the breadth-first log prints another run of 6 steps, in which the
  other task stores D).
- F1 with the fix, 6 steps (6): `C:rem-scan D ; C:load D.0=A ; C:hdr unpinned ; C:copy+cas ok ; W:read+pin D.0=A' ;
  W:cas D.0 A'->X NOT done, result A'`.
- `midread`: a store into a copy made by the copying phase, 14 steps (16), `main` and fix alike; a store lost to
  the copying phase's plain write-back (`hhc.c:1884`), 19 steps (21), with the fix and the ideal collector.

## The model against the code

`C` is the collecting task, `W` the other task.

| Step | Code (ad125186b) | wb.c | the checker |
|---|---|---|---|
| C picks a remembered entry, keeps its chunk, pushes it | `hhc.c:410-423`, `:1558-1685` `tryUnpinOrKeepPinned`, `:1431-1464` `LGC_markAndScan` | D is given | `C:rem-scan` |
| C takes the next field of the object on top of the worklist | `hhc.c:1388-1400` `phaseLoop`; `cc-work-list.c` | the calls of `scan` | `pop` |
| C loads the field | `foreach.c:11` `objptr op = *opp` (plain) | `f = NA_LOAD(*opp)` (relaxed unless `PLAIN_NA`) | `C:load` |
| not in scope, or in to-space: next field | `hhc.c:1242-1255` | `return 0` | `skip` |
| C reads the header | `hhc.c:1257` `hasFwdPtr`, `:1059` `getHeader` (plain) | `h = NA_LOAD(*hdr)` | `hdr` |
| forwarded: write-back, site 1 | `hhc.c:1264` `*opp = fop`; the fix: `writeBackField(opp, op, fop)` | `wb` | `wb` |
| pinned: keep in place, remember, push | `hhc.c:1062-1068`, `:1306-1325` | `return f` | `C:hdr pinned keep` |
| copy the object | `hhc.c:1107-1125` (plain stores) | `NA_STORE` | part of `C:copy+cas ok` |
| forward: CAS(header, h, copy) | `hhc.c:1138` `__sync_bool_compare_and_swap` | `CAS(hdr, &e, FWDV)` | `cas` |
| failed (pinned meanwhile): keep in place | `hhc.c:1139-1145`, `:1306-1325` | `return f` | `C:cas failed keep` |
| done: write-back, site 2, push the copy | `hhc.c:1301-1304` `*opp = op_new`; the fix: `writeBackField(opp, op, op_new)` | `wb` | `wb` |
| copying phase: roots, then its own copies' fields; forwards with a plain store; plain write-backs | `hhc.c:470-600`, `:1712-1888`, `:1129-1135`, `:1801`, `:1884` | not modelled | `p2`, `p2hdr`, `p2fwd`, `p2wb` |
| free the from-space chunks not kept | `hhc.c:735-747`, `:1301` | not modelled | `C:free` |
| W's store: the write barrier's load, then the ML store | `assign.c:144` (acquire load); the store is plain | `wstore` | `W:store` |
| W's entangled read, and the pin loop | `assign.c:44` (acquire); `pin.c:84-131` | `rb`, `pinloop` | `W:load`, `W:follow fwd`, `W:pin` |
| the reader's helping store | `decheck.c:443-446` | `SC_HELP` | not modelled |
| W's ML compare-and-swap | `include/c-chunk.h:87-90`, `:104-107`; `assign.c:11-35` | `SC_MCAS` | `W:cas` |

With fork PR 43 merged onto ad125186b, `writeBackField` is at `hhc.c:1170` and its two calls at `:1280` and
`:1318`; the copying phase's two plain write-backs are then at `:1817` and `:1900`.

## What the models leave out

- One collection, one object graph of three objects, one other task (two in `store2`, `w2`); K up to 3 in
  the checker.
- The checker is sequentially consistent; `wb.c` covers weak memory for one or two fields and the first phase only.
- In `wb.c`, the plain accesses are relaxed atomics (point 7).
- Depths, unpin depths, `PIN_DOWN`, the suspect bit and the mark bit's place in the header: every pin is an
  entanglement pin that this collection can't undo.
- Chunks: one object per chunk.
- The collection's start (claiming the scope, `hhc.c:254-262`) and that its scope has no heap under a concurrent
  collection: read from the code, not modelled.
- Stack objects reached by the first phase: no task runs on a stack in the collecting task's scope [I].
- The reader's side of the race (a reader that loaded the old address); EBR and fork PR 52 are about that.
- Alignment of the field (the 8-byte compare-and-swap under `-align 4`): a caveat of the PR text.
- In the F1 rows: `pinloop` stands for `Assignable_decheckObjptr` in its entangled case only (it always follows a
  forwarding pointer: the case F1 needs); one copy per object, so no forwarding chains; the first phase only.

## Files

| File | What |
|---|---|
| `genmc/wb.c` | the GenMC model; its header lists the scenarios and flags |
| `genmc/run.sh` | every row under the four models; writes `genmc/out/summary.txt` and one output file per run |
| `check-depth.py`, `check-breadth.py` | the exhaustive checker, searched depth-first and breadth-first |
| `run-check.sh` | both at K = 2, K = 2 with `cas`, K = 3; writes `out/check-{depth,breadth}-{k2,k2-cas,k3}.log` |
| `results/genmc-summary.txt` | the GenMC run (270 rows, 2026-12-04) |
| `results/check-depth-*.log`, `results/check-breadth-*.log` | the checker's logs (2026-12-05) |

The MPL program written for F1 (`lostcas.sml`) is not in this folder and was not rerun for it; F1's program and its
runs are [`../../findings/cas-forwarded/`](../../findings/cas-forwarded/), and the lost store's program is
[`../../findings/lost-store/`](../../findings/lost-store/).

## Tool and how to rerun

GenMC v0.20.0 (commit fab5bba, built with LLVM 22.1.8), Python 3, zsh.

```
cd proofs/fork43-lgc-writeback
zsh genmc/run.sh           # GENMC=path picks the binary; ends with "rows: 270, as expected: 270, unexpected: 0"
diff <(sed -E 's/ wall=[0-9.]+s//' results/genmc-summary.txt) <(sed -E 's/ wall=[0-9.]+s//' genmc/out/summary.txt)
zsh run-check.sh           # both searches; each log ends with "RESULT: all checks passed"
for f in results/check-*.log; do diff $f out/${f:t}; done
```

The checker prints example runs ("the first:", "shortest ...:"); where several runs have the same length, the one
printed follows Python's iteration order. `run-check.sh` sets `PYTHONHASHSEED=0`, so a rerun with the same Python
version prints the same example runs; with another seed only those lines change, never a count.

## Runs

| Run | Result | Time |
|---|---|---|
| 2026-12-04 | GenMC 118 of 118, then 170 of 170, then 270 of 270 runs as expected; the checker (then `check.py`, the depth-first search) all checks passed at K = 2, K = 2 with `cas`, K = 3 | GenMC about 10 s for 118 runs; the checker at K = 3 about 1 min; shared machine |
| 2026-12-05, rerun from this folder after a fresh copy | GenMC 270 of 270 as expected, every row's result and execution count identical to `results/genmc-summary.txt` (only wall times differ); the depth-first checker: all checks passed, every count identical to the 2026-12-04 logs, 4 to 8 lines per log differ only in which example run is printed | GenMC 39 s wall, the checker 23 s wall; on a shared machine (about 89% idle) |
| 2026-12-05, after the review: `zsh run-check.sh`, both searches (Python 3.15.2, `PYTHONHASHSEED=0`) | all checks passed in all six logs. Depth-first: every count identical to the 2026-12-04 logs (1 to 4 lines per log differ, only in which example run is printed). Breadth-first: every count and verdict identical to the depth-first logs; only the example runs differ (shorter in the `midread` configurations: 14 and 19 steps against 16 and 21). These six logs are `results/check-*.log`; two runs of each search at K = 2 printed byte-identical logs | 9 s wall for the six runs; on a shared machine (other jobs used up to 4 cores) |

## Review status

- **Machine-checked:** the 270 GenMC runs (each complete for its program) and the checker's 42 explorations at each
  of K = 2, K = 2 with `cas` and K = 3 (each complete, no state limit), in both search orders; a bounded model
  check, not a proof. The link between the models and the C code is the table above, read by hand.
- **Independent review (2026-12-05):** the folder's claims were checked against its outputs and the code (every row
  of the tables against `results/`, the cited commits, and the line numbers of fork PR 43 merged onto ad125186b,
  with `git merge-tree`); it compared the 2026-12-05 rerun's outputs with the first run's. It found that the
  "shortest" runs came from a depth-first search; the breadth-first search was added and both were rerun (above).
  Its other findings were applied the same day: the other effects in issue 287's window (point 2), "within" in
  point 3, and a relative path in `genmc/run.sh`.
- **Not reviewed by the maintainers.**

---

I used AI coding assistants (large language models) to help make the models and write this text. I've verified them myself and reviewed them.
