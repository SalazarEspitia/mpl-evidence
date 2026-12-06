# Upstream `main` alone: a sequential program with more processors than free CPUs, and the debug runtime on deep stacks

Two probes on upstream `main` (`ad125186b`), with no fork change in the builds measured here. They grew out of
[`f5-load/`](../f5-load/) and [`f5-late/`](../f5-late/), which traced a spread in peak memory at procs 4 to other
processes taking CPU time, on `main` as well.

Reported upstream: the sequential program, both cases, as `MPLLang/mpl#300`; the debug runtime on deep stacks as
`MPLLang/mpl#299`.

- **A sequential program at procs 4 with fewer free CPUs than processors.** Alone on 4 CPUs it peaks at 15 MiB (28 MiB
  for the variant with counters). Confined to 2 CPUs with `taskset`, or with two busy loops beside it, some runs keep
  far more: in the long runs up to 3,456 MiB on 2 CPUs and 4,185 MiB with two busy loops, and on two Intel hosts the
  median of the plain program's long runs on 2 CPUs is 858 and 2,488 MiB. Every output was right. With procs 2 on the
  same 2 CPUs, or at procs 1, no run went above 16 MiB.
- **A sequential program with a large live structure, at procs 4 on 4 free CPUs** (third set). With nothing beside
  it, every run kept 1.9-4.5 times the peak of procs 1: with 16 MiB of live lists 969-1,198 MiB against 273 MiB (median per
  host), with 64 MiB 3,796-4,198 against 1,065, with 256 MiB 8,037-11,422 against 4,232. At 16 MiB procs 4 was faster than
  procs 1 on every host.
- **A deep recursion under the debug runtime** (`-debug-runtime true`). At the default heartbeat period (500
  microseconds) a recursion 100,000 frames deep doesn't finish in 60 s on any host, and 20,000 frames deep doesn't on
  some; with `@mpl heartbeat-us 5000` every depth takes 9-20 ms. The release runtime takes 7-23 ms at every depth.

## How it was run

Temporary branch `tmp-f5s-upstream` (commit 6bec2af2d, not merged), the `seq` and `deep` parts of
[`probe/run.sh`](probe/run.sh). One CI run per host, 2026-12-05. Each run under GNU `time -v`, with nothing beside it
except where a row says so.

- **`seq`:** [`probe/top-ref-late-stats.sml`](probe/top-ref-late-stats.sml) is a top-level ref created after a
  100,000-element array and given a fresh 100-element list N times (only the last list is live), then `MPL.GC`'s
  counters; compiled with `-default-type int64`. The "plain program" rows are
  [`probe/top-ref-late.sml`](probe/top-ref-late.sml), the same without the counters, compiled with no option. N =
  100,000 (40 runs per setting) or 1,000,000 ("long", 20 runs). "taskset" confines the program to two CPUs on
  different cores (chosen by the script from `lscpu`; in the first set 0 and 2, and 0 and 1 on `linux-aarch64`, as
  the host row of each `boot-depth0-chunk.md` says); "two busy loops" are two shell loops beside it.
- **`deep`:** [`probe/deep.sml`](probe/deep.sml) calls a function that recurses DEPTH frames deep (not a tail call)
  2,000,000 / DEPTH times, so every row makes the same 2,000,000 calls, at procs 1. One run per cell, limit 60 s.

**A second set of runs** (temporary branch `tmp-f5s-fixes`, commit 41ff3a54e, not merged) ran the same programs on
`main` `ad125186b` with the plain program's long runs and long runs with two busy loops added. That run also measured
other builds; only `main`'s rows are stored here, in [`second-set/`](second-set/).

**A third set** (temporary branch `tmp-seqb-more`, commit ace8b6dc3, not merged, 2026-12-06) ran the `seq` settings
again (20 runs per setting, 10 long) and a new program on `main` `ad125186b`:
[`probe/big-live.sml`](probe/big-live.sml) keeps LIVE_MB MiB of 100-element lists in an array (after a 100,000-element
array, as the others), then gives a ref 2,000,000 fresh 100-element lists, then prints `MPL.GC`'s counters; compiled
with `-default-type int64`. LIVE_MB 16, 64 and 256; 10 runs per size at procs 4 and 3 at procs 1, with nothing beside
it. That run also measured another build; only `main`'s rows are stored here, in [`third-set/`](third-set/).

## Hosts

Every host has 4 CPUs. The x86-64 hosts are 2 cores with 2 threads each; the aarch64 host is 4 cores.

