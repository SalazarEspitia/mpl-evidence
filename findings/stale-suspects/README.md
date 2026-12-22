# Stale suspect entries (issues 260 and 261)

**Upstream (MPLLang/mpl):** [issue 260](https://github.com/MPLLang/mpl/issues/260), [issue 261](https://github.com/MPLLang/mpl/issues/261); upstream PRs [277](https://github.com/MPLLang/mpl/pull/277) (issue 260's local-collection path, merged 2026-11-29; this folder's `base` predates it) and [278](https://github.com/MPLLang/mpl/pull/278) (the maintainer's, for issue 261's concurrent-collection path; merged 2026-11-30, 8fc581924; `base` predates it too). After PR 278 the parallel clear below is the path still open; on issue 261 (2026-11-30) the maintainer proposed turning off local collection of the clear set's depth while the clear runs; its runs against `main` 8fc581924 are in [`parallel-clear-nolgc/`](../parallel-clear-nolgc/). **Fork PR (SalazarEspitia/mpl):** [PR 36](https://github.com/SalazarEspitia/mpl/pull/36).

**Builds since 2026-12-21.** `base` is still `cc261-base` 5336a5cc4, from before PRs 277 and 278, and shows the bugs.
`main` is upstream `main` 41dbc1ad9, which has both fixes and still has the third path, the parallel clear. `weak` is
fork PR 36's head 80de01a21, rebased onto that `main`. The recorded results below are from the earlier builds they
name.

**Claim.** MPL's entanglement code keeps a list of "suspect" objects per heap, apart from the chunks the
objects live in. Collections can free a suspect's chunk and leave its entry in the list. A later clear then
writes into memory that is free or already reused, and the program crashes somewhere else, or, rarely, prints
a wrong result. The weak-cells prototype (`cc-suspects-weakcells`) removes the crashes.

**How it happens** (lines on `cc261-base`, 5336a5cc4).

- An object becomes a suspect when bit 30 of its header is set (`SUSPECT_MASK`, `entanglement-suspects.h:6`)
  and its address is stored in the list of a heap (`ES_add`, called at `assign.c:210` and `decheck.c:450`,
  `:517`).
- A concurrent collection frees every chunk of its scope that holds no marked object
  (`concurrent-collection.c:1170-1171`). Nothing in `concurrent-collection.c` reads a suspect list, so an
  unmarked suspect goes with its chunk and its entry stays. This is issue 261.
- At the next join, `clear_suspect` (`entanglement-suspects.c:47`) reads the word before the entry's address
  as a header and clears bit 30 of it with a compare-and-swap (`:67-68`). If the chunk has been reused, that
  word is someone else's data. A pointer there with bit 30 set now points exactly 1 GiB lower.
- The crash comes later and elsewhere: a concurrent collection following the changed pointer
  (`CC_tryUnpinOrKeepPinned`, `concurrent-collection.c:758`), its marking, the program's own code, or
  `clear_suspect` itself when the old chunk is unmapped.
- issue 260 is the same on another path: a local collection frees the chunk of a pinned suspect it never reached,
  and `copySuspect` or `clear_suspect` reads it afterwards.

**Why the base is `cc261-base` and not `main`.** On `main` this program crashes for several reasons at once.
`cc261-base` is upstream `main` (ddb5b5c08) plus the proposed fix for issue 260, two fixes for the public
remembered set, and a write-barrier fix. With those in, what still crashes is the stale entries of issue 261 alone,
so the comparison with weak cells changes one thing.

**The program.** `msvspots.sml` is a stress test: tasks share tables of mutable cells, write fresh cells into
their parent's table, read what their sibling wrote, and check every cell. It prints `bad 0` when all its data
is intact.

**Run.** `./run.sh` runs four parts into one table (`PARTS="msvspots parallel placement wcspace"`, the default,
or any of them). The first, `msvspots`, runs `msvspots safe 2 3 0 20000 ewt` on both builds, alternating, 10 runs
per row, at 2 and 4 processors and once more with settings that make collections very frequent. The other three
parts are below: [a third path](#a-third-path-the-parallel-suspect-clear) (`parallel`),
[heap placement](#heap-placement-why-linux-shows-the-stale-entries-and-macos-mostly-doesnt) (`placement`) and
[wcspace](#wcspace-a-second-program-main-against-the-base-and-weak-cells) (`wcspace`).

**Expected.**

| | Linux x86-64 | macOS arm64 |
|---|---|---|
| base | crashes in most runs: 32 of 80 right over eight settings on a 16-core (32-thread) machine | mostly right at the default heap placement; the heap placement part below shows why, and how to make it crash |
| weak cells | 80 of 80 right | all right |

The base's crashes are spread over the places named above; `out/results.md` lists each one's signal and frames.

## A third path: the parallel suspect clear

**Claim.** There is a third way for a suspect entry to outlive its object, besides issues 260 and 261, and neither
issue 260's fix nor keeping suspects' chunks alive during a concurrent collection covers it. When a join has more
than 10,000 suspects to clear, the scheduler clears them in parallel, and a local collection can run between
taking the list and clearing it. The clear then writes into forwarding pointers and freed chunks.

After upstream PR 278 the maintainer proposed closing this window by keeping local collections off the list's
depth during the clear: the runs are in [`parallel-clear-nolgc/`](../parallel-clear-nolgc/), and models of the
window, of PR 278's counts and of that proposal in [`proofs/parclear-route/`](../../proofs/parclear-route/).

**How it happens** (lines on `cc261-base`, 5336a5cc4).

- `maybeParClearSuspectsAtDepth` (`basis-library/schedulers/spork/Scheduler.sml:988`) takes the list out of
  its heap into `malloc`ed memory (`HH.takeClearSetAtDepth`, `:993`; `ES_takeClearSet`,
  `entanglement-suspects.c:217`).
- The next allocation, `ArrayExtra.alloc numGrains` (`:998`), is a sequence allocation, and those always
  evaluate the local-collection policy.
- A local collection that runs there, at the list's depth, copies the suspects without seeing their entries
  (the list is not in the heap any more) and frees the from-space.
- `clear_suspect_par_safe` (`entanglement-suspects.c:267`) then clears bit 30 (`:286`) of words that are now
  forwarding pointers or lie in freed chunks.

**The program.** `t3.sml` allocates N mutable cells in one task and has its children store a fresh value into
each one, so each cell becomes a suspect of the parent's depth; the join clears them. It then allocates and
checks every cell, and prints `bad 0` when they are intact.

**Run.** The part `parallel` runs seven settings of `t3` on both builds, alternating, 5 runs per row (rows
`parallel clear: ...`).

**Expected.** The stray writes mostly land where nothing shows, so this finding has two kinds of evidence:

- **Counts.** The weak-cells build checks each entry before using it and counts the ones it drops
  (`@mpl gc-summary`). The row `parallel clear: stale entries ...` sums, over its runs, the entries the parallel clear found pointing
  into freed chunks or at forwarded objects. Above 0 means the situation arose; the base does a write for each.
  One run of the plain setting at 2 processors drops about 200,000 (Linux and macOS alike).
- **Crashes.** On Linux (16 cores, 32 threads) the base crashed in 2 of 6 runs of the plain settings with 2 or 4
  processors, in the write barrier, and ran right in the others. Weak cells: all right. On macOS crashes are
  rarer (the heap's placement again, see the next section).

## Heap placement: why Linux shows the stale entries and macOS mostly doesn't

**Claim.** Whether the stale-entry bug above crashes a program depends on bit 30 of the
heap's addresses. With the heap where bit 30 is clear, the same build runs right every time; where it is set,
it crashes in almost every run. This is also the way to reproduce the bug on a Mac.

**How it happens.** The stray clear turns bit 30 off in a word it takes for an object header
(`clear_suspect`, `entanglement-suspects.c:67-68` on `cc261-base`; `SUSPECT_MASK` is 0x40000000,
`entanglement-suspects.h:6`). When the word is a pointer:

- if the pointer's bit 30 is already clear, the compare-and-swap writes the value it read: nothing changes;
- if it is set, the pointer moves 1 GiB down, and whoever follows it next crashes.

Linux maps the heap around 0x7fxxxxxxxxxx, randomized, so bit 30 is set in about half of the addresses. On
macOS arm64 the heap of these runs sat around 0x12xxxxxxx, where bit 30 is clear.

**The build.** `heapaddr-hint` (757d675aa) is `cc261-base` plus one measurement-only change in
`runtime/gc/block-allocator.c` (`:243-278`): with `MPL_HEAP_HINT=<hex address>` set, every heap mapping is
asked for at consecutive addresses from there, inside one 1 GiB window, so bit 30 is the same in every heap
address. It prints a line on stderr if the kernel ignores the hint or the window fills up. It is not for
merging.

**Run.** The part `placement` runs `msvspots safe 2 3 0 20000 ewt` on `heapaddr-hint` at 4 processors
(`HP_PROCS`), 15 runs of each, alternating (rows `heap placement: ...`):

- default placement (variable unset);
- `MPL_HEAP_HINT=0x300000000000`: bit 30 clear;
- `MPL_HEAP_HINT=0x300040000000`: bit 30 set.

**Expected** (right runs).

| | Linux x86-64 (16 cores, 32 threads) | macOS arm64 |
|---|---|---|
| default | 24 of 50 | 5 of 5 |
| bit 30 clear | 50 of 50 | 5 of 5 |
| bit 30 set | 4 of 50 | 2 of 5 |

The stale writes happen in all three; only their effect differs. A heap that happens to sit where bit 30 is
clear hides the bug, it doesn't remove it.

These three parts were the folders `stale-suspects/`, `parallel-clear/` and `heap-placement/` of the fork's
`linux-evidence` branch, where their earlier CI tables are; their rows now carry the part's name first.

## wcspace: a second program, main against the base and weak cells

**Claim.** A second program, written for another purpose, shows the same thing as `msvspots` on Linux: the base
crashes in the local collector, where the stale suspect entries lead, and weak cells
([SalazarEspitia/mpl#36](https://github.com/SalazarEspitia/mpl/pull/36)) remove those crashes. Upstream main
dc5ddf163, run here until 2026-12-21, crashed on it more often still, mostly in `HM_foreachPublic`, from a bug the
base has the fix of (crash family 2's A, [MPLLang/mpl#272](https://github.com/MPLLang/mpl/pull/272), in main since
2026-12-21; `crash-family-2/` runs this program on the earlier main with each fix alone).

**The program.** `wcspace.sml` (from the owner's notes, `repro/cases/entangle-wrong/`, first written as a space
test for weak cells): in each level a producer overwrites the messages of a mailbox its parent owns while a
concurrent consumer reads them, so every message read is an entangled read that pins it and makes it a suspect,
and the producer's next round makes it garbage while its entry waits for the level's join. Both sides allocate
between rounds, so collections run inside the loop. It checks every message and prints `bad 0` when all are
intact.

**Run.** The part `wcspace` runs `wcspace small 20 200 2000 4 20000` with `@mpl max-cc-depth 6` (the cell
`deep`; `WC_CELLS="deep steady"` adds `steady`, `wcspace small 200 40 4000 1 20000`) on three builds, one run of
each in turn, 5 runs per row (`RUNS`) at procs 4 (`WC_PROCS`; 3 on a machine with fewer than 4 cores), with the
runtime options of the Linux records (`gc-summary`, `log-level "block-allocator:info cc-collection:info"`,
`block-usage-sample-interval 200m`; `WC_LOG=0` for `gc-summary` alone). Each run's output is kept compressed (the
log is about 12 MB a run).

| Name | What | Commit |
|---|---|---|
| `up-41db` (main) | upstream main (until 2026-12-21 dc5ddf163, `up-dc5d`) | 41dbc1ad9 |
| `base` | `cc261-base`: main ddb5b5c08 + the fix for issue 260, crash family 2's A and B, the write-barrier fix | 5336a5cc4 |
| `weak` | `cc-suspects-weakcells`, weak cells rebased onto that main, in place of PR 278's counts (SalazarEspitia/mpl#36; until 2026-12-21 c08f29257, on the base) | 80de01a21 |

**Expected.** Right runs on Linux x86-64 (WSL2, 16 cores, 32 threads), the cell `deep`: parts A and C of
`repro/linux-entangle-wrong.sh` (2026-11-27 and 11-28), and part D for main (in `crash-family-2/records/`). Main is
dc5ddf163 and weak c08f29257 in this section's numbers; 41dbc1ad9 and 80de01a21 haven't been run on Linux yet:

| Build | procs 4 | procs 8 | procs 16 |
|---|---|---|---|
| main | 18 of 30 (parts A and C: 18 crashes in `HM_foreachPublic`, 17 of them at 0x18, in 60 runs at procs 4-16) | 6 of 30 | 8 of 30 |
| base | 9 of 10 | 3 of 10 (crashes in `forwardHHObjptr`, `tryUnpinOrKeepPinned`) | 5 of 10 (one hang) |
| weak | 19 of 20 | 20 of 20 | 18 of 20 (crashes in `localFreeBlocks`) |

The cell `steady` crashes less: main 18, 18 and 17 of 20 at procs 4, 8 and 16; base 10, 10, 8 of 10; weak 20, 19,
19 of 20. At procs 1 every run is right (main and weak, 5 of 5 each cell). The crash that remains on weak cells,
in the block allocator (`localFreeBlocks`), shows on main too (3 times over both runs), so it doesn't come from
the weak cells. On macOS arm64 main shows the same crash at 0x18 in `HM_foreachPublic` (the one Mac run of the
part, 2026-11-28), and the program also gives wrong results (`bad N`, `Subscript`, `Fail: Sequence.length`) on
every build, weak cells included: a separate finding, not this one.

**What EXPECT means here.** Every expectation of the part is soft and on Linux only: the crashes are races, a
row of 5 runs can miss them, and on macOS wrong results mix with them on every build. The base is expected to fail
in some runs of `deep` at procs 8 and 16, and weak cells in at most one run of a row; main 41dbc1ad9 has no
expectation yet (dc5ddf163 was expected to fail in some runs). On CI's 4-core runners the part runs at procs 4,
where the base is mostly right; the base against weak cells, the evidence for SalazarEspitia/mpl#36, needs procs 8
and more: a local run with `WC_PROCS="4 8 16" RUNS=10` (high-core, not CI; GAPS row 5 of the notes defers those
runs).

**Records.** [`records/`](records/): the two Linux runs above (`summary.txt` and `runs.tsv` of each).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
