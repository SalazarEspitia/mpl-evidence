# A1 at word level: the add lands on the header of o's current copy

Turns P2's assumption A1 at word level (the second premise of `SAdd` in
`../parclear-route-p2/rocq/Model.v`: the word at the entry's address is the object's header)
into a property of the protocol that is meant to guarantee it: the reader's entangled read
barrier against the owner's local collection, with and without fork PR 52 (branch
`fix-src-acq-window`, 26ac51fac; upstream issue 287).

Marks: **[V]** checked here by a tool (Rocq, rocqchk, check.py, GenMC; the command is under
"How to check"); **[I]** my reading of the code or an argument, not checked by a tool.

Code: upstream main ad125186b; PR 52 = 26ac51fac. Files under `runtime/gc/`: `assign.c`,
`decheck.c`, `pin.c`, `es.c` = `entanglement-suspects.c`, `object.c`, `hhc.c` =
`hierarchical-heap-collection.c`. Line numbers are main's unless marked "PR 52".

## Result

1. **With PR 52, every add and every pin is on o's current copy [V].** In the Rocq model
   (`rocq/Protocol.v`, `fx = true`), from any initial state (`Init`) and in every reachable
   state:
   - `A1_add` (`rocq/Inv.v:438`): when the reader is about to do ES_add's `fetch_or`
     (`rp = RAdd p`), `p` is o's current copy, its chunk is live, and the word there is
     `WObj o false (Some u)`: o's header, pinned, suspect bit not yet set.
   - `A1_pin` (`Inv.v:452`): when the pin's CAS is about to succeed, `p` is o's current
     copy, live, and the expected word is o's unpinned header. `A1_pinned` (`Inv.v:465`):
     it stays so from the pin to the add.
   - `reader_live` (`Inv.v:474`): every address the barrier holds (decheck's chunk, each
     header it reads while following forwarding pointers) is in a live chunk.
   These follow from an inductive invariant `Inv` (30 clauses, `Inv.v:65`), proved preserved
   by every step (`inv_step`, `Inv.v:328`) and established by `Init` (`inv_init`). All
   theorems close under the global context (no axioms; `rocqchk` agrees).
2. **On main it fails [V]**, in two ways (`rocq/Runs.v`, concrete runs, `fx = false`):
   - `main_add_on_forwarded` (`Runs.v:42`): the owner clears r's field and collects; the
     root relocation (`forwardHHObjptr`, not concurrent) reads o's header unpinned
     (hhc.c:1059), the reader pins o and reaches the add, and the relocation's plain store
     (hhc.c:1136) puts a forwarding pointer over the pinned header: the `fetch_or` lands on a
     forwarding pointer. `main_add_not_SAdd` (`Connect.v:69`): no P2 `SAdd` matches it.
   - `main_decheck_on_freed`, `main_add_on_freed` (`Runs.v:71`, `:87`): issue 287's shape. The
     reader loads o, the owner clears r's field and collects; nothing keeps o's chunk, it is
     freed (hhc.c:735-747); decheck, the pin's CAS and the add then work on the freed chunk.
3. **Connection to P2 [V for the add and the pin; I for whole runs].** `add_is_SAdd`
   (`Connect.v:31`): from any reachable state of the PR 52 model where the reader is about to
   add, P2's `SAdd` step is enabled on the protocol's memory seen as a P2 state (`proj`:
   address c = chunk c, slot 0), and it writes exactly the word the protocol writes.
   `pin_is_SHdr` (`Connect.v:49`): the same for the pin's CAS and P2's `SHdr`. So SAdd's
   premise A1 is a theorem of this protocol at every add. Not mechanized: that a whole
   protocol run maps to a P2 run (the collection's copy as P2's `SGcCopy` needs P2's `gc`,
   `tosp` and lemma-S premises, which this model does not carry).
4. **Explicit-state cross-check [V]** (`check.py`, a Python mirror of `Protocol.v`, checking
   the property and every clause of `Inv` on every reachable state):

   | addresses, counter bound | PR 52 | main |
   |---|---|---|
   | A=3, CMAX=6 | 55,152 states; property holds; Inv holds on all | 873,690 states; fails |
   | A=4, CMAX=6 | 507,360 states; property holds; Inv holds on all | 28,670,968 states; fails |

   check.py finds the same two runs on main as `Runs.v`.
