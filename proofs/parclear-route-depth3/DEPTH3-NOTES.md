# `check.py` at three and four depths: collections inside the parallel clear's window

2026-12-03. `proofs/parclear-route-depth3/` is a copy of `proofs/parclear-route/` as published on
mpl-evidence, extended. Tags: **[V]** checked (a run, or a file and line
read today), **[I]** inferred. Code lines: the runtime at 8fc581924 (`es.c`, `hhc.c`, `cc.c`, `hh.c` =
`hierarchical-heap.c`, `assign.c`, `decheck.c`, `local-scope.c`), `S.sml` = `Scheduler.sml` at a4e8dce65.

## Result

- **The route holds with collections inside the window.** In 7 new scenarios T is at depth d+1 (and d+2) while
  the clear set of depth d is out, after a `processLoop` fork or a heartbeat promotion, and it allocates, adds
  suspects and collects there; a thief collects its own heap at d+1. Every property of `check.py` holds for the
  route in all 7, exhaustively [V]. The collections are there: 161,211 collection steps of T inside a
  window over the 7 scenarios (the 9 published ones have 0), and the checker prints the shortest trace to one
  that copies an object and frees a chunk while entries are out (5 steps) [V].
- **Main fails as before, and one level down too.** Same properties, same lengths (a chunk freed under a
  clear-set entry in 3 steps, a grain reading freed memory in 4). New: T at depth d+1 collects depths d..d+1
  while the set of depth d is out, when the fork's right side is still on its deque (4 steps) [V].
- **T1 holds in the model without issue 270** [V, in the bounds]: a monitor at every take finds no entry of a
  clear set into a heap deeper than the clear's depth, in the 99 published checks and the new ones, although the
  take, the grains, the commit and the retry (`S.sml:1030`) run with T one level below d after a promotion. It
  rests on one reading of the scheduler that the model builds in [I]: from the promotion to the retry T runs
  only the clear's own code, which reads no object of another thread through the read barrier (the grains'
  results are C pointers, `thread.sml:82-83` [V]; the join reads with `refDerefNoBarrier`). T's entangled read
  of the thief's object, which does put an entry of depth d over a heap at d+1, is offered only outside the
  call (`d3tread`).
