# Stale suspect entries (issues 260 and 261)

**Upstream (MPLLang/mpl):** [issue 260](https://github.com/MPLLang/mpl/issues/260), [issue 261](https://github.com/MPLLang/mpl/issues/261); upstream PR: none. **Fork PR (SalazarEspitia/mpl):** [PR 36](https://github.com/SalazarEspitia/mpl/pull/36).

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

**Run.** `./run.sh` runs three parts into one table (`PARTS="msvspots parallel placement"`, the default, or any
of them). The first, `msvspots`, runs `msvspots safe 2 3 0 20000 ewt` on both builds, alternating, 10 runs per
row, at 2 and 4 processors and once more with settings that make collections very frequent. The other two parts
are below: [a third path](#a-third-path-the-parallel-suspect-clear) (`parallel`) and
[heap placement](#heap-placement-why-linux-shows-the-stale-entries-and-macos-mostly-doesnt) (`placement`).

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
