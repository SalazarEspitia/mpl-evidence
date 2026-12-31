# A local collection can leave the program allocating in the root heap

**Upstream (MPLLang/mpl):** [issue 310](https://github.com/MPLLang/mpl/issues/310). Related: [PR 297](https://github.com/MPLLang/mpl/pull/297)
(merged 2026-12-20), which fixed the same effect at boot; that case is in [`boot-depth0-chunk`](../boot-depth0-chunk/).

**Run:** `./ev run ancestor-chunk-depth0` (or `./run.sh` here). It builds upstream main 45d66a4e0 if it isn't built yet, then prints the
table and writes it to `out/results.md`.

**Claim.** With `@mpl min-collection-depth 1`, a program that collects once and then makes a top-level ref can keep every value ever stored
in that ref. With default settings it doesn't.

**How it happens** (lines at 45d66a4e0). After a local collection, a thread resumes allocating in the last chunk of the deepest heap on its
path that isn't empty ([`hierarchical-heap-collection.c`](https://github.com/MPLLang/mpl/blob/45d66a4e02212a4f142479490f28f71154cbd059/runtime/gc/hierarchical-heap-collection.c), at the end of
`HM_HHC_collectLocal`). If the collection emptied every heap from the thread's depth to depth 1, that chunk is the root heap's. The root heap
isn't collected ([issue 115](https://github.com/MPLLang/mpl/issues/115)), and what is stored into its objects is pinned. The program's
original thread takes depth 1 in a local collection only when `min-collection-depth` is 1; the default is 2.

**The program.** `top-ref-gc.sml`, the issue's: it calls `MLton.GC.collect`, makes a top-level `int list ref`, and gives it a new list of 100
elements 100,000 times. It prints `5050`. Compiled with `-default-type int64`.

**Expected** (peak memory; every run prints `5050`):

| | procs | default settings | `min-collection-depth 1` |
|---|---|---|---|
| the owner's Mac (2026-12-30, 3 runs each) | 1 | 4 MB | 537 MB |
| | 4 | 8 to 15 MB | 539 MB |
| GitHub's Linux x86-64 runner (2026-12-30, 3 runs each) | 1 | 4 MB | 605 to 606 MB |
| | 4 | 9 to 44 MB | 606 MB |
| GitHub's Linux aarch64 runner (2026-12-30, 3 runs each) | 1 | 4 MB | 605 MB |
| | 4 | 9 MB | 606 MB |

**Not here:** the fixes that issue 310 discusses.

**Settings:** `RUNS` (3), `P4` (4; 3 on a machine with fewer than 4 cores), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the programs and write this text. I've verified it myself and reviewed it.
