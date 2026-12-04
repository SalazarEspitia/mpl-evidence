# Stack growth before the boot, on design E's build (2026-12-03; corrected 2026-12-04)

**Correction, 2026-12-04.** The first version said a program can't make threads of its own before the boot, and
inferred that U stays within a small multiple of the deepest stack. Both were wrong: only `MLton.Thread.switch` is
unsupported; `MLton.Thread.Basic.copy` and `switchTo` make and run threads there. With many threads that each grow a
deep stack and die, and little counted allocation between them, E doesn't collect and memory grows with the number
of threads (`threads.sml`, below). The same correction was posted on upstream issue 115.

A test of the space bound's term U (chunks of grown stacks, which `growStackCurrent` doesn't count for the trigger).

- `stack.sml`: K rounds; mode `deep` recurses D frames deep (not a tail call, no heap allocation), then allocates a
  list of M elements; mode `heap` allocates the list only. Arguments `K D M MODE`.
- `cb.sml`, `cb.c`: C calls an exported function N times; each call recurses D frames deep. Arguments `N D`.
- `threads.sml` (added 2026-12-04): K rounds; each round copies a prototype thread (`MLton.Thread.Basic.copy`) and
  switches to it; mode `deep`: the thread recurses D frames deep, switches back and is dead; mode `heap`: no
  recursion. After each round the main thread allocates a list of M elements. Arguments `K D M MODE`.

All three use the basis only, so the scheduler never boots and the whole program runs before the boot, at depth 0.
(An earlier version of `stack.sml` with `MLton.Thread.switch` stopped with "MLton.Thread.switch unsupported", on E
and on `main`; `MLton.Thread.Basic` works, as `threads.sml` shows.)

**Builds:** E = SalazarEspitia/mpl PR 34's head 561d10e69; `main` = ad125186b. `mpl -output stack stack.mlb`;
`mpl -export-header cb.h -stop tc cb.mlb`, then `mpl -output cb cb.mlb cb.c`; `mpl -output threads threads.mlb`.
**Runs:** `./stack @mpl procs 1 gc-summary -- K D M MODE` under `/usr/bin/time -l`, one program at a time, macOS
arm64 (Apple silicon), a machine shared with other light jobs. Max RSS and local collections; all exit 0 with the
right output.

`stack`, D = M = 1,000,000:

| K | E, deep | E, heap | `main`, deep | `main`, heap |
|---|---|---|---|---|
| 1 | 51.5 MiB, 1 | 33.7 MiB, 2 | 52.5 MiB, 0 | 34.0 MiB, 0 |
| 5 | 179.0 MiB, 1 | 97.5 MiB, 3 | 180.2 MiB, 0 | 161.6 MiB, 0 |
| 20 | 304.0 MiB, 4 | 157.2 MiB, 8 | 552.0 MiB, 0 | 554.1 MiB, 0 |
| 50 | 303.9 MiB, 9 | 157.2 MiB, 19 | 1006.2 MiB, 0 | 1172.0 MiB, 0 |

`stack` on E, D = 4,000,000, M = 1,000 (almost no counted allocation): K = 1, 75.8 MiB; K = 20, 76.4 MiB; no
collection.

`cb`: E, D = 100,000: N = 10, 100, 1000 give 4.4, 4.4, 4.5 MiB; D = 1,000,000: N = 1, 10, 100 give 20.9 MiB each.
`main`: 4.5 MiB (D = 100,000, every N) and 21.0 MiB (D = 1,000,000, N = 100). No collection.

`threads`, D = 1,000,000 (2026-12-04, same builds and settings):

| K | M | E, deep | E, heap | `main`, deep |
|---|---|---|---|---|
| 1 | 1,000,000 | 50.4 MiB, 1 | | |
| 5 | 1,000,000 | 154.2 MiB, 2 | | 251.7 MiB, 0 |
| 20 | 1,000,000 | 237.8 MiB, 6 | | 999.8 MiB, 0 |
| 50 | 1,000,000 | 237.8 MiB, 19 | 157.2 MiB, 16 | |
| 20 | 100,000 | 425.0 MiB, 0 | | |
| 50 | 100,000 | 1059.4 MiB, 0 | | |
| 100 | 100,000 | 2116.6 MiB, 0 | 18.1 MiB, 31 | |
| 50 | 10,000 | 915.8 MiB, 0 | | |

`stack` on E with the same small M stays bounded: K = 50, M = 100,000: 162.8 MiB, 2 collections; M = 10,000: 32.7
MiB, 1 collection.

**Reading.**
- **One thread:** on E memory stops growing with the rounds in both modes. With the recursion it levels off about
  twice as high, with about half the collections: the uncounted stack chunks delay collections, as the model's
  lemma says, but they don't pile up. The calls from C reuse one stack.