- **Issue 270's shape (T1 failing): the route still holds, by G alone** [V, in the bounds]. With a heap at depth
  d+1 under a thread at depth d and its object pinned at d with an entry in the list of depth d, T's collection
  at d+1 claims that heap during the window; the object stays because it is pinned below its depth. Drop G and
  a grain reads freed memory in 6 steps; give the entry an unpinned object and it is 5 steps. So after an
  issue-270 write the floor no longer protects the clear set: the pin does, and only under G (which, by the README
  and today's review, fails on main in the patterns of issues 282 and 287; not checked here).
- **The 99 published checks are unchanged** [V]: same states, transitions, depth and failing properties with the
  same trace lengths, check by check.
- **A1 and the sweep** (the review's experiment, now variants): with the sweep in two steps and adds for
  unreachable objects, `FreeLive@CC` in 4 steps (`ccd`), 5 (`drift`, `d3ccd`); either change alone: nothing
  fails [V].
- **Exhaustive without symmetry reduction**: 150 of the 153 new checks, every one of the route and its mutants
  among them; the largest has 6,060,594 states (2.6 GB), the largest that holds 3,950,644 (1.3 GB). The 3 that
  aren't: `main-t270` on `d3deep`, `d3nest` and `d3ccd`, stopped at 20 million states (6.5 to 8.5 GB) after
  finding main's failures.

## The model changes

`check.py` grew from 1,024 to 1,470 lines. The published file is `../parclear-route/check.py` (sha1
380419e8...), so the diff can be read change by change: `diff ../parclear-route/check.py check.py`. `patch.py`,
which turns one into the other by 38 exact replacements, was a scratch file of this work and is not kept.

| Change | `check.py` | Code it models |
|---|---|---|
| Heaps `U`, `V` (T's at depths 3 and 4), `W`/`X` (the thief's); lists `T3`, `T4`, `W`, `WL`; T's chain by depth | `:41-56` (`LN`, `HD`, `TCH`) | a heap per depth in the thread's chain (`hh.c:567-594`) |
| State fields `forks` (open forks of T, oldest first: kind, frame, stolen), `retry`, `ccdec`; 9 more budgets | `:66-82` | |
| `tdepth` = base + open forks; `th` (T's heap at depth k); `tlist` (T's list at depth u) for any depth | `:100-125` | `HH.setDepth (thread, depth+1)` `S.sml:637`, `:737`; `HM_HH_getHeapAtDepth` |
| A `processLoop` fork: T one level down, the right half on its deque | `fork` `:402-412`; offered at `:322-324` | `S.sml:1012-1016` -> `simpleParFork` `:973` -> `doSpawnFunc` `:674-737` |
| A heartbeat promotion at any step of the call (before the take, during the grains, after the commit) | `fork` `:402-412`; offered at `:288-291` | `heartbeatHandler` `S.sml:873` -> `maybeSpawn` `:653` -> `doSpawn` `:587-637` |
| The join of a fork: fast (not stolen) or slow (stolen, finished); the heap at T's depth and the thief's heaps merge one level up with their lists; then the clear at the new depth | `join_fork` `:414-448`; offered at `:325-326`, `:363-364` | `syncEndAtomic` `S.sml:772-870`: `popDiscard` `:793`, `:798`, clear `:805`; `joinIntoParent` `:833`, clear `:860`; `hh.c:364-413`, `ES_move` `:240`, `:408` |
| The commit waits for the frame's forks | `:327` | `processLoop` returns before `commitLoop` (`S.sml:1025-1027`) |
| T allocates: in its heap at its depth, or after a fork in the chunk it was using one level up | `talloc` `:461-485`, `alloc_in` `:450-459` | the left side keeps its current chunk (private notes, not published) [I] |
| The retry at depth d with T deeper than d | `:347-357`; set in `delete` `:829-830` | `S.sml:1030` |
| T's program below a promoted frame: adds, allocations, an entangled read of the thief's object, the join | `:358-364`, `tread` `:487-515` | `decheck.c:448-450` |
| The thief (H): steals the oldest fork, runs at the fork's depth + 1 in its own heap; allocates, adds its own and the ancestor's objects, reads T's deeper objects (entangled), collects its heap, finishes | `thief` `:518-586` | `S.sml:1366-1374` (the thief's thread is put at the fork's depth, then set one deeper); `S.sml:706-733` |
| T's collection: scope = max(claimable, floor, minNoCC) .. current depth; claimable = down to the base while its forks are on its deque, not the depth of a stolen fork; the thief's collection: its own depth only | `lgc` `:882-947`, `lgc_run` `:949-1040` | `hhc.c:254-268`; `local-scope.c:7-16`; `minDepthWithoutCC` `hhc.c:175-198`; lists walked `hhc.c:677-693` |
| A monitor of assumption T1 at the take (a `NOTE`, not a property) | `:302-309` | README, assumption T1; Rocq `STake`'s premise |
| Issue 270's shape in the initial state (`overdeep`): a heap `U` at depth 3 under T at depth 2, its object pinned at 2 (`pin`) or not pinned (`raw`), its entry in `T2` | `mk_initial` `:1239-1249` | `parclear-assumptions.md` 2.3 (private notes) |
| The concurrent sweep in two steps (`ccsplit`) | `cc_sweeps` `:1050-1082` | `cc.c:1027-1031`, then `:1071` |
| Adds for unreachable objects (`noa1`) | `a1` `:205-218` | assumption A1 dropped |
| E's entangled read reaches T's objects at depths 3 and 4 too; T's adds reach every heap of its chain | `:658`, `:590` | |
| No exception while a `processLoop` fork is open | `:267`, `:295`, `:338`, `:345` | `simpleParFork` re-raises after the join (`S.sml:978-985`) |
| Witnesses (`SEEN`): shortest trace to a collection that copies and frees beside entries that are out; to a take or a retry below the clear's depth | `:271-283`, `:310-311`, `:353-354`, `:576-585` | |
| The last join builds a list tuple of the right length (was 5 lists, hard-coded) | `:877` | |
| Trace labels are interned (memory: 5.2 GB -> 2.0 GB on a search of 4.7 million states) | `:1402` | |
| Output: a line of counters (collection steps offered inside and outside windows, peak memory); `FAILS` / `NOTE` / `SEEN` | `:1452-1465` | |

`runpy.sh` takes `TABLE=FILE` (so the published table isn't overwritten) and copies `NOTE` and `SEEN` lines into
the table. `rund3.sh` is new: the five parts of the runs below.

What is **not** changed: every step of the published model, the properties, the 9 presets and the 11 variants.
With `maxd=2` and the new budgets at 0 (their defaults), none of the new steps is enabled.

### What the new steps assume

- [V] After `doSpawn` and `doSpawnFunc` the thread is at depth+1 and the right side is on its own deque
  (`S.sml:636-637`, `:736-737`); a collection claims depths by popping that deque's bottom (`hhc.c:258-263`,
  `local-scope.c:7-16`), so T at d+1 can claim d while the right side isn't stolen. This is what makes main fail
  from below, and what the floor stops.
- [V] The clear after a join is at the new depth (`doClearSuspects (thread, newDepth)`, `S.sml:805`, `:860`). So
  with T promoted to d+1 during a clear at d, the joins of that clear's own `processLoop` forks clear depth d+1,
  and only the retry (`S.sml:1030`) takes the list of depth d again (`d3deep`).
- [I] The join and the start of the clear after it are one step (in the code: the join is atomic, then
  `Thread.atomicEnd`, then the clear; no allocation between).
- [I] A collection is one atomic step, as in the published model; a steal can't happen inside it.
- [I] With a heap deeper than the thread (issue 270), a collection at the thread's depth leaves that heap alone.
  In the C it indexes arrays past `maxDepth` (`hhc.c:287`), which no model follows.
- Over-approximations kept from the published model: T's write barrier may add any reachable object of its
  chain to the list of the object's depth at any time; grains are taken by T or H in any order, whatever the
  fork structure; a fork's join is enabled at any time (a half may hold no grain).
- [I] The thief's and T's entangled reads are one atomic step on the current copy (EBR, as for E in the README).
- [I] Between a promotion and the end of the call (the retry included) T makes no entangled read: the model
  offers `tread` only when no call is open and no retry is pending (`:347-364`). If the clear's code did read
  another thread's object there, the retry could take an entry of depth d over the thief's heap at d+1; it
  would be pinned at d, so again a case that rests on G.

## Regression: the 99 published checks

`./rund3.sh regress` writes `results/py-table.regress.txt`. Against `results/py-table.txt`:

```
diff <(sed -E 's/, [0-9.]+ s,/,/' results/py-table.txt) \
     <(grep -v -- '-- SEEN' results/py-table.regress.txt | sed -E 's/, [0-9.]+ s,/,/')
```

prints nothing [V]: 99 of 99 checks have the same states, transitions, depth, `exhaustive`, and the same
`FAILS` lines with the same step counts and details (8,661,719 states in all). The only additions are `SEEN`
lines on variants where a collection can run in a window (main and the mutants; none for `route`).
226 s of search on a shared machine (the published run: about 2 minutes on a quiet core), peak 429 MB
(`mixed.main`).

## New presets

All start with T at depth 2 just after a join, o0 and o1 suspects of its depth-2 heap with entries in `T2`, o2
there and not a suspect (`d3`); `d3ccd` starts from o0 pinned at 1 by an earlier read of E (`d3pin`). 7 blocks
of 2 words, 4 or 5 objects, E present. After T's last join the same steps run one level up (clear at depth 1,
forks to depths 2 and 3).

| Preset | What it exercises | Depths | Budgets |
|---|---|---|---|
| `d3window` | A `processLoop` fork inside the window: T at depth 3 allocates, adds and collects while the set of depth 2 is out; the join merges depth 3 into 2 and clears depth 2 again (serial) | 3 | lgc 2, pclear 1, sclear 1, fork 1, talloc 1, tadd 1, drop 1 |
| `d3hb` | A heartbeat promotion at any step from the floor's set to the restore: the take, the grains, the commit, the delete and the retry with T at depth 3 | 3 | lgc 2, pclear 1, sclear 1, hb 1, talloc 1, tadd 1, drop 1 |
| `d3thief` | The fork's right half is stolen: the thief allocates in its own heap at depth 3, adds its own and T's depth-2 objects, reads T's depth-3 object (entangled, pinned at 2), collects its heap; the slow join | 3 | lgc 1, pclear 1, sclear 1, fork 1, steal 1, talloc 1, halloc 1, hadd 1, hlgc 1, hread 1, drop 1 |
| `d3deep` | A promotion, then a `processLoop` fork: T at depth 4; its join clears depth 3, in parallel too (floor 4, nested in the floor 3 of the outer call); collections of depths 3..4 under the outer floor | 4 | lgc 2, pclear 2, sclear 1, hb 1, fork 1, talloc 1, tadd 1, drop 1 |
| `d3nest` | Two forks: nested (depth 4 is not reached: `maxd` 3) or one after the other; each join clears depth 2 again, serial or parallel | 3 | lgc 2, pclear 2, sclear 1, fork 2, talloc 1, tadd 1, drop 1 |
| `d3ccd` | E reads (not-ready entries, outputs, the commit) and a concurrent collection of depth 2 while T collects depth 3 locally | 3 | lgc 2, pclear 1, sclear 1, fork 1, talloc 1, tadd 1, eread 1, drop 2 |
| `d3tread` | The promoted frame's right side is stolen; after the window T reads the thief's object (an entry in `T2` into the thief's heap at depth 3), joins, clears depth 2 | 3 | lgc 1, pclear 2, sclear 1, hb 1, steal 1, halloc 1, hlgc 1, tread 1, drop 1 |

New variants (besides the 11 published ones, which all run on the new presets):

| Variant | What it is |
|---|---|
| `main-t270`, `route-t270` | issue 270's shape: one more object D in a heap at depth 3 under T at depth 2, D pinned `PIN_ANY` at 2, its entry in `T2` |
| `route-t270-noG` | the same without G (the collector may free an unreachable object pinned below its depth) |
| `route-t1raw` | T1 dropped outright: the same entry for an object that isn't pinned (no known cause in the code) |
| `route-ccsplit` | the concurrent sweep's count read and its free are two steps |
| `route-noa1` | adds (write barrier, `assign.c:217`, entangled reads) also for unreachable objects |
| `route-ccsplit-noa1` | both |

## Verdicts

States are distinct states; every search is exhaustive unless marked. Numbers after a property are the steps
of its shortest trace. All [V] (the runs of "Runs" below).

### Main and the route

| Preset | main: states | main: verdict | route: states | route: verdict | route: T's collection steps offered in a window (of them, beside entries that are out) | route: the thief's |
|---|---|---|---|---|---|---|
| `d3window` | 373,134 | **fails**: `FreeLive@LGC` 3, `P1@parclear` 4 (8 properties) | 93,864 | holds | 7,066 (5,718) | - |
| `d3hb` | 229,624 | **fails**: `FreeLive@LGC` 3, `P1@parclear` 4 (8 properties) | 66,098 | holds | 8,414 (5,718) | - |
| `d3thief` | 841,273 | **fails**: `FreeLive@LGC` 3, `P1@parclear` 4 (8 properties) | 386,616 | holds | 26,092 (18,676) | 17,178 |
| `d3deep` | 1,875,648 | **fails**: `FreeLive@LGC` 3, `P1@parclear` 4 (8 properties) | 415,984 | holds | 54,452 (45,560) | - |
| `d3nest` | 2,479,269 | **fails**: `FreeLive@LGC` 3, `P1@parclear` 4 (8 properties) | 538,354 | holds | 49,060 (39,806) | - |
| `d3ccd` | 1,378,091 | **fails**: `FreeLive@LGC` 5, `P1@parclear` 6, `P2@parclear` 5 (11 properties) | 314,925 | holds | 14,567 (12,658) | - |
| `d3tread` | 37,861 | **fails**: `FreeLive@LGC` 3, `P1@parclear` 4, `P2@parclear` 20 (11 properties) | 17,176 | holds | 1,560 (728) | 950 |

For the route the 9 published presets have 0 in the last two columns: their `out/py/*.route.txt` report
`lgc_outside` only (8 to 8,331 steps), as the review counted. On main every new preset fails the 8 properties
that `window.main` fails, or more.

Witnesses for the route (`SEEN` lines; shortest traces in `out/py/PRESET.route.txt`). A dash: not reachable in
that preset's bounds.

| Preset | a collection of T copies an object and frees a chunk beside entries that are out | the same, the thief's | the take at depth d with T at d+1 | the retry clears a non-empty list of depth d with T at d+1 |
|---|---|---|---|---|
| `d3window` | 5 steps | - | - | - |
| `d3hb` | 5 steps | - | 3 steps | 11 steps |
| `d3thief` | 5 steps | 6 steps | - | - |
| `d3deep` | 5 steps | - | 3 steps | - |
| `d3nest` | 5 steps | - | - | - |
| `d3ccd` | 5 steps | - | - | - |
| `d3tread` | - | 6 steps | 3 steps | - |

Steps checked reachable in the route's searches, by label (`harness/cover.py`, which imports the unchanged
`check.py`; all [V]):

- `d3window`: T at depth 3 allocates in its depth-2 chunk (4 steps) and collects depths 3..3 under floor 3 (4);
  a collection of depths 2..3 is never offered.
- `d3nest`: a join followed by a nested parallel clear at depth 2 (floor 3 -> 3) or a serial one (4 steps).
- `d3thief`: the slow join with the thief's heap and lists (6 steps); the thief's entangled read (6), its add of
  T's depth-2 object to its own list (5), its collection (5).
- `d3ccd`: the concurrent sweep frees a chunk of depth 2 (3 steps); T collects depth 3 and copies (5); a grain
  finds an entry not ready (5).
- `d3deep`: the join from depth 4 followed by a nested parallel clear at depth 3 with floor 3 -> 4 (5 steps), its
  take (6) and its restore 4 -> 3 (8); a collection of depths 3..4 under the outer floor (5); the retry at depth 2
  with T at depth 3 (10). A collection at depth 4 under the nested floor 4 needs a second fork, which the preset
  doesn't have. With `fork=2` (the harness changes the budget, not the file): the route holds on 940,064 states
  and `route-t270` on 6,369,650 (1.9 GB), and that collection is reached in 8 steps [V].
- `d3tread`: T's entangled read of the thief's object and the slow join of the promoted frame (14 steps).

### T1 and issue 270

The T1 monitor fires only in the variants that start from the over-deep heap (`main-t270`, `route-t1raw`, `route-t270`, `route-t270-noG`): in no other check, of the 99 published or the new ones, does a take find an entry into a heap deeper than the clear.

| Preset | `route-t270` | `route-t270-noG` | `route-t1raw` | `main-t270` |
|---|---|---|---|---|
| `d3window` | 736,725: holds | 751,641: **fails**: `FreeLive@LGC` 5, `P1@parclear` 6 (7 properties) | 387,711: **fails**: `FreeLive@LGC` 4, `P1@parclear` 5 (7 properties) | 4,673,855: **fails**: `FreeLive@LGC` 3, `P1@parclear` 4, `P2@parclear` 5 (11 properties) |
| `d3hb` | 460,585: holds | 467,711: **fails**: `FreeLive@LGC` 4, `P1@parclear` 6 (7 properties) | 252,162: **fails**: `FreeLive@LGC` 3, `P1@parclear` 5 (7 properties) | 2,402,651: **fails**: `FreeLive@LGC` 3, `P1@parclear` 4, `P2@parclear` 5 (11 properties) |
| `d3thief` | 2,174,178: holds | 2,310,542: **fails**: `FreeLive@LGC` 5, `P1@parclear` 6 (8 properties) | 2,328,354: **fails**: `FreeLive@LGC` 4, `P1@parclear` 5, `P2@parclear` 8 (9 properties) | 6,060,594: **fails**: `FreeLive@LGC` 3, `P1@parclear` 4, `P2@parclear` 5 (11 properties) |
| `d3deep` | 2,566,690: holds | 2,628,357: **fails**: `FreeLive@LGC` 4, `P1@parclear` 6 (9 properties) | 1,728,515: **fails**: `FreeLive@LGC` 3, `P1@parclear` 5 (7 properties) | 20,000,000 (stopped, not exhaustive): **fails**: `FreeLive@LGC` 3, `P1@parclear` 4, `P2@parclear` 5 (11 properties) |
| `d3nest` | 3,950,644: holds | 4,030,189: **fails**: `FreeLive@LGC` 5, `P1@parclear` 6 (7 properties) | 2,490,520: **fails**: `FreeLive@LGC` 4, `P1@parclear` 5 (7 properties) | 20,000,000 (stopped, not exhaustive): **fails**: `FreeLive@LGC` 3, `P1@parclear` 4, `P2@parclear` 5 (11 properties) |
| `d3ccd` | 3,228,037: holds | 3,250,840: **fails**: `FreeLive@LGC` 5, `P1@parclear` 6 (12 properties) | 2,154,732: **fails**: `FreeLive@LGC` 4, `P1@parclear` 5, `P2@parclear` 7 (14 properties) | 20,000,000 (stopped, not exhaustive): **fails**: `FreeLive@LGC` 5, `P1@parclear` 6, `P2@parclear` 5 (11 properties) |
| `d3tread` | 49,781: holds | 51,993: **fails**: `FreeLive@LGC` 4, `P1@parclear` 6 (9 properties) | 54,010: **fails**: `FreeLive@LGC` 3, `P1@parclear` 5 (7 properties) | 140,267: **fails**: `FreeLive@LGC` 3, `P1@parclear` 4, `P2@parclear` 5 (11 properties) |

### The published mutants on the new presets

| Preset | `base` | `route-nokeep` | `route-setafter` | `route-early` | `route-exn` | `route-exnh` | `route-exnr` | `route-noG` | `route-nostop` |
|---|---|---|---|---|---|---|---|---|---|
| `d3window` | `FreeLive@LGC` 3 (4) | holds | `WindowFloor` 2 (9) | holds | `CountHigh` 3 (2) | `CountHigh` 3 (1) | `CountHigh` 3 (2) | holds | holds |
| `d3hb` | `FreeLive@LGC` 3 (4) | holds | `WindowFloor` 2 (9) | holds | `CountHigh` 3 (2) | `CountHigh` 3 (1) | `CountHigh` 3 (2) | holds | holds |
| `d3thief` | `FreeLive@LGC` 3 (4) | holds | `WindowFloor` 2 (9) | holds | `CountHigh` 3 (2) | `CountHigh` 3 (1) | `CountHigh` 3 (2) | `FreeLive@LGC` 8 (7) | `FreeLive@LGC` 18 (3) |
| `d3deep` | `FreeLive@LGC` 3 (4) | holds | `WindowFloor` 2 (9) | holds | `CountHigh` 3 (2) | `CountHigh` 3 (1) | `CountHigh` 3 (2) | holds | holds |
| `d3nest` | `FreeLive@LGC` 3 (4) | holds | `WindowFloor` 2 (9) | holds | `CountHigh` 3 (2) | `CountHigh` 3 (1) | `CountHigh` 3 (2) | holds | holds |
| `d3ccd` | `FreeLive@CC` 4 (10) | `FreeLive@CC` 4 (6) | `WindowFloor` 2 (12) | `WindowFloor` 6 (1) | `CountHigh` 3 (2) | `CountHigh` 3 (1) | `CountHigh` 3 (3) | `FreeLive@LGC` 7 (7) | `FreeLive@LGC` 3 (14) |
| `d3tread` | `FreeLive@LGC` 3 (6) | holds | `WindowFloor` 2 (12) | holds | `CountHigh` 3 (2) | `CountHigh` 3 (1) | `CountHigh` 3 (3) | `FreeLive@LGC` 16 (8) | `FreeLive@LGC` 18 (4) |

A cell: `holds`, or the property with the shortest trace, its steps, and (in brackets) how many properties fail.

- `route-setafter`: `WindowFloor` is the floor's own monitor; the safety properties fail too (a chunk freed under
  an entry in 3 steps, as in the published presets).
