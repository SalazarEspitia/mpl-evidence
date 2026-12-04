# `fix2-check/`: fix 2 of `ENT-NOTES.md`, as first stated, against `main`'s pin rule

Added 2026-12-04 with the correction in [`../ENT-NOTES.md`](../ENT-NOTES.md) (under hole 2). Marks as there:
**[V]** checked by a run of this checker, or read in the code at the line given; **[I]** inferred.

**What it checks.** A bounded exhaustive checker, in Python, of barriers, pins, suspects and local collections on
a fork-join tree of heaps. It is a smaller model than `Ptr.v`: one pointer field per object, and one pin (type,
depth) per object, as in the header. `main`'s special cases are switches, so each column below is `main` with some
lines changed. A **violation** is a reachable state where a leaf task's heap has an object not pinned below its
depth (so that task's local collection may move it) that another task holds among its roots, or that an object of
another heap points to.

It does two things:
- **replay**: runs three scripted scenarios on every column and prints where the first violation appears. `hole1`
  and `hole2` are the two runs of `ENT-NOTES.md`; `fix2` is the 13-step run that breaks fix 2 as first stated.
- **search**: every run breadth-first to a step bound, with bounds on objects, heap depth and forks; it prints
  the first violation with its trace, or the number of states seen.

**The columns** (`CFGS` in `check.py`; code is upstream `main` ad125186b, under `runtime/gc/`):

| column | depth-0 special cases | last branch (`assign.c:222-224`) | `PIN_DOWN` over `PIN_ANY` (`pin.c:101-103`) |
|---|---|---|---|
| `main` | as `main` | nothing (`main`) | the type becomes `PIN_DOWN` when the depth goes down (`main`) |
| `fix-lb` | as `main` | fix 1: `manage_entangled` | as `main` |
| `fix-lb-pk` | as `main` | fix 1 | fix 2 as first stated: keep `PIN_ANY`, lower the depth |
| `fix-lb-walk` | as `main` | fix 1 | fix 2, form (a): a `PIN_ANY` request (the walk) at the lower depth |
| `all-keep` | off | fix 1 | fix 2 as first stated |
| `all-fixes` | off | fix 1 | fix 2, form (a) |

"Depth-0 special cases" are three switches: no read barrier for a holder of depth 0 and no write barrier for a
destination of depth 0 (`assign.c:47`, `:208`, `:213`); `manage_entangled` returning an object pinned at 0 as it is
(`decheck.c:494-497`); and no collection of the root heap before the boot (`hierarchical-heap-collection.c:266`).
With them on, the searches below find the separate depth-0 hole (finding 1b, which `ENT-NOTES.md` leaves out; 8
steps) before anything else, so the searches use the columns with them off. None of the three replayed scenarios
makes an object at depth 0.

The rest follows `main` [V: read at the lines]: the write barrier's branches (`assign.c:168-224`, with
`decheck_opt_fast`'s `depth <= 1`, `:94`), `manage_entangled` (`decheck.c:484-519`), `make_entangled`
(`decheck.c:405-452`), the pin rule (`pin.c:91-103`), `ES_add`, and the join's clear by the list an entry is in
(`entanglement-suspects.c:59-73`). The checker's rules are a reading of that C, not the C.

**Where it comes from.** A trimmed copy of a checker written for a wider study of the pin rules (not in this
repository). Left out of the copy: that study's other scenarios and its alternative write rule; kept: every line
of `main`'s rules, unchanged. Added: the column `fix-lb-walk`. The replay numbers of the columns both copies have
are the same.

## How to run

```
proofs/weakcells-forward-ent/fix2-check/run.sh
```

Python 3, nothing else (`python3 -I`). It prints the replay table and three searches; the output of the run
recorded here is [`results.txt`](results.txt), and a rerun prints the same text. One search can be run alone, for
example `python3 -I check.py search 4 2 1 9 all-fixes` (objects, heap depth, forks, steps, then columns).

## Results

Run 2026-12-04, macOS arm64, Python 3.15, a light job on a shared, busy machine: about 30 s wall for `run.sh`;
peak footprint about 0.7 GB (sampled every 5 s, the 4-object search). [V] The output is `results.txt`:

| scenario | main | fix-lb | fix-lb-pk | fix-lb-walk | all-keep | all-fixes |
|---|---|---|---|---|---|---|
| hole1 | FAIL@11 | ok | ok | ok | ok | ok |
| hole2 | FAIL@17 | FAIL@17 | ok | ok | ok | ok |
| fix2 | ok | ok | FAIL@13 | ok | FAIL@13 | ok |

`FAIL@n`: the first violation appears after step n; `ok`: none in the whole scenario.

- `main` fails both of `ENT-NOTES.md`'s runs, as the Rocq runs say; fix 1 (`fix-lb`) closes hole 1; fix 2 as first
  stated (`fix-lb-pk`) closes hole 2 and **fails `fix2`**, which `main` and `fix-lb` pass: `pin.c:103`'s downgrade
  is what keeps `main` out of it.
- Form (a), the walk at the lower depth, passes all three on `main`'s rules with fix 1 (`fix-lb-walk`), and with
  the depth-0 special cases off too (`all-fixes`).

| search (objects, heap depth, forks, steps) | result |
|---|---|
| 3, 2, 1, 10 | `all-keep` 22,591 states, `all-fixes` 22,446: no violation |
| 4, 2, 1, 9 | `all-fixes` 461,143 states: no violation |
| 3, 3, 2, 9 | `all-fixes` 103,666 states: no violation |

## Assumptions and limits

- Each step is atomic and sequentially consistent: no weak memory, no word-level header, no EBR.
- A fork's two sides are separate tasks at once (as after a steal); a join merges the two leaf heaps into the
  parent. A task's roots are inherited at a fork and handed to the parent at the join.
- `make_entangled` is modelled as its recursion on one-field objects; the depth is the common ancestor's
  (`lcaHeapDepth`), with the cap of fork PR 50 built in.
- Not modelled: the concurrent collector, remembered sets and suspect lists as data (an entry is the list it is in),
  chunks, the scheduler's deque, `MLton.Weak`, exceptions, costs.
- The searches are small. They show that no run within the bounds breaks `all-fixes`, not that none does; they
  don't reach the 13 steps of `fix2` (`all-keep`, fix 2 as first stated, passes the first search too).
