# `proofs/fork31-public-remset/`: public remembered sets, release/acquire and the re-check (upstream PR 273)

**Upstream (MPLLang/mpl):** upstream PR 273 (open), with upstream PR 272 beside it and issue 274 open. **Fork PR
(SalazarEspitia/mpl):** [PR 31](https://github.com/SalazarEspitia/mpl/pull/31), branch `fix-public-remset-publish`
at ecef7ab9c (three commits, e7d505a75, 47b96f020, ecef7ab9c, on dc5ddf163). PR 272's copy is
[fork PR 30](https://github.com/SalazarEspitia/mpl/pull/30), modelled in
[`../fork30-foreach-public/`](../fork30-foreach-public/). **The crash in an MPL program:** class B of
[`findings/crash-family-2/`](../../findings/crash-family-2/).

A public remembered set is a list of chunks of 16-byte entries `{from, object}` that other processors append to
while a local collection walks it with no lock. On upstream `main` the entry and the list's pointers are published
with plain stores and read with plain loads, so a walker can read an entry whose `object` is set and whose `from`
is still 0 (the crash PR 273 fixes), or a chunk's memory from before its initialization; and the walk can leave a
chunk early and never come back to it, even under sequential consistency. PR 273 publishes the entry (`object`
last, release; the walkers acquire) and the list's pointers with release/acquire (commits 1 and 2), and re-checks
the chunks the walk left early (commit 3). This folder model-checks it in GenMC under RC11, TSO, ARMv8 and IMM
(writers, a join's append, the tracked and the popped walk) and exhaustively under sequential consistency (the
walk's logic). It shows that **with PR 273 the entry and the chunk are published correctly under the four models**
in every configuration tried; that **the re-check is complete** (every entry published and reachable when the
walk's last pass begins is visited, exactly once) in every configuration whose search completed, up to three
writers or a join with one or two writers; that **`main` has three holes in the walk, the third** (a join between
the walk's two loads) **not listed in the PR's text**, and PR 273 closes all three; and which orders are necessary.
It also shows what PR 273 leaves open: **a late writer's entry can still be read half-written, by
`HM_foreachPrivate`** after the list was popped (issue 274's window).

The written proof is in the author's private notes (not published); this README gives its model-to-code table and
its conclusions. Marks: **[V]** a tool's result here, or the code at the line given; **[I]** inferred.

## What is modelled, and how

The fix = ecef7ab9c; `main` = upstream ad125186b (the two files are the same there as at dc5ddf163, the PR's base).
Files under `runtime/gc/`: `cl.c` = `concurrent-list.c`, `rs.c` = `remembered-set.c`, `hhc.c` =
`hierarchical-heap-collection.c`. Line numbers are the fix's unless they say `main`.

| Model (`remset.c` function; `walk.py` label) | Fix | `main` |
|---|---|---|
| `store`: load `lastChunk` (S84) | `cl.c:84`, acquire | `:74`, plain |
| `store`: load frontier, limit (S90) | `:90` relaxed, `:91` plain | `:80`, plain |
| `store`: CAS frontier (S98) | `:98` | `:88` |
| `store`: write `from`, then `object` (S109) | `:107` plain, `:109` release | `:91`, one `memcpy` |
| `allocate`: first check (A24) | `:24`, acquire | `:16`, plain |
| `allocate`: init and zero the chunk | `:29` (`HM_initializeChunk`, `main` `chunk.c:90-112`), `:49` | `:21`, `:41` |
| `allocate`: second check, lock, third check (A54-A56) | `:54` acquire, `:55`, `:56` plain | `:44`-`:46` |
| `allocate`: store `firstChunk`, `nextChunk`, `lastChunk` (A58, A61, A63) | `:58`, `:61`, `:63`, release | `:48`, `:51`, `:53`, plain |
| `pop` | `:191-198`; NULL stores release | `:173-180` |
| `get_last` | `:200-206` | `:182-188` |
| `append`: take list 2 (J211-J216) | `:211-216` | `:193-198` |
| `append`: empty list 1 (J225, J226) | `:225`, `:226`, release | `:207`, `:208` |
| `append`: `retireChunk`, then `nextChunk` (J229, J230) | `:229` relaxed, `:230` release | `:211` `nextChunk`, then `:212` `retireChunk`, plain |
| `append`: `lastChunk` (J232) | `:232`, release | `:214` |
| `published` | `rs.c:24-26`, acquire | `object != 0`, plain (`:132`, `:82`, `:31`) |
| `visit` | the callback: `tryUnpinOrKeepPinned` reads `object` (`hhc.c:1563`) and `from` (`:1610`) | the same |
| `walk_tracked`: loads of `firstChunk` (W142, W155), `CC_getLastChunk` | `rs.c:142`, `:155` acquire; `:156` | `:108`, `:121`, `:122` |
| `walk_tracked`: first frontier load and scan (W165, W166) | `:165` relaxed, `:166` | `:131`, `:132` |
| `walk_tracked`: is the chunk fishy (W181-W183) | `:181` `nextChunk` acquire, `:182` `retireChunk` relaxed, `:183` frontier relaxed | `:137`: `retireChunk`, then `nextChunk`, plain; no frontier clause |
| `walk_tracked`: next chunk (W190) | `:190`, acquire | `:144`, plain |
| `check_fishy` (F113, F116, F121) | `:97-133` | `:63-99` |
| `walk_tracked`: the tail (W193, W196) | `:193-197`; with `TAIL30`, fork PR 30's line (36ce2e291) | `:147-151` |
| `walk_popped` | `:146-153`, `foreachInPoppedChunks` `:36-53` | `:112-119`, `HM_foreachPrivate` `:21-38` |
| `walk_private_after_pop` (`LATE`) | `:202-203`, then `HM_foreachPrivate` `:55-72` | the same code |

**`genmc/remset.c`** (GenMC v0.20.0): the list's writers, a join, the pop and both walks, with flags for `main` or
the fix, one weakened order at a time, and the scenario (its header lists them). Under `rc11` the plain accesses are
C non-atomic accesses (an unordered conflicting pair is reported as a race); under `tso`, `arm8` and `imm` they are
relaxed atomics (`-DHW`), since GenMC's hardware models keep plain stores more ordered than the hardware does (see
[`../ebr-genmc/`](../ebr-genmc/), its calibration). A pool chunk starts as garbage (recycled memory), so a reader not
ordered after the initialization sees garbage. Under `tso` GenMC runs with `-disable-ipr` (with in-place revisiting
it stops at its "unordered writes" warning, which `main`'s plain stores trigger). Scenarios: `e-` the entry (one
published chunk, two writers), `c-` the chunks (an empty list, two writers, one slot per chunk), `j-`, `j2-`, `j3-` a
join (with a writer into list 1; list 2's chunk allocated by a concurrent writer; the same into an empty list 1),
`w-` the walk (one free slot, two writers, a successor appended), `late-` a writer still storing after the walk's
pop, read by a later private walk.

**`sc/walk.py`** (Python 3): every interleaving of the writers, a join and one tracked walk under sequential
consistency, one shared access per step, breadth first (a failure comes with a shortest schedule). It keeps a
12-byte digest per state (BLAKE2b), so its searches are exhaustive on the assumption that no two states reached
share a digest (the odds against a collision are about 1e-16 at 3,000,000 states); a configuration with more than
3,000,000 states (`WALK_MAXSTATES`) is reported INCOMPLETE, not as a pass.

**Checks:**

- **E**: a visited entry has `from == BOGUS_OBJPTR` and a real `object` (the crash PR 273 fixes is `from == 0`).
- **G**: nobody acts on a chunk's memory from before its initialization (frontier, limit, `nextChunk`, `object`).
- **R**: a chunk that `append` gave a successor is marked fishy.
- **Q**: a chunk not marked fishy was scanned to its limit.
- **P**: every entry published and reachable when the last pass of `checkFishyChunks` began was visited. In
  `walk.py` from the global state; in `remset.c` through seq_cst `done` flags (`-DOBS`) that a writer sets after its
  store and the walker reads when a pass begins.
- No entry visited twice; `walk.py` also reports a deadlock.

Which run checks what: in `remset.c`, E, G and the double visit are asserted in every scenario, and R wherever the
tracked walk runs; Q only with `-DQCHK` (the `w-` rows, except `w-main-p` and `w-fix-no-c3-p`) and P only with
`-DOBS` (the `w-` rows and the `j-` rows; not the `e-`, `c-`, `j2-`, `j3-` and `late-` rows). So under GenMC a join
(`j-`) checks P and R, not Q. `walk.py` checks P, Q and R in every configuration, except that `-noq` switches Q off
and `-noqr` switches Q and R off.

## Results

Every result below was rerun from this folder on 2026-12-05 and matched the first run of 2026-12-04 (see "Reruns").

1. **The entry** [V]: `main` reads a half-written entry under ARMv8 and IMM and races under RC11; under TSO not when
   the copy writes `from` first (`e-main`), and under TSO too when it writes `object` first (`e-main-rev`). With the
   fix, no error under the four models, on the tracked and on the popped walk (`e-fix`, `e-fix-pop`, `e-fix-nw3`).
   Each side of the entry's release/acquire is necessary on ARMv8 and IMM (`e-fix-ent-st-rlx`, `e-fix-ent-ld-rlx`).
2. **The chunk** [V]: with the fix, writers and walkers never see a new chunk's memory before its initialization,
   through `nextChunk`, `lastChunk`, `firstChunk` and a join's append (`c-fix`, `c-fix-pop`, `c-fix-no156`, `j2-fix`,
   `j3-fix`); `main` fails G
   or E under ARMv8 and IMM and races under RC11 (`c-main`, `j2-main`). The release stores of `nextChunk` and
   `lastChunk` are necessary (`c-fix-next-st-rlx`, `c-fix-last-st-rlx`).
3. **The re-check** [V]: with the fix, in every completed configuration (below), no entry is visited twice and
   no deadlock is found, and: under sequential consistency P, Q and R hold, up to three writers or a join with one
   or two writers; under the four memory models P, Q and R hold for two writers and one three-writer shape
   (`w-fix-nw3`, 16,008 complete executions per model), and P and R for a join with one writer (the join rows do not
   check Q). Without commit 3's clause the hole comes back (`w-fix-no-c3`,
   `w-fix-no-c3-p`, `w-fix-no-c3-noq`).
4. **`main`'s three holes** [V], all under sequential consistency (`results/walk.txt` has the schedules): (1) past
   the frontier read first (`w-main`, Q, 15 steps; `w-main-noq`, P, 27 steps); (2) an entry claimed and not yet
   written when the walker reaches it (`w-main-claimed-noq`, P, 28 steps); (3) a join between the walk's two loads:
   `main` reads `retireChunk` then `nextChunk` and the append stores them in the other order, so the walker can read
   "not retired" and then a successor (`j-main`, Q, 12 steps; `j-main-noqr`, P, 29 steps). The PR's text lists the
   first two; the fix closes the third by reordering both sides (`rs.c:181-182`, `cl.c:229-230`), and either
   reorder alone is not enough (`j-fix-ret-first*`, `j-fix-next-first*` under SC; `j-fix-cond-ret-first`,
   `j-fix-app-next-first` fail R under the four models). Hole (3) needs an append to run during another processor's
   tracked walk of the same list; the callers read so far do the append and the walk on the same thread, so it was
   not shown reachable in MPL [I].
5. **Which orders are needed** [V]: necessary: the entry's release/acquire, the release stores of `nextChunk` and
   `lastChunk`, the acquire load at `rs.c:181` (relaxed, Q fails in `w-fix-w-next1-ld-rlx` and R in
   `j-fix-w-next1-ld-rlx`). The acquire loads at `rs.c:190` (the
   walk's next chunk) and `cl.c:84` (the writer's `lastChunk`) are needed under RC11 and IMM, not under GenMC's
   ARMv8 (an address dependency orders them: `c-fix-w-next2-ld-rlx`, `c-fix-s-last-ld-rlx`). Stronger than needed in
   the model: the `firstChunk` release/acquire pair, because the mutex taken at `rs.c:156` and in the pop already
   orders it (`c-fix-first-st-rlx`, `c-fix-w-first-ld-rlx` pass; without that mutex, `c-fix-no156*`, they fail);
   the acquire loads of `lastChunk` at `cl.c:24` and `:54` in `allocate`, whose value is compared and never
   dereferenced (`c-fix-a-last-ld-rlx` passes under the four models); and the release stores of NULL
   (`j-fix-null-st-rlx`, `j2-fix-null-st-rlx` pass).
6. **What stays open** [V]: `late-fix` fails like `late-main` (E under ARMv8 and IMM, a race under RC11, TSO passes):
   a writer that loaded `lastChunk` before the walk's pop stores after it, and a later collection's
   `HM_foreachPrivate` (plain loads, `rs.c:55-72`) visits its entry with `from` = 0. This is issue 274's window (a
   writer still holding a chunk after the pop), which PR 273 leaves to that issue; the walk it reaches through has
   plain loads in the fix too. It needs the writer to be held between its load of `lastChunk` and its store until
   the next collection's private walk reaches the chunk, so it is far rarer than the crash PR 273 fixes [I].

### GenMC: 196 runs, all as expected, and the three-writer row

`zsh genmc/run.sh` (49 configurations x 4 models; `results/genmc-summary.txt`). A cell: `ok` or the first failure
(`race` = RC11's non-atomic race; E, G, R, Q, P = the check that failed), with the number of complete executions
GenMC explored. The expected outcome of each cell is in `run.sh` (`expect=`); a cell that must fail is a witness, a
cell that must pass a check. An error run stops at its first error; an `ok` run explored every execution, those that would spin
counted as blocked (GenMC's spin-loop handling and the model's `__VERIFIER_assume`s).

| configuration | rc11 | tso | arm8 | imm |
|---|---|---|---|---|
| `e-main` | race (0) | ok (6) | E (1) | E (1) |
| `e-main-rev` | race (0) | E (1) | E (1) | E (1) |
| `e-main-pop` | race (0) | ok (30) | E (2) | E (2) |
| `e-fix` | ok (6) | ok (6) | ok (6) | ok (6) |
| `e-fix-pop` | ok (30) | ok (30) | ok (30) | ok (30) |
| `e-fix-nw3` | ok (24) | ok (24) | ok (24) | ok (24) |
| `e-fix-ent-st-rlx` | race (1) | ok (6) | E (1) | E (1) |
| `e-fix-ent-ld-rlx` | race (1) | ok (6) | E (1) | E (1) |
| `c-main` | race (0) | ok (258) | E (3) | E (3) |
| `c-fix` | ok (170) | ok (170) | ok (170) | ok (170) |
| `c-fix-pop` | ok (362) | ok (362) | ok (362) | ok (362) |
| `c-fix-ptrs-rlx` | race (3) | ok (170) | G (3) | G (3) |
| `c-fix-first-st-rlx` | ok (170) | ok (170) | ok (170) | ok (170) |
| `c-fix-next-st-rlx` | race (3) | ok (170) | G (3) | G (3) |
| `c-fix-last-st-rlx` | race (41) | ok (170) | G (41) | G (41) |
| `c-fix-w-first-ld-rlx` | ok (170) | ok (170) | ok (170) | ok (170) |
| `c-fix-w-next1-ld-rlx` | ok (202) | ok (170) | ok (202) | ok (202) |
| `c-fix-w-next2-ld-rlx` | race (3) | ok (170) | ok (170) | G (3) |
| `c-fix-s-last-ld-rlx` | race (41) | ok (170) | ok (170) | G (41) |
| `c-fix-a-last-ld-rlx` | ok (170) | ok (170) | ok (170) | ok (170) |
| `c-fix-pop-first-st-rlx` | ok (362) | ok (362) | ok (362) | ok (362) |
| `c-fix-pop-w-first-ld-rlx` | ok (362) | ok (362) | ok (362) | ok (362) |
| `c-fix-no156` | ok (114) | ok (114) | ok (114) | ok (114) |
| `c-fix-no156-first-st-rlx` | race (1) | ok (114) | G (1) | G (1) |
| `c-fix-no156-w-first-ld-rlx` | race (1) | ok (114) | ok (114) | G (1) |
| `j-main` | race (0) | R (7) | E (3) | E (3) |
| `j-fix` | ok (64) | ok (64) | ok (64) | ok (64) |
| `j-fix-notail` | ok (50) | ok (50) | ok (50) | ok (50) |
| `j-fix-cond-ret-first` | R (7) | R (7) | R (7) | R (7) |
| `j-fix-app-next-first` | R (7) | R (7) | R (7) | R (7) |
| `j-fix-w-next1-ld-rlx` | R (7) | ok (64) | R (7) | R (7) |
| `j-fix-app-st-rlx` | R (7) | ok (64) | R (7) | R (7) |
| `j-fix-null-st-rlx` | ok (64) | ok (64) | ok (64) | ok (64) |
| `j2-main` | race (0) | ok (20) | E (7) | G (6) |
| `j2-fix` | ok (17) | ok (17) | ok (17) | ok (17) |
| `j2-fix-app-st-rlx` | race (6) | ok (17) | ok (20) | G (6) |
| `j2-fix-null-st-rlx` | ok (17) | ok (17) | ok (17) | ok (17) |
| `j3-fix` | ok (9) | ok (9) | ok (9) | ok (9) |
| `j3-fix-app-st-rlx` | ok (9) | ok (9) | ok (9) | ok (9) |
| `w-main` | race (0) | Q (1) | E (1) | E (1) |
| `w-main-p` | race (0) | P (2) | E (1) | E (1) |
| `w-fix` | ok (66) | ok (66) | ok (66) | ok (66) |
| `w-fix-notail` | ok (52) | ok (52) | ok (52) | ok (52) |
| `w-fix-no-c3` | Q (1) | Q (1) | Q (1) | Q (1) |
| `w-fix-no-c3-p` | P (2) | P (2) | P (2) | P (2) |
| `w-fix-w-next1-ld-rlx` | Q (1) | ok (66) | Q (1) | Q (1) |
| `w-fix-pre1-cap2` | ok (66) | ok (66) | ok (66) | ok (66) |
| `late-main` | race (0) | ok (5) | E (2) | E (2) |
| `late-fix` | race (0) | ok (5) | E (2) | E (2) |

`-notail` is the walk without fork PR 30's tail (the model stops the walk where `main` dereferences NULL and checks
nothing after); `-pop` the popped walk; `site-rlx` one release or acquire of the fix weakened to relaxed (the flags
are in `remset.c`'s header).

The three-writer walk rows run apart (`RS_SLOW=1`; `results/genmc-summary-slow.txt`):

| configuration | rc11 | tso | arm8 | imm | status |
|---|---|---|---|---|---|
| `w-fix-nw3` (three writers, a chunk with one free slot) | ok (16008) | ok (16008) | ok (16008) | ok (16008) | complete |
| `w-fix-empty-nw3` (three writers, an empty list) | none | none | none | none | **no result**: stopped after 15 minutes under rc11 and tso on 2026-12-04, with no verdict; not rerun |
| `w-fix-nw3-cap2` (three writers, two slots per chunk) | none | none | none | none | **no result**: never run under GenMC |

Expectations changed after the first run (2026-12-04), each for a reason that the runs then confirmed:

- `c-fix-first-st-rlx`, `c-fix-w-first-ld-rlx`, `j3-fix-app-st-rlx`: expected to fail, pass everywhere: the mutex
  taken at `rs.c:156` orders the chunk before the walker. Rows `c-fix-no156*` were added to show it.
- `c-fix-w-next2-ld-rlx`, `c-fix-s-last-ld-rlx`: expected to fail under arm8, pass there: GenMC's arm8 orders a load
  before the loads through the address it returned (as in `../parclear-route-a1word/genmc/dep-calibration.c`); imm
  and rc11 do not.
- `j-fix-app-st-rlx`: expected to pass, fails R: with a relaxed store of `nextChunk` nothing orders the retired flag
  before it.
- tso: the first run stopped three rows at GenMC's "unordered writes" warning; tso now runs with `-disable-ipr`.

### Sequential consistency (`sc/walk.py`): 26 configurations, 24 complete and as expected, 2 incomplete

`zsh sc/run.sh`; `results/walk.txt` has every line and the shortest failing schedules. Naming: `w-` writers only,
`j-` with a join; `-noq`, `-noqr` switch checks Q and R off so that P is the one that fails; `-notail` is the walk
without fork PR 30's tail.

| configuration | kind | result | states | shortest failing schedule |
|---|---|---|---|---|
| `w-main` | witness | fails Q | 941 | 15 steps |
| `w-main-noq` | witness | fails P | 2,910 | 27 steps |
| `w-main-claimed-noq` | witness | fails P | 2,181 | 28 steps |
| `w-fix-no-c3` | witness | fails Q | 946 | 15 steps |
| `w-fix-no-c3-noq` | witness | fails P | 2,758 | 26 steps |
| `w-fix` | check | ok | 3,664 |  |
| `w-fix-notail` | check | ok | 2,956 |  |
| `w-fix-empty` | check | ok | 16,144 |  |
| `w-fix-pre1-cap2` | check | ok | 3,829 |  |
| `w-fix-nw3` | check | ok | 596,820 |  |
| `w-fix-nw3-cap2` | check | ok | 47,178 |  |
| `w-fix-empty-nw3` | check | **incomplete**: no failure in the first 3,000,000 states (to depth 47) | 3,000,001 |  |
| `w-fix-pre1-cap2-nw3` | check | ok | 285,897 |  |
| `j-main` | witness | fails Q | 396 | 12 steps |
| `j-main-noqr` | witness | fails P | 2,244 | 29 steps |
| `j-main-nowriter-noqr` | check | ok | 235 |  |
| `j-fix` | check | ok | 1,755 |  |
| `j-fix-notail` | check | ok | 1,508 |  |
| `j-fix-ret-first` | witness | fails Q | 581 | 14 steps |
| `j-fix-ret-first-noqr` | witness | fails P | 2,140 | 30 steps |
| `j-fix-next-first` | witness | fails Q | 489 | 13 steps |
| `j-fix-next-first-noqr` | witness | fails P | 2,169 | 29 steps |
| `j-fix-nw2` | check | ok | 87,289 |  |
| `j-fix-cap1` | check | **incomplete**: no failure in the first 3,000,000 states (to depth 70) | 3,000,001 |  |
| `j-fix-empty1` | check | ok | 4,092 |  |
| `j-fix-l2writer` | check | ok | 39,552 |  |

The two incomplete rows are not passes. Of the two three-writer shapes that have no GenMC result, `w-fix-nw3-cap2`
is complete under sequential consistency (47,178 states, ok), while `w-fix-empty-nw3` is incomplete here too: that
shape (three writers into an empty list) has no complete check in either tool.

## Assumptions

- **No reuse of a chunk while a writer holds it.** A chunk a failed link frees, or a popped chunk, never comes back
  as a list's chunk in the models. Reuse is issue 274.
- **One entry size.** Every `CC_storeInConcListWithPurpose` call stores 16 bytes (`rs.c:17` is the only caller at
  ad125186b) [V, code].
- **One walker per list at a time, and no pop of a list during its tracked walk.** The tracked walk is a local
  collection on the heaps in its own scope, and that scope stops above any heap with a concurrent collection
  (`hhc.c:176-199`, `:255-257`) [V, code]; that no other thread pops or joins those heaps meanwhile is read from the
  callers [I].
- **Fair scheduling for termination:** a writer between its claim and its store eventually runs; the checkers treat
  the spin as a blocked step.
- **GenMC's models** are RC11, TSO, ARMv8 and IMM as GenMC v0.20.0 implements them, with the plain accesses as
  relaxed atomics under the three hardware models.

## What the models leave out

- The objects the entries point to, the pin protocol, and what a missed entry costs the collection.
- Chunk reclamation and reuse, EBR, the block allocator, and the private list's own stores into a popped chunk
  while a late writer's CAS may still land there (issue 274).
- The compiler: the models take the source's order of accesses within a thread.
- Sizes: at most three writers, two lists, one join, chunks of one to three slots, one walk; two shapes of
  `walk.py` only to 3,000,000 states, and two three-writer shapes without a GenMC result. No proof for arbitrary
  sizes.
- The split 16-byte store on x86-64 (`main`'s remaining exposure there, which the PR's text discusses).
- No MPL program was run for this folder; the crash in a program is class B of `findings/crash-family-2/`.

## How to run

Python 3 (no packages), zsh, GenMC v0.20.0.

```
zsh genmc/run.sh                                               # 196 runs, the four models side by side (4 cores): under 1 min
RS_SLOW=1 RS_TIMEOUT=60m RS_NTHREADS=2 zsh genmc/run.sh 'w-fix-nw3$'   # the three-writer row, 8 cores: about 4 min
python3 genmc/table.py genmc/out/summary.txt genmc/out/summary-slow.txt   # the tables above
zsh sc/run.sh                                                  # walk.py's 26 configurations, one core: 9 to 18 min
python3 sc/table.py sc/out/walk.txt
zsh genmc/smoke.sh arm8 -DFIX -DNW=2 -DCAP=1 -DQCHK -DOBS -DTAIL30   # one GenMC run by hand
```

`GENMC` names the GenMC binary (default `genmc`); `RS_TIMEOUT` caps each run (default `15m`; needs `timeout` or
`gtimeout`); `RS_NTHREADS` is GenMC's `-nthreads`; `WALK_MAXSTATES` is `walk.py`'s state cap. `zsh genmc/run.sh
NAME-REGEX` runs some configurations; `RS_SLOW=1` without a regex also starts the two unfinished three-writer rows.
Outputs go to `genmc/out/` and `sc/out/` (not kept in the repository); compare them with `results/` (the timings
differ).

### Reruns (2026-12-05)

From this folder, nothing reused from the first run, on a shared machine (macOS arm64; the wall-time column also gives the
most cores other jobs used while it ran):

| command | result against the record of 2026-12-04 | wall time |
|---|---|---|
| `zsh genmc/run.sh` (GenMC v0.20.0, fab5bba) | 196 of 196 as expected; verdicts, execution and blocked counts identical | 15 s (other jobs used up to 3 cores) |
| `RS_SLOW=1 RS_TIMEOUT=60m RS_NTHREADS=2 zsh genmc/run.sh 'w-fix-nw3$'` | 4 of 4 ok, 16,008 executions and 257,106 blocked each: identical | 232 s (other jobs used up to 3 cores); per model 54 s (rc11), 48 s (tso), 157 s (arm8), 231 s (imm) |
| `zsh genmc/smoke.sh arm8 -DFIX -DNW=2 -DCAP=1 -DQCHK -DOBS -DTAIL30`, after `smoke.sh` was changed to find `timeout` or `gtimeout` as `run.sh` does | no errors, 66 complete executions and 532 blocked, as `w-fix` under arm8 in `results/genmc-summary.txt`; the same with neither command on the PATH | under 1 s |
| `zsh sc/run.sh` (Python 3.15.2) | 26 configurations: 24 as expected, the same 2 incomplete at 3,000,000 states; `sc/out/walk.txt` byte-identical (every state count, depth and schedule) | 534 s (other jobs used up to 10 cores) |

## Files

| File | What |
|---|---|
| `genmc/remset.c` | the GenMC model; its header lists the flags and scenarios |
| `genmc/run.sh`, `genmc/table.py`, `genmc/smoke.sh` | every configuration with its expected outcome; the tables; one run by hand |
| `sc/walk.py`, `sc/run.sh`, `sc/table.py` | the exhaustive SC check, its runner, its table |
| `results/genmc-summary.txt`, `results/genmc-summary-slow.txt` | one line per GenMC run |
| `results/walk.txt` | `walk.py`'s output, with the shortest failing schedules |

## Review status

- **Machine-checked:** the 196 GenMC runs, the three-writer row and the 24 complete `walk.py` configurations above;
  model-checked within those bounds, not a proof. The link between the models and the C code is the table above,
  read by hand.
- **Independent review (2026-12-05):** the folder's claims were checked against its outputs and the code (every
  table cell against `results/`, the cited commits); an earlier check had already narrowed one statement (the
  three-writer shape into an empty list is incomplete in both tools). The review ran the README's `smoke.sh`
  command as then written, which failed (the script was not executable and needed `timeout`; both fixed, and the
  command rerun, above). Its findings were applied the same day: which acquire loads are needed (result 5), which
  checks each GenMC scenario makes ("Checks", result 3), and the rows named in result 2.
- **Not reviewed by the maintainers.**

---

I used AI coding assistants (large language models) to help make the models and write this text. I've verified them myself and reviewed them.