- `route-early` on `d3ccd`: only `WindowFloor` (the floor is down while outputs are out, which is what the mutant
  is); no safety property fails in the new presets, which have no entry deeper than its object (`solo` is the
  published preset where it does).
- `route-exn`, `route-exnh`, `route-exnr`: as published (`CountHigh`: the lost entries stay counted;
  `FloorRestored` without a handler; `FreeZero@LGC` with the handler that always restores).
- `route-noG` and `route-nostop` fail where an object is pinned below its depth (`d3thief`, `d3ccd`, `d3tread`).

### The sweep in two steps, and A1

| Preset | `route-ccsplit` | `route-noa1` | `route-ccsplit-noa1` |
|---|---|---|---|
| `window` | 2,505: holds | 2,505: holds | 2,505: holds |
| `drift` | 2,266: holds [`SplitOdd`] | 2,140: holds | 2,786: **fails**: `FreeLive@CC` 5, `P1@parclear` 9, `FreeZero@CC` 5 (9 properties) [`SplitOdd`] |
| `drift2` | 108: holds | 108: holds | 108: holds |
| `pinned` | 71,295: holds | 72,033: holds | 72,033: holds |
| `mixed` | 240,076: holds | 241,156: holds | 241,156: holds |
| `ccd` | 27,825: holds [`SplitOdd`] | 24,211: holds | 30,525: **fails**: `FreeLive@CC` 4, `P1@parclear` 8, `FreeZero@CC` 4 (9 properties) [`SplitOdd`] |
| `ccj` | 1,231: holds | 1,182: holds | 1,231: holds |
| `nest` | 11,036: holds | 11,036: holds | 11,036: holds |
| `solo` | 4,620: holds | 4,620: holds | 4,620: holds |
| `d3window` | 93,864: holds | 93,864: holds | 93,864: holds |
| `d3hb` | 66,098: holds | 66,098: holds | 66,098: holds |
| `d3thief` | 386,616: holds | 386,616: holds | 386,616: holds |
| `d3deep` | 415,984: holds | 415,984: holds | 415,984: holds |
| `d3nest` | 538,354: holds | 538,354: holds | 538,354: holds |
| `d3ccd` | 327,372: holds [`SplitOdd`] | 314,925: holds | 350,623: **fails**: `FreeLive@CC` 5, `P1@parclear` 8, `FreeZero@CC` 5 (10 properties) [`SplitOdd`] |
| `d3tread` | 17,176: holds | 17,176: holds | 17,176: holds |

