# `proofs/fork50-unpin-depth/`: the unpin depth of `manage_entangled`, and the cap of fork PR 50 (upstream PR 293)

Upstream issue 270: the write barrier's entangled branch (`assign.c:217`) calls `manage_entangled`, which takes
its unpin depth from two chunk labels (`lcaHeapDepth(reader, allocator)`, `decheck.c:484` at ad125186b). A label
is the path of the task that made the chunk, and it outlives the heap level: after joins the chunk's objects are
in an ancestor's heap, and a later task can have the same path. So the depth can be deeper than the writing
thread, and the release runtime then makes a heap deeper than the thread
([`../../findings/write-barrier-depth/`](../../findings/write-barrier-depth/)). Fork PR 50
([SalazarEspitia/mpl PR 50](https://github.com/SalazarEspitia/mpl/pull/50), branch `fix-entangled-unpin-depth`,
358949955, one commit on 8fc581924; upstream PR 293) caps the depth by the source's heap depth and by the
thread's depth (`decheck.c:485-492` at 358949955). Its MPL runs are
[`../../findings/write-barrier-depth-fix/`](../../findings/write-barrier-depth-fix/).

This folder has two parts: a Rocq file about the depth arithmetic, the walk's depths and one thread's heap chain
(`Depth.v`, not bounded), and a bounded explicit-state checker of a small pointer model (`ptrcheck.py`), with the
cap and three further fixes as switches. They model the design, not the C code; the link is the tables in "The
models against the code". The written proof is in the author's private notes (not published); its conclusions are
summarised here.

Code read: upstream MPLLang/mpl `main` at ad125186b; `decheck.c` also at 358949955 (the lines after `:484` are 9
higher there than on `main`). Depths: 1 is the root heap, larger is deeper; a task of path p has depth
len(p) + 1. Marks: **[V]** checked (a Rocq theorem, a run of the checker, or code read at the line given);
**[I]** inferred.

## What is shown

- **The cap gives the right depth [V, Rocq].** On the entangled write, the capped depth is exactly the depth of
  the lowest common ancestor of the source's and the destination's heaps, within the source and the thread
  (`wb_cap_exact`), given that each label extends its object's heap node (the "label fact", [I] that the code
  keeps it, see the table); on a read the cap changes nothing (`read_cap_noop`).
- **`main` is wrong two ways [V].** Deeper than the thread (issue 270): `i270_main`, `i270_chain_main` in Rocq
  (computed instances), and the checker's search on `main` finds CHAIN after 12 steps. Within the thread but deeper
  than the source's heap: the source is listed deeper than itself and a join clears its suspect bit early, so
  another task reads through it with no barrier; this is the checker's named run `hole3-root` (BAD on `main` and
  with the thread's cap alone, right with the PR's cap), a replay, not a search result.
- **With the cap, "no heap deeper than the thread" is an invariant of one thread's chain [V, Rocq, given that every
  call of `HM_HH_getHeapAtDepth` is within the thread]**, and a fork's join point is then never inside the left
  branch's collection scope (`manage_cap_within_thread`, `chain_inv`, `jp_not_in_left_scope`, `i270_chain_cap`).
  `chain_inv` takes "within the thread" as a hypothesis of each call; Rocq proves it for `manage_entangled`'s calls
  with the cap (`manage_cap_within_thread`), and for the other callers it is read from the code [I] (the table of
  part 3). A join step also needs the thread at depth 2 or deeper (`T_join`, `1 < cur t`). This part models one
  thread's chain, not the whole system.
- **ENT's fix 1** (from [`../weakcells-forward-ent/`](../weakcells-forward-ent/)) needs the destination's depth
  as a third cap: `fix1_exact`, `fix1_commutes`; `fix1_needs_dst` is one computed instance (a depth of 3 where the
  common ancestor is at 1), and the lost write it leads to is the named run `fix1-dst`, a replay.
- **ENT's fix 2 as first stated ("the pin type only goes up") opens a hole**: the named run `fix2-hole`, and the
  searches with it on find INVR after 9 steps and BAD after 10. A form that changes the join's clear instead
  (`--fix2 clear`) passes the searches it was given (below, within their bounds).
