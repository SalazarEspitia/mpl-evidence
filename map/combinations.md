# The open fork PRs run together

The [map](README.md) says which fixes need which others: a fix's argument rests on premises, and other fixes are
what make those premises true. Each fork PR was tested on its own, against upstream `main`, in its folder under
[`../findings/`](../findings/). This page tests the map's predictions about *combinations*. Do the bugs that a PR
leaves behind go away when the PRs the map names are merged with it? Do fixes that work alone still work together?
And does a combination bring a new bug, or the same bug in a different form?

State as of 2026-12-05. Correctness only, no timing. Linux x86-64 and Linux aarch64 (GitHub's 4-core runners);
macOS wasn't run.

## How it was run

Six combinations were made, each upstream `main` `ad125186b` with the PRs' heads merged in a fixed order. They are
on the fork as branches `combo-NAME`. Each has a temporary mpl-evidence branch, `tmp-combo-NAME`, not for merging.
On that branch, every finding's fix build whose fork PRs are all in the combination is redefined as the
combination. Those folders' rows then run on the combination, against the expectations written for the PR alone.
The rows for upstream `main` don't change. A folder `tmp/combo-suite` runs MLton's regression suite and MPL's 13
examples (release and debug, procs 1 and 4) on `main` and on the combination, and compares them.

So each folder's table shows the PR alone's expectation next to what the combination did. A mismatch is one of
three things:

| Mark | Meaning |
|---|---|
| (E) | **Expected by construction.** The row expects a bug that the PR alone leaves, and another PR in the combination fixes it (the map predicts this). |
| (U) | **Upstream `main`'s row.** An intermittent bug of `main` didn't show in this run's few runs. It isn't about the combination. |
| (D) | **A difference the combination makes.** Not predicted. |

The counts are small: 2 to 8 runs per row. A bug that shows in one run of five here could show more often, or not
at all, with more runs. Each "0 of N" is that many runs, not a proof.

## The combinations

| name | fork PRs | why this set | from |
|---|---|---|---|
| acq | 51, 52, 54, 57 (with 43), 59 (with 58) | The ordering chain the map gives for fork PR 52: its EBR premise (51), its header accesses (54), the reader's load order (58, with 59's release store), and the compare-and-swap repair that runs in 52's window (57). | theory |
| pins | 38, 45, 46, 50, 52, 55, 56 | The pinning fixes: 45 with 56 (its root rule) and 52 (its premise A), 55 and 50 (lemma S and the cap), 38 and 46 alongside. Without 54 or 58/59, to see which bugs the ordering half and the pinning half each remove. | theory |
| g1b | 38, 43, 45, 46, 50, 52, 54, 55, 56, 57, 59 | The map's group 1, "entangled reads and pins", with option B (fork PR 59). Never built as a whole before. | theory |
| g1a | the same with 58 in place of 59 | Group 1 with fork PR 58 alone, to see whether option B makes any difference inside the group. | theory |
| rest | 5, 10, 18, 21, 23, 28 (with 24-27), 29, 30, 31, 39, 40, 44, 47, 48, 51, 53 | Every open code PR outside group 1. The map links few of them (30 with 31; 51 and 39 both in EBR; 5, 23 and 40 at the top level). | mostly a guess |
| all | all 27 open code PRs above | Everything at once. | a guess |

Left out: the documentation PRs (33, 41, 42) and the prototypes (34, 35, 36).

**Conflicts.** Four pairs change the same lines. Each is resolved the same way in every combination that has both:

- **54 with 57**, in `markAndAdd`'s two write-backs (`hierarchical-heap-collection.c`). Fork PR 57's
  compare-and-swap write-back stays. A successful swap is also a release store, which is what fork PR 54 wanted. The
  map's row for upstream PR 291 already said the two share these stores.
- **47 with 52**, in `RefP_cas` and `ArrayP_cas` (`c-chunk.h`): fork PR 47's `Objptr` parameter, with fork PR 52's
  call to `Assignable_casObjptr`.
- **50 with 54**, in `manage_entangled`: fork PR 50's two caps, then fork PR 54's relaxed header load.
- **38 with 54, 55 and 56**, in `make_entangled`. Fork PR 38 replaces the recursion with a worklist, and what PRs
  54, 55 and 56 changed in the recursive version is carried over by hand:
  - 54: acquire loads of an object's fields, and a release store of a moved pointer;
  - 55: list an object no deeper than its own heap;
  - 56: the root's entry when it is left pinned below its heap's depth.

  This is new code, in no PR. It was reviewed against each PR's diff, with no problem found. It differs from 54 in
  one way: a weak object's field also gets an acquire load, which is stronger.