| folder | CI run | CPU |
|---|---|---|
| [`linux-x86_64-1`](linux-x86_64-1/) | [47597169840](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47597169840) | AMD EPYC 7763 |
| [`linux-x86_64-2`](linux-x86_64-2/) | [47597171824](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47597171824) | Intel Xeon 6973P-C |
| [`linux-x86_64-3`](linux-x86_64-3/) | [47597173734](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47597173734) | AMD EPYC 7763 |
| [`linux-x86_64-4`](linux-x86_64-4/) | [47597175710](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47597175710) | AMD EPYC 9V45 |
| [`linux-aarch64`](linux-aarch64/) | [47597177511](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47597177511) | Neoverse-N2 |
| [`second-set/linux-x86_64-1`](second-set/linux-x86_64-1/) | [47599435414](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47599435414) | AMD EPYC 7763 |
| [`second-set/linux-x86_64-2`](second-set/linux-x86_64-2/) | [47599437864](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47599437864) | AMD EPYC 7763 |
| [`second-set/linux-x86_64-3`](second-set/linux-x86_64-3/) | [47599439674](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47599439674) | Intel Xeon 6975P-C |
| [`second-set/linux-x86_64-4`](second-set/linux-x86_64-4/) | [47599441860](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47599441860) | Intel Xeon Platinum 8370C |
| [`second-set/linux-aarch64`](second-set/linux-aarch64/) | [47599443988](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47599443988) | Neoverse-N2 |
| [`third-set/linux-x86_64-1`](third-set/linux-x86_64-1/) | [47607890792](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47607890792) | AMD EPYC 7763 |
| [`third-set/linux-x86_64-2`](third-set/linux-x86_64-2/) | [47607892509](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47607892509) | AMD EPYC 9V74 |
| [`third-set/linux-x86_64-3`](third-set/linux-x86_64-3/) | [47607894654](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47607894654) | AMD EPYC 7763 |
| [`third-set/linux-x86_64-4`](third-set/linux-x86_64-4/) | [47607896522](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47607896522) | AMD EPYC 7763 |
| [`third-set/linux-x86_64-5`](third-set/linux-x86_64-5/) | [47607898324](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47607898324) | Intel Xeon 6975P-C |
| [`third-set/linux-x86_64-6`](third-set/linux-x86_64-6/) | [47607900585](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47607900585) | AMD EPYC 9V74 |
| [`third-set/linux-x86_64-7`](third-set/linux-x86_64-7/) | [47607902556](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47607902556) | Intel Xeon Platinum 8573C |
| [`third-set/linux-aarch64`](third-set/linux-aarch64/) | [47607904639](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47607904639) | Neoverse-N2 |

## A sequential program with fewer free CPUs than processors

Runs above 64 MiB, with the median and the largest peak in MiB in brackets (the median is the lower one for an even
count). Every output was right.

| setting | x86-64-1 | x86-64-2 | x86-64-3 | x86-64-4 | aarch64 |
|---|---|---|---|---|---|
| procs 1 | 0 (9/10) | 0 (9/10) | 0 (9/10) | 0 (9/10) | 0 (9/9) |
| procs 4, 4 CPUs | 0 (28/28) | 0 (28/28) | 0 (28/28) | 0 (28/28) | 0 (28/28) |
| procs 2, 2 CPUs (taskset) | 0 (16/16) | 0 (16/16) | 0 (16/16) | 0 (16/16) | 0 (16/16) |
| procs 4, 2 CPUs (taskset) | 2 (28/160) | 2 (28/295) | 1 (28/70) | 3 (28/78) | 1 (28/69) |
| procs 8, 4 CPUs | 1 (52/91) | 2 (52/283) | 0 (52/53) | 0 (52/57) | 1 (52/181) |
| procs 4, 4 CPUs, two busy loops | 16 (29/308) | 27 (177/408) | 26 (71/410) | 31 (106/321) | 11 (31/126) |
| long, procs 1 | 0 (9/10) | 0 (9/9) | 0 (9/10) | 0 (9/10) | 0 (9/9) |
| long, procs 4, 4 CPUs | 1 (28/67) | 0 (28/28) | 0 (28/28) | 0 (28/28) | 0 (28/28) |
| long, procs 4, 2 CPUs (taskset) | 5 (28/3045) | 8 (29/3088) | 5 (28/1335) | 8 (34/110) | 7 (28/1511) |
| plain program, procs 4, 4 CPUs | 0 (15/16) | 0 (15/15) | 0 (15/16) | 0 (15/16) | 0 (15/15) |
| plain program, procs 4, 2 CPUs (taskset) | 0 (16/61) | 6 (16/347) | 0 (16/50) | 1 (16/66) | 1 (15/85) |