- **No search is complete.** All 59 searches stopped at their state limit (1 or 3 million states); each covers
  every run up to 7, 8, 10, 12 or 17 steps, depending on its scope. Some bugs need more steps or objects than a
  given search covers (next section), so "none found" in a search means "none within that search's bound".

## The checker's results, with their bounds

### Named runs (replays) [V]

A replay follows one fixed schedule step by step and reports the state at the end. These are the witnesses:
each must show its violation in the settings marked BAD or CHAIN, and be right where marked "right". Each was
read against the code at the lines of the tables below.

| run | steps, objects | main | thread's cap | the PR's cap | PR's cap + fix 1 | + fix 2 (on) | + fix 2 (clear) + fix 3 |
|---|---|---|---|---|---|---|---|
| `i270` (issue 270's schedule) | 13, 3 | CHAIN | right | right | | | |
| `hole3-root` (the source listed too deep, within the thread) | 14, 5 | BAD | BAD | right | | | |
| `hole1` (ENT's hole 1) | 9, 3 | | | BAD | right | | |
| `fix1-dst` (hole 1 with an old label on the destination) | 13, 3 | | | BAD | right; BAD without the destination's cap | | |
| `hole2` (ENT's hole 2) | 15, 6 | | | BAD | BAD | right | right |
| `fix2-hole` (opened by fix 2 in the form "on") | 10, 3 | | | right | | BAD | right |
| `hole3` (the walk gives an object a depth deeper than the object) | 9, 3 | BAD | | BAD | BAD | BAD | right (each form of fix 3) |

### Searches [V, bounded; none complete]

Breadth-first from the empty state. A search stops when it reaches its state limit; it then reports the run
length L such that every run of up to L steps was covered. A state with a violation is recorded and not expanded,
so a BAD that follows an INVR is not reported in the same search. "First" is the length of the shortest run with
that violation. Scopes: path length (`len`, the depth of forks), objects (`objs`), tasks (`thr`); "steal order"
restricts steals to MaPLe's order.

Which searches are witnesses and which are checks: a search on `main` or with a fix left out is a witness
(it is expected to find the bug, and the table says whether it did); a search with every fix the row names is a
check (it is expected to find nothing within its bound).

| # | setting | scope | state limit | steps covered | first CHAIN / BAD / INVR | kind |
|---|---|---|---|---|---|---|
| 4 | main; thread's cap; the PR's cap; main + fixes 1, 2 (on), 3 | len 2, 3 objects, 2 tasks | 3M | 17 | main: CHAIN 12; thread's cap and PR's cap: none; main + fixes: CHAIN 14 | witness (main), check (caps) |
| 9 | main, thread's cap, PR's cap, each fix combination of round 1 | len 2, 3 objects, 3 tasks | 1M | 10 | BAD 9 in all nine; INVR 8 or 9 | witness: bug 1 (`hole3`) and hole 1 |
| 9 | the same | the same with steal order | 1M | 10 | the same | witness |
| 9 | the same | len 3, 3 objects, 3 tasks | 1M | 8 | no BAD (8 steps is short of bug 1's 9); INVR 8 in four settings, none in five | bound shorter than the bug |
| 6 | PR's cap + fixes 1, 2 (on) + fix 3 (cap, skip, clear) | len 2, 3 objects, 3 tasks; and with steal order | 3M; 1M | 12; 10 | INVR 9, BAD 10 in all six: `fix2-hole` | witness (fix 2 "on") |
| 6 | the same | len 3; 4 objects | 1M | 8; 7 | none | bound shorter than `fix2-hole` (10 steps) |
| 3 | PR's cap + fix 3, with fix 1, fix 2 (on) or both left out | len 2, 3 objects, 3 tasks | 1M; 3M; 1M | 10; 12; 10 | fix 1 left out: INVR 8, BAD 10; fix 2 left out: none (hole 2 needs 6 objects); both left out: INVR 8 | witness (fix 1); bound shorter than hole 2 (fix 2) |
| 12 | **PR's cap + fix 1 + fix 2 (clear) + fix 3 (each of 3 forms)** | len 2, 3 objects, 3 tasks; with steal order; len 3; 4 objects | 3M; 1M; 1M; 1M | 12; 10; 8; 7 | **none** | check |
| 1 | main + fixes 1, 2 (clear), 3, without the PR's cap | len 2, 3 objects, 3 tasks | 3M | 12 | none | finds nothing within its bound; issue 270's CHAIN was found only in the 2-task scope (12 steps of 17 covered) |

59 searches in all (27 in round 1, 19 in round 2, 13 in round 3). `summarize.py` prints the 59 lines this table
is made from.

**What the bounds leave out.**
- Hole 2 needs 6 objects and 15 steps, `hole3-root` 5 objects and 14 steps, `fix1-dst` and `i270` 13 steps: every
  one is longer, or has more objects, than any search covers with 3 tasks. Hole 2, `hole3-root` and `fix1-dst` are
  shown by replay only (issue 270's CHAIN was also found by a search, in the 2-task scope, by a 12-step run). So
  the 12 searches with the full set say nothing about hole 2's or `hole3-root`'s shapes: with the fixes, those are
  closed only in their replays.
- The 4-object searches cover only 7 steps and the len-3 searches 8, shorter than bug 1 (9 steps) and
  `fix2-hole` (10): in them "none" is no evidence about those bugs.
- The search that finds issue 270's CHAIN on `main` (12 steps) uses 2 tasks; with 3 tasks the searches cover at
  most 12 steps, and the last row's "none" is not evidence that the full set without the cap is safe.
- That the pointer invariant (`INV_O`/`INV_R` of `../weakcells-forward-ent/`) holds in every run with the fixes is
  not proved; here it is searched within these bounds.

**Events** over the 46 searches of rounds 1 and 2 (lines `event ...: first after N steps`): the cap never bound
on a read; the thread's cap never bound on the entangled write; `main`'s depth is deeper than the source after 8
steps and deeper than the thread after 11; the walk reaches an object with a depth deeper than the object after 7
steps in every search (the event is counted before fix 3 caps or skips that depth, so it shows in the 19 searches
of round 2 too, which all have fix 3; round 1's recorded output predates the event, and the rerun shows it in all
27 of round 1's searches).

## Rocq (`Depth.v`) [V]

25 theorems, all closed under the global context (`Assumptions.v`, `make check`); no `Admitted`, `admit`, `Axiom`
or `Parameter`; `rocqchk` lists no axiom. Not bounded, but parts 1 and 2 are depth arithmetic, not a transition
system, and part 3 is one thread's chain.

| theorem | says | hypotheses |
|---|---|---|
| `lca_same` | for equal paths the label depth is the path's length plus one | none |
| `cap_is_heap_lca` | the label depth capped by both objects' depths is the depth of the lowest common ancestor of their heaps | each label extends its object's heap node |
| `main_ge_heap_lca` | without caps the label depth is at least that | the same |
| `cap_le_u0`, `cap_le_cur`, `cap_le_src` | the cap only lowers; it is within the thread, and within the source unless the source is at depth 0 | none |
| `wb_cap_exact`, `wb_thread_cap_redundant` | on the entangled write the capped depth is that common ancestor's depth, within the source and the thread; the thread's cap doesn't bind | the label fact; the source's heap is an ancestor of the writer's; the destination's is not |
| `read_cap_noop` | on a read the cap changes nothing | the label fact; the object read is not in an ancestor's heap, and no heap is below the reader |
| `i270_main`, `i270_cap`, `i270_thread_cap_only` | issue 270's numbers: 4 on `main` (thread 3, source 2); 2 with the cap; 3 with the thread's cap alone | none (computed) |
| `fix1_exact`, `fix1_le_heap_lca`, `fix1_commutes`, `fix1_needs_dst` | fix 1 with the destination's cap is the common ancestor's depth capped by the thread; the caps commute; without the destination's cap the depth can be 3 where the common ancestor is at 1 | the label fact; the last is computed |
| `adds_le`, `manage_adds_le`, `manage_cap_within_thread` | every depth the walk passes to `HM_HH_getHeapAtDepth` is at most the depth `manage_entangled` started with, so within the thread with the cap | none (any object graph, by fuel) |
| `chain_inv`, `chain_inv_reach` | "the chain is strictly decreasing and no heap is deeper than the thread" is kept by every step | `HM_HH_getHeapAtDepth` is called with a depth within the thread |
| `alloc_at_cur`, `jp_not_in_left_scope` | then an object is allocated at the thread's depth, and a fork's join point is outside a collection scope that starts below the fork | that invariant; the scope starts below the fork |
| `i270_chain_main`, `i270_chain_cap` | issue 270 on the chain: `main` leaves a head heap at depth 3 over a thread at depth 2 and the next join point in the left branch's scope; the cap doesn't | none (computed) |

## The models against the code

**`Depth.v`, part 1 (labels).** A heap is a node of the task tree, a path (`list bool`, `false` = left). An
object's label is its heap's node followed by a tail: `label = node ++ r`.

| model | code |
|---|---|
| `lca p q = S (lcp p q)` | `lcaHeapDepth`, `decheck.c:273-291`; for equal paths `tree_depth + 1` (`:286-288`) (`lca_same`) |
| `label = node ++ r` | a chunk takes its thread's label when made (`hierarchical-heap.c:646`); a join moves it to the parent's heap, a prefix (`HM_HH_zip` `:201-241`, `HM_HH_promoteChunks` `:364-413`); a collection's to-space chunk keeps the label (`hierarchical-heap-collection.c:1938`) [I: that these are all the places] |
| `cap u0 sd cur` | 358949955 `decheck.c:489-492` |
| "ordered for the writer" = the source's node is a prefix of the writer's path | `decheck` on the label (`decheck.c:577-600`, `decheckIsOrdered` `:295-318`), which uses the dag depth as well as the path [I: that the answer agrees with the heaps] |
| the read barriers: reader label = the thread's path | `assign.c:28`, `:66` pass `getThreadCurrent(s)->decheckState` |
| the write barrier's entangled branch: reader label = the destination's | `assign.c:217` |
| `fix1` | not in the code: fix 1 of `../weakcells-forward-ent/ENT-NOTES.md` for `assign.c:222-224` |

**`Depth.v`, part 2 (the walk).** `adds fuel u x` lists every depth `make_entangled` can pass to
`HM_HH_getHeapAtDepth` from object `x` at depth `u` (`decheck.c:384-458`: the test `:408`, the fields at `u` or at
the object's lower unpin depth `:420`, the add `:448-451`), as if every object were mutable and not yet a suspect.
`manage_adds` is `manage_entangled`'s choice (`:490-519` at ad125186b): the walk at `min(old, u)` (`:500`) or the
root's add at `u` (`:515-518`).

**`Depth.v`, part 3 (the chain).** One thread: `cur` (`currentDepth`) and `chain`, the depths of its heaps, head
first.

| model | code |
|---|---|
| `heap_at d` (`insert`) | `HM_HH_getHeapAtDepth`, `hierarchical-heap.c:567-591`; `:571` is an assertion, so the release runtime makes the heap at any depth |
| `extend`, `alloc_depth` | `HM_HH_extend`, `:616-640`: a new heap only when the head is shallower than the thread (`:627`) |
| `fork`, `jp_depth` | `doSpawn`, `Scheduler.sml:598-637`: the join point (`:598-600`) is allocated before `HH.setDepth (thread, depth + 1)` (`:637`) |
| `promote` | `HM_HH_promoteChunks`, `hierarchical-heap.c:364-413`, then the depth goes back by one |
| `within` | the cap (`manage_cap_within_thread`); the other callers pass the depth of a heap of the chain or of an ordered object: `assign.c:197`, `:209`, `entanglement-suspects.c:61`, `:354`, `garbage-collection.c:81`, `hierarchical-heap.c:1110`, `thread.c:194` [V: read; I: that an ordered object is never deeper than the thread when the chain is right] |
| `in_scope m c d`, `cur t < m` | the collection's scope `minDepth .. currentDepth` (`hierarchical-heap-collection.c:254-311`); it stays below a fork whose other side is stolen (C4 of `../weakcells-forward/`, `local-scope.c:7-16`) |

**`ptrcheck.py`.** State: the running tasks (paths) with their roots; objects with heap (a node), label, mutable
or not, pin (type and unpin depth), suspect entry (the node of its list) and fields.

| step | code |
|---|---|
| `fork` (stolen: two tasks), `lfork` (the same thread goes on one level deeper) | `Scheduler.sml:598-645`; a thief's roots are the forking task's |
| `join`, `ljoin`: objects and entries of the children move to the parent, then the clear | `HM_HH_zip`, `HM_HH_promoteChunks`, `ES_move`; the clear `entanglement-suspects.c:59-73`, `:282-293` |
| `alloc` | a new object in the task's heap, labelled with its path; an immutable one may have one field from the roots |
| reads with no barrier (closure of the roots) | `assign.c:47`: an immutable holder, or a holder that is not a suspect |
| `read` (a suspect holder) | `assign.c:52`, `:66`: `manage_entangled(ptr, thread's label)` if not ordered |
| `write`: same heap; up; down; entangled; last | `assign.c:168`; `:182-187`; `:189-211`; `:213-217`; `:222-224` (`--fix1 on`: `manage_entangled(src, label(dst))` capped by the destination's depth; `nodst`: without that cap) |
| `--fix2 on` / `clear` | not in the code: the pin type only goes up; or the code's pin rule, and the clear keeps an entry whose object is pinned above the list's depth by either type |
| `--fix3 cap` / `skip` / `clear` | not in the code: the walk uses, for each object, a depth no deeper than the object (change (a) of `../weakcells-forward-walkfix/`, with the pin capped too); or does nothing for an object at or above its depth; or the clear moves an entry of a list deeper than its object to the object's depth |
| `manage`, `mkE`, `es_add`, `pin_any`, `pin_down` | `decheck.c:461-519`, `:384-458`; `ES_add` with `HM_HH_getHeapAtDepth(thread, u)`; `pinObjectInfo` `pin.c:91-103` |
| `--cap none` / `thr` / `pr` / `pr-notlast` | `main`; the thread's cap only; 358949955; 358949955 but no cap in fix 1's call |
| `lgc`: unpins what the collection may move | `tryUnpinWithDepth`, `pin.c:169-184`; scope: below every fork with another running task |

Checks. **CHAIN**: an `ES_add` at a depth deeper than the thread (`HM_HH_getHeapAtDepth`'s assertion; issue 270).
**BAD**: a local collection may move an object (in its scope, not pinned above its depth) that another running
task holds. **INVR**: a task holds an object that is not ordered for it and not pinned at or above the fork
between them (`INV_R` of `../weakcells-forward-ent/`'s `Ptr.v`, on roots).

## What the models leave out

- Memory order and atomicity: every step is atomic, memory is sequentially consistent. Issue 287 (an entangled
  read racing its owner's collection) and the racy `HM_getObjptrDepth` on the read paths are outside.
- The concurrent collector, the remembered sets, depth 0 (the global heap; sources are at depth 1 or deeper), the
  dag-depth half of `decheck`, the lazy promotion of forks (a fork is stolen at once or never), forwarding pointers
  (BAD stands for them).
- `ptrcheck.py` is bounded (path length, objects, tasks; an immutable object has at most one field) and none of
  its searches completed (above).
- The Rocq part 3 is one thread's chain; parts 1 and 2 are depth arithmetic.
- MPL programs: the run `hole3-root` was also written as an MPL program (on `main` the other task's write was lost
  in 150 of 150 rounds, with the cap in 0 of 150); that program is not in this repository and was not rerun for
  this folder. Issue 270's own programs, on `main` and with the cap, are in
  [`../../findings/write-barrier-depth-fix/`](../../findings/write-barrier-depth-fix/).

## Files

| File | What |
|---|---|
| `Depth.v` | the Rocq model, three parts |
| `Assumptions.v`, `Makefile` | `Print Assumptions` on the 25 theorems; `make check`, `make rocqchk` |
| `ptrcheck.py` | the checker: `search`, `replay NAME`, `all` (every named run in every setting) |
| `run.sh`, `run2.sh`, `run3.sh` | the three rounds of runs; write `out/round1.txt`, `out/round2.txt`, `out/round3.txt` |
| `summarize.py` | one line per search of those files (setting, states, steps covered, first violations), for comparing runs |
| `results/round1.txt`, `round2.txt`, `round3.txt` | the recorded output of the three rounds (2026-12-04) |
| `results/assumptions.log`, `results/rocqchk.log` | the recorded Rocq outputs (2026-12-04) |

## Tool and how to rerun

Rocq 9.3.0 and its Stdlib only; Python 3 (3.15.2 for the rerun below); zsh.

```
cd proofs/fork50-unpin-depth
make clean && make check rocqchk    # ROCQ and ROCQCHK name the commands, e.g. through an opam switch S:
                                    # ROCQ="opam exec --switch=S -- rocq compile" ROCQCHK="opam exec --switch=S -- rocqchk"
# expect: "closed under the global context: 25 of 25 (expected 25)", "check: OK", "rocqchk: no axioms"
diff assumptions.log results/assumptions.log
./run.sh && ./run2.sh && ./run3.sh  # one process, one core; a search of 3 million states holds a few GB
diff <(python3 summarize.py results/round*.txt | cut -d: -f2-) <(python3 summarize.py out/round*.txt | cut -d: -f2-)
python3 ptrcheck.py replay hole3-root --cap none    # one named run, step by step (well under a second)
```

`run.sh` was written before `ptrcheck.py` had `--fix3` and `--fix2 clear` (rounds 2 and 3 added them after what
round 1 found). The switches round 1 uses mean the same now, but its first table (`all`, every named run in every
setting) is longer today than in `results/round1.txt`.

## Runs

| Run | Result | Time |
|---|---|---|
| 2026-12-04 | Rocq: 25 of 25 closed, `check: OK`, `rocqchk`: `Axioms: <none>`; the checker: the tables above | Rocq about 1 min, `rocqchk` about 3 min; the three rounds 13, 21 and 10 min (each search 10 to 173 s); on a shared machine with no idle time left |
| 2026-12-05, rerun from this folder after a fresh copy (no build products) | Rocq: 25 of 25 closed, `check: OK`; `assumptions.log` identical to `results/`; `rocqchk`: no axioms (its log differs from `results/rocqchk.log` only in the first line, "Modules were successfully checked", which `-silent` leaves out). The checker: all 59 searches identical to the recorded ones in states, steps covered and first violations (`summarize.py`), none complete; round 2 and round 3 identical line for line apart from dates and wall times; round 1 differs only where `ptrcheck.py` grew after it was recorded: the longer `all` table, `fix3=off` in each setting, and one more event line per search (`walk-deeper-than-object: first after 7 steps`, an event added for round 2) | Rocq build, check and `rocqchk` 19 s wall; the three rounds 6, 12 and 6 min (each search 8 to 81 s), 25 min in all, on a shared machine (20 to 90% idle) |

## Review status

- **Machine-checked:** the 25 Rocq theorems (closed under the global context, `rocqchk` lists no axiom), under the
  hypotheses in their table; the checker's 7 named runs (replays) and 59 bounded searches, none complete (see "No
  search is complete"). The link between the models and the C code is the tables above, read by hand.
- **Independent review (2026-12-05):** the folder's claims were checked against its outputs and the code (every
  table cell against `results/`, the cited commits). The review rebuilt the Rocq part from a fresh copy
  (`make clean && make check rocqchk`: 25 of 25, no axioms, `assumptions.log` identical to `results/`), replayed
  `hole3-root` (BAD with `--cap none`, right with `--cap pr`) and compared `summarize.py` over the 2026-12-05 rerun
  with the recorded 59 lines. Its findings were applied the same day: the walk event's wording, and the hypothesis
  of the chain invariant.
- **Not reviewed by the maintainers.**

---

I used AI coding assistants (large language models) to help make the models and write this text. I've verified them myself and reviewed them.