## Shortest traces

Full outputs with every trace: `out/py/PRESET.VARIANT.txt` (252 files, made by the runs; the published folder has
no `out/`); the ones below and a few more are copied to `results/traces/`. All [V].

**The route, a collection beside the clear set** (holds):

`d3window.route`, `SEEN-lgc-beside-clear-set`:

```
-- SEEN SEEN-lgc-beside-clear-set (5 steps): T's collection copies an object and frees a chunk while entries are out of their list
      1. T: parallel clear at depth 2: floor 1 -> 3 (S.sml:997-998)
      2. T: ES_takeClearSet depth 2 (es.c:229-231, S.sml:999), 2 entries
      3. T: processLoop forks at depth 2 (simpleParFork S.sml:1012-1016 -> doSpawnFunc): the right half on the deque, T at depth 3 (S.sml:737)
      4. T: allocates o3 in block 2 (heap U, depth 3; T at depth 3)
      5. T: local collection 1 of depths 3..3 (floor 3): o3 copy; frees [2]
```

**Main, from below** (`harness/wit.py`, on `d3window.main`; `d3hb.main` has the same with a promotion
in place of the fork; `FreeLive@LGC` and `FreeZero@LGC` at step 4, a grain reads freed memory at step 5; never
reachable with the route):

```
      1. T: parallel clear at depth 2 (S.sml:988-993)
      2. T: ES_takeClearSet depth 2 (es.c:229-231, S.sml:999), 2 entries
      3. T: processLoop forks at depth 2 (simpleParFork S.sml:1012-1016 -> doSpawnFunc): the right half on the deque, T at depth 3 (S.sml:737)
      4. T: local collection 1 of depths 2..3 (floor 1): o0 copy, o1 copy, o2 copy; frees [0, 1]
```