## What the map predicted, and what happened

Run IDs link to the GitHub Actions runs (x86-64 / aarch64).

### acq: 51, 52, 54, 57, 59

**Predicted** (the map's rows for fork PRs 52, 54, 57 and 58):
- Issue 287's program is right on both platforms. Fork PR 52 closes the window. Its premises are all present: EBR
  (51), header accesses (54), and the reader's load order (58/59).
- Fork PR 54 alone fails that program, since it doesn't touch the window; here it should be right.
- Fork PR 57's repair holds.

**Happened** (runs [47555327506](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555327506) /
[47555329976](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555329976)): as predicted, on both
platforms.

- Issue 287's program:
  - right in 15 of 15 runs in `src-acq`'s group A on each platform;
  - right in 8 of 8 at procs 4 and at procs 8 in `rb-fastpath`;
  - `main` crashed or was wrong in 12 of 15 runs on x86-64 and 10 of 15 on aarch64.
- The compare-and-swap repair, the lost store and the suite and examples hold.
- The only mismatches are (E), fork PR 54's rows, now right, and (U).

### pins: 38, 45, 46, 50, 52, 55, 56

**Predicted:**
- The pinning findings hold.
- Issue 287's program stays wrong on x86-64 in some runs, because the read barrier's fast path is still unfixed. The
  map's row for fork PR 54 says the program is right on x86-64 "only with `-fno-tree-sink` (the report) or with the
  fast-path fix".
- On aarch64 it is right, as fork PR 52 alone is.

**Happened** (runs [47555332448](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555332448) /
[47555334592](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555334592)): as predicted.

- The pinning folders (PIN_ANY, the root entry, walk change (a), the cap, the debug write barrier, PR 38's worklist)
  all hold on both platforms, and so do the suite and examples.
- On x86-64 the combination is wrong in 5 of 15 runs of issue 287's program in `src-acq`, and in 1 of 8 at each
  procs count in `rb-fastpath`.
- Two controls rule out a different bug:
  - the same build with `-fno-tree-sink` is right in 15 of 15;
  - fork PR 52 with fork PR 58 is right in 16 of 16.
- On aarch64 it is right everywhere.

**One difference (D), small:**
- Fork PR 52 alone was right at procs 2 and 4 on x86-64 in this test and wrong only at procs 8.
- With the pinning PRs it was also wrong at procs 2 (1 of 5) and procs 4 (2 of 5). The failure is the same kind, a
  wrong result and no crash, and `-fno-tree-sink` removes it, so it is the same bug.
- With 5 runs per row this may be chance, or the pinning PRs may shift the timing. More runs would tell.

### g1b and g1a: group 1, with 59 or with 58

**Predicted:** everything in acq and pins, together, on both platforms. Option A (58) and option B (59) should look
the same on hardware. The herd7 tests show that the acquire load alone rules out the bad outcome under the Arm and
x86-TSO models with `main`'s writer. Option B's release store matters only under C11's model (RC11), which a run
can't show.

**Happened** (g1b runs [47555318404](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555318404) /
[47555320578](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555320578); g1a runs
[47555322989](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555322989) /
[47555325272](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555325272)): as predicted.

- All 12 folders hold on both platforms, with both options. The suite and examples are the same as `main`'s.
- Issue 287's program is right in every run (15 of 15 and 8 of 8 per row), on x86-64 too: the fast-path fix
  removes what pins left.
- g1a and g1b gave the same results row by row.
- Mismatches: only (E), fork PR 54's and fork PR 52's rows that the group now makes right, and (U).

### rest: the 16 PRs outside group 1

**Predicted:**
- The map shares few premises among these. 30 and 31 are each other's (each removes one crash class).
  51 and 39 touch EBR in different ways (ordering, alignment).
- The statistics and compiler PRs share no premise with anything.
- The guess was that they don't interact.

**Happened** (runs [47555336940](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555336940) /
[47555339119](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555339119)): as predicted; no interaction found.

- **Folders that hold on both platforms:** the statistics PRs (26 of 26 rows), the depth-0 design (fork PR 23,
  28 of 28), `groups-empty`, `splittypes-cas`, `retire-dependants`, fork PR 39's EBR alignment, and fork PR 44's CC
  root list (no barrier crash on the combination; `main` had 2 to 5 in 20 runs on aarch64).
- **(E):**
  - Fork PR 53 alone doesn't compile `compareAndSwap` on a `real ref` with GCC 15 on x86-64. That is fork PR 47's
    case, and 47 is here, so the program compiles and is right in 3 of 3 runs.
  - Fork PR 31 alone leaves `crash-family-2`'s class A; fork PR 30 removes it, and both are here.
  - The suite differs from `main`'s in three tests:
    - `int-inf.const-shift` and `real-ref-cas` are new tests from fork PRs 21 and 53. `main` has no result for
      them, and the combination passes both.
    - `ref-flatten-cas` doesn't compile on `main` with GCC 15 on x86-64, and passes with fork PR 47.
- **Crashes left, as with the PRs alone:**
  - Issue 274's crash (class C) still ends some runs of `crash-family-2` and of the CC root list, as it does with
    each PR alone (mpl-evidence's results for the PRs alone show C in the same rows). Once (aarch64, `crash-family-2`,
    procs 4) it showed where the folder had seen it only at procs 16 and more; with the PRs alone it also shows at
    procs 4 in the `wcspace` rows.
  - `wcspace`'s "other" crashes, a separate finding, are on every build.
- **Fork PR 5's two folder rows that fail:** see the next section and [Fork PR 5's own rows](#fork-pr-5s-own-rows).
- **(U):** `main`'s barrier crashes and class A didn't show in some rows this time.

### all: the 27 open code PRs

**Predicted:** the union of the above. A guess: nothing in the map links group 1 with the rest.

**Happened** (runs [47555313561](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555313561) /
[47555316283](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47555316283)): as predicted. Everything in g1b and in rest holds together: every fix row that held for its own combination holds
here on both platforms. The (E) and (U) mismatches are the same as above.

- **Issue 287's program:** right in every run on both platforms.
- **Fork PR 5's peak memory at procs 4 (x86-64):** one run of three reached 289 MB, where fork PR 5 alone has
  stayed at or under 44 MB. A follow-up ran 30 runs per build at procs 4 on each platform (branch `tmp-f5-peak`;
  first run [47565066508](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47565066508) / [47565068624](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47565068624), second run
  [47565924897](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47565924897) / [47565928043](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47565928043); tables in
  [`combinations/f5-peak-first/`](combinations/f5-peak-first/) and [`combinations/f5-peak-second/`](combinations/f5-peak-second/)).
  It ran fork PR 5 alone, `all` and `rest`, interleaved; every run was right. A second run added fork PR 5
  merged onto `ad125186b` by itself (`f5ad`), since fork PR 5's own branch is on an older upstream `main`,
  `5677a3830`. Peak memory at procs 4, 30 runs per build (median / largest / runs over 64 MB):

  | runner | PR 5 alone (on `5677a3830`) | PR 5 on `ad125186b` | all | rest |
  |---|---|---|---|---|
  | x86-64, first run (an Azure host) | 19 / 44 / 0 | - | 20 / 73 / 1 | 19 / 59 / 0 |
  | x86-64, second run (an AWS host) | 35 / 338 / 14 | 264 / 394 / 21 | 322 / 400 / 27 | 300 / 381 / 20 |
  | aarch64, first run | 43 / 82 / 6 | - | 49 / 89 / 11 | 51 / 92 / 11 |
  | aarch64, second run | 27 / 78 / 1 | 17 / 85 / 3 | 30 / 142 / 1 | 37 / 84 / 3 |

  - On three of the four runners, the combinations' peaks are like fork PR 5's alone.
  - On the AWS host, every build on `ad125186b` had a median peak 7 to 9 times fork PR 5's on `5677a3830`
    in this run. Two later runs on AWS hosts (Intel Xeon 6975P-C, 40 runs per build) found fork PR 5 alone
    high too: over 64 MB in 17 and 24 of 40 runs, against 29 and 32 of 40 on `ad125186b`. So the host is the main
    factor, and the newer upstream base adds to it. Combining fork PRs doesn't.
  - Upstream `main` keeps 563-577 MB in every run on every host; fork PR 5's high runs keep 200-450 MB. On the Mac
    and on a 16-core Linux machine fork PR 5 stays at 8 MB at procs 4.
  - A later probe found that the spread follows CPU contention. With nothing beside it, fork PR 5 stays at 9 MB
    on seven runner hosts; with the harness's memory sampler or busy loops beside it, the high runs come back, and
    they complete fewer concurrent collections. Hosts differ in how much the contention hurts. Tables:
    [`combinations/f5-load/`](combinations/f5-load/).
  - Upstream `main` does the same without fork PR 5 when its garbage is at depth 1. A control program (the ref
    created after a large array) stays at 28 MB with nothing beside it and goes above 64 MB in 17-32 of 40 runs per
    host with two busy loops beside it, on `main` as with fork PR 5. Tables:
    [`combinations/f5-late/`](combinations/f5-late/).
  - The harness has since stopped running processes beside a program (`common/lib.sh`, "Watching a run without
    disturbing it"). Through the changed harness fork PR 5 peaks as it does with nothing beside it: 0 of 280 runs
    above 64 MB on seven runner hosts, where the old watch loop gave 63 of 280. Tables:
    [`combinations/f5-harness/`](combinations/f5-harness/).
  - Two later probes on upstream `main` alone: a sequential program at procs 4 confined to 2 CPUs, or with two busy
    loops beside it, keeps up to 3-4 GB in its long runs (15-28 MB alone); with a large live structure, even alone
    on 4 free CPUs, procs 4 keeps 2-4 times procs 1's peak; and the debug runtime doesn't finish a
    recursion 100,000 frames deep at the default heartbeat period. Tables:
    [`combinations/main-seq-deep/`](combinations/main-seq-deep/).
  - The folder's limit, 64 MB at procs 4, was too tight for GitHub's runners even for fork PR 5 alone: its row
    failed when any of its 3 runs passed 64 MB, and fork PR 5 alone did in 1 to 14 runs of 30 here. The folder's
    check has since changed: at procs 4, every run of the fix must stay below every run of `main`, and a median of at
    most 64 MB is a soft check.

## Fork PR 5's own rows

Two kinds of rows in `boot-depth0-chunk` fail on `rest` and `all`. Neither comes from combining.

- **Peak memory at procs 4** (one run of three over 64 MB: 289 MB on `all` x86-64, 88 MB on `rest` aarch64): see
  the table under [all](#all-the-27-open-code-prs). Fork PR 5 alone passes 64 MB in some runs on GitHub's runners too.
- **The debug runtime's stress, 200 rounds, procs 1 and 2** ("2 hung" in each row, on both platforms and both
  combinations): each run reached the folder's 120 s limit. Fork PR 5 alone does the same on every Linux CI run
  since 2026-11-29; on macOS these runs take 61 to 90 s. A follow-up gave them 1800 s (branch `tmp-f5-dbgtime`):
  upstream `main`'s debug runtime didn't finish in 1800 s either, nor fork PR 5's, at procs 1 on both platforms
  (runs [47563236124](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47563236124) /
  [47563238340](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47563238340)). Even 5 rounds didn't
  finish in 300 s, with one thread at full CPU (runs
  [47572260325](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47572260325) /
  [47572262435](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47572262435)). So these rows say
  something about the debug runtime on Linux CI, not about fork PR 5 or the combinations. The cause, found later:
  at every heartbeat (500 microseconds by default) the debug runtime walks the whole stack to check the promotion
  stack's answer (`findPromotableFrame`, assertions only), and this test's stack is 20,000 frames deep. With
  `@mpl heartbeat-us 50000` the rows finish on CI, and the folder now runs them that way (its README explains).

## Summary

- **No new bug, and no known bug in a new form**, in any of the six combinations, on either platform, in the rows
  and runs made.
- **The map's predictions held.** Issue 287's program is right whenever fork PRs 52, 54 and 58 (or 59) are
  together, and still wrong on x86-64 when the fast-path fix (58/59) is missing, with the same signature. Each
  bug a PR leaves behind went away when the map's partner PR was added: fork PR 54's with 52 and 58, class A
  with 30 and 31, fork PR 53's GCC 15 build with 47.
- **Option A (58) and option B (59)** gave the same results inside group 1.
- **One small difference (D):** with the pinning PRs and without 58/59, issue 287's program also failed at procs
  2 and 4 on x86-64, where fork PR 52 alone failed only at procs 8. It is the same bug, and 5 runs per row can't
  tell chance from a shift in timing.
- **Not from combining:** issue 274's crash (class C) and `wcspace`'s other crashes remain, as with the PRs
  alone. Fork PR 5's procs-4 peak and debug-runtime rows fail on CI with fork PR 5 alone too.
- **Worth a closer look:** on some 4-core x86-64 hosts (AWS, Intel), fork PR 5's peak at procs 4 is high in about
  half the runs, alone or combined, and a little more often on the newer upstream `main`; the Mac and a 16-core
  Linux machine don't show it.

**The tables.** Every run's tables are stored under [`combinations/`](combinations/), by combination, platform
and folder (`FOLDER.md`, with the results, the runs and the verdict next to it), since the CI artifacts expire
after 7 days. The first two follow-ups on fork PR 5 are there too, as `f5-peak-first` and `f5-peak-second`.

---

I used AI coding assistants (large language models) to help make these combinations, run them and write this page. I've checked it against the folders myself.