- **Many threads:** with little counted allocation between threads, E never collects. Each dead thread's grown
  stack (about 21 MiB at D = 1M) stays, uncounted, and memory grows linearly with the number of threads: 2.1 GiB at
  100. With more allocation (M = 1M) it levels off at 238 MiB. `main` never collects before the boot and is worse
  in every row, about 50 MiB per thread. So U is bounded by a small multiple of the deepest stack only for one
  thread and for calls from C, not in general.
- [Inferred] The trigger skips a collection while the heap is over 4x the counted allocation, and
  `growStackCurrent` doesn't count a new stack chunk, so the grown stacks never reach it. (E does pass the
  allocation count on with the one heap at each switch before the boot, so the dead threads' counted allocation is
  not lost; the fix below relies on that.) Not tested: signal handlers before the boot.

## The fix: count a grown stack's new chunk (2026-12-04)

E's branch (SalazarEspitia/mpl PR 34) now has a fix, f23a42fda (with a comment-only follow-up, 21f186164): in
`growStackCurrent`, a stack that grows into a new chunk counts that chunk towards the next collection, through
`HM_HH_addRecentBytesAllocated`, as other new chunks are counted. A probe without E's hand-over of the count at a
switch (each thread keeps its own count; e2907c826, measurement only, not in the PR) tells the two parts apart.
Builds: E 561d10e69, the fix ("sc") and the probe ("nc"), runtime-only rebuilds; settings and machine as above;
single runs.

- `threadslive.sml`, `threadslive.mlb` (added): `threads.sml` plus a list of L elements made first and kept live to
  the end (about 96 MB at L = 4,000,000). With that much live data, four times one thread's grown stack is less
  than the heap, so a thread's own count can't start a collection; only counts that add up over threads can.
  Arguments `K D M MODE L`.

`threads`, D = 1,000,000, max RSS and local collections:

| K | M | E | the fix | the probe (no carry) |
|---|---|---|---|---|
| 5 | 100,000 | 108.0 MiB, 0 | 27.4 MiB, 6 | 32.7 MiB, 10 |
| 20 | 100,000 | 425.0 MiB, 0 | 27.4 MiB, 21 | 34.9 MiB, 33 |
| 50 | 100,000 | 1059.4 MiB, 0 | 27.4 MiB, 51 | 39.7 MiB, 79 |
| 100 | 100,000 | 2116.6 MiB, 0 | 27.4 MiB, 101 | 42.4 MiB, 162 |
| 50 | 10,000 | 915.8 MiB, 0 | 24.1 MiB, 51 | 30.2 MiB, 55 |
| 20 / 50 / 100 | 1,000,000 | 237.8 MiB (6 / 19 / 34) | 99.1 MiB (29 / 71 / 141) | 199.7 / 225.5 / 225.5 MiB |

The heap controls (no recursion) are the same on all three builds.

`threadslive`, D = 1,000,000, M = 100,000, L = 4,000,000, peak memory footprint and local collections:

| K | E | the fix | the probe (no carry) |
|---|---|---|---|
| 20 | 544.9 MiB, 3 | 460.8 MiB, 4 | 544.9 MiB, 3 |
| 50 | 1178.3 MiB, 3 | 526.5 MiB, 6 | 1178.3 MiB, 3 |
| 100 | 2235.9 MiB, 3 | 527.3 MiB, 9 | 2235.8 MiB, 3 |
| 100, heap (control) | 436.8 MiB, 3 | 436.8 MiB, 3 | 436.8 MiB, 3 |

**Reading.**
- With the fix, memory no longer grows with the number of threads: 27.4 MiB from 5 to 100 threads at M = 100,000,
  99.1 MiB at M = 1,000,000 (238 MiB on E), and 527 MiB with 96 MB live (437 MiB for the control).
- Counting the stacks is needed, and so is the hand-over of the count at a switch, which E already has: without it
  (the probe) `threadslive` grows exactly as E does.
- Where E already collected (M = 1,000,000), the fix collects about four times as often (141 against 34 at K = 100),
  in small collections (bytes in scope 5% higher); the run took up to 1.3 times E's time on this shared machine
  (single runs, indicative only). Where E never collected, the fix was faster (290 against 379 ms at K = 100, M =
  100,000).
- `stack` (one thread) and `cb`: memory within a few MiB of E in every cell; `cb` now makes 1 or 2 collections
  instead of 0. Every run gave the right output.
- With the fix, U (uncounted chunks) is empty before the boot: grown stacks become part of the counted allocation.
  The Rocq model in this folder still has `SGrowStack` uncounted; it is not updated here.
- Not measured: after the boot.