**Issue 270's shape without G** (o3 is D, in the heap at depth 3, pinned at 2; with G step 5 keeps it):

`d3window.route-t270-noG`, `P1@parclear`:

```
-- FAILS P1@parclear (6 steps): entry (2, 0, 1, 3): block 2 is free
      1. T: parallel clear at depth 2: floor 1 -> 3 (S.sml:997-998)
      2. T: ES_takeClearSet depth 2 (es.c:229-231, S.sml:999), 3 entries
      3. T: processLoop forks at depth 2 (simpleParFork S.sml:1012-1016 -> doSpawnFunc): the right half on the deque, T at depth 3 (S.sml:737)
      4. o3 becomes unreachable
      5. T: local collection 1 of depths 3..3 (floor 3): o3 garbage; frees [2]
      6. T: grain reads the header of o3 at block 2 slot 0: 'FREE' (es.c:278)
```

**T1 dropped outright** (o3 unpinned in the heap at depth 3, its entry in the clear set of depth 2):

`d3window.route-t1raw`, `P1@parclear`:

```
-- FAILS P1@parclear (5 steps): entry (2, 0, 1, 3): block 2 is free
      1. T: parallel clear at depth 2: floor 1 -> 3 (S.sml:997-998)
      2. T: ES_takeClearSet depth 2 (es.c:229-231, S.sml:999), 3 entries
      3. T: processLoop forks at depth 2 (simpleParFork S.sml:1012-1016 -> doSpawnFunc): the right half on the deque, T at depth 3 (S.sml:737)
      4. T: local collection 1 of depths 3..3 (floor 3): o3 copy; frees [2]
      5. T: grain reads the header of o3 at block 2 slot 0: 'FREE' (es.c:278)
```