5. **Weak memory (GenMC v0.20.0) [V for the model]:** with PR 52 and atomic header accesses,
   no error under RC11, TSO, ARMv8 or IMM; on main, both failing shapes fail under all four.
   With the header loads as they are now (plain), PR 52's shapes (287, root) still pass, but
   the concurrent-relocation shape has a C11 data race. See the table and item 3 below.

## The model (rocq/Protocol.v)

One object o (no fields) in the owner's heap, stored in a field of r (an entangled object:
a suspect at depth > 0, pinned and remembered, as after an earlier entangled read; issue
287's setup). An address is a chunk holding one object, so freeing a chunk frees the address
(`live`). Sequentially consistent interleaving of atomic steps:

| step (Protocol.v line) | code |
|---|---|
| `R_enter` (153) | PR 52 `enterEntangledRead`: counter odd (release), seq_cst fence (assign.c:102-114, :226 PR 52); main: nothing |
| `R_load`, `R_load_none` (159) | `__atomic_load_n(field, ACQUIRE)` (assign.c:227 PR 52; main :44) |
| `R_decheck` (163) | decheck reads p's chunk (`decheckState`), fails: p is the owner's |
| `R_hdr_pinned`, `R_hdr_manage` (168) | manage_entangled's header read: pinned, ES_add directly (decheck.c:485, :514-519); else make_entangled (:499-509) |
| `R_racy_*` (174) | make_entangled's getRacyHeader following the forwarding chain (decheck.c:400, object.c:43-49) |
| `R_fwd_*` | getRacyFwdPtr (decheck.c:433, :377-382) |
| `R_pin_*`, `R_pin_read` (197) | pinObjectInfo's loop, header read (pin.c:84-92, :111-114) |
| `R_cas_ok`, `R_cas_fail` (200) | its CAS (pin.c:116) |
| `R_rem` (206) | HM_HH_rememberAtLevel (decheck.c:425-430) |
| `R_test`, `R_test_susp` (212) | ES_contains / is_suspect (decheck.c:448, :515; es.c:36-44) |
| `R_add` (217) | mark_suspect's `fetch_or` (es.c:8, :100) |
| `R_leave` (220) | PR 52 `leaveEntangledRead` (release store, even); the reader then passes a quiescent point (EBR) |
| `O_clear`, `O_store`, `O_drop` (224) | the owner's ML code between collections: r's field := dummy or o; drop its root |
| `G_begin` (236) | collectLocal starts: from-space = live, unretired chunks; PR 52: fence, counter read, odd: wait (hhc.c:411 PR 52, assign.c:75-96 PR 52) |
| `G_wait` (241) | the spin until the counter moves |
| `G_walk` (246) | remembered-set walk, tryUnpinOrKeepPinned / LGC_markAndScan: pinned remembered objects keep their chunk (hhc.c:410-423, :1431-1460, :1558-1600) |
| `G_trace_*` (249) | markAndAdd on r's field, concurrent mode (hhc.c:1232-1331): forwarded, pinned (keep), or header read |
| `G_ccopy`, `G_ccas_ok`, `G_ccas_fail` (262) | relocateObject: copy, CAS of the forwarding pointer (hhc.c:1138); failed: delLastObj, keep (:1139-1145) |
| `G_storefld` (273) | `*opp = op_new` into r's field (hhc.c:1302), retireChunk (:1301) |
| `G_root_*`, `G_rrel_*` (276) | forwardHHObjptr on the owner's root, not concurrent (hhc.c:1712-1888; pinned: skip, :1808-1815); relocateObject's read (:1059) |
| `G_rcopy`, `G_rstore` (295) | copy, then the plain store of the forwarding pointer over the header (hhc.c:1136) |
| `G_free` (302) | from-space chunks: not kept and not relocated-out are freed; relocated-out are retired to EBR (hhc.c:735-747; PR 52 :748) |
| `E_free` (306) | EBR frees a retired chunk once the reader has passed a quiescent point |

