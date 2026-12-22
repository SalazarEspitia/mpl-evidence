# The root heap at depth 0 (issue 115): three designs

**Upstream (MPLLang/mpl):** [issue 115](https://github.com/MPLLang/mpl/issues/115); upstream PR [250](https://github.com/MPLLang/mpl/pull/250) (closed unmerged, an earlier design that collected depth 1 at depth 1). **Fork PRs (SalazarEspitia/mpl):** [PR 23](https://github.com/SalazarEspitia/mpl/pull/23) (design A), [PR 34](https://github.com/SalazarEspitia/mpl/pull/34) (design E), [PR 35](https://github.com/SalazarEspitia/mpl/pull/35) (option 1), drafts.

**Run:** `./ev run depth0-root-heap` (or `./run.sh` here). It builds upstream `main` and the three designs if they
aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** MPL never collects the root heap, the heap at depth 0. A sequential program (no `par`), and the part of
any program that runs before the scheduler boots, allocate there, so they keep everything they allocate: a loop
that makes a 10-element list ten million times peaks at 3.6 GB on Linux, where MLton needs 1 MB. Three designs on
the fork collect it; each gives MLton's outputs on every case here and stays at a few megabytes to 236 MB:

- **A** (fork PR 23): collect the root heap before the scheduler boots; the other depth-0 heaps (those of C calls
  into SML) are scanned whole at each collection.
- **E** (fork PR 34): one heap before the boot, handed to whichever thread runs; the design proposed on issue 115
  (the owner's comment of 2026-11-26).
- **option 1** (fork PR 35): callbacks from C run in their caller's heap; a registry of the pre-boot heaps is read
  as roots.

The PRs differ in how they treat C calls into SML before the boot, nested callbacks, and the hand-over at the boot;
the cases here are the ones all three must get right. Each is a draft on upstream main 5677a3830 (A a5113860b,
E 21f186164, option 1 dcb5323d6; until 2026-12-21 this folder ran E at 561d10e69 and option 1 at 3e1420b2a); the issue thread asks the maintainers which design they prefer.

**The programs** (the owner's `repro/cases/depth0-optE/`, the same files as `repro/cases/depth0/`, unchanged):

| Case | What |
|---|---|
| `loop` | sequential: each iteration allocates a short list and drops it |
| `live` | sequential, live data kept at depth 0 across collections: a 1M-element list in a global, refs updated in the loop (the write barrier at depth 0), a forced `MLton.GC.collect` |
| `export` | calls from C (`export.c`) into an exported function, which allocates in the C-call worker's own depth-0 heap and stores into a global ref of the main heap |
| `xheapa`, `xheapb` | stores across the depth-0 heaps in both directions (a stale remembered-set entry in an earlier draft) |
| `boot` | depth-0 data made before the boot (`pre.sml`) read after it, at the top level and in parallel |

`CASE.ok` is MLton 20241230's output (macOS arm64; MLton 20210117 on Linux printed the same); `boot.ok` is upstream
main's, since `boot` needs the scheduler.

**Run.** Each case on each build at procs 1 (`boot` also at procs 4, or 3 on machines with fewer than 4 cores), 1
run per row (`RUNS`), under a 2500 MB cap (`D0_MEM_MB`): main keeps everything, and a run of main is stopped there
(a short run can pass the cap between two samples; the peak then shows it). A row per case gives each build's
peak.

**Expected.**

| Case | upstream main (Linux / macOS) | each design (Linux / macOS) |
|---|---|---|
| loop | 3596 MB / past the cap | 3 / 4 MB |
| live | stopped at 4 GB / 4838 MB | 236 / 236 MB |
| export | stopped at 4 GB / past the cap | 3-4 / 4-6 MB |
| xheapa | 2179 / 1939 MB | 26 / 29 MB |
| xheapb | 2234 / 1985 MB | 21-26 / 27-29 MB |
| boot, procs 1 | 1634 / 1451 MB | 109 / 111 MB |
| boot, procs 4 | 1639 / 1455 MB | 112-115 / 115 MB |

Every design's output is the reference's in every case (Linux 2026-11-26, `repro/verify-115-prs.sh`: 134 PASS, 0
FAIL over these and more cases, release and debug runtimes, on the PRs' heads before their rebase onto 5677a3830;
macOS 2026-11-27, `tests/depth0-rebase/`: 102 PASS, 0 FAIL on the rebased heads).

**What EXPECT means here** (`manifest.sh`). Each design is expected right, and under 300 MB, in every case. Main
keeping everything is not a race, so main above 1000 MB is a hard expectation too (a finding still never fails
its CI job).

**Not here.** The debug runtime's runs, nested callbacks, signals during callbacks, weak pointers before the boot,
MPL's regression suite and examples for each design, and the timing of parallel-ml-bench (geomean against main:
option 1 0.989-1.013, E 0.996-1.015, Linux, 2026-11-25) are in the records and the owner's notes
(`repro/verify-115-prs.sh`, `tests/depth0-rebase/`); they take hours, and the timing needs a quiet machine.

**Records.** [`records/`](records/): the Linux runs of 2026-11-22 to 11-26 (`repro/linux-next.sh` part D0,
`repro/linux-d0dbg.sh`, `linux-d0optE.sh`, `linux-d0optEchk.sh`, `linux-d0opt1.sh`, `linux-d0opt1dbg.sh`,
`verify-115-prs.sh`, and the parallel-ml-bench timings), and, as `history-*`, the runs behind upstream PR 250 (fork
PR 4) of 2026-11-18.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
