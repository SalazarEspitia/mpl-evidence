# Stack growth before the boot, on design E's build (2026-12-03)

A test of the space bound's term U (chunks of grown stacks, which `growStackCurrent` doesn't count for the trigger).

- `stack.sml`: K rounds; mode `deep` recurses D frames deep (not a tail call, no heap allocation), then allocates a
  list of M elements; mode `heap` allocates the list only. Arguments `K D M MODE`.
- `cb.sml`, `cb.c`: C calls an exported function N times; each call recurses D frames deep. Arguments `N D`.

Both use the basis only, so the scheduler never boots and the whole program runs before the boot, at depth 0. A
program can't make threads of its own there: an earlier version with `MLton.Thread` stopped with
"MLton.Thread.switch unsupported", on E and on `main`.

**Builds:** E = SalazarEspitia/mpl PR 34's head 561d10e69; `main` = ad125186b. `mpl -output stack stack.mlb`;
`mpl -export-header cb.h -stop tc cb.mlb`, then `mpl -output cb cb.mlb cb.c`.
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

**Reading.** On E memory stops growing with the rounds in both modes. With the recursion it levels off about
twice as high, with about half the collections: the uncounted stack chunks delay collections, as the model's lemma
says, but they don't pile up. The calls from C reuse one stack. [Inferred] With one thread of its own and one stack
for calls from C, U stays within a small multiple of the deepest stack. Not tested: signal handlers before the boot.