The order in the model (walk, then r's field, then roots, then free) is the order in
`HM_HHC_collectLocal`: remembered set at hhc.c:410-423, roots from :465 [I, code reading].
Ghost state: `cur` (o's current copy) and `rpost` (the reader's window began after the
collection read the counter).

## Premises (assumed, and why)

- **One reader, one object, one field, one collection at a time [I].** Enough for both
  failures and for the window argument; more readers on other processors each have their own
  counter and the collection waits for each (PR 52), which the model does not show.
- **r stays pinned, remembered and a suspect**, so its field is traced by the walk's
  markAndAdd in concurrent mode and every read of it takes the slow path (assign.c:220).
  Reads of non-suspect containers are not modelled. No third task writes r's field.
- **EBR is correct [I]:** a retired chunk is freed only after the reader has passed a
  quiescent point between barrier calls (`ret` 1 to 2 at `R_leave`, `E_free` only at 2).
  EBR itself is the subject of [`../ebr-genmc/`](../ebr-genmc/) and of further GenMC runs (not published).
- **Atomic grain:** each step is one atomic action under SC. The walk is one step over the
  whole remembered set; the copy is one step; the free is one step; markAndAdd's two header
  reads are merged. Weak memory is the GenMC part only.
- **Concurrent collection (CC) is not in the Rocq model [I].** CC does not move objects (it
  marks and frees), so it cannot put a forwarding pointer over a header; PR 52's wait in CC
  (cc.c:891 PR 52) is covered by the existing GenMC model
  `handshake-cc.c` of the PR's review (private notes, not published). A freed chunk in CC would be the
  287 shape, which the same window argument covers; not mechanized.
- **Not modelled:** unpin depths (a lower-depth re-pin CAS is ignored, pin.c:111-114),
  ES_clear and unpinning, promotion, the decheck fast paths for objects of other heaps, the
  `assert(!hasFwdPtr)` at the end of the barrier (release builds ignore it).
- **The copy's chunk** is a dead chunk (`live q = false`), possibly a reused one.

## GenMC (genmc/)

`genmc/a1word.c`: the same protocol as C (one reader call against the owner's store and one
collection), with flags for PR 52, the shape, and the atomicity of each access
(`RH_*`: the reader's header loads; `CH_*`: the collector's header loads; `FS_*`: the store
of the copy into r's field; `CP_RLX`: the copy's writes as relaxed atomics). Under TSO,
ARMv8 and IMM the plain accesses are relaxed atomics (`-DHW`; GenMC orders plain stores more
than the hardware does: private notes, not published); the asserts check values. Asserts:
a1word.c:193 (decheck reads a freed chunk), :214 (the `fetch_or` found a pinned header),
:236 (no reader write after the free). `genmc/dep-calibration.c`: message passing through an
address dependency.

Each cell: result (complete executions, GenMC time). All 72 runs and the calibration took
under 0.3 s each (light job, shared machine, 2026-12-03). "race :a/:b" = a non-atomic race
between those lines; "assert :214" = the add found something other than a pinned header.

| config | rc11 | tso | arm8 | imm |
|---|---|---|---|---|
| main-287 | ERR race :193/:179 (0, 0.12s) | ERR assert :214 (1, 0.04s) | ERR assert :214 (1, 0.04s) | ERR assert :214 (1, 0.04s) |
| main-root | ERR race :193/:179 (0, 0.04s) | ERR assert :214 (1, 0.04s) | ERR assert :214 (1, 0.04s) | ERR assert :214 (1, 0.04s) |
| main-keep | ok (20, 0.04s) | ok (14, 0.04s) | ok (20, 0.04s) | ok (20, 0.04s) |
| fix-287 | ok (5, 0.04s) | ok (5, 0.04s) | ok (5, 0.04s) | ok (5, 0.04s) |
| fix-root | ok (5, 0.04s) | ok (5, 0.04s) | ok (5, 0.04s) | ok (5, 0.04s) |
| fix-keep | ok (22, 0.05s) | ok (16, 0.04s) | ok (22, 0.04s) | ok (22, 0.05s) |
| fix-keep-noroot | ok (17, 0.04s) | ok (13, 0.04s) | ok (17, 0.04s) | ok (17, 0.04s) |
| fix-asis-287 | ok (5, 0.04s) | ok (5, 0.05s) | ok (5, 0.05s) | ok (5, 0.04s) |
| fix-asis-root | ok (5, 0.04s) | ok (5, 0.04s) | ok (5, 0.05s) | ok (5, 0.04s) |
| fix-asis-keep | ERR race :191/:149 (0, 0.04s) | ok (16, 0.04s) | ok (22, 0.04s) | ERR assert :214 (19, 0.05s) |
| main-asis-keep | ERR race :191/:149 (0, 0.04s) | ok (14, 0.04s) | ok (20, 0.04s) | ERR assert :214 (19, 0.05s) |
| fix-rh-plain | ERR race :194/:146 (0, 0.05s) | ok (13, 0.04s) | ok (17, 0.05s) | ERR assert :214 (14, 0.05s) |
| fix-rh-rlx | ERR race :201/:113 (12, 0.05s) | ok (13, 0.04s) | ok (17, 0.04s) | ERR assert :214 (14, 0.05s) |
| fix-rh-rlx-cp-rlx | ERR assert :214 (14, 0.04s) | ok (13, 0.05s) | ok (17, 0.04s) | ERR assert :214 (14, 0.05s) |
| fix-ch-plain | ERR race :212/:141 (0, 0.04s) | ok (13, 0.04s) | ok (17, 0.05s) | ok (17, 0.05s) |
| fix-fs-rlx | ERR race :193/:112 (14, 0.05s) | ok (13, 0.04s) | ok (17, 0.05s) | ERR assert :214 (14, 0.05s) |
| fix-fs-plain | ERR race :191/:149 (0, 0.05s) | ok (13, 0.04s) | ok (17, 0.04s) | ERR assert :214 (14, 0.05s) |
| fix-keep-rh-rlx-root | ERR race :201/:113 (17, 0.04s) | ok (16, 0.04s) | ok (22, 0.04s) | ERR assert :214 (19, 0.04s) |

Configs: `main`/`fix` = without/with PR 52; `287` = the owner clears r's field first; `root` =
clear, and the owner's root also holds o (the non-concurrent relocation); `keep` = r's field
still holds o (markAndAdd's concurrent relocation races the reader's pin); `asis` = all three
as in the code now (plain reader header loads, plain collector header loads, plain
`*opp = op_new`); the other rows change one access from the default (reader acquire,
collector relaxed, field store release). Every row matched the expectation written in
`run.sh` before the run, except that IMM was first expected to pass where it fails: the
calibration shows GenMC's IMM, like RC11, does not order a relaxed load before a load whose
address depends on it (relaxed: rc11 err, tso ok, arm8 ok, imm err; acquire: ok under all
four), so `run.sh`'s IMM expectations were corrected and the correction is noted in its
header.

## Do the header loads need to be atomic, and with what ordering? (task item 3)

From the GenMC model [V for the model; I for how it carries over to the code]:

- **PR 52 alone fixes both failures**, whatever the header loads are: fix-asis-287 and
  fix-asis-root pass under all four models. With the wait, the reader and the collection do
  not touch o's header at the same time in those shapes. On main, making the loads atomic
  does not help (main-287 and main-root fail with atomic loads).
- **Where the reader and the collection do race by design** (markAndAdd's concurrent
  relocation against the reader's pin, `keep`), the accesses as they are now are a C11 data
  race (fix-asis-keep under RC11) and fail under IMM; they pass under TSO and ARMv8, which
  order the reader's loads through the address dependency. So the current code works on x86
  and ARMv8 hardware as compiled today, but C11 does not promise it, and a compiler may break
  it.
- **The reader's header loads on the barrier path** (manage_entangled's `getHeader`,
  getRacyHeader in make_entangled, pinObjectInfo's read, is_suspect): **atomic, acquire**.
  Relaxed is not enough under RC11 or IMM (fix-rh-rlx, fix-rh-rlx-cp-rlx: the reader follows
  a forwarding pointer to a copy whose contents it is not guaranteed to see). Acquire pairs
  with the collector's CAS of the forwarding pointer (a full barrier, `__sync`).
- **The collector's header loads** in markAndAdd / relocateObject on objects a reader may
  CAS: **atomic; relaxed is enough** (fix-ch-plain: a race only under RC11).
- **`*opp = op_new` into r's field in concurrent mode: a release store** (fix-fs-rlx,
  fix-fs-plain fail under RC11 and IMM). It pairs with the reader's acquire load of the field
  (already acquire in PR 52, assign.c:227).
- Not checked here: what the compiler actually emits for the current plain loads, and whether
  other readers of the same headers (other barrier paths, CC) need the same.

## Runs

| what | command | result, time |
|---|---|---|
| Rocq build and check | `heavy-run --light --cores 1 --est "0 h 3 min +/- 0 h 3 min" a1word/rocq-all zsh -c 'make clean && make ROCQ="opam exec --switch=nml -- rocq compile"'` (in `rocq/`) | `check: OK`, 17 of 17 closed; 47 s and 84 s in two clean builds (light job, shared machine) |
| rocqchk | `opam exec --switch=nml -- rocqchk -o -Q . A1W A1W.P2Model A1W.Protocol A1W.Inv A1W.Runs A1W.Connect` (in `rocq/`, as a light job) | "Modules were successfully checked", Axioms: none |
| check.py | `heavy-run --light --cores 1 --est "0 h 12 min +/- 0 h 10 min" a1word/check-inv zsh -c "python3 check.py 3 6 inv > check-a3.log 2>&1; python3 check.py 4 6 inv > check-a4.log 2>&1"` | table above; the A=4 main exploration takes several minutes |
| GenMC | `heavy-run --light --cores 1 --est "0 h 3 min +/- 0 h 3 min" a1word/genmc zsh run.sh` (in `genmc/`) | `out/summary.txt`, `out/calibration.txt`, `out/*.out.txt`; the run of 2026-12-03 is kept in `genmc/results/` |

`rocq/P2Model.v` is a verbatim copy of `../parclear-route-p2/rocq/Model.v` (sha256
396ac577..., copied 2026-12-03 after that file gained the ghost fields `gcn` and `fw`);
`make check` compares the two and fails if P2's file changes again. The proof of `inv_step`
was developed case by case with scratch tooling outside this folder; `rocq/Inv.v` is the
assembled result and builds on its own.

## What remains (estimates)

- More than one reader and more than one object or field, readers on several processors
  (each with its counter): 2-3 days in Rocq, less in check.py.
- Concurrent collection in the Rocq model (its wait, marking, freeing): 1-2 days.
- Whole-run connection to P2 (a simulation: every protocol step is a P2 step or a stutter):
  3-5 days, mainly the copy against P2's `SGcCopy` premises.
- A weak-memory proof beyond GenMC's bounded runs (for example in iRC11 or gpfsl, in the
  style of the earlier review): weeks.