The second set:

| setting | x86-64-1 | x86-64-2 | x86-64-3 | x86-64-4 | aarch64 |
|---|---|---|---|---|---|
| procs 1 | 0 (9/10) | 0 (9/9) | 0 (9/10) | 0 (9/10) | 0 (9/9) |
| procs 4, 4 CPUs | 1 (28/68) | 0 (28/28) | 0 (28/28) | 0 (28/28) | 0 (28/28) |
| procs 4, 2 CPUs (taskset) | 1 (28/72) | 2 (28/194) | 0 (28/28) | 2 (28/119) | 0 (28/28) |
| procs 8, 4 CPUs | 0 (52/53) | 0 (52/53) | 2 (52/322) | 2 (52/225) | 0 (52/52) |
| procs 4, two busy loops | 27 (103/426) | 20 (31/425) | 30 (209/420) | 12 (29/283) | 18 (35/134) |
| long, procs 4, 4 CPUs | 1 (28/144) | 0 (28/34) | 0 (28/28) | 0 (28/28) | 0 (28/28) |
| long, procs 4, 2 CPUs (taskset) | 4 (28/1173) | 6 (28/893) | 3 (28/2466) | 3 (28/2499) | 0 (28/28) |
| long, procs 4, two busy loops | 18 (1783/3817) | 19 (1581/2794) | 20 (3368/4185) | 18 (1849/3385) | 20 (268/1263) |
| plain program, long, procs 4, 4 CPUs | 1 (15/92) | 0 (15/16) | 0 (15/15) | 1 (15/535) | 0 (15/16) |
| plain program, long, procs 4, 2 CPUs (taskset) | 11 (70/2061) | 12 (83/850) | 12 (858/3449) | 18 (2488/3456) | 10 (64/559) |

- **Alone,** at procs 1 or with procs equal to the free CPUs, no run of 1,000 in the first set went above 64 MiB except
  one long run at 67 MiB; procs 2 on 2 CPUs stayed at 16 MiB.
- **With more processors than free CPUs,** some runs go high. The plain program's long runs on 2 CPUs went above 64 MiB
  in 63 of 100 runs, and on the two Intel hosts the median itself was 858 and 2,488 MiB.
- **With two busy loops** the long runs went above 64 MiB in 95 of 100 (second set).
- **Concurrent collections:** in the first set with two busy loops, the runs above 64 MiB completed 65 on average and the
  others 98 (a quiet run: 98), and each collection was handed 8.3 MiB against 5.4 (means per run). The counters are in the `extra` column of each
  host's `load.tsv`.

## A large live structure, with free CPUs (third set)

Median peak in MiB / median time in seconds per host, procs 4 on the host's 4 CPUs or procs 1, nothing beside it.
Every output was right.

| host | 16 MiB, procs 1 | 16 MiB, procs 4 | 64 MiB, procs 1 | 64 MiB, procs 4 | 256 MiB, procs 1 | 256 MiB, procs 4 |
|---|---|---|---|---|---|---|
| x86-64-1 | 273 / 3.3 | 1,106 / 2.5 | 1,065 / 3.8 | 4,131 / 4.3 | 4,232 / 6.0 | 11,422 / 9.2 |
| x86-64-2 | 273 / 3.4 | 1,090 / 2.4 | 1,065 / 3.9 | 4,132 / 3.9 | 4,232 / 5.9 | 8,039 / 6.3 |
| x86-64-3 | 273 / 3.3 | 1,097 / 2.6 | 1,065 / 3.8 | 4,184 / 4.4 | 4,232 / 6.2 | 8,037 / 7.2 |
| x86-64-4 | 273 / 3.2 | 1,109 / 2.5 | 1,065 / 3.8 | 4,113 / 4.3 | 4,232 / 6.0 | 11,410 / 9.2 |
| x86-64-5 | 273 / 3.6 | 1,198 / 2.0 | 1,065 / 4.0 | 4,198 / 2.9 | 4,232 / 5.6 | 11,394 / 5.0 |
| x86-64-6 | 273 / 3.4 | 1,095 / 2.4 | 1,065 / 3.8 | 4,167 / 3.9 | 4,232 / 5.8 | 8,047 / 6.1 |
| x86-64-7 | 273 / 4.8 | 1,107 / 3.0 | 1,065 / 5.1 | 4,157 / 4.4 | 4,232 / 7.1 | 11,412 / 7.8 |
| aarch64 | 273 / 4.1 | 969 / 2.7 | 1,065 / 4.3 | 3,796 / 3.4 | 4,232 / 5.8 | 11,421 / 5.4 |

