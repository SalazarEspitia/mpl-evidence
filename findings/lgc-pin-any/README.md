# The local collector and PIN_ANY objects that make_entangled re-pinned

**Upstream (MPLLang/mpl):** [issue 282](https://github.com/MPLLang/mpl/issues/282); upstream PR: 296 (merged 2026-12-26, 45d66a4e0). **Fork PR
(SalazarEspitia/mpl):** [PR 45](https://github.com/SalazarEspitia/mpl/pull/45) (branch `fix-lgc-drop-pin-any`).

**Run:** `./ev run lgc-pin-any` (or `./run.sh` here). It builds upstream `main` 8fc581924 and fork PR 45's head (929cfa14d: both commits, rebased onto 8fc581924) if they aren't built yet, then prints the table and writes it to `out/results.md`. The records and the table below are from the first commit on 300aaf276 (aa12b62d2); the fork PR's text has the runs of both commits on 8fc581924.

**Claim.** A local collection can free objects that entangled readers still point to, and the program then reads
freed memory: wrong results, `Fail: Sequence.length`, segfaults or bus errors, or the concurrent collector stopping
on a garbage header (`cannot handle tag N`). With default settings.

**How it happens** (lines at 300aaf276). `tryUnpinOrKeepPinned` drops a down-pointer entry that comes from deeper
than the object's unpin depth (`hierarchical-heap-collection.c:1612`), because "There will be some other remembered
entry coming from the unpinDepth level". That holds when a down-pointer set the unpin depth, but not when
`make_entangled` lowered it: `make_entangled` pins everything it reaches `PIN_ANY` at the readers' LCA, but adds an
entangled entry only for the root of its traversal (`decheck.c:410`, `:425`). So when an entangled read walks into
a vector whose elements live in a deeper heap, the elements are re-pinned at a shallower depth without entries; the
element heap's next local collection drops the vector's down-pointer entry, nothing else reaches the element, and
its chunk is freed while the vector and the readers still point into it. Fork PR 45 keeps such a `PIN_ANY` object
by marking and scanning it (`LGC_markAndScan`, which gives it an entangled entry as for any `PIN_ANY` object the
collection reaches); the down-pointer entry still goes.

**The program.** `t269s.sml` (make-entangled-stack's): issue 269's racy list build, its cells holding vectors whose
elements live in a deeper heap. `t269s MODE 1500 N 10 0 l` with MODE `vvec1` (nested vectors), `vtup2` (a tuple of
two pointers) or `vlist`. A right run's first line ends in ` ok`. The race needs several processors: at procs 2
the rule never fired in the runs.

**Expected** ([records/](records/)):

| | main 300aaf276 | the fix (fork PR 45) |
|---|---|---|
| macOS arm64 (2026-11-29), procs 8, 5 runs per payload | right in 4 of 15 (`vtup2` 0, `vvec1` 0, `vlist` 4) | 15 of 15 |
| Linux x86-64, 16 cores (2026-11-30), procs 8 and 16, 5 runs per payload | right in 7 of 30 (procs 8: `vvec1` 2, `vtup2` 0, `vlist` 1; procs 16: 2, 0, 2) | 30 of 30 |

The same bug is the likely cause of make-entangled-stack's rare crash of its fix build in `makeInitialElem` on
Linux (its `wide vvec1` row): that build has the stack fix, not this one.

**Not here** (in fork PR 45 and issue 282): how the cause was traced (the debug runtime's `chunk->magic` assertion
on a chunk a local collection freed; a probe counting `PIN_ANY` objects in freed chunks, 12,818 and 15,940 at procs
8, 0 at procs 2; a log of pins and drops), the two alternative fixes, the regression suite and the examples on the
fix (the same as main), and the timing (not measured yet).

**Settings:** `SIDES` (`main fix`; `main` alone is the weekly watch's), `RUNS` (5), `PROCS` (`8`), `MODES` (`vvec1
vtup2 vlist`), `MAIN_BUILD` (`up-300a`), `PIN_TLIMIT` (seconds before a run counts as hung, 120), `MPL_UP_300A`
and `MPL_PIN` for compilers already built.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