- The atomics in item 3 as a runtime change, with the same GenMC model run on the changed
  code's accesses and a run of the regression suite: about a day, plus the queue.

## How to check

```
cd proofs/parclear-route-a1word/rocq
make clean && make      # ROCQ="opam exec --switch=S -- rocq compile" picks a switch
# expect: "P2Model.v: same as ...", "closed under the global context: 17 of 17", "check: OK"
rocqchk -o -Q . A1W A1W.P2Model A1W.Protocol A1W.Inv A1W.Runs A1W.Connect
cd ../genmc && zsh run.sh        # GenMC v0.20.0; GENMC=path picks the binary
cd .. && python3 check.py 3 6 inv; python3 check.py 4 6 inv
```

No MPL program was run for this work.

## Files

- `rocq/Protocol.v`: the model. `rocq/Inv.v`: the invariant, its proof, the A1 theorems.
  `rocq/Runs.v`: concrete runs (main's failures; PR 52 runs showing the theorems are not
  vacuous: `fix_add_after_forwarding`, `fix_issue287_schedule`, `fix_waits`).
  `rocq/Connect.v`: the adds and pins as P2 steps. `rocq/Assumptions.v`,
  `rocq/assumptions.log`: Print Assumptions for all 17 theorems. `rocq/P2Model.v`: P2's model.
- `check.py`, `check-a3.log`, `check-a4.log`: the explicit-state cross-check.
- `genmc/a1word.c`, `genmc/dep-calibration.c`, `genmc/run.sh`, `genmc/out/`.
