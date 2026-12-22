# Walk bug 2: a re-walked root with no remembered entry, freed while a reader holds it

**Upstream (MPLLang/mpl):** no issue or PR yet. **Fork PR (SalazarEspitia/mpl):**
[PR 56](https://github.com/SalazarEspitia/mpl/pull/56) (branch `fix-root-entry-rfixed`, rule RFixed and its guard).

**Run:** `./ev run root-entry-rfixed` (or `./run.sh` here). It builds upstream `main` 41dbc1ad9 and fork PR 56's head
b9baf1ff8 (two commits, that `main` merged in) if they aren't built yet, then prints the table and writes it to
`out/results.md`. Until 2026-12-21 it ran `main` ad125186b and the earlier head 076b8f6c2.

**Claim.** On `main`, a local collection can free an object that a task in a shallower heap still reads. With RFixed
every round is right, on the release and the debug runtime.

**How it happens** (lines at ad125186b; the model: [`proofs/weakcells-pins-g/`](../../proofs/weakcells-pins-g/)).
`make_entangled` gives a remembered-set entry only to the walk's root, and only when the root's pin type changes
(`decheck.c:425`, `if (pinChange && addToRemSet)`). A walk at depth 2 reaches Y through an immutable object P and pins
Y `PIN_ANY` at 2; the entry is P's. A reader across the fork at depth 1 then reads Y itself: Y is the root of a walk
at depth 1, already `PIN_ANY`, so lowering its unpin depth is not a pin-type change and no entry is added. After the
join at depth 2, the local collection drops P's entry and, if nothing it keeps points to Y, frees Y's chunk while the
depth-1 reader holds Y. RFixed gives the root an entry whenever it is managed, and the guard (the PR's second
commit) adds it only below its heap's depth.

**The programs** (with `common.sml` and `probe-stub.sml`):
- `rootentry ROUNDS REWALK [YLEN]`: the reproducer; `REWALK 0` is the control (Y's first pin is a root's); `YLEN 4`
  is a small Y. A run is right when its summary line says `damaged 0 invalid 0`.
- `rootimm ROUNDS REWALK`: the same with an immutable root.
- `stalesrc write`: a program for the debug assertion after the root's entry (a stale `PIN_ANY` source in the root
  heap). Both builds stop at it in a few runs: the stop exists on `main` and the PR doesn't add it. Its rows count the
  stops and carry no expectation.

**Expected:**

| | main ad125186b | RFixed (fork PR 56) |
|---|---|---|
| GitHub's Linux x86-64 and aarch64 runners (2026-12-04, two runs), release, 3 and 100 rounds | right: 0 damaged in 618 rounds per platform, though every round met the bug's conditions (the freed memory was not reused before the read) | right in every row (procs 4 and 8, a small Y, the immutable root) |
| the same, debug runtime | every run stops at `chunk.c:189`, `0 == chunk->numSuspects` (8 of 8): the chunk is freed | right, no assertion |
| `stalesrc`, debug runtime, 40 runs per build | stops: x86-64 0 and 13 of 40, aarch64 1 and 2 | stops: x86-64 0 and 9 of 40, aarch64 2 and 1 |
| the owner's Mac (2026-12-04) | 15 of 15 release runs damaged or crashed (10 damaged, 5 segmentation faults); debug 15 of 15 at the assertion | 0 of 690 rounds damaged, 0 of 600 with an immutable root; no assertion |

`main`'s release rows are in the table but have no expectation: on Linux they read undamaged data, on macOS they
fail. Its debug row has a soft one.

**Not here** (in fork PR 56): fork PR 45 (`MPLLang/mpl#282`'s fix) alone and with RFixed (PR 45 alone fails in every
run, RFixed with it is right), a second route to the same state through the concurrent collector (by reading, not
run), MLton's regression suite and MPL's examples on the fix (the same as `main` on both Linux runners), and the cost.

**Settings:** `RUNS` (3), `SRUNS` (40), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
