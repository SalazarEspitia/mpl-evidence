# The harness beside a program at procs 4: the old watch loop, the new one, and nothing

[`f5-load/`](../f5-load/) found that fork PR 5's peak at procs 4 spreads on a 4-CPU runner when anything else runs
beside the program, and that the evidence harness's own memory sampler was enough. While a program ran, `ev_exec`
(`common/lib.sh`) looked at it every 0.2 s, from the start, and each look started about 13 processes (`pgrep`, `awk`
and others) and took 12-22 ms. This probe tested a watch loop that starts none: the first look comes after 0.2 s, a
look reads `/proc` with the shell's builtins, and the wait between looks is a timed read, not `sleep`.

**Result:** through the changed harness, the program peaks as it does with nothing beside it. Of 280 runs of the
short program per setting, on seven runner hosts: 0 above 64 MB with nothing beside it, 63 with the old watch loop,
0 through the changed harness.

## How it was run

Temporary branch `tmp-f5s-harness` (commit 37bad9d83, not merged; its `common/lib.sh` is the changed one), the
`harness` part of [`probe/run.sh`](probe/run.sh). One CI run per host, 2026-12-06. The program is `top-ref` with the
collector's counters printed at exit ([`probe/top-ref-stats.sml`](probe/top-ref-stats.sml)) on fork PR 5 merged
onto upstream `ad125186b`, at procs 4: a short run (100,000 updates, shorter than the 0.2 s between looks; 40 runs
per setting) and a long one (1,000,000 updates, several looks; 20 runs per setting), interleaved. Settings:

