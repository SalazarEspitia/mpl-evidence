# Watch: upstream main's head

MPLLang/mpl `main` at [`ad125186b`](https://github.com/MPLLang/mpl/commit/ad125186b0d759956577a3525c307dd9509d529d) (tree `967196310`), on `linux-x86_64`, 2026-12-07 20:15 UTC, in place of the build `main`.
Previous watch: [`8fc581924`](https://github.com/MPLLang/mpl/commit/8fc5819248dfadc78eabec06a4f8350ad98ddbf3).
Each guard, and each finding with `WATCH=yes` in its manifest, runs its `main` side here (`./ev watch`); a change in whether a row matches its expectations opens an issue.

## Changes since the previous watch

No change in what the rows show.

## Rows

| Folder | Kind | Row | Result | Matches expected |
|---|---|---|---|---|
| `block-size-alignment` | guard | block-size 32K, main, procs 1 | 2 right of 2 | yes |
| `block-size-alignment` | guard | block-size 32K, main, procs 4 | 2 right of 2 | yes |
| `block-size-alignment` | guard | block-size 64K, main, procs 1 | 2 right of 2 | yes |
| `block-size-alignment` | guard | block-size 64K, main, procs 4 | 2 right of 2 | yes |
| `block-size-alignment` | guard | block-size 128K, main, procs 1 | 2 right of 2 | yes |
| `block-size-alignment` | guard | block-size 128K, main, procs 4 | 2 right of 2 | yes |
| `block-size-alignment` | guard | block-size 48K, main | refused as not a power of two (exit 134) | yes |
| `boot-depth0-chunk` | finding | top-ref, main, procs 1 | 3 right of 3 | yes |
| `boot-depth0-chunk` | finding | top-ref, fix, procs 1 | 3 right of 3 | yes |
| `boot-depth0-chunk` | finding | top-ref peak memory, procs 1 | main largest 543 MB, fix largest 4 MB; fix at most 64 MB: yes; main above 64 MB: yes | yes |
| `boot-depth0-chunk` | finding | top-ref, main, procs 4 | 9 right of 9 | yes |
| `boot-depth0-chunk` | finding | top-ref, fix, procs 4 | 9 right of 9 | yes |
| `boot-depth0-chunk` | finding | top-ref peak memory, procs 4 | main 566-575 MB, fix median 9 MB, largest 9 MB, over 64 MB in 0 of 9; every fix run below every main run: yes; fix median at most 64 MB: yes | yes |
| `boot-depth0-chunk` | finding | remembered downptr 0->1 lines, n 2000, procs 1 | main 2000, fix 0 | yes |
| `boot-depth0-chunk` | finding | stress 300 rounds, main, procs 1 | 2 right of 2 | yes |
| `boot-depth0-chunk` | finding | stress 300 rounds, fix, procs 1 | 2 right of 2 | yes |
| `boot-depth0-chunk` | finding | stress 300 rounds, main, procs 4 | 2 right of 2 | yes |
| `boot-depth0-chunk` | finding | stress 300 rounds, fix, procs 4 | 2 right of 2 | yes |
| `boot-depth0-chunk` | finding | stress 200 rounds, fix, debug runtime, procs 1 | 2 right of 2 | yes |
| `boot-depth0-chunk` | finding | stress 200 rounds, fix, debug runtime, procs 2 | 2 right of 2 | yes |
| `bytes-allocated` | guard | alloc-count, collection on, main | 1 right of 1 | yes |
| `bytes-allocated` | guard | alloc-count, collection off, main | 1 right of 1 | yes |
| `bytes-allocated` | guard | alloc-count, main: bytes allocated with collection / without | ratio 1.00 (734 / 734 MB, 15 local collections) | yes |
| `cgc-stale-marks` | guard | mutate, main, procs 4, cc-seq-threshold-ratio 2 | 5 right of 5 | yes |
| `cgc-stale-marks` | guard | cgc-stale-marks, main, procs 4 | 10 right of 10 | yes |
| `decheck-memset` | guard | trivial, debug runtime, main, procs 2 | 3 right of 3 | yes |
| `depth0-root-heap` | finding | loop, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - |
| `depth0-root-heap` | finding | loop, procs 1, A (PR 23) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | loop, procs 1, E (PR 34) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | loop, procs 1, option 1 (PR 35) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | loop, procs 1, peak memory (MB) | main over 2663 (stopped), A (PR 23) 4, E (PR 34) 4, option 1 (PR 35) 4; the designs under 300 MB: yes; main above 1000 MB: yes | yes |
| `depth0-root-heap` | finding | live, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - |
| `depth0-root-heap` | finding | live, procs 1, A (PR 23) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | live, procs 1, E (PR 34) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | live, procs 1, option 1 (PR 35) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | live, procs 1, peak memory (MB) | main over 2742 (stopped), A (PR 23) 237, E (PR 34) 237, option 1 (PR 35) 237; the designs under 300 MB: yes; main above 1000 MB: yes | yes |
| `depth0-root-heap` | finding | export, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - |
| `depth0-root-heap` | finding | export, procs 1, A (PR 23) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | export, procs 1, E (PR 34) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | export, procs 1, option 1 (PR 35) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | export, procs 1, peak memory (MB) | main over 2652 (stopped), A (PR 23) 5, E (PR 34) 4, option 1 (PR 35) 4; the designs under 300 MB: yes; main above 1000 MB: yes | yes |
| `depth0-root-heap` | finding | xheapa, procs 1, main | 1 right of 1 | - |
| `depth0-root-heap` | finding | xheapa, procs 1, A (PR 23) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | xheapa, procs 1, E (PR 34) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | xheapa, procs 1, option 1 (PR 35) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | xheapa, procs 1, peak memory (MB) | main 2180, A (PR 23) 27, E (PR 34) 27, option 1 (PR 35) 27; the designs under 300 MB: yes; main above 1000 MB: yes | yes |
| `depth0-root-heap` | finding | xheapb, procs 1, main | 1 right of 1 | - |
| `depth0-root-heap` | finding | xheapb, procs 1, A (PR 23) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | xheapb, procs 1, E (PR 34) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | xheapb, procs 1, option 1 (PR 35) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | xheapb, procs 1, peak memory (MB) | main 2235, A (PR 23) 27, E (PR 34) 25, option 1 (PR 35) 22; the designs under 300 MB: yes; main above 1000 MB: yes | yes |
| `depth0-root-heap` | finding | boot, procs 1, main | 1 right of 1 | - |
| `depth0-root-heap` | finding | boot, procs 1, A (PR 23) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | boot, procs 1, E (PR 34) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | boot, procs 1, option 1 (PR 35) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | boot, procs 1, peak memory (MB) | main 1634, A (PR 23) 110, E (PR 34) 110, option 1 (PR 35) 110; the designs under 300 MB: yes; main above 1000 MB: yes | yes |
| `depth0-root-heap` | finding | boot, procs 4, main | 1 right of 1 | - |
| `depth0-root-heap` | finding | boot, procs 4, A (PR 23) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | boot, procs 4, E (PR 34) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | boot, procs 4, option 1 (PR 35) | 1 right of 1 | yes |
| `depth0-root-heap` | finding | boot, procs 4, peak memory (MB) | main 1639, A (PR 23) 116, E (PR 34) 115, option 1 (PR 35) 115; the designs under 300 MB: yes; main above 1000 MB: yes | yes |
| `gc-summary-live` | guard | gc-summary text, main | 1 right of 1 | yes |
| `gc-summary-live` | guard | gc-summary text, main: counter lines | lines of live counters per run: 4; of always-0 counters: 0 | yes |
| `gc-summary-live` | guard | gc-summary json, main | 1 right of 1 | yes |
| `gc-summary-live` | guard | gc-summary json, main: the JSON file | per run: parses | yes |
| `gc-task-handoff` | guard | gc-task-pins, main | 2 right of 2 | yes |
| `gc-task-handoff` | guard | gc-task-pins, main: pinned after the last collection | concurrent collections per run: 1419 1406; pinned after the last: 0 0 | yes |
| `groups-empty` | finding | shift 24191 bits, main | 1 right of 1 | yes |
| `groups-empty` | finding | shift 24192 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | yes |
| `groups-empty` | finding | shift 24223 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | yes |
| `groups-empty` | finding | shift 25600 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | yes |
| `groups-empty` | finding | regression test int-inf.const-shift, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | yes |
| `intinf-large-results` | guard | intinf-store, main, procs 1 | 3 right of 3 | yes |
| `intinf-large-results` | guard | intinf-par, main, procs 4 | 3 right of 3 | yes |
| `intinf-large-results` | guard | intinf-bitops, main, procs 1 | 3 right of 3 | yes |
| `intinf-large-results` | guard | top-shift, main, procs 1 | 3 right of 3 | yes |
| `intinf-large-results` | guard | top-shift, main, procs 4 | 3 right of 3 | yes |
| `intinf-large-results` | guard | bigvec-seq, debug runtime, main, procs 1 | 0 right of 1; 1 crashed (SIGABRT: Assertion (size_t)(HM_getChunkLimit(getThreadCurrent(s)->currentChunk) - (pointer)(getThre) | yes |
| `intinf-pinned-header` | guard | pin, debug runtime, main, procs 1 | 5 right of 5 | yes |
| `intinf-pinned-header` | guard | markpr, debug runtime, main, procs 1 | 5 right of 5 | yes |
| `intinf-pinned-header` | guard | pin, debug runtime, main, procs 4 | 5 right of 5 | yes |
| `intinf-pinned-header` | guard | markpr, debug runtime, main, procs 4 | 5 right of 5 | yes |
| `lgc-pin-any` | finding | t269s vvec1: main, procs 8 | 1 right of 5; 4 crashed (SIGSEGV in Chunk_1, SIGABRT x2, SIGSEGV in makeInitialElem) | yes |
| `lgc-pin-any` | finding | t269s vtup2: main, procs 8 | 1 right of 5; 4 crashed (SIGSEGV in computeObjectCopyParameters, SIGSEGV in tryMarkAndAddToWorkList, SIGSEGV in markAndAdd x2) | yes |
| `lgc-pin-any` | finding | t269s vlist: main, procs 8 | 4 right of 5; 1 crashed (SIGSEGV in Chunk_1) | yes |
| `lost-store` | finding | lost.sml, main, procs 4 | 0 right of 3; 3 wrong | yes |
| `lost-store` | finding | lost.sml debug runtime, main, procs 4 | 0 right of 3; 3 wrong | yes |
| `make-entangled-stack` | finding | t269, main, procs 4, n 20000 | 3 right of 3 | - |
| `make-entangled-stack` | finding | t269, main, procs 4, n 100000 | 3 right of 3 | - |
| `make-entangled-stack` | finding | t269, main, procs 4, n 500000 | 1 right of 3; 2 crashed (SIGSEGV x2) | yes |
| `pass-gcstate` | guard | parallel lock, main, opt, procs 1 | 2 right of 2 | yes |
| `pass-gcstate` | guard | parallel lock, main, opt, procs 4 | 2 right of 2 | yes |
| `pass-gcstate` | guard | parallel lock, main, dbg, procs 1 | 2 right of 2 | yes |
| `pass-gcstate` | guard | parallel lock, main, dbg, procs 4 | 2 right of 2 | yes |
| `pass-gcstate` | guard | parallel lock, main, nodetect, procs 1 | 2 right of 2 | yes |
| `pass-gcstate` | guard | parallel lock, main, nodetect, procs 4 | 2 right of 2 | yes |
| `pass-gcstate` | guard | examples, main | 52 right of 52 | yes |
| `refflatten-cas` | finding | issue 268's program, refFlatten off (the reference) | 0 right of 1; 1 crashed (t268: compile fails: Fail: Process) | no: right=all |
| `refflatten-cas` | finding | issue 268's program, main | not run | not run |
| `refflatten-cas` | finding | variants, refFlatten off (the reference) | 0 right of 12; 12 crashed (t268b: compile fails: Fail: Process, t268c: compile fails: Fail: Process, t268d: compile fails: Fail: Process, t268e: compile fails: Fail: Process, t268f: compile fails: Fail: Process, t268g: compile fails: Fail: Process, t268h: compile fails: Fail: Process, t268i: compile fails: Fail: Process, t268j: compile fails: Fail: Process, t268k: compile fails: Fail: Process, t268l: compile fails: Fail: Process, t268all: compile fails: Fail: Process) | no: right=all |
| `refflatten-cas` | finding | variants, main | not run | not run |
| `refflatten-cas` | finding | regression test ref-flatten-cas, main | 0 right of 1; 1 crashed (compile fails: Fail: Process) | yes |
| `splittypes-cas` | finding | passes off (the reference), main | 15 right of 15 | yes |
| `splittypes-cas` | finding | splitTypes on, main | 3 right of 15; 12 crashed (compile fails: TypeError (SSA) x5, compile fails: SplitTypes.transform.conTycon: dummy x3, compile fails: SplitTypes.TypeInfo.mergeFresh: Inconsistent tycons in val global x2, compile fails: Fail: st_0 has no RemoveUnused x2) | yes |
| `stale-bytes-needed` | guard | stale-bytes-needed, debug runtime, main, procs 4 | 10 right of 10 | yes |
| `write-barrier-depth` | finding | wb217, debug runtime | 0 right of 3; 3 crashed (SIGABRT: Assertion depth <= thread->currentDepth failed. x3) | yes |
| `write-barrier-depth` | finding | wb217b nowrite, release (control) | 5 right of 5 | yes |
| `write-barrier-depth` | finding | wb217b write, release | 0 right of 5; 5 hung | yes |
| `write-barrier-depth` | finding | lost work: forkleftgc, release (the left branch collects) | 0 right of 3; 3 hung | yes |
| `write-barrier-depth` | finding | lost work: forkrightgc, release (the right branch collects) | 3 right of 3 | yes |
| `write-barrier-depth` | finding | lost work: forkpure, release (no collection in the fork) | 3 right of 3 | yes |

<details><summary>block-size-alignment: the whole table</summary>

### Blocks aligned to the block size (upstream PR 251): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 19:55 UTC, 6 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| block-size 32K, main, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 32K, main, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 64K, main, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 64K, main, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 128K, main, procs 1 | 2 right of 2 | 0.00 s | right | yes |
| block-size 128K, main, procs 4 | 2 right of 2 | 0.00 s | right | yes |
| block-size 48K, main | refused as not a power of two (exit 134) | - | refused as not a power of two | yes |

Expectations (manifest.sh, guard): 7 of 7 rows match.

- `trivial x` at `@mpl procs P block-size B`, 2 runs per row. Right: exit 0 and the argument printed. 48K: one run per side; the row says how the runtime answered.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 3; each run's in runs.tsv.

</details>

<details><summary>boot-depth0-chunk: the whole table</summary>

### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 19:56 UTC, 59 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| top-ref, main, procs 1 | 3 right of 3 | 0.49 s | right (5050) | yes |
| top-ref, fix, procs 1 | 3 right of 3 | 0.04 s | right (5050) | yes |
| top-ref peak memory, procs 1 | main largest 543 MB, fix largest 4 MB; fix at most 64 MB: yes; main above 64 MB: yes | - | main 543-546 MB, the fix 3-4 MB (Linux, macOS) | yes |
| top-ref, main, procs 4 | 9 right of 9 | 0.28 s | right (5050) | yes |
| top-ref, fix, procs 4 | 9 right of 9 | 0.04 s | right (5050) | yes |
| top-ref peak memory, procs 4 | main 566-575 MB, fix median 9 MB, largest 9 MB, over 64 MB in 0 of 9; every fix run below every main run: yes; fix median at most 64 MB: yes | - | procs 4: main 558-582 MB (Linux CI), 484-494 (macOS); the fix 7-8 MB on the Mac and a 16-core Linux machine; on GitHub's 4-core runners a median of 14-43 MB on most hosts, but on AWS Intel hosts 40-60% of the runs keep 100-405 MB | yes |
| remembered downptr 0->1 lines, n 2000, procs 1 | main 2000, fix 0 | - | main 2000, fix 0 (Linux, macOS) | yes |
| stress 300 rounds, main, procs 1 | 2 right of 2 | 0.55 s | the same as MLton (ref-300.txt) | yes |
| stress 300 rounds, fix, procs 1 | 2 right of 2 | 0.20 s | the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16) | yes |
| stress 300 rounds, main, procs 4 | 2 right of 2 | 0.22 s | the same as MLton (ref-300.txt) | yes |
| stress 300 rounds, fix, procs 4 | 2 right of 2 | 0.11 s | the same as MLton (Linux: 3 of 3 at procs 1, 4, 8, 16) | yes |
| stress 200 rounds, fix, debug runtime, procs 1 | 2 right of 2 | 9.43 s | the same as MLton, no assertion, heartbeat-us 50000 (Linux: procs 1, 2, 4) | yes |
| stress 200 rounds, fix, debug runtime, procs 2 | 2 right of 2 | 4.46 s | the same as MLton, no assertion, heartbeat-us 50000 (Linux: procs 1, 2, 4) | yes |

Expectations (manifest.sh, finding): 13 of 13 rows match.

- peak: `top-ref 100000` (a top-level ref given a fresh 100-element list 100,000 times), compiled with `-default-type int64`, 3 runs per build at procs 1 and 9 at procs 4, alternating; peak memory as lib.sh measures it. The log lines: `@mpl procs 1 log-level hh-promotion:info -- 2000`.
- stress: the fork PR's stress test (a growing live structure at the top level, refs and arrays updated with fresh data, par phases reading it), `stress N`, against the reference output for N (ref-N.txt, MLton's, from the owner's repro/cases/fork5); 2 runs per row. A wrong result here would mean the fix lost an object it moved. The debug rows run with `@mpl heartbeat-us 50000`: at every heartbeat the debug runtime walks the whole stack to check the promotion stack (findPromotableFrame, assertions only), and this test's stack is 20,000 frames deep, so at the default 500 us it barely moves on GitHub's runners.

Builds:
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (reused)
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 575; each run's in runs.tsv.

</details>

<details><summary>bytes-allocated: the whole table</summary>

### gc-summary's bytes allocated, with collection and without (upstream PR 254): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 19:56 UTC, 5 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| alloc-count, collection on, main | 1 right of 1 | 0.22 s | right | yes |
| alloc-count, collection off, main | 1 right of 1 | 0.39 s | right | yes |
| alloc-count, main: bytes allocated with collection / without | ratio 1.00 (734 / 734 MB, 15 local collections) | - | 1.00 (within 2%) | yes |

Expectations (manifest.sh, guard): 3 of 3 rows match.

- `alloc-count 10000` at `@mpl procs 1 gc-summary`, then with `collection-type none max-cc-depth 0` added, 1 run(s) of each per side. The ratio is gc-summary's "total bytes allocated" (summed over the processors) with collection over without; the local collections are those the summary counts with collection on.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 828; each run's in runs.tsv.

</details>

<details><summary>cgc-stale-marks: the whole table</summary>

### A concurrent collection unmarks exactly what it marked (upstream PR 246): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 19:58 UTC, 119 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| mutate, main, procs 4, cc-seq-threshold-ratio 2 | 5 right of 5 | 20.79 s | right in every run (macOS 8 of 8 at procs 4 and 2; Linux 8 of 8) | yes |
| cgc-stale-marks, main, procs 4 | 10 right of 10 | 0.21 s | right in every run | yes |

Expectations (manifest.sh, guard): 2 of 2 rows match.

- mutate: `mutate` (30,000,000 random updates of a 100,000-entry table of lists) at `@mpl procs 4 cc-seq-threshold-ratio 2`, 5 runs per side. Right: exit 0 and `procs 4 1099149`.
- cgc: `cgc-stale-marks` (300 rounds) at `@mpl procs 4`, 10 runs per side. Right: exit 0 and `cgc-stale-marks: ok` (the parallel result equals the sequential one).

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 369; each run's in runs.tsv.

</details>

<details><summary>decheck-memset: the whole table</summary>

### The debug runtime's synch-depths table without a memset (upstream PR 245): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 19:58 UTC, 5 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| trivial, debug runtime, main, procs 2 | 3 right of 3 | 0.01 s | right, a few MB (Linux and macOS: about 3 MB) | yes |

Expectations (manifest.sh, guard): 1 of 1 rows match.

- main: peak memory per run (MB): 3, 3, 3.
- `trivial a b` compiled with `-debug-runtime true`, run at `@mpl procs 2`, 3 runs per side, under a 1000 MB cap on the process tree (sampled every 0.05 s). Right: exit 0 and the arguments printed.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 3; each run's in runs.tsv.

</details>

<details><summary>depth0-root-heap: the whole table</summary>

### The root heap at depth 0 (issue 115): upstream main against designs A, E and option 1

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:00 UTC, 124 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| loop, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| loop, procs 1, A (PR 23) | 1 right of 1 | 0.28 s | right, as MLton | yes |
| loop, procs 1, E (PR 34) | 1 right of 1 | 0.29 s | right, as MLton | yes |
| loop, procs 1, option 1 (PR 35) | 1 right of 1 | 0.28 s | right, as MLton | yes |
| loop, procs 1, peak memory (MB) | main over 2663 (stopped), A (PR 23) 4, E (PR 34) 4, option 1 (PR 35) 4; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 3596, the designs 3; macOS: main past the cap, the designs 4 | yes |
| live, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| live, procs 1, A (PR 23) | 1 right of 1 | 1.42 s | right, as MLton | yes |
| live, procs 1, E (PR 34) | 1 right of 1 | 1.39 s | right, as MLton | yes |
| live, procs 1, option 1 (PR 35) | 1 right of 1 | 1.40 s | right, as MLton | yes |
| live, procs 1, peak memory (MB) | main over 2742 (stopped), A (PR 23) 237, E (PR 34) 237, option 1 (PR 35) 237; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main stopped at 4 GB, the designs 236; macOS: main 4838, the designs 236 | yes |
| export, procs 1, main | 0 right of 1; 1 crashed (killed over 2500 MB) | - | keeps all it allocates: far above the designs, or stopped at the cap | - |
| export, procs 1, A (PR 23) | 1 right of 1 | 4.51 s | right, as MLton | yes |
| export, procs 1, E (PR 34) | 1 right of 1 | 2.61 s | right, as MLton | yes |
| export, procs 1, option 1 (PR 35) | 1 right of 1 | 3.58 s | right, as MLton | yes |
| export, procs 1, peak memory (MB) | main over 2652 (stopped), A (PR 23) 5, E (PR 34) 4, option 1 (PR 35) 4; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main stopped at 4 GB, the designs 3-4; macOS: main past the cap, the designs 4-6 | yes |
| xheapa, procs 1, main | 1 right of 1 | 1.05 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| xheapa, procs 1, A (PR 23) | 1 right of 1 | 3.69 s | right, as MLton | yes |
| xheapa, procs 1, E (PR 34) | 1 right of 1 | 0.43 s | right, as MLton | yes |
| xheapa, procs 1, option 1 (PR 35) | 1 right of 1 | 0.46 s | right, as MLton | yes |
| xheapa, procs 1, peak memory (MB) | main 2180, A (PR 23) 27, E (PR 34) 27, option 1 (PR 35) 27; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 2179, the designs 26; macOS: main 1939, the designs 29 | yes |
| xheapb, procs 1, main | 1 right of 1 | 1.09 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| xheapb, procs 1, A (PR 23) | 1 right of 1 | 3.62 s | right, as MLton | yes |
| xheapb, procs 1, E (PR 34) | 1 right of 1 | 0.42 s | right, as MLton | yes |
| xheapb, procs 1, option 1 (PR 35) | 1 right of 1 | 0.37 s | right, as MLton | yes |
| xheapb, procs 1, peak memory (MB) | main 2235, A (PR 23) 27, E (PR 34) 25, option 1 (PR 35) 22; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 2234, the designs 21-26; macOS: main 1985, the designs 27-29 | yes |
| boot, procs 1, main | 1 right of 1 | 0.79 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| boot, procs 1, A (PR 23) | 1 right of 1 | 0.46 s | right, as main | yes |
| boot, procs 1, E (PR 34) | 1 right of 1 | 0.46 s | right, as main | yes |
| boot, procs 1, option 1 (PR 35) | 1 right of 1 | 0.47 s | right, as main | yes |
| boot, procs 1, peak memory (MB) | main 1634, A (PR 23) 110, E (PR 34) 110, option 1 (PR 35) 110; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115 | yes |
| boot, procs 4, main | 1 right of 1 | 0.95 s | keeps all it allocates: far above the designs, or stopped at the cap | - |
| boot, procs 4, A (PR 23) | 1 right of 1 | 0.62 s | right, as main | yes |
| boot, procs 4, E (PR 34) | 1 right of 1 | 0.62 s | right, as main | yes |
| boot, procs 4, option 1 (PR 35) | 1 right of 1 | 0.60 s | right, as main | yes |
| boot, procs 4, peak memory (MB) | main 1639, A (PR 23) 116, E (PR 34) 115, option 1 (PR 35) 115; the designs under 300 MB: yes; main above 1000 MB: yes | - | Linux: main 1634-1639, the designs 109-115; macOS: main 1451-1455, the designs 111-115 | yes |

Expectations (manifest.sh, finding): 28 of 28 rows match.

- Each case is compiled with each build and run at procs 1 (boot also at procs 4), 1 run(s) per row, under a cap of 2500 MB. Right: the output's last line is the reference's (`CASE.ok`: MLton 20241230's output; `boot.ok`: upstream main's, since boot needs the scheduler). The export cases are linked with export.c.

Builds:
- `d0-a`: `gc-depth0-before-scheduler (fork PR 23, design A)` (fork:a5113860bfb3de1cf3783a97f9d6fd3daf4222fa), tree 499e0ee2d, built by common/build.sh (reused)
- `d0-e`: `gc-depth0-one-heap (fork PR 34, design E)` (fork:561d10e6955bdc1f0bf18056e604681f4ead419c), tree 9988fe301, built by common/build.sh (reused)
- `d0-o1`: `gc-depth0-callbacks-in-caller (fork PR 35, option 1)` (fork:3e1420b2adaad7cf0bc6b6334f1012cd0bc0b427), tree ef18397ce, built by common/build.sh (reused)
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 2742; each run's in runs.tsv.

</details>

<details><summary>gc-summary-live: the whole table</summary>

### gc-summary's live statistics and its JSON (upstream PR 255): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:00 UTC, 5 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| gc-summary text, main | 1 right of 1 | 0.03 s | right | yes |
| gc-summary text, main: counter lines | lines of live counters per run: 4; of always-0 counters: 0 | - | live counter lines (4 per run on macOS and Linux), no always-0 ones | yes |
| gc-summary json, main | 1 right of 1 | 0.03 s | right | yes |
| gc-summary json, main: the JSON file | per run: parses | - | parses | yes |

Expectations (manifest.sh, guard): 4 of 4 rows match.

- `gc-summary 10000000` at `@mpl procs 2 gc-summary` (text) and `... gc-summary-format json gc-summary-file F`, 1 run(s) of each per side. Live counter lines: those matching `local collections: bytes reclaimed|concurrent collections: wall time`; always-0 ones: `bytes scanned|max hierarchical heap LC` (MLton counters MPL doesn't update). The JSON file is read with python3's json module.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 5; each run's in runs.tsv.

</details>

<details><summary>gc-task-handoff: the whole table</summary>

### The GC task handed over without pinning (upstream PR 248, issue 236): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:00 UTC, 5 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| gc-task-pins, main | 2 right of 2 | 0.71 s | right (prints ok) | yes |
| gc-task-pins, main: pinned after the last collection | concurrent collections per run: 1419 1406; pinned after the last: 0 0 | - | 0 pinned after every concurrent collection | yes |

Expectations (manifest.sh, guard): 2 of 2 rows match.

- pins: `gc-task-pins 20000` at `@mpl procs 1 min-cc-size 512K log-level cc-collection:info`, 2 runs per side; the counts come from the log's `num pinned after filter` lines (one per concurrent collection). min-cc-size 512K because at the default 1M this program starts only a few concurrent collections and the leak barely shows (repro/run.sh's note).

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 8; each run's in runs.tsv.

</details>

<details><summary>groups-empty: the whole table</summary>

### restrictAllocInBlock and big static transfers: upstream main against fork PR 21

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:00 UTC, 11 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| shift 24191 bits, main | 1 right of 1 | 0.01 s | compiles and prints 24191 | yes |
| shift 24192 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 24223 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| shift 25600 bits, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: LimitCheck.restrictAllocInBlock: groups empty (Linux and macOS) | yes |
| regression test int-inf.const-shift, main | 0 right of 1; 1 crashed (compile fails: restrictAllocInBlock: groups empty) | - | compile fails: groups empty | yes |

Expectations (manifest.sh, finding): 5 of 5 rows match.

- Each program is compiled with the basis, then run once. Right: it compiles, exits 0 and prints the expected value. A failed compile is counted as crashed, with the compiler's error.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 674; each run's in runs.tsv.

</details>

<details><summary>intinf-large-results: the whole table</summary>

### IntInf results larger than a block (upstream PR 247, issue 126): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:01 UTC, 54 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| intinf-store, main, procs 1 | 3 right of 3 | 0.13 s | right in every run | yes |
| intinf-par, main, procs 4 | 3 right of 3 | 0.09 s | right in every run | yes |
| intinf-bitops, main, procs 1 | 3 right of 3 | 0.02 s | right in every run | yes |
| top-shift, main, procs 1 | 3 right of 3 | 0.01 s | right in every run (Linux: 1 of 1 at procs 1 and 4) | yes |
| top-shift, main, procs 4 | 3 right of 3 | 0.02 s | right in every run (Linux: 1 of 1 at procs 1 and 4) | yes |
| bigvec-seq, debug runtime, main, procs 1 | 0 right of 1; 1 crashed (SIGABRT: Assertion (size_t)(HM_getChunkLimit(getThreadCurrent(s)->currentChunk) - (pointer)(getThre) | - | stops on enter()'s assertion (the current chunk larger than a block): the intended catch | yes |

Expectations (manifest.sh, guard): 6 of 6 rows match.

- intinf: `intinf-store 200` and `intinf-bitops` at procs 1, `intinf-par 10` at procs 4, `top-shift` at procs 1 and 4; 3 runs per row. Right: exit 0 and the program's `ok` line.
- static: `bigvec-seq` on the debug runtime, one run per side. Its vector literal of 3,000 non-constant elements is one statically sized allocation of about 23 KB, larger than a block, which the compiler's limit check doesn't split; PR 247 is about requests whose size is known only at run time, and leaves this case as it was (its "Not fixed"), but its new assertion in enter() catches it on the debug runtime, as GC_collect's did before. On Linux the release runtime ran it right on main and with the PR (records/).

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 37; each run's in runs.tsv.

</details>

<details><summary>intinf-pinned-header: the whole table</summary>

### toBignum's assertion and an IntInf's pin and mark bits, debug runtime (upstream PR 259, issue 257): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:01 UTC, 16 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| pin, debug runtime, main, procs 1 | 5 right of 5 | 0.01 s | right: prints 2^100 + 2 | yes |
| markpr, debug runtime, main, procs 1 | 5 right of 5 | 0.55 s | right: prints 0 | yes |
| pin, debug runtime, main, procs 4 | 5 right of 5 | 0.01 s | right: prints 2^100 + 2 | yes |
| markpr, debug runtime, main, procs 4 | 5 right of 5 | 0.31 s | right: prints 0 | yes |

Expectations (manifest.sh, guard): 4 of 4 rows match.

- pin and markpr compiled with `-debug-runtime true`, 5 runs per row at procs 1 and 4. Right: exit 0 and the expected value (pin: 1267650600228229401496703205378; markpr: 0).

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 36; each run's in runs.tsv.

</details>

<details><summary>lgc-pin-any: the whole table</summary>

### The local collector and PIN_ANY objects make_entangled re-pinned (issue 282): upstream main 8fc581924 against fork PR 45

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:02 UTC, 27 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269s vvec1: main, procs 8 | 1 right of 5; 4 crashed (SIGSEGV in Chunk_1, SIGABRT x2, SIGSEGV in makeInitialElem) | 0.50 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vtup2: main, procs 8 | 1 right of 5; 4 crashed (SIGSEGV in computeObjectCopyParameters, SIGSEGV in tryMarkAndAddToWorkList, SIGSEGV in markAndAdd x2) | 0.97 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vlist: main, procs 8 | 4 right of 5; 1 crashed (SIGSEGV in Chunk_1) | 0.51 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |

Expectations (manifest.sh, finding): 3 of 3 rows match.

- `t269s MODE 1500 N 10 0 l` (issue 269's racy list build, its cells holding vectors whose elements live in a deeper heap; N is 500 for vvec1, 2000 otherwise), 5 runs per row, builds alternating, procs 8, default runtime settings. Right: exit 0 and a first line ending ` ok`. main's failures: wrong results, `Fail: Sequence.length`, segfaults or bus errors, or `cannot handle tag N` from the concurrent collector. The race needs several processors: at procs 2 the rule never fired.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1016; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (7)</summary>

```
t269s vvec1: main, procs 8 run 1: SIGSEGV, fault address 0x135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
t269s vvec1: main, procs 8 run 5: SIGSEGV, fault address (nil), frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vtup2: main, procs 8 run 1: SIGSEGV, fault address 0x56612e49d900, frames: computeObjectCopyParameters < relocateObject < markAndAdd < LGC_markAndScan
t269s vtup2: main, procs 8 run 2: SIGSEGV, fault address 0x56ce27fe5b40, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
t269s vtup2: main, procs 8 run 3: SIGSEGV, fault address (nil), frames: markAndAdd < LGC_markAndScan < HM_foreachPrivate < HM_HHC_collectLocal
t269s vtup2: main, procs 8 run 4: SIGSEGV, fault address (nil), frames: markAndAdd < LGC_markAndScan < HM_foreachPrivate < HM_HHC_collectLocal
t269s vlist: main, procs 8 run 4: SIGSEGV, fault address 0x30200135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
```
</details>

</details>

<details><summary>lost-store: the whole table</summary>

### Stores lost to a local collection's write-back: upstream main against fork PR 43

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:02 UTC, 14 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| lost.sml, main, procs 4 | 0 right of 3; 3 wrong | - | wrong in every run: stores lost in most rounds (macOS procs 4: release 58 of 60 rounds, debug 60 of 60) | yes |
| lost.sml debug runtime, main, procs 4 | 0 right of 3; 3 wrong | - | wrong in every run: stores lost in most rounds (macOS procs 4: release 58 of 60 rounds, debug 60 of 60) | yes |

Expectations (manifest.sh, finding): 2 of 2 rows match.

- `lost ROUNDS`: per round, task Y makes an array of 45,000 slots that all hold one element Y allocated and publishes it; task W stores a fresh ref into every slot while Y keeps allocating, so Y's local collections run during W's stores. A slot that doesn't hold W's ref afterwards lost its store. Right: exit 0 and a last line ending `ok` (no round lost a store); wrong: exit 0 and `WRONG`, with `round R: K stores lost` for each bad round. 3 runs per row (main only), procs 4, default runtime settings. The loss depends on timing, so counts differ between machines.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 39; each run's in runs.tsv.

</details>

<details><summary>make-entangled-stack: the whole table</summary>

### make_entangled's recursion and the C stack (issue 269): upstream main against fork PR 38

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:02 UTC, 7 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269, main, procs 4, n 20000 | 3 right of 3 | 0.01 s | right (Linux 5 of 5 at procs 4; macOS 20 of 20) | - |
| t269, main, procs 4, n 100000 | 3 right of 3 | 0.02 s | right on Linux at procs 4 (9 of 10; it crashes at procs 16); on macOS's 512 KiB worker stacks some runs overflow (procs 8: 4 of 10 right) | - |
| t269, main, procs 4, n 500000 | 1 right of 3; 2 crashed (SIGSEGV x2) | 0.06 s | crashes on Linux (procs 4: 0 of 5, SIGSEGV, the stack guard); macOS procs 8: 1 of 10 right (SIGBUS) | yes |

Expectations (manifest.sh, finding): 1 of 1 rows match.

- t269: `t269 N` (the program of issue 269), compiled with `-detect-entanglement true`; 3 runs per row, main and the fix alternating, procs 4. Right: exit 0 and two numbers. A crash on main is the worker's C stack overflowing in make_entangled's recursion: SIGSEGV on Linux; on macOS SIGBUS, which shows here as SIGILL: the backtrace handler linked in (segvbt.c) can't run on the overflowed stack, and macOS then kills the program with SIGILL.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 100; each run's in runs.tsv.

</details>

<details><summary>pass-gcstate: the whole table</summary>

### The GC_state passed, not looked up (upstream PRs 263-266, issue 256): before and after the merges, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:05 UTC, 155 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| parallel lock, main, opt, procs 1 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, opt, procs 4 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, dbg, procs 1 | 2 right of 2 | 0.15 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, dbg, procs 4 | 2 right of 2 | 0.07 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, nodetect, procs 1 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, nodetect, procs 4 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |

Expectations (manifest.sh, guard): 7 of 7 rows match.

- lock: `test_parallel_lock` compiled three ways (opt: `-default-type int64`; dbg: plus `-debug true -debug-runtime true`; nodetect: plus `-detect-entanglement false`), 2 runs per row. Right: exit 0 and `PASS: nprocs=P counter=64000`.
- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 11; each run's in runs.tsv.

</details>

<details><summary>refflatten-cas: the whole table</summary>

### refFlatten and compareAndSwap (issue 268): upstream main against fork PR 37

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:05 UTC, 30 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| issue 268's program, refFlatten off (the reference) | 0 right of 1; 1 crashed (t268: compile fails: Fail: Process) | - | compiles and prints 0 | no: right=all |
| issue 268's program, main | not run | - | compile fails: TypeError (SSA2) (Linux and macOS) | not run |
| variants, refFlatten off (the reference) | 0 right of 12; 12 crashed (t268b: compile fails: Fail: Process, t268c: compile fails: Fail: Process, t268d: compile fails: Fail: Process, t268e: compile fails: Fail: Process, t268f: compile fails: Fail: Process, t268g: compile fails: Fail: Process, t268h: compile fails: Fail: Process, t268i: compile fails: Fail: Process, t268j: compile fails: Fail: Process, t268k: compile fails: Fail: Process, t268l: compile fails: Fail: Process, t268all: compile fails: Fail: Process) | - | 12 of 12 compile and run | no: right=all |
| variants, main | not run | - | 2 right of 12 (t268d, t268h); the other 10 fail to compile, TypeError (SSA2) | not run |
| regression test ref-flatten-cas, main | 0 right of 1; 1 crashed (compile fails: Fail: Process) | - | compile fails: TypeError (SSA2) | yes |

Expectations (manifest.sh, finding): 1 of 5 rows match; 4 don't (2 on a hard expectation).

- Each program is compiled with the basis and MLton's library (`t.mlb`), then run once. Right: it compiles, exits 0, and prints what upstream main prints with `-disable-pass refFlatten` (the regression test: its `.ok`). A failed compile is counted as crashed, with the compiler's error.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 671; each run's in runs.tsv.

</details>

<details><summary>splittypes-cas: the whole table</summary>

### splitTypes and compareAndSwap: upstream main against fork PR 10

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:06 UTC, 68 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| passes off (the reference), main | 15 right of 15 | 0.01 s | all 15 compile and run | yes |
| splitTypes on, main | 3 right of 15; 12 crashed (compile fails: TypeError (SSA) x5, compile fails: SplitTypes.transform.conTycon: dummy x3, compile fails: SplitTypes.TypeInfo.mergeFresh: Inconsistent tycons in val global x2, compile fails: Fail: st_0 has no RemoveUnused x2) | 0.01 s | 3 right of 15 (t4, t5, cas-int); the other 12 fail to compile: an SSA type error, SplitTypes' conTycon or mergeFresh, or RemoveUnused (macOS, 5677a3830; Linux on t1-t5: 2 of 5) | yes |

Expectations (manifest.sh, finding): 2 of 2 rows match.

- main with splitTypes on: compiled splittypes-t4, splittypes-t5, cas-int; failed to compile splittypes-t1, splittypes-t2, splittypes-t3, ac-con, ac-bool, ac-case, rc-old-only, ac-old-only, cas-single, rc-discard, ac-discard, bool-discard.
- Each program is compiled twice on each build, with the passes off and with `-enable-pass splitTypes1 -enable-pass splitTypes2`, then run once each. Right: with the passes on it compiles, exits 0 and prints what the same build prints with them off. A failed compile is counted as crashed, with the compiler's error.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 629; each run's in runs.tsv.

</details>

<details><summary>stale-bytes-needed: the whole table</summary>

### The frontier invariant and a stale bytesNeeded, debug runtime (upstream PR 252, issue 213): before and after the merge, and main

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:07 UTC, 7 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| stale-bytes-needed, debug runtime, main, procs 4 | 10 right of 10 | 0.01 s | right in every run (Linux: 3 of 3; macOS: 10 of 10) | yes |

Expectations (manifest.sh, guard): 1 of 1 rows match.

- `stale-bytes-needed 3 1000` compiled with `-debug-runtime true`, at `@mpl procs 4` (page size 4096: n = 1000, so each IntInf result fits in a block), 10 runs per side. Right: exit 0 and `stale-bytes-needed: ok`.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 9; each run's in runs.tsv.

</details>

<details><summary>write-barrier-depth: the whole table</summary>

### Write barrier: an unpin depth deeper than the writing thread (upstream main)

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-07 20:15 UTC, 499 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| wb217, debug runtime | 0 right of 3; 3 crashed (SIGABRT: Assertion depth <= thread->currentDepth failed. x3) | - | every run stops on the assertion `depth <= thread->currentDepth` (macOS arm64: 3 of 3) | yes |
| wb217b nowrite, release (control) | 5 right of 5 | 1.67 s | all right (macOS arm64: 5 of 5) | yes |
| wb217b write, release | 0 right of 5; 5 hung | - | crashes or hangs (macOS arm64: 5 of 5 SIGSEGV) | yes |
| lost work: forkleftgc, release (the left branch collects) | 0 right of 3; 3 hung | - | hangs (the join never comes) or crashes: macOS 13 of 13 (12 hung, 1 SIGSEGV), Linux 5 of 5 hung | yes |
| lost work: forkrightgc, release (the right branch collects) | 3 right of 3 | 1.63 s | all right (macOS 13 of 13, Linux 3 of 3) | yes |
| lost work: forkpure, release (no collection in the fork) | 3 right of 3 | 0.40 s | all right (macOS 13 of 13, Linux 3 of 3) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- procs 4. The programs need one particular steal (task W must run beside task T); runs that printed a timeout instead, so did not reach the situation: 0.
- lost work: phases 1-2 of wb217b with the write, then one fork whose branches spin 1.5 s with Time.now (it allocates, so that branch's processor collects) or count (no allocation); 3 runs each, limit 20 s. Right: the program reaches its end.

Builds:
- `main`: `upstream main head ad125186b (the watch)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 45; each run's in runs.tsv.

</details>

