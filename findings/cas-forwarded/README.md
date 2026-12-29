# F1: a compare-and-swap reported done that wasn't (an object forwarded, its field not yet written back)

**Upstream (MPLLang/mpl):** no issue or PR yet; the change needs the fixes for
[issue 285](https://github.com/MPLLang/mpl/issues/285) (upstream PR [291](https://github.com/MPLLang/mpl/pull/291),
merged 2026-12-21) and [issue 287](https://github.com/MPLLang/mpl/issues/287). **Fork PR (SalazarEspitia/mpl):**
[PR 57](https://github.com/SalazarEspitia/mpl/pull/57) (branch `fix-cas-forwarded`: fork PR 52, with upstream `main`
41dbc1ad9 merged in, plus two commits; fork PR 43 is in `main` as PR 291).

**Run:** `./ev run cas-forwarded` (or `./run.sh` here). It builds upstream `main` 41dbc1ad9, fork PR 57's head
b964d1d11 (two commits on fork PR 52's head 16033e420), and two test-only builds with a delay (below), if they aren't
built yet, then prints the table and writes it to `out/results.md`. From 2026-12-21 to 2026-12-28 the folder ran the
head bec5c25b3, from 2026-12-16 the head 4253ecfdc against `main` 1928961be, and before that 617a1228c against
ad125186b (the rows of "Expected" say
which).

**Claim.** `MLton.Parallel.compareAndSwap` on a field that holds a boxed value can report a swap as done (its result
equals the expected value) when it wasn't, and the program loses the new value. PR 57's repair makes every such swap
either done or reported refused.

**How it happens** (fork PR 57's "Problem"). A local collection copies object A to A' and forwards A before it
writes A' into the fields that held A. A task whose entangled read goes through the read barrier gets A'. Its
compare-and-swap expecting A' finds A, so the hardware swap fails; the result is then managed as an entangled read,
which follows the forwarding pointer and returns A', the expected value. The repair (in fork PR 52's
`Assignable_casObjptr`, inside the window PR 52 opens) swaps again over the older address when the value found
resolves to the expected object. It is correct only with PR 43's write-back by compare-and-swap.

**The program** `lostcas-stress.sml` (`lostcas-stress.mlb`): one task fills an array with one object and another
swaps a fresh value into every slot while local collections run; the summary line counts rounds with a swap reported
done and not done (claimed-lost) and with one done and reported refused (done-refused). A row is right when both are 0
(refused swaps in round 1 are issue 285's lost store, not F1, and are not read). Arguments: `ROUNDS N WARM`.

The window is narrow, so two builds add a delay (fork branches `probe41-delay-52` 39f519021 and `probe41-delay-57`
50ff9c540, 882eaddf8's delay put before the swap of upstream PR 291; test only, never for merging): with
`MPL_F1_DELAY=2000` it spins before each first-phase write-back.

| build | what |
|---|---|
| `d52` | fork PR 52's head 16033e420, without the repair, + the delay (`d52-1603` in `common/refs.sh`; until 2026-12-21 `d4352`: fork PRs 43 and 52, d296d4558) |
| `dfold` | fork PR 57's head + the delay (`dfold-b964`) |
| `f57` | fork PR 57's head b964d1d11 (no delay; `f57-b964`) |
| `main` | upstream 41dbc1ad9 (`up-41db`) |

The folder also runs issue 287's program (`../src-acq/srcacq.mlb`, `arr 10 5000 700 1000 1 8 0 0`) on PR 57, since
the repair sits inside PR 52's window; `f57nts` is the same build with `-cc-opt -fno-tree-sink`.

**Expected:**

| | without the repair | PR 57 |
|---|---|---|
| GitHub's Linux x86-64 and aarch64 runners (2026-12-04, two runs; the earlier head 617a1228c, `main` ad125186b), with the delay | `d4352`: 85-93 of 100 rounds claimed-lost, every run | `dfold`: 0 of 100, release 6 of 6, debug 4 of 4 |
| the same, no delay | `main`: wrong in round 1 only (issue 285's lost store, which PR 43 fixes) | `f57`: right, 3 of 3 |
| issue 287's program | | aarch64 16 of 16 right; x86-64 12 of 16, and 10 of 10 with `-fno-tree-sink` |
| the owner's Mac (2026-12-04), with the delay | 97 of 100 rounds, each of 3 runs | 0 of 100, release 3 of 3, debug 3 of 3 |
| the same Linux runners (2026-12-13, one run; the head 4253ecfdc, on the temporary branch `tmp-onetry`, where `main` was still ad125186b), with the delay | `d4352`: claimed-lost rounds in 3 of 3 runs on each | `dfold`: release 3 of 3, debug 2 of 2 right on each |
| the same, no delay | `main`: wrong, 3 of 3 on each | `f57`: right, 3 of 3 on each |
| issue 287's program, the head | | aarch64 10 of 10 right; x86-64 8 of 10 (2 wrong at procs 8), and 10 of 10 with `-fno-tree-sink` on each |

The x86-64 wrong runs of issue 287's program are not this repair's: GCC's `-ftree-sink` moves the read barrier's
inlined header test ahead of the read, so the barrier is skipped (see `../src-acq/` and `../header-atomics/`). That
row is held to "all right" only on aarch64 and in the `-fno-tree-sink` build.

**Not here** (in fork PR 57): the GenMC model of the repair and of the done-reported-refused case (seen only there),
the probe that ties each claimed-lost swap to the interleaving above, runs without the delay on a loaded machine,
MLton's regression suite and MPL's examples on the fix (the same as `main` on both Linux runners), and the cost.

**Settings:** `RUNS` (3), `DRUNS` (2), `SRUNS` (5), and those of `common/lib.sh`.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
