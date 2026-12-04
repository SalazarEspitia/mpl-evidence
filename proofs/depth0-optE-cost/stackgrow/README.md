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
- [Inferred] The trigger skips a collection while the heap is over 4x the counted allocation, and the counter is
  kept per thread, so neither the grown stacks nor the dead threads' allocation reach it. Not tested: signal
  handlers before the boot.

<!-- FIX-TEST: add the growStackCurrent fix's results here once its test is done (tests/depth0-stackgrow NOTE,
"2026-12-04: the fix"). -->