**G at depth d+1 without issue 270** (the thief's read pins T's new object below its depth; its entry is in the
thief's list, which T's collection doesn't walk):

`d3thief.route-noG`, `FreeLive@LGC`:

```
-- FAILS FreeLive@LGC (8 steps): block 2 freed while entries point into it: [(2, 0, 1, 3)]
      1. T: parallel clear at depth 2: floor 1 -> 3 (S.sml:997-998)
      2. T: ES_takeClearSet depth 2 (es.c:229-231, S.sml:999), 2 entries
      3. T: processLoop forks at depth 2 (simpleParFork S.sml:1012-1016 -> doSpawnFunc): the right half on the deque, T at depth 3 (S.sml:737)
      4. T: allocates o3 in block 2 (heap U, depth 3; T at depth 3)
      5. H: steals the right side of the fork at depth 2; it runs at depth 3 in its own heap
      6. H: the thief's entangled read of o3: pinned PIN_ANY at 2 (decheck.c:484-512), entry in the thief's list at depth 2 (decheck.c:448-450)
      7. o3 becomes unreachable
      8. T: local collection 1 of depths 3..3 (floor 3): o3 garbage; frees [2]
```

**The sweep in two steps with A1 dropped** (the review's trace, now a variant):

`ccd.route-ccsplit-noa1`, `FreeLive@CC`:

```
-- FAILS FreeLive@CC (4 steps): block 2 freed while entries point into it: [(2, 0, 1, 3)]
      1. o3 becomes unreachable
      2. H: CC sweep: block 2 has nothing marked and its count reads 0 (cc.c:1027-1031)
      3. [A1 dropped: o3 is unreachable] E: entangled read of o3: pinned PIN_ANY at 1 (decheck.c:484-512, pin.c), entry in E's list at depth 1 (decheck.c:448-450)
      4. H: CC sweep frees block 2, decided earlier (count now 1) (cc.c:1071)
```

**The retry below the clear's depth** (holds; at step 11 the list of depth 2 holds only T's add for an object of
depth 2, so T1 holds there):

`d3hb.route`, `SEEN-retry-below`:

```
-- SEEN SEEN-retry-below (11 steps): the retry clears a non-empty list of depth 2 with T at depth 3
      1. T: parallel clear at depth 2: floor 1 -> 3 (S.sml:997-998)
      2. T: a heartbeat promotes an older frame (heartbeatHandler -> doSpawn): its right side on the deque at depth 2, T at depth 3 (S.sml:637)
      3. T: ES_takeClearSet depth 2 (es.c:229-231, S.sml:999), 2 entries
      4. T: grain reads the header of o0 at block 0 slot 0: ('H', 0, True, 0) (es.c:278)
      5. T: grain CAS clears o0's suspect bit, uncount block 0 (es.c:289-291)
      6. T: grain reads the header of o1 at block 0 slot 1: ('H', 1, True, 0) (es.c:278)
      7. T: grain CAS clears o1's suspect bit, uncount block 0 (es.c:289-291)
      8. T: write barrier adds o0 (assign.c:208-210, es.c:100-107)
      9. T: commitLoop: 0 outputs into the lists at their unpin depths (es.c:344-361, S.sml:1027)
     10. T: ES_deleteClearSet (es.c:364-376, S.sml:1028); floor 3 -> 1 (S.sml:1029)
     11. T: the retry (S.sml:1030) at depth 2, T at depth 3: serial clear at depth 2, 1 entries (S.sml:989-990, ES_clear es.c:160-161)
```

## Runs

Every run went through the machine's queue as a light job on 1 core, e.g.
`heavy-run --light --cores 1 --est "0 h 20 min +/- 12 min" depth3/final-a ./rund3.sh a`. The machine was shared
(13 to 18 cores of other jobs beside each, from the queue's history), so the times are upper bounds, not
measurements. All with the final `check.py` (sha1 d007eff7...), Python 3.15, `-I`.

| Part | Checks | Wall time | Search time (sum of the checks' own timers) | Largest peak memory |
|---|---|---|---|---|
| `./rund3.sh regress` | the 99 published | 235 s | 226 s | 429 MB (`mixed.main`) |
| `./rund3.sh old` | 9 presets x 3 new variants = 27 | 31 s | 28 s | 114 MB (`mixed.route-noa1`) |
| `./rund3.sh a` | `d3window d3hb d3thief d3tread` x 18 = 72 | 1,153 s | 1,145 s | 2,604 MB (`d3thief.main-t270`, 6,060,594 states, 208 s) |
| `./rund3.sh b` | `d3deep d3nest d3ccd` x 17 = 51 | 1,815 s | 1,807 s | 1,392 MB (`d3nest.route-t270-noG`, 4,030,189 states, 121 s) |
| `./rund3.sh big` | `d3deep d3nest d3ccd` x `main-t270` = 3, each stopped at 20,000,000 states | 2,067 s | 2,046 s | 8,457 MB (`d3nest.main-t270`) |

- The 153 new checks: 153,498,747 states, 5,026 s of search; 150 exhaustive. `results/d3-SUMMARY.txt` has one
  line per check (states, seconds, MB, verdict, counters); `results/d3-table.txt` is the four parts' tables,
  concatenated by hand after the runs.
- The route alone on the 7 new presets: 1,833,017 states, 52 s in all, at most 212 MB.
- Speed: 24,000 to 53,000 states per second on the shared machine (searches over 5 s); about 0.43 kB per state.
- Harness runs on the final file, not in the tables (`harness/`, each imports `check.py` from the directory
  given as its first argument): `wit.py DIR PRESET VARIANT` (main from below), `cover.py DIR PRESET VARIANT
  [budget=N] TEXT...` (the reachability list above; `d3deep` with `fork=2`: 2 searches, 365 MB and 1.9 GB),
  `d3summary.py out/py NAME...` (writes the lines of `results/d3-SUMMARY.txt`).
- Earlier runs of today with intermediate versions of the file (a first matrix, sizing runs, one regression)
  gave the same verdicts; they are not the record. Their logs, `patch.py` and `check.orig.py` are in the
  scratch directory.

## State space

- **No symmetry reduction, and none was needed** at these bounds: the route's searches are 17 thousand to 4
  million states. What was done instead: the new steps have budgets (one or two forks, one promotion, one
  allocation by T, one by the thief, one steal); a promotion happens once, at T's base depth; only the oldest
  fork can be stolen; trace labels are interned, which more than halved the memory (5.2 GB to 2.0 GB on
  `d3window.main-t270`) [V].
- **Tried and dropped**: keeping the frontier as marshal bytes. Same state counts on 5 checks, but more memory
  (2.7 GB against 2.0 GB), because the tuples share their unchanged parts [V].
- **What symmetry would take.** Object ids are only names, so renaming them in block order is sound; it would
  make an object change its name along a trace, and is worth at most k! for k interchangeable objects (here
  2 to 6 times). Block symmetry is not sound as the model stands: `alloc_block` takes the lowest free block and
  each block carries a ghost generation that stale entries are compared with, so two free blocks are not
  interchangeable. It needs the allocation made nondeterministic (any free block), which changes the published
  state graphs, so it would have to be a new mode with its own regression.
- **Where the limit is.** About 35 million states fit in 16 GB. `main-t270` on the three largest presets is
  past that (main explores every collection of depths 2..3 and of the over-deep heap) [I: the searches were
  stopped]; the route variants on the same presets are 2.6 to 4 million. One more budget unit on the route (a third collection, a second allocation) multiplies by 2 to
  4, which still fits; two more don't.

## Not done

1. **`main-t270` on `d3deep`, `d3nest`, `d3ccd` is not exhaustive** (stopped at 20 million states, depths 23,
   16 and 19 of the search). Main's failures are found in the first 8 steps; nothing is claimed to hold there.
2. **The promotion is restricted**: once per run, with T at its base depth, inside a call of
   `maybeParClearSuspectsAtDepth`; not while a `processLoop` fork is open, and not in a nested call. T's ordinary
   forks outside the clear are not modelled, so T is below its base only through the clear's own forks or that
   one promotion. The retry is modelled only below a promotion (elsewhere it is the published model's optional
   next clear).
3. **One thief**: only the oldest fork can be stolen; the thief doesn't fork, isn't promoted, and runs no clear of
   its own; its heap has one depth. A thief of a nested fork, and two thieves, are not there.
4. **No concurrent collection of a heap at depth 3** (the targets are still depth 1, depth 2, E's heap and the
   joined heap); `d3ccd` has the concurrent collection at depth 2 with T's local one at depth 3.
5. **Depth 4 only in `d3deep`**; nothing deeper (`MAXDEPTH = 4`; more is two more letters in `TCH`).
6. **Issue 270 is its end state only**: the heap deeper than the thread with its pinned object, not the write
   that makes it (`assign.c:217`, `hh.c:590-593`), not the join points allocated in that heap (the lost join),
   not a collection that indexes past `maxDepth`. `route-t270` says the clear set is safe under G; it doesn't say
   the program is.
7. **Unchanged limits of the published model**: a collection is one atomic step; no fields, remembered set or
   down-pointers (reachability is a ghost); sequentially consistent memory; A1, EBR and G as in the README.
8. **The join and the clear's start are one step** [I]; a heartbeat between them isn't modelled.
9. **TLC and Rocq are not extended.** Rocq's `window_out_of_scope` already covers any depth [I, from the README]; TLC's model has one
   clear depth and would need T's depth and a second local heap.
10. **The README is not updated** beyond a banner at its top ("Bounds", the P1 and P2 rows, the gaps table, "How to run", the file list),
    `results/SUMMARY.txt` is not regenerated. `runall.sh` still runs the published 99
    only.
11. **The review's other findings** (5: a thread that ends with a lost set; 8: `numGrains = 0`) are not modelled.

### Plan for the rest

| Step | Change | Cost | Effect on the state space |
|---|---|---|---|
| A concurrent collection of depth 3 | a target flag in `cc_sweeps1`, `minnocc` in `lgc` for it; one preset | 2 hours | about x2 on `d3ccd` |
| T's own forks outside the clear | a third fork kind offered when no frame is open; its join clears T's new depth (already what `join_fork` does for `pl`) | half a day | x3 to x5; fits for the route |
| Promotion at any depth and in nested calls | drop `not fk` at `:290`; the retry depth becomes a stack | half a day | x2 to x4 |
| Object-id canonical form | rename ids by (block, slot) before the digest, a map per step for the traces | 1 day | up to /6 |
| A second thief, thieves of nested forks | a third holder in `held`, a thief record per stolen fork | 2 to 3 days | x10 or more: needs the canonical form, block symmetry (new mode) or a compiled search |
| A compiled search | the same model with packed states and a hash set, checked against `results/py-table.txt` | 3 to 5 days | 50 to 100 times faster, 5 to 10 times less memory [I]: two more budget units |
| `main-t270` exhaustive on the three largest | the canonical form or the compiled search, or a smaller preset for that variant | with those | - |
| README, `SUMMARY.txt`, `runall.sh` | after the owner's review | 2 hours | - |

## Files changed or added in this copy

| File | What |
|---|---|
| `check.py` | the extension (sha1 d007eff7...); the published one is 380419e8... (same as `origin/main` of mpl-evidence [V]) |
| `runpy.sh` | `TABLE=FILE`; `NOTE` and `SEEN` lines in the table |
| `rund3.sh` | new: the five parts of the runs |
| `harness/wit.py`, `harness/cover.py`, `harness/d3summary.py` | new: witness and reachability harnesses on the unchanged `check.py`; the summary's generator |
| `results/py-table.regress.txt` | the 99 published checks, rerun with the extended file |
| `results/d3-table.txt`, `results/d3-SUMMARY.txt` | the 153 new checks |
| `results/traces/d3*.txt`, `results/traces/ccd.route-ccsplit-noa1.txt` | 11 full outputs |
| `out/py/` | every output (252 files, 1.3 MB) |
| `DEPTH3-NOTES.md` | this file |

Untouched: `README.md`, `results/py-table.txt`, `results/SUMMARY.txt`, `results/tlc-table.txt`, the TLA+ and Rocq
files, `runall.sh`, `runtlc.sh`, `summary.sh`.
