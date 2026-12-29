# The debug runtime hangs with a large live heap at the default heartbeat

**Upstream (MPLLang/mpl):** no issue or PR yet. **Fork PR (SalazarEspitia/mpl):**
[PR 84](https://github.com/SalazarEspitia/mpl/pull/84) (branch `fix-dbg-heartbeat-walk`).

**Run:** `./ev run dbg-heartbeat-walk` (or `./run.sh` here). It builds upstream `main` 45d66a4e0 and the same with fork
PR 84's head 80954c830 merged in, if they aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** Only programs built with the debug runtime (`-debug-runtime true`) are affected. With 100 MB of small objects
live and the default heartbeat, `main` doesn't finish; with fork PR 84 it does, in seconds.

**How it happens.** With assertions on, `HM_ensureHierarchicalHeapAssurances`
(`runtime/gc/local-heap.c`) walks every chunk of the thread's heap and its ancestors, twice a call. The heartbeat's
signal handler makes such calls on the interrupted thread's heap. With many chunks the walks take longer than the
heartbeat's period (500 us), so the program hardly advances. Fork PR 84 leaves these walks out while the handler runs;
the program's own calls still make them.

**The program** (`bigheap.sml`) builds a list of the given size, then computes a parallel Fibonacci number and checks the
list's length. The folder also runs a small heap, and the large one with a longer heartbeat, as controls.

**Expected** (runs that finished):

| | main 45d66a4e0 | with fork PR 84 |
|---|---|---|
| GitHub's Linux x86-64 runners (2026-12-27), 100 MB live, 90 s limit | 0 of 3 | 3 of 3, median 7 s |
| GitHub's Linux aarch64 runners (2026-12-27), the same | 0 of 3 | 3 of 3, median 9 s |
| this folder on CI (2026-12-28), Linux x86-64 and aarch64, the same | 0 of 3 on each | 3 of 3 on each, median 7 s and 8 s |
| the same, with `heartbeat-us 5000` | 3 of 3 on each | 3 of 3 on each |
| the owner's Mac, 300 MB live, 60 s limit (`main` 41dbc1ad9) | 0 of 3 | 3 of 3, 7 s each |

macOS isn't on CI here: its chunks are 16 KiB, so it takes a larger heap to stall.

**The cost,** in fork PR 84: a corrupted chunk list can be reported later than on `main`, or not at all in some cases.
Its text has the measurements. Also there: the other programs that hung, and MLton's regression suite and MPL's
examples.

**Settings:** `RUNS` (3), `HB_TLIMIT` (90 s), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
