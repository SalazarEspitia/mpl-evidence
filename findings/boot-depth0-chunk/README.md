# The boot thread's depth-0 chunk (fork PR 5)

**Upstream (MPLLang/mpl):** related to [issue 115](https://github.com/MPLLang/mpl/issues/115) (the root heap is never collected); upstream PR: 297 (merged 2026-12-20, c19004b8c). **Fork PR (SalazarEspitia/mpl):** [PR 5](https://github.com/SalazarEspitia/mpl/pull/5) (branch `fix-boot-depth0-chunk`).

**Run:** `./ev run boot-depth0-chunk` (or `./run.sh` here). It builds upstream `main` and the fork PR's head if
they aren't built yet, then prints the table and writes it to `out/results.md`.

**Claim.** At boot, the spork scheduler moves the original thread from depth 0 to depth 1 (`HH.setDepth
(originalThread, 1)`), but `GC_HH_setDepth` changes only the thread's depth: the thread keeps bump-allocating in
the current chunk of the depth-0 root heap until something moves it to a depth-1 chunk (that chunk filling up, a
large array, the first promoted `par`). So a program's first top-level objects are allocated at depth 0. The root
heap is never collected (issue 115), and a pointer stored into a depth-0 object pins its target, so every value
ever stored into such a ref or array stays until exit. The fork PR starts the original thread in a fresh depth-1
chunk right after that `setDepth`, and the same program runs in a few megabytes.

**The change** (eight commits on upstream main 5677a3830, head 2ce571770; its net change is two lines in
`basis-library/schedulers/spork/Scheduler.sml`): right after `HH.setDepth (originalThread, 1)` at boot,
`HH.forceLeftHeap` gives the original thread a fresh chunk at depth 1, as the upstream review suggested. Until
2026-12-16 this folder ran the earlier head a0d46dd85 (runtime only, `switch-thread.c` and
`hierarchical-heap-collection.c`: a thread at depth 1 or more that resumed on a depth-0 chunk got a fresh chunk at
its depth, and a local collection never resumed allocating in a depth-0 chunk at depth 1 or deeper); the later
commits took that back.

**The programs** (the owner's `repro/cases/fork5/`, unchanged).

- `top-ref.sml`: a top-level ref given a fresh 100-element list n times (`top-ref N`, default 100000); prints the
  last list's sum, 5050. The same program as `repro/cases/top-level-ref.sml`.
- `stress.sml`: a correctness stress for the top level: a growing live structure kept in a top-level ref,
  top-level refs and arrays updated with fresh data, and `par` phases that read and build on it. It prints
  `OK SUM N`; `ref-200.txt`, `ref-300.txt`, `ref-2000.txt` are the outputs to expect (MLton's, as recorded in the
  notes).

**Run.** Two parts (`PARTS`):

- `peak`: `top-ref 100000` at procs 1 and 4 (3 on machines with fewer than 4 cores), main and the fix alternating,
  3 runs each at procs 1 (`RUNS`) and 9 at procs 4 (`RUNS4`). At procs 1 a row gives the largest peak of each build
  against 64 MB. At procs 4 the row checks that every run of the fix stays below every run of main, and reports the
  fix's median against 64 MB (see below). Then `top-ref 2000` with
  `@mpl log-level hh-promotion:info` at procs 1, counting the `remembered downptr 0->1` lines: one per update on
  main, none with the fix.
- `stress`: `stress 300` at procs 1 and 4, main and the fix, 2 runs each (`SRUNS`), against `ref-300.txt`; the
  fix's debug runtime at `stress 200`, procs 1 and 2, with `@mpl heartbeat-us 50000` (`DBG_HB`; see below).

All compiled with `-default-type int64`.

**Expected.** The rows below were measured on the earlier head a0d46dd85 and its rebases; the head's own come
from this folder's CI runs since 2026-12-16 (the `results` branch).

| Row | Linux x86-64 (16 cores, 32 threads), 2026-11-27 | macOS arm64, 2026-11-27 |
|---|---|---|
| top-ref peak, procs 1 | main 543 MB, the fix 3.4 MB | main 546 MB, the fix 3-4 MB |
| top-ref peak, procs 4 | main 566-572 MB, the fix 7.4-8.2 MB (10 of 10) | main 484-494 MB, the fix 8 MB (36 of 36) |
| top-ref peak, procs 4, GitHub's 4-core runners (2026-12-05, 30-40 runs per host) | main 558-582 MB in every run; the fix a median of 14-43 MB on most hosts; on AWS Intel hosts 14-24 of 30-40 runs over 64 MB, largest 405 | - |
| the same since the harness runs nothing beside the program (2026-12-06, 40 runs per host, seven hosts) | main 557-580 MB in every run; the fix a median of 9 MB on every host; 1 run of 280 over 64 MB (175, on an AWS Intel host) | - |
| `remembered downptr 0->1` lines, n 2000 | main 2000, the fix 0 | the same |
| stress, 300 rounds | the fix as MLton at procs 1, 4, 8, 16 (3 runs each) | as MLton, release and debug |
| stress, debug runtime, 200 rounds | the fix as MLton at procs 1, 2, 4, no assertion (default heartbeat) | as MLton (default heartbeat: 61-90 s) |

**What EXPECT means here** (`manifest.sh`). Every program is expected right on both builds. The memory rows are not
a race: main keeps every value stored, so main above 64 MB and the fix at or below it are hard expectations at
procs 1, as is the count of log lines. At procs 4 the fix's old values are depth-1 garbage, freed by the concurrent
collector, and how much a run keeps depends on the host. On the Mac and a 16-core Linux machine the fix stays
at 8 MB in every run. On GitHub's 4-core runners most runs stay under 64 MB, but on some hosts (AWS, Intel Xeon) 40
to 60% of the runs keep 100-405 MB; main keeps 558-582 MB in every run. So the hard expectation at
procs 4 is that every run of the fix stays below every run of main (the largest fix run seen on CI was 405 MB, the
smallest main run 558), and the fix's median at most 64 MB is soft. The spread follows CPU contention. With nothing beside it, the fix
stays at 9 MB at procs 4 on every runner tried, and the harness's own memory sampler, as it then was, beside a
procs-4 program on a 4-CPU runner is enough to bring the high runs back
([`map/combinations/f5-load/`](../../map/combinations/f5-load/)).
Upstream main spreads the same way when its garbage is at depth 1
([`map/combinations/f5-late/`](../../map/combinations/f5-late/)). So this folder's procs-4 rows, which run through
the harness, measured the fix with the sampler beside it. The harness now starts no process beside a run on Linux
([`map/combinations/f5-harness/`](../../map/combinations/f5-harness/)), and with that the fix's median is 9 MB on
every runner tried. The expectations stay as they are: a run can still be high when something else on the machine
takes a CPU.

**The debug rows' heartbeat period.** At every heartbeat the scheduler asks the runtime for the oldest promotable
frame, which the promotion stack answers in constant time. With assertions on, the runtime also walks the whole
stack to check that answer (`findPromotableFrame` in `runtime/gc/stack.c`, under `#if ASSERT`, called from
`GC_HH_findNextPromotableFrame` and `GC_HH_canForkThread` in `runtime/gc/thread.c`). The default period is 500
microseconds, and the stress test's `garbage 20000` makes the stack 20,000 frames deep. On the Mac and on a 16-core
Linux machine the debug runtime still finishes (61-90 s on the Mac, where the release build takes under 0.5 s). On
GitHub's runners it barely moves: upstream main's debug runtime didn't finish even 5 rounds in 300 s, and gdb found
the one busy thread in `findPromotableFrame` in 9 of 10 samples. With `@mpl heartbeat-us 50000`, 200 rounds finish
there as MLton, with no assertion (27.8 s at procs 1 and 18.4 s at procs 2 on x86-64; 10.8 s and 6.1 s on aarch64;
CI, 2026-12-05). The check itself still runs at every heartbeat, so the rows still test that the fix trips no
assertion. This is upstream's debug runtime, not the fix: upstream main hangs the same way.

**Longer stress runs.** With 2000 rounds, main's peak grows with the processors and the fix's doesn't (macOS, 5
runs each, alternating: procs 4 main 1287-1504 MB, the fix 44-49; procs 8 main 1346-1808, the fix 69-137). On
Linux at procs 8 neither grew with the default 4 KiB blocks (main 251-356 MB, the fix 173-301); with
`@mpl block-size 16K` (macOS's block size) main grew there too (1814-2175 MB) and the fix stayed at 132-194. So the
procs-8 difference came from the block size, not the platform. These runs need 8 processors, and the 2000-round
main runs need about 2 GB; they are records, not CI rows (GAPS row 5 of the notes defers the high-core runs).

**Records.** [`records/`](records/): the Linux run of `repro/linux-f5-268.sh` parts F and S (2026-11-27 10:53,
main dc5ddf163 against dc5ddf163 + the PR as it was then, 28c4bef9b; a0d46dd85, the head until 2026-12-08, is the same
change rebased onto 5677a3830), and, as `history-*`, the earlier Linux runs of 2026-11-16 to 11-18 on the old pairing that needed
fork PRs 2 and 4 under it. The repeated 2000-round runs above are in the notes (`repro/out/linux-f5-268/`
20261127-141139 and 20261127-184731, `tests/fork5-dc5d/`).

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
