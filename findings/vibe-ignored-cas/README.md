# vibe-arm64 leaves out a compare-and-swap whose result is unused

**Upstream (MPLLang/mpl):** no issue or PR yet. **Fork PR (SalazarEspitia/mpl):**
[PR 86](https://github.com/SalazarEspitia/mpl/pull/86) (branch `fix-vibe-arm64-ignored-cas`).

**Run:** `./ev run vibe-ignored-cas` (or `./run.sh` here), on an arm64 machine. It builds upstream `main` 45d66a4e0 and
fork PR 86's head 198904085 (one commit on it), if they aren't built yet, then prints the table and writes it to
`out/results.md`.

**Claim.** In a program compiled with `-codegen vibe-arm64`, a compare-and-swap whose result is ignored never stores.
The default code generator (C) is right. With fork PR 86, `vibe-arm64` is right too.

**How it happens** (lines at 45d66a4e0). `mlton/codegen/vibe-arm64-codegen/vibe-arm64-items.fun:39-41` drops every
primitive that has no destination, as pure. `Ref_cas` and `Array_cas` aren't pure. Fork PR 86 keeps a primitive that
may have a side effect and only leaves out storing its result.

**The programs.** `cas.sml` is a five-line example: it swaps 0 for 1 in a ref and in an array element, ignores both
results, and prints the two values: `1 1` when right. `casall.sml` does the same at 14 types (words of each size, reals,
objects), with swaps that succeed and that fail, other values live across them, and objects that are then collected.

**Expected** (the owner's Mac, 2026-12-27; runs that were right, over the release and debug runtimes and procs 1, 4 and 8):

| | main 45d66a4e0 | fork PR 86 |
|---|---|---|
| `casall`, `vibe-arm64` | 0 of 6 | 6 of 6 |
| `casall`, C | 6 of 6 | 6 of 6 |
| `cas`, `vibe-arm64` | prints `0 0` | prints `1 1` |

This folder on CI (2026-12-28) gave the same in every row, on Linux aarch64 and macOS arm64.

**Not here** (in fork PR 86): the assembly of programs that ignore no such result (identical), and MLton's regression
suite with `vibe-arm64` (the same as `main`).

**Settings:** `RUNS` (2), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
