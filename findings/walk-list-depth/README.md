# Walk bug 1: a suspect bit cleared too early, and a write lost

**Upstream (MPLLang/mpl):** no issue or PR yet. **Fork PR (SalazarEspitia/mpl):**
[PR 55](https://github.com/SalazarEspitia/mpl/pull/55) (branch `fix-walk-list-depth`, change (a)).

**Run:** `./ev run walk-list-depth` (or `./run.sh` here). It builds upstream `main` 41dbc1ad9 and fork PR 55's head
8575f56d7 (one commit, that `main` merged in) if they aren't built yet, then prints the table and writes it to
`out/results.md`. Until 2026-12-21 it ran `main` ad125186b and the earlier head c9184d549.

**Claim.** On `main`, a write into an entangled object can be lost: the program writes a value through one task and
reads back the old one through another, with no error. With change (a) no round loses it, on the release and the
debug runtime.

**How it happens** (lines at ad125186b; the model: [`proofs/weakcells-forward-walkfix/`](../../proofs/weakcells-forward-walkfix/),
`FIX-NOTES.md`, "The hazard in the code today"). An entangled read walks (`make_entangled`) into an object X in a
shallower heap and lists X as a suspect at the walk's depth, deeper than X's own heap. The join at that depth clears
X's suspect bit while the forks between X's heap and that depth are still open. A task across one of those forks
then reads X through the barrier's fast path (the bit is clear), gets an object that nothing pins for it, and writes
into it; a local collection moves the object in between, so the write goes to the old copy and is lost. Change (a)
lists a reached mutable object no deeper than its own heap, so its bit is cleared only at the join that closes
every fork above it.

**The programs** (with `common.sml` and `probe-stub.sml`):
- `walkclear ROUNDS WALK`: the reproducer, one fork between X's heap and the walk; `WALK 0` is the control (no walk).
- `walkgap ROUNDS WALK RD`: the same with a gap of two depths; `RD` (1 or 2) is the depth of the fork the reader
  sits across.

A run is right when its summary line says `lost 0`. The rounds need three tasks running at once and stolen forks,
so the program runs at procs 4 and 8 (debug at 4).

**Expected:**

| | main ad125186b | change (a) (fork PR 55) |
|---|---|---|
| GitHub's Linux x86-64 and aarch64 runners (2026-12-04), release, procs 4 and 8, 3 runs per row | every run loses the write (15 of 15 per platform) | 21 of 21 right |
| the same, debug runtime, procs 4 | every run bad (x86-64: 1 wrong and 1 segfault per program; aarch64 4 of 4 wrong) | right, no assertion |
| the owner's Mac (2026-12-04) | 200 of 200 rounds lost (walkclear), 600 of 600 (walkgap) | 0 of 3,200 and 0 of 1,000 |

**Not here** (in fork PR 55): the model and its theorems, the two other branches that change the same walk, MLton's
regression suite and MPL's examples on the fix (the same as `main` on both Linux runners), and the cost.

**Settings:** `RUNS` (3), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
