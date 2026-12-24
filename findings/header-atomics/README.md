# Header atomics: plain header accesses racing with atomic writes (no behaviour change, checked on issue 287's program)

**Upstream (MPLLang/mpl):** no issue or PR yet; related to [issue 287](https://github.com/MPLLang/mpl/issues/287)
only through the code it touches. **Fork PR (SalazarEspitia/mpl):**
[PR 54](https://github.com/SalazarEspitia/mpl/pull/54) (branch `fix-hdr-atomics`, eight commits on upstream
`main` 41dbc1ad9).

**Run:** `./ev run header-atomics` (or `./run.sh` here). It builds upstream `main` 41dbc1ad9, fork PR 54's head
74b860c55, and that head merged with fork PR 52's head a925ba3fe, if they aren't built yet, then prints the table and
writes it to `out/results.md`. Until 2026-12-21 it ran `main` ad125186b, 45d944582 and 26ac51fac; the results below are
theirs unless they say otherwise. In the rebase one commit dropped out: upstream PR 291 stores a copy's address with a
compare-and-swap, where the branch had made the two stores release stores.

**Claim.** The runtime reads object headers with plain loads while other threads change the same headers with atomic
read-modify-writes (a reader's pin and suspect mark, the join's clear, an unpin, the concurrent collector's mark, the
local collection's relocation). In C11 each such pair is a data race; as compiled today nothing is seen, and the risk
is the compiler. Fork PR 54 makes those accesses atomic: relaxed loads where a header read can meet one of those
writes, an acquire fence before a forwarding pointer is followed, release stores of a copy's address, and acquire
loads in the read barrier's traversal of immutable objects. This folder shows that the change keeps the runtime's
behaviour: alone it fails issue 287's program as `main` does (it doesn't touch that window), and merged with fork
PR 52 (issue 287's fix) every run is right.

**The program** is `../src-acq/srcacq.sml` (issue 287's), group A (`arr 10 5000 700 1000 1 8 0 0`; debug
`arr 5 2000 ...`) and the control (r in the parent's heap). A run is right when it prints `ok`.

**Expected:**

| GitHub's Linux runners (2026-12-04) | x86-64 | aarch64 |
|---|---|---|
| `main`, release, procs 2 / 4 / 8 | 3 / 0 / 0 right of 5 | 5 / 0 / 0 right of 5 |
| the branch alone (`hdr`) | 2 / 0 / 0 right of 5 | 5 / 0 / 0 right of 5 |
| the branch with fork PR 52 (`hdr52`) | 5 / 5 / 3 right of 5 | 15 of 15 right |
| `hdr52` with `-cc-opt -fno-tree-sink` (`hdr52nts`) | 15 of 15 right | 15 of 15 right |
| debug runtime, procs 2: `main` / `hdr` / `hdr52` | 1 / 1 / 1 right of 2 | 2 / 2 / 2 right of 2 |
| the control | right, every build | right, every build |

The owner's Mac (2026-12-04): `main` 2 of 2 segmentation faults at procs 4, the branch alone 3 of 3 failed, the branch
with fork PR 52 15 of 15 right and debug 2 of 2.

`hdr52`'s wrong runs on x86-64 are not this branch's: GCC's `-ftree-sink` moves the read barrier's inlined header
test ahead of the read in the program's generated C, so the barrier is skipped (fork PR 52's open case; see
`../src-acq/`). The same merge built with `-fno-tree-sink` is right in 15 of 15. So `hdr52` is held to "all right"
on aarch64 and in the `-fno-tree-sink` build, softly on x86-64; the debug `hdr52` row (built without the flag) is
soft too.

**Not here** (in fork PR 54): the GenMC models of the reader against the relocation (a data race under RC11; under
IMM a suspect mark that misses the pinned header; no error under TSO and ARMv8), the audit of every header access,
MLton's regression suite with `-type-check true` and MPL's examples (identical to `main`, test by test and run by run,
on both Linux runners), the disassembly of the runtime with GCC on Linux and with clang on macOS (no `lock` or
`mfence` added on x86-64; the added aarch64 orderings per function), and the cost.

**Settings:** `RUNS` (5), `DRUNS` (2), `CRUNS` (2), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
