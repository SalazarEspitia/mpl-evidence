# `proofs/fork30-foreach-public/`: `HM_foreachPublic`'s walk against chunks appended during it (upstream PR 272)

**Upstream (MPLLang/mpl):** upstream PR 272 (open), with upstream PR 273 beside it. **Fork PR
(SalazarEspitia/mpl):** [PR 30](https://github.com/SalazarEspitia/mpl/pull/30), branch
`fix-foreach-public-appended` at 36ce2e291; PR 273's copy is [fork PR 31](https://github.com/SalazarEspitia/mpl/pull/31)
at ecef7ab9c, whose own models are in [`../fork31-public-remset/`](../fork31-public-remset/). **The crash in an MPL
program:** class A of [`findings/crash-family-2/`](../../findings/crash-family-2/).

A local collection walks each public remembered set with `HM_foreachPublic`, while other processors keep adding
entries and chunks to it. On upstream `main`, when a chunk is appended during the walk, the walk's end
(`remembered-set.c:147-150`) steps to `chunk->nextChunk` with `chunk` NULL. Upstream PR 272 goes on from the last
chunk scanned instead. In an exhaustive check of the walk's logic over sequentially consistent interleavings (up
to three writers, a join's append and two walks) and in GenMC under RC11, TSO, ARMv8 and IMM (one writer, two
chunks), this folder shows that **`main` dereferences NULL** whenever a chunk is appended during the walk; that
**PR 272 removes it** and adds no state at the walk's end that `main`'s non-crashing walks don't have; that **the
walk is still not complete with PR 272 alone** (an entry in a chunk that got a successor during the walk can be
missed, as on `main`); and that **with PR 272 and PR 273's walk logic together the walk visits every entry it must,
at most once**. PR 273 without PR 272 still crashes. Completeness is checked under sequential consistency only;
GenMC checks the safety assertions and that the one entry complete before the walk is visited.

The written proof is in the author's private notes (not published); this README gives its model-to-code table and
its conclusions. Marks: **[V]** checked by a tool (the commands are under "How to run") or read in the code at the
line given; **[I]** inferred.

## What is modelled, and how