- **At procs 4 every run kept 1.9-4.5 times procs 1's peak** (largest 1,231, 4,336 and 11,580 MiB). Fewer concurrent
  collections finish the more live data there is (44-50 per run at 16 MiB, 13-15 at 64 MiB, 5-6 at 256 MiB), and the
  program allocates beside each.
- **Time:** at 16 MiB procs 4 was faster than procs 1 on every host; at 64 and 256 MiB it depends on the host.
- **The `seq` settings again:** the same picture as the first two sets. With two busy loops the long runs went above
  64 MiB in 78 of 80 (median per host 235-2,809 MiB); with procs 4 or 8 alone on the 4 CPUs, 0 and 31 of 80. The rows
  are `fixseq: ad12, ...` in each `load.tsv`.

## The debug runtime on a deep stack

Milliseconds per run; "not finished" is the 60 s limit.

| row | x86-64-1 | x86-64-2 | x86-64-3 | x86-64-4 | aarch64 |
|---|---|---|---|---|---|
| release, depth 1000 | 12 | 9 | 11 | 8 | 11 |
| debug, depth 1000, default heartbeat | 17 | 9 | 16 | 10 | 12 |
| debug, depth 1000, heartbeat-us 5000 | 14 | 9 | 13 | 9 | 12 |
| debug, depth 1000, heartbeat-us 50000 | 17 | 9 | 15 | 10 | 12 |
| release, depth 5000 | 12 | 8 | 12 | 8 | 11 |
| debug, depth 5000, default heartbeat | 16 | 10 | 14 | 10 | 13 |
| debug, depth 5000, heartbeat-us 5000 | 15 | 10 | 13 | 10 | 12 |
| debug, depth 5000, heartbeat-us 50000 | 15 | 11 | 13 | 9 | 12 |
| release, depth 20000 | 12 | 8 | 11 | 8 | 12 |
| debug, depth 20000, default heartbeat | 16 | 36 | not finished | 26 | not finished |
| debug, depth 20000, heartbeat-us 5000 | 15 | 12 | 13 | 10 | 12 |
| debug, depth 20000, heartbeat-us 50000 | 14 | 11 | 13 | 10 | 12 |
| release, depth 100000 | 13 | 9 | 12 | 9 | 12 |
| debug, depth 100000, default heartbeat | not finished | not finished | not finished | not finished | not finished |
| debug, depth 100000, heartbeat-us 5000 | 20 | 10 | 18 | 10 | 12 |
| debug, depth 100000, heartbeat-us 50000 | 16 | 10 | 13 | 10 | 13 |

The second set (default heartbeat period):

| depth | x86-64-1 | x86-64-2 | x86-64-3 | x86-64-4 | aarch64 |
|---|---|---|---|---|---|
| release, depth 1,000 | 12 | 12 | 8 | 14 | 11 |
| debug, depth 1,000 | 14 | 13 | 9 | 16 | 12 |
| release, depth 5,000 | 12 | 11 | 7 | 14 | 11 |
| debug, depth 5,000 | 16 | 16 | 10 | 19 | 14 |
| release, depth 20,000 | 13 | 11 | 7 | 14 | 12 |
| debug, depth 20,000 | not finished | not finished | 9 | not finished | not finished |
| release, depth 100,000 | 12 | 12 | 8 | 15 | 12 |
| debug, depth 100,000 | not finished | not finished | not finished | not finished | not finished |
| release, depth 1,000,000 | 21 | 20 | 14 | 23 | 19 |
| debug, depth 1,000,000 | not finished | not finished | not finished | not finished | not finished |

The debug runtime checks the promotion stack's answer with a walk of the whole stack (`findPromotableFrame`, under
`#if ASSERT` in `runtime/gc/stack.c`), each time the scheduler asks for a promotable frame, which it does at every
heartbeat. A heartbeat thus costs time in proportion to the stack's depth.

## Files

Each host's folder has the run's tables (`boot-depth0-chunk.md`, `.results.tsv`, `.verdict.txt`, `.run.txt`), every
run's line (`load.tsv`: peak, times, context switches, faults and, in `extra`, the collector's counters or the frames
walked), the host's `lscpu` (`host.txt`), the builds (`builds.txt`) and the probe's own note (`notes.txt`). The
second set's folders have `main`'s lines only (`load.tsv`), the host and the build. The CI artifacts expire after 7
days.

---

I used AI coding assistants (large language models) to help run these probes, store their tables and write this page. I've checked it against the folders myself.
