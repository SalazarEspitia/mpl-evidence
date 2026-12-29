# EBR: false sharing in its allocations

**Upstream (MPLLang/mpl):** [issue 271](https://github.com/MPLLang/mpl/issues/271); upstream PR: none. **Fork PR (SalazarEspitia/mpl):** [PR 39](https://github.com/SalazarEspitia/mpl/pull/39) (branch `gc-ebr-align`).

**Claim.** The runtime's epoch-based reclamation (EBR) allocates its three blocks with `malloc`, so data that
every processor reads can share a cache line with data one processor writes all the time. Allocating the
blocks 128-byte aligned made an entanglement-heavy program 22 to 40% faster on Linux, and removed swings of
+39% and -15% between builds whose code differs elsewhere.

**How it happens** (lines on upstream `main` 5677a3830; the same on 73b576a61; 1928961be has the same allocations).

- `EBR_new` (`runtime/gc/ebr.c:80`) `malloc`s the shared struct (`:82`; its first field is the epoch, read by
  every processor each time it leaves a quiescent state), then the announcement array (`:85-86`; processor 0's
  slot comes first and is written at every enter and leave), then the per-processor locals (`:87-88`).
- `struct EBR_local` is declared `aligned(128)` (`ebr.h:21`), but `malloc` aligns to 16 bytes, so neighbouring
  locals can share a line too.
- Which blocks end up on one line depends on the allocations made before, so on the build and the number of
  processors. The same code ran 39% slower at 4 processors and 15% faster at 5.

**The change.** Fork PR 39 (`gc-ebr-align` 227c5c596, three commits on upstream main 1928961be; the last two only shorten
a comment, and the timings below are the first's, dcc2b1365; until 2026-12-22 this folder ran 0ef5648c1, the same
change on 5677a3830): the three blocks come from `posix_memalign` at 128 bytes, sizes
rounded up. Nothing else changes. It was first written as fb5828e01 on 73b576a61 (kept on the fork as
`refs/history/gc-ebr-align-v1`); the weak-cells branch below has the same change as its last commit (its code the
same; a comment differs).

**Run.** `./run.sh` times `msvspots safe 2 3 0 20000 ewt` (the program of `../stale-suspects/`, which collects
very often and so enters and leaves EBR's quiescent state constantly) at 2, 3 and 4 processors, 5 runs per
build, alternating, and compares medians of wall time, for two pairs of builds that differ only by that
change:

- **weak cells**: the weak-cells branch one commit before the change (f57e866d8) against its tip (c08f29257).
  The program runs right on both, so every run is timed. This is the pair behind the numbers below.
- **main**: upstream `main` 1928961be against fork PR 39's head. This `main` has issue 260's
  fixes (upstream PRs 277 and 278), so the program runs right on it. (On 5677a3830, which this pair used until
  2026-12-22, it crashes in many runs, and there was little to compare.)

**Expected.** On a quiet 16-core (32-thread) x86-64 Linux machine, weak-cells pair, medians of 5 runs:

| Processors | 3 | 4 | 5 | 6 | 8 |
|---|---|---|---|---|---|
| `malloc` | 4.02 s | 2.88 s | 2.14 s | 2.30 s | 1.64 s |
| aligned | 3.10 s | 2.09 s | 1.67 s | 1.38 s | 1.26 s |
| aligned is faster by | 23% | 27% | 22% | 40% | 23% |

On macOS arm64, about 14% at 4 and 6 processors.

The main pair, medians, all runs right (Linux: the same machine, 2026-12-21, 10 runs; macOS arm64, Apple M5 Max,
alone on the machine, 2026-12-18, 5 runs):

| Processors | 4 | 6 | 8 | 16 |
|---|---|---|---|---|
| Linux, `malloc` | 1.98 s | 1.87 s | 1.90 s | 1.75 s |
| Linux, aligned | 2.01 s | 1.42 s | 1.27 s | 1.46 s |
| Linux, aligned is faster by | no difference | 24% | 33% | 16% |
| macOS, `malloc` | 1.52 s | 1.14 s | | |
| macOS, aligned | 1.22 s | 0.98 s | | |
| macOS, aligned is faster by | 20% | 14% | | |

**On CI this is an indication only.** The runners are shared, have 3 or 4 cores, and their timing is noisy. A
measurement needs a quiet machine with more cores than processors used. The claim is also about one program;
how much ordinary programs gain is not measured here.

**Records.** [`records/`](records/): the Linux runs behind the numbers above (WSL2 x86-64, 16 cores / 32 threads,
2026-11-26): `repro/linux-weakcells-perf.sh` (the weak-cells pair, three sessions) and parallel-ml-bench on main
against the change (geomean ebr/main 0.994-1.002 over 23 benchmarks at procs 1-16), with the placement check
(builds with and without the alignment). These are timed tables, kept as records only: CI doesn't check timing.

---

I used AI coding assistants (large language models) to help investigate this, build the reproducer and write this text. I've verified it myself and reviewed it.