Code: upstream `main` ad125186b, under `runtime/gc/`: `rs.c` = `remembered-set.c`, `cl.c` = `concurrent-list.c`.
PR 272 = 36ce2e291 (`rs.c:148-155` there). PR 273 = ecef7ab9c (its walk's fishy condition and the appender's order;
its atomics are GenMC's `-DP273`).

**`check.py`** (Python 3): an exhaustive breadth-first search over sequentially consistent interleavings, one shared
access per step except where a step is under the mutex and nothing outside it can see the difference (noted). A
state: the chunks (slots, frontier, `nextChunk`, `retireChunk`), the list (`firstChunk`, `lastChunk`, the mutex's
holder), each writer, the appender, the walker (its fishy array and visited set). Variants (`--variant`): `main`;
`fix` (PR 272); `p273` (PR 273's logic without PR 272); `both`.

| step | code (ad125186b) | what it does |
|---|---|---|
| writer `W0` | `cl.c:74` | `chunk = concList->lastChunk` |
| writer `W1` | `cl.c:75-85` | chunk NULL, or read `frontier`; no room: allocate |
| writer `W2` | `cl.c:87-88` | CAS on `frontier`; fails: again from `W0` |
| writer `W3` | `cl.c:91` | `memcpy` of the entry (one word in the model) |
| writer `A0` | `cl.c:16`, `:44` | the two checks of `lastChunk` without the mutex (one step: only local work between them) |
| writer `A3` | `cl.c:21-49` | lock; `lastChunk` changed: unlock, return; else a fresh zeroed chunk, and `firstChunk` if the list is empty (the new chunk is local until `A4b`) |
| writer `A4b` | `cl.c:50-52` | `lastChunk->nextChunk = chunk` |
| writer `A4c` | `cl.c:53-56` | `concList->lastChunk = chunk`; unlock |
| appender `P0` | `cl.c:205-209` | lock; empty list: `firstChunk` |
| appender `P1`, `P2` | `cl.c:211-212` | `nextChunk`, then `retireChunk` (`main`); PR 273: `retireChunk`, then `nextChunk` |
| appender `P3` | `cl.c:214-216` | `lastChunk`; unlock |
| walker `K0` | `rs.c:108` | `firstChunk == NULL`: return |
| walker `K1` | `rs.c:121` | `chunk = firstChunk` (`rs.c:122`, `CC_getLastChunk`, has no effect under SC; GenMC has it) |
| walker `I0` | `rs.c:130-131` | `p = start`, read `frontier` |
| walker `I1` | `rs.c:132-136` | read the entry's `object`; 0: stop; else visit, next |
| walker `I2`, `I3` | `rs.c:137` | `retireChunk`, then `nextChunk == NULL` (short-circuit); PR 273: `nextChunk`, `retireChunk`, `p < frontier` (`I3b`) |
| walker `I4` | `rs.c:144` | `chunk = chunk->nextChunk`; NULL: `checkFishyChunks` |
| walker `F0` | `rs.c:72-79` | a pass begins at the last fishy chunk; read `frontier` |
| walker `F1` | `rs.c:82-86` | read the entry; visit |
| walker `F2` | `rs.c:87-97` | reload `frontier`; past `p`: again; else record the position, next fishy chunk, another pass if any changed |
| walker `G` | `rs.c:147-148` | `CC_getLastChunk` (needs the mutex free); compare with the last fishy chunk |
| walker crash | `rs.c:149-150` | `main`, PR 273 alone: `chunk->nextChunk` with `chunk` NULL (S1) |
| walker `G1` | PR 272 `rs.c:154` | `chunk = last fishy chunk's nextChunk` |
| walker `P` | `rs.c:153-157` | the walk has ended (C1, C0 checked here); pop under the mutex |

Ghost state: the entries complete and reachable when the last pass began (C1) and when the walk began (C0); the
chunks scanned and not made fishy (`--c1 nonfishy`); rounds, passes and entries visited in re-checks (`--cost`).

Properties (`check.py`'s docstring has them in full):

- **S1** no NULL dereference at `rs.c:149-150`; **S2** no entry visited twice (over both walks with `--walks 2`);
  **I1** at `rs.c:146` the last fishy chunk is the last chunk scanned.
- **C1** at the walk's end, every entry complete in a chunk reachable from `firstChunk` when the walk's last pass over
  the fishy chunks began has been visited. `--c1 nonfishy` allows (and counts) a miss only inside a chunk the walk
  scanned and did not make fishy: `main`'s own hole, which PR 273 closes. **C0** (`--c0`) every entry complete and
  reachable when the walk began has been visited.
- **E** (`run.sh`, with `--dump-ends`) the states in which PR 272's walks end are states in which `main`'s walks end
  (`main` with the NULL dereference taken as the walk's end, `--no-s1`).
- **D** no deadlock; with `--live`, from every reachable state the walk can still end (it can, not it must: if the
  writers never stop, nothing bounds the walk).
- **cost** (`--cost`) passes <= rounds + entries visited in `checkFishyChunks`; rounds <= chunks; fishy <= chunks.

**`genmc/walk.c`** (GenMC v0.20.0): the walk against one writer that stores two entries: the first fills the list's
only chunk Z, the second finds Z full, appends a chunk Y and stores into it. Before the writer prepares it, Y holds
what a reused block holds (a stale frontier, stale entries, a stale `nextChunk`). Asserts: the NULL dereference;
every chunk reached is Z or Y; every entry visited is a real one, visited once; PR 272's load is not NULL; the entry
complete before the walk is visited. Columns: `rc11` (plain accesses are C non-atomic accesses: data races are
reported) and `rc11hw`, `tso`, `arm8`, `imm` (`-DHW`: plain accesses are relaxed atomics, what the hardware does
with the plain loads and stores as compiled; the asserts on values do the checking). Executions that would spin in
`checkFishyChunks` on an entry being written are dropped (`__VERIFIER_assume`). The flags are in `walk.c`'s header.

## Results

Every result below was rerun from this folder on 2026-12-05 and matched the first run of 2026-12-04, apart from the
row `both-c0-2w-pre0`, which was added on 2026-12-05 (see "Reruns").

1. **`main` dereferences NULL** whenever a chunk is appended during the walk (S1 fails) [V]: `check.py` rows
   `main-1w` (shortest run: 19 steps), `main-2w` (18), `main-app` (13); GenMC `main` under all five columns (a race
   on `main`'s plain frontier load under `rc11`, the NULL dereference under the other four).
2. **PR 272 closes it** [V]: with `--variant fix`, S1, S2, I1 and D hold in every configuration, and PR 272's load
   never returns NULL. A missed entry lies only in a chunk the walk did not make fishy (`--c1 nonfishy`).
3. **PR 272 adds no end state** [V]: rows `ends-*`, the states at the walk's end with PR 272 are exactly those of
   `main`'s non-crashing walks (75; 3,463; 19,901; 1,094 in the four shapes).
4. **The walk is not complete on `main`, with or without PR 272** [V]: C1 and C0 fail inside chunks that got a
   successor (`fix-strict-1w`, `fix-c0-2w`, `main-strict-nos1`, `fix-app-strict`). PR 273's logic closes it:
   with `--variant both`, S1, S2, I1, C1 and no deadlock hold in all 14 `both` rows; C0 holds in the three rows
   that check it (`both-1w-k3`, `both-2w-k2-c0`, and `both-c0-2w-pre0`, the shape of the C0 witness `fix-c0-2w`);
   D with `--live` holds in the three rows that check it (`both-1w-k3`, `both-2w-k2`, `both-2w-k2-cap1`). PR 273
   without PR 272 still crashes (`p273-1w`).
5. **Memory orders** [V]: PR 272's new load is ordered by the list's mutex under RC11, TSO, ARMv8 and IMM, whether
   it is an acquire, relaxed or plain load (`fix272-nohop*`, `both-cont-*`). Without PR 273, `main`'s own unordered
   accesses remain (`fix272`, `main-nos1`: a race under RC11, a stale entry visited under `rc11hw`, ARMv8 and IMM).
   With both, no race and no error (`both`). Taking the list's last chunk without the mutex (`both-nolock`, a
   control, not a proposal) breaks PR 272's load.

### `check.py`: 40 rows, all as expected

`zsh run.sh full`; `results/summary.txt` has every line, `results/traces/` the shortest run to each failure. Every
search is exhaustive within its configuration (none reached the 40,000,000-state cap). A witness must fail; a check
must pass. Configuration: `cap` entries per chunk, `writers`, `k` entries each writer stores, `pre` entries in the
list at the start (-1: an empty list), `appender` (a join appending a one-chunk list with that many entries),
`walks`.

| row | kind | result | configuration |
|---|---|---|---|
| `ends-1w3` | check E | walk-end states: `main` 75, PR 272 75, only with PR 272 0, only on `main` 0 | cap 2, writers 1, k 3, pre 1 |
| `ends-2w2` | check E | 3,463 and 3,463; 0 and 0 | cap 2, writers 2, k 2, pre 1 |
| `ends-2w2cap1` | check E | 19,901 and 19,901; 0 and 0 | cap 1, writers 2, k 2, pre 1 |
| `ends-2w1app` | check E | 1,094 and 1,094; 0 and 0 | cap 2, writers 2, k 1, pre 1, appender 1 |
| `main-1w` | witness | FAIL S1, 19 steps | `main` cap 2, writers 1, k 2, pre 1 |
| `main-2w` | witness | FAIL S1, 18 steps | `main` cap 2, writers 2, k 2, pre 1 |
| `main-app` | witness | FAIL S1, 13 steps | `main` cap 2, writers 1, k 1, pre 1, appender 1 |
| `p273-1w` | witness | FAIL S1, 18 steps | `p273` cap 2, writers 1, k 2, pre 1 |
| `fix-strict-1w` | witness | FAIL C1, 24 steps | `fix` cap 2, writers 1, k 2, pre 1 |
| `fix-1w-k3` | check | PASS, 3,104 states; 23 walk ends with a miss in a non-fishy chunk | `fix` cap 2, writers 1, k 3, pre 1, `--cost --live --c1 nonfishy` |
| `fix-2w-k2` | check | PASS, 128,586 states; 1,136 such walk ends | `fix` cap 2, writers 2, k 2, pre 1, `--live --c1 nonfishy` |
| `fix-2w-k2-cap1` | check | PASS, 2,508,132 states; 28,154 | `fix` cap 1, writers 2, k 2, pre 1, `--cost --live --c1 nonfishy` |
| `fix-2w-k2-empty` | check | PASS, 64,100 states; 712 | `fix` cap 2, writers 2, k 2, pre -1, `--c1 nonfishy` |
| `fix-2w-app` | check | PASS, 41,251 states; 166 | `fix` cap 2, writers 2, k 1, pre 1, appender 1, `--c1 nonfishy` |
| `fix-1w-walks2` | check | PASS, 5,199 states; 27 | `fix` cap 2, writers 1, k 3, pre 1, walks 2, `--c1 nonfishy` |
| `fix-2w-walks2` | check | PASS, 326,335 states; 2,424 | `fix` cap 2, writers 2, k 2, pre 1, walks 2, `--c1 nonfishy` |
| `fix-c0-1w` | check | PASS, 14,281 states | `fix` cap 2, writers 1, k 4, pre 1, `--only-c0` |
| `fix-c0-2w` | witness | FAIL C0, 27 steps | `fix` cap 2, writers 2, k 2, pre 0, `--only-c0` |
| `main-nos1-1w` | check | PASS, 1,706 states; 15 | `main` cap 2, writers 1, k 3, pre 1, `--no-s1 --c1 nonfishy` |
| `main-nos1-2w` | check | PASS, 106,626 states; 1,136 | `main` cap 2, writers 2, k 2, pre 1, `--no-s1 --c1 nonfishy` |
| `main-strict-nos1` | witness | FAIL C1, 24 steps | `main` cap 2, writers 1, k 2, pre 1, `--no-s1` |
| `both-1w-k3` | check | PASS, 3,820 states | `both` cap 2, writers 1, k 3, pre 1, `--c0 --cost --live` |
| `both-2w-k2` | check | PASS, 89,083 states | `both` cap 2, writers 2, k 2, pre 1, `--live` |
| `both-2w-k2-c0` | check | PASS, 159,811 states | `both` cap 2, writers 2, k 2, pre 1, `--c0` |
| `both-c0-2w-pre0` | check | PASS, 98,860 states | `both` cap 2, writers 2, k 2, pre 0, `--c0` (the shape of `fix-c0-2w`) |
| `both-2w-k2-cap1` | check | PASS, 1,546,472 states | `both` cap 1, writers 2, k 2, pre 1, `--cost --live` |
| `both-2w-k2-empty` | check | PASS, 50,391 states | `both` cap 2, writers 2, k 2, pre -1 |
| `both-2w-app` | check | PASS, 23,965 states | `both` cap 2, writers 2, k 1, pre 1, appender 1 |
| `both-1w-walks2` | check | PASS, 4,323 states | `both` cap 2, writers 1, k 3, pre 1, walks 2 |
| `both-2w-walks2` | check | PASS, 246,377 states | `both` cap 2, writers 2, k 2, pre 1, walks 2 |
| `fix-app-strict` | witness | FAIL C1, 23 steps | `fix` cap 3, writers 1, k 1, pre 1, appender 1 |
| `both-app-cap3` | check | PASS, 10,843 states | `both` cap 3, writers 2, k 1, pre 1, appender 1 |
| `fix-3w-k1` | check | PASS, 351,147 states; 1,638 | `fix` cap 1, writers 3, k 1, pre 1, `--c1 nonfishy` |
| `both-3w-k1` | check | PASS, 247,646 states | `both` cap 1, writers 3, k 1, pre 1 |
| `fix-3w-k1-cap2` | check | PASS, 62,802 states; 285 | `fix` cap 2, writers 3, k 1, pre 1, `--c1 nonfishy` |
| `both-3w-k1-cap2` | check | PASS, 48,954 states | `both` cap 2, writers 3, k 1, pre 1 |
| `fix-2w-k3` | check | PASS, 3,722,012 states; 37,044 | `fix` cap 2, writers 2, k 3, pre 1, `--c1 nonfishy` |
| `both-2w-k3` | check | PASS, 1,947,519 states | `both` cap 2, writers 2, k 3, pre 1 |
| `fix-2w-k2-app` | check | PASS, 2,814,373 states; 24,552 | `fix` cap 2, writers 2, k 2, pre 1, appender 1, `--c1 nonfishy` |
| `both-2w-k2-app` | check | PASS, 1,322,205 states | `both` cap 2, writers 2, k 2, pre 1, appender 1 |

In the `--c1 nonfishy` rows the figure after the state count is the number of walk ends with an entry missed in a
chunk the walk scanned and did not make fishy: the hole that PR 273 closes. The last eight rows are `run.sh full`'s
additions to `run.sh quick`.

### GenMC: 55 runs, all as expected

`zsh genmc/run.sh`; `results/genmc-summary.txt`. A cell: the error and the line of `walk.c` it is at, or "ok" with
the number of complete executions. Line 183: a race on `main`'s plain frontier load; 159: a stale entry visited; 246:
`main`'s NULL dereference; 241: PR 272's load returned NULL.

| configuration | kind | `rc11` | `rc11hw` | `tso` | `arm8` | `imm` |
|---|---|---|---|---|---|---|
| `main` | witness | race :183 | :246 | :246 | :246 | :246 |
| `main-nos1` (`main`, the NULL dereference's executions dropped) | witness, except `tso` | race :183 | :159 | ok (12) | :159 | :159 |
| `p273` | witness | :246 | :246 | :246 | :246 | :246 |
| `fix272` | witness, except `tso` | race :183 | :159 | ok (14) | :159 | :159 |
| `fix272-nohop` (Y reached only through PR 272's load) | check, except `rc11` | race :183 | ok (4) | ok (4) | ok (4) | ok (4) |
| `fix272-nohop-rlx` (that load relaxed) | check, except `rc11` | race :183 | ok (4) | ok (4) | ok (4) | ok (4) |
| `both` (PR 272 and PR 273) | check | ok (10) | ok (10) | ok (10) | ok (10) | ok (10) |
| `both-cont-rlx` | check | ok (10) | ok (10) | ok (10) | ok (10) | ok (10) |
| `both-cont-plain` | check | ok (10) | ok (10) | ok (10) | ok (10) | ok (10) |
| `both-nolock` (control: `CC_getLastChunk` without the mutex) | witness | :241 | :241 | :241 | :241 | :241 |
| `both-nolock-rlx` | witness | :241 | :241 | :241 | :241 | :241 |

Each GenMC run takes well under a second; an error run stops at its first error, an "ok" run explored every
execution that was not dropped.

## Assumptions and what the models leave out

- Sizes: up to 3 writers, 4 entries per writer, chunks of 1 to 3 entries, one appended list, two walks in
  `check.py`; one writer, two chunks and one walk in GenMC. No proof for arbitrary sizes.
- An entry is one word: the two-word entry and its publication are PR 273's subject
  ([`../fork31-public-remset/`](../fork31-public-remset/)).
- The callbacks: an entry is "visited", nothing more.
- Chunk reuse, and the free of the popped chunks (issue 274's subject).
- C1 and C0 are checked under sequential consistency only (`check.py`); GenMC checks the safety asserts and that the
  one entry complete before the walk is visited.
- No concurrent pop of the list being walked: a tracked walk is a local collection on heaps in its own scope, and
  that scope stops above any heap with a concurrent collection; that no other thread pops or joins those heaps
  meanwhile is read from the callers [I].
- Termination is not bounded when writers never stop (D with `--live` says only that the walk can still end).

## How to run

Python 3 (no packages), zsh, GenMC v0.20.0.

```
zsh run.sh quick        # the 32 rows without the largest; out/summary.txt
zsh run.sh full         # all 40 rows: about 1 min; the largest configuration has 3.7 million states
zsh genmc/run.sh        # 55 GenMC runs: a few seconds; genmc/out/summary.txt
python3 check.py --variant fix --writers 2 --k 2 --cap 2 --pre 1 --c1 nonfishy    # one configuration
```

`python3 check.py -h` lists the options. `GENMC` names the GenMC binary (default `genmc`); `F30_TIMEOUT` caps each
run (default `10m`; needs `timeout` or `gtimeout`). Outputs go to `out/` and `genmc/out/` (not kept in the
repository); compare them with `results/` (the timings differ).

### Reruns (2026-12-05)

From this folder, nothing reused from the first run, on a shared machine (macOS arm64; the wall-time column also gives the
most cores other jobs used while it ran):

| command | result against the record of 2026-12-04 | wall time |
|---|---|---|
| `zsh run.sh full` (Python 3.15.2) | 39 of 39 as expected; every state count, walk-end count and trace identical (apart from the label `PR 272`, renamed from the first run's, and the timings) | 66 s (other jobs used up to 10 cores) |
| `zsh genmc/run.sh` (GenMC v0.20.0, fab5bba) | 55 of 55 as expected; verdicts, lines, execution and blocked counts identical | 5 s (other jobs used up to 3 cores) |
| `zsh run.sh full`, after the row `both-c0-2w-pre0` was added (Python 3.15.2) | 40 of 40 as expected; the 39 earlier rows' lines and the 8 traces identical to the run above (apart from the timings); `both-c0-2w-pre0` PASS, 98,860 states; `results/summary.txt` is this run | 58 s (no other job ran) |

## Files

| File | What |
|---|---|
| `check.py`, `run.sh` | the exhaustive check and its 40 rows (`quick`, `full`) |
| `genmc/walk.c`, `genmc/run.sh` | the GenMC model and its 11 configurations x 5 columns |
| `results/summary.txt`, `results/traces/` | `run.sh full`'s summary and the shortest run to each of the 8 failures |
| `results/genmc-summary.txt` | the 55 GenMC runs |

## Review status

- **Machine-checked:** the 40 `check.py` rows (exhaustive within each configuration's bounds) and the 55 GenMC runs
  above; model-checked within those bounds, not a proof. The link between the models and the C code is the table
  above, read by hand.
- **Independent review (2026-12-05):** the folder's claims were checked against its outputs and the code (every
  table cell against `results/`, the cited commits). The review reran the `both` configuration on the shape of the
  C0 witness (`pre 0`: PASS, 98,860 states), now the row `both-c0-2w-pre0`. Its findings were applied the same day,
  and `run.sh full` was rerun from this folder (see "Reruns").
- **Not reviewed by the maintainers.**

---

I used AI coding assistants (large language models) to help make the models and write this text. I've verified them myself and reviewed them.