- **quiet:** under GNU `time -v`, nothing beside the program;
- **old:** the same with the watch loop as it was beside it (`ev_mem` over `ev__tree`, the clock and `sleep`, from
  the program's start);
- **new:** the same with the new watch loop beside it (`ev__nap`, then `ev__look` and `ev__nap`);
- **ev_run:** the program run by `ev_run` itself, as any folder's rows, with the changed `ev_exec`.

Before those, each run measured what one look costs (100 looks at a sleeping process, old and new; processes
counted from the last process id in `/proc/loadavg`) and ran a self-test of `ev_exec` with small programs. The same
job also ran the folder's own rows with 40 runs at procs 4 instead of 9.

## Hosts

Every host has 4 CPUs. The x86-64 hosts are 2 cores with 2 threads each; the aarch64 host is 4 cores.

| folder | CI run | CPU | one look, old | one look, new |
|---|---|---|---|---|
| [`linux-x86_64-1`](linux-x86_64-1/) | [47585970854](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47585970854) | Intel Xeon 6975P-C (AWS) | 12.2 ms, 13 processes | 0.21 ms, none |
| [`linux-x86_64-2`](linux-x86_64-2/) | [47585973121](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47585973121) | AMD EPYC 9V74 (Azure) | 19.0 ms, 13 processes | 0.44 ms, none |
| [`linux-x86_64-3`](linux-x86_64-3/) | [47585975254](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47585975254) | AMD EPYC 7763 (Azure) | 22.4 ms, 13 processes | 0.51 ms, none |
| [`linux-x86_64-4`](linux-x86_64-4/) | [47585977294](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47585977294) | AMD EPYC 7763 (Azure) | 21.5 ms, 13 processes | 0.52 ms, none |
| [`linux-x86_64-5`](linux-x86_64-5/) | [47585979503](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47585979503) | AMD EPYC 7763 (Azure) | 22.1 ms, 13 processes | 0.52 ms, none |
| [`linux-x86_64-6`](linux-x86_64-6/) | [47585981591](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47585981591) | AMD EPYC 9V45 (Azure) | 16.4 ms, 13 processes | 0.36 ms, none |
| [`linux-aarch64`](linux-aarch64/) | [47585983736](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47585983736) | Neoverse-N2 (Azure) | 15.1 ms, 13 processes | 0.26 ms, none |

The self-test gave the same on every host: exit codes and SIGSEGV reported; a `sleep 30` stopped at a 1 s limit; a
400 MB program killed under a 100 MB cap, also when it is a child of the program run; a 300 MB program's peak as
309-310 MB from `time` and 314-315 MB sampled without it; nothing left running.

## Results

Runs above 64 MB, per host (the largest peak in MB in brackets). Every output was right, in every setting.

**The short run** (100,000 updates, 40 runs per setting):

| host | quiet | old | new | ev_run |
|---|---|---|---|---|
| x86-64-1, Xeon 6975P-C | 0 (9) | 37 (424) | 1 (388) | 0 (9) |
| x86-64-2, EPYC 9V74 | 0 (9) | 4 (96) | 0 (11) | 0 (10) |
| x86-64-3, EPYC 7763 | 0 (9) | 2 (87) | 0 (14) | 0 (9) |
| x86-64-4, EPYC 7763 | 0 (9) | 4 (87) | 0 (15) | 0 (9) |
| x86-64-5, EPYC 7763 | 0 (29) | 1 (107) | 0 (34) | 0 (11) |
| x86-64-6, EPYC 9V45 | 0 (19) | 6 (97) | 0 (9) | 0 (9) |
| aarch64, Neoverse-N2 | 0 (12) | 9 (104) | 0 (9) | 0 (16) |

**The long run** (1,000,000 updates, 20 runs per setting):

| host | quiet | old | new | ev_run |
|---|---|---|---|---|
| x86-64-1, Xeon 6975P-C | 2 (1,830) | 20 (4,607) | 2 (1,292) | 4 (1,957) |
| x86-64-2, EPYC 9V74 | 0 (13) | 6 (281) | 0 (14) | 0 (9) |
| x86-64-3, EPYC 7763 | 1 (392) | 4 (123) | 0 (10) | 0 (25) |
| x86-64-4, EPYC 7763 | 0 (14) | 9 (1,248) | 0 (9) | 0 (19) |
| x86-64-5, EPYC 7763 | 0 (22) | 4 (432) | 1 (154) | 0 (23) |
| x86-64-6, EPYC 9V45 | 0 (14) | 5 (148) | 0 (19) | 0 (21) |
| aarch64, Neoverse-N2 | 0 (22) | 13 (136) | 0 (24) | 0 (35) |

- **The median is 9 MB** on every host in quiet, new and ev_run, for both runs. With the old watch loop it is 15-31
  MB for the short run on six hosts and 321 MB on the Xeon 6975P-C, and 25-89 MB and 3,624 MB for the long run.
- **Over the seven hosts:** the short run went above 64 MB in 0 of 280 runs quiet, 63 old, 1 new and 0 through
  `ev_run`; the long run in 3 of 140 quiet, 61 old, 3 new and 4 through `ev_run`.
- **The long run is high sometimes with nothing beside it**, on the Xeon 6975P-C (2 of 20, up to 1,830 MB) and once
  on an EPYC 7763. The changed harness doesn't add to that; it can't remove it.
- **The folder's own rows** (`top-ref` on fork PR 5's branch through `ev_run`, 40 runs at procs 4 per host): a
  median of 9 MB on every host, and 1 run of 280 above 64 MB (175 MB, on the Xeon 6975P-C). Upstream `main` kept
  557-580 MB in every run.
- **Concurrent collections** (means): the short run completes 542-543 quiet and 507-523 with the old watch loop on
  six hosts, 101 on the Xeon 6975P-C; with the new one 530-543.

## Files

Each host's folder has the run's tables (`boot-depth0-chunk.md`, `.results.tsv`, `.runs.tsv`, `.verdict.txt`,
`.run.txt`), every quiet, old and new run's line (`harness.tsv`: peak, times, context switches, faults and the
collector's counters; the `ev_run` runs are in `.runs.tsv`), the host's `lscpu` (`host.txt`), the builds
(`builds.txt`) and the probe's own note (`notes.txt`). The CI artifacts expire after 7 days.

---

I used AI coding assistants (large language models) to help write the harness change, run this probe, store its tables and write this page. I've checked it against the folders myself.
