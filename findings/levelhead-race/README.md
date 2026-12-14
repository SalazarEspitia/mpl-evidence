# Path compression's stale store

**Fork PR (SalazarEspitia/mpl):** [PR 71](https://github.com/SalazarEspitia/mpl/pull/71) (branch
`fix-levelhead-depth-atomics`), its last commit a0504130c ("Path compression: CAS the chunk's levelHead from the
value it started from"). No upstream issue or PR yet.

**Run:** `./ev run levelhead-race` (or `./run.sh` here). It builds the two compilers below if they aren't built yet,
runs the program in two modes with the release and debug runtimes, then prints the table and writes it to
`out/results.md`.

**Claim.** A thread A that path-compresses a chunk it reached by entanglement (`HM_getLevelHeadPathCompress`) can
store a heap record's union-find node into the chunk after the chunk's owner B has joined that heap away and kept
the chunk in a local collection that retired the node. The chunk then names a retired node, which the heap records'
EBR frees three epochs later while the chunk still names it. It needs only sequential consistency, not a weak
memory order. Fork PR 71's last commit makes the store a compare-and-swap from the value the walk started from, which
fails here and leaves the chunk on the node B's collection set.

**How it happens** (lines at bb9f43dbe; B owns heaps H3 > H4 > H5 at depths 3-5, A is a stolen sibling at depth 3,
r a ref at depth 2):

1. B, at depth 5, allocates o (a large array: its own chunk C, `levelHead` H5's node) and stores it into r: a
   down-pointer, so o is pinned at unpin depth 2 and remembered in H5 (`assign.c:190`, `:201`).
2. B's join at depth 5 links H5 into H4 (`hierarchical-heap.c:409`). C still names H5's node, which now points to
   H4's.
3. A reads r (an entangled read) and runs a local collection with o on its stack. `forwardHHObjptr` compresses every
   pointer it meets before its scope check (`hierarchical-heap-collection.c:1755`, `:1766`): the walk starts at H5's
   node (`chunk.c:530`) and ends at H4's. A stops just before its store (`chunk.c:556`).
4. B's join at depth 4 links H4 into H3.
5. B's local collection at depth 3 keeps C (o is still pinned), sets C's `levelHead` to H3's node and retires H4's
   and H5's nodes (`HM_HH_freeAllDependants`, `hierarchical-heap-collection.c:749`).
6. A resumes and stores H4's node into C: C survives B's collection and names a retired node.

Until EBR frees it, H4's node still points up to H3's, so lookups give the right heap. After the free, any lookup of
C's heap (barriers, `make_entangled`, the next collection's compression) reads freed memory; once the node is reused,
C appears to belong to an unrelated heap.

**The probe** (fork branch `probe-lh-race`, fe9104409 on bb9f43dbe, test only, not for merging). Off unless
`MPL_LH_RACE` is set. With it set, the first compression that would store into a chunk of a heap deeper than its own
thread parks before the store; the owner waits at its next join of a heap with dependants until the compressor is
parked; the owner's next local collection that keeps the chunk releases the compressor after retiring the
dependants, waits for the store, and prints `lh-race: RESULT OK` (the `levelHead` unchanged) or `lh-race: RESULT
STALE` (the store put back a retired node). It also prints `lh-race: FREED ... DANGLING` if EBR later frees that node
while the chunk still names it.

**The program.** `lhrace.sml` builds the fork tree above at procs 2 (B processor 0, A processor 1), with the runtime
options `max-cc-depth 0 min-collection-size 1G` so that only its two forced collections run. `lhrace race` stops
after the race; `lhrace uaf N` then has both sides allocate (so the heap records' EBR advances and frees H4's node),
B collects again, and both check o. It prints `check A|B: ok|WRONG`, `timeout: ...` if a step didn't happen in 10 s,
and `end`.

**Builds** (`common/refs.sh`): `plain` is the probe on bb9f43dbe, fork PR 71 before its CAS (`lh-plain`); `cas` is
fork PR 71's head a0504130c with the probe merged (`lh-cas`); `-dbg` is each with the debug runtime.

**Expected:** `plain` gives `RESULT STALE` in every run: the release program still ends with both checks ok (the
stale node did no visible harm in these runs), and the debug runtime fails the assertion at
`hierarchical-heap-collection.c:799`; `cas` gives `RESULT OK` in every run, release and debug, race and uaf. A run
on `main` itself has no probe, so the window is a few instructions wide and no run here measures how often it opens.

**Settings:** `RUNS` (3 per build in race; uaf runs `RUNS` - 1), `N` (300), `LH_TLIMIT` (120 s per run), and
`MPL_LH_PLAIN`, `MPL_LH_CAS` for compilers already built.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and the probe, and write this text. I've verified it myself and reviewed it.
