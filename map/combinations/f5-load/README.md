# Fork PR 5 at procs 4: peak memory with and without other processes beside it

Fork PR 5 (`boot-depth0-chunk`) removes the leak of a program that keeps updating an early top-level ref. On GitHub's
4-CPU runners its peak at procs 4 spreads: most runs stay near 9 MB, and some reach 100-440 MB, depending on the host
(see [the combinations page](../../combinations.md#fork-pr-5s-own-rows)). Upstream `main` keeps 558-582 MB in every
run on every host. This probe asked whether the spread comes from other processes taking CPU time from the program.

**Result:** with nothing beside it, fork PR 5 stays at 9 MB on every host tried. With the evidence harness's memory
sampler beside it, or with busy loops, the high runs come back. The high runs complete fewer concurrent collections,
which are what free the ref's old values.

## How it was run

Temporary branch `tmp-f5s-load` (commit e1c55a322, not merged), the `load` part of
[`probe/run.sh`](probe/run.sh). One CI run per host, 2026-12-05. The program is `top-ref` with the collector's counters
printed at exit ([`probe/top-ref-stats.sml`](probe/top-ref-stats.sml)), 100,000 updates at procs 4. Each run is timed
by GNU `time -v`, 40 runs per build and setting, interleaved:

- **quiet:** nothing beside the program;
- **sampler:** the memory sampler of the evidence harness (`common/lib.sh`, the process tree's memory every 0.2 s)
  beside it, as the folders' own runs have;
- **load1, load2:** one or two busy shell loops beside it.

Builds: `fad` is fork PR 5 merged onto upstream `ad125186b` (what the upstream PR tests); `fix` is fork PR 5's own
branch (on upstream `5677a3830`); `fadn` is `fad` without upstream PR 278 (a probe). The last rows of each table run
plain `top-ref` on `fad` through the harness, as the folder's own tables do.

## Hosts

Every host has 4 CPUs. The x86-64 hosts are 2 cores with 2 threads each; the aarch64 host is 4 cores. The
hypervisor's steal share was 0.00% on every host.

| folder | CI run | CPU |
|---|---|---|
| [`linux-x86_64-1`](linux-x86_64-1/) | [47580950971](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47580950971) | AMD EPYC 9V45 (Azure) |
| [`linux-x86_64-2`](linux-x86_64-2/) | [47580953724](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47580953724) | AMD EPYC 9V74 (Azure) |
| [`linux-x86_64-3`](linux-x86_64-3/) | [47580956103](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47580956103) | AMD EPYC 7763 (Azure) |
| [`linux-x86_64-4`](linux-x86_64-4/) | [47580958508](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47580958508) | Intel Xeon Platinum 8370C (Azure) |
| [`linux-x86_64-5`](linux-x86_64-5/) | [47580961677](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47580961677) | AMD EPYC 9V74 (Azure) |
| [`linux-x86_64-6`](linux-x86_64-6/) | [47580964149](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47580964149) | Intel Xeon 6975P-C (AWS) |
| [`linux-aarch64`](linux-aarch64/) | [47580966717](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47580966717) | Neoverse-V3 (Azure) |

## Results for `fad`

Runs above 64 MB out of 40, per host (the largest peak in brackets where it's above 64 MB). Every output was right, in
every build and setting.

| host | quiet | sampler | load1 | load2 |
|---|---|---|---|---|
| x86-64-1, EPYC 9V45 | 0 | 6 | 0 | 31 (424) |
| x86-64-2, EPYC 9V74 | 0 | 3 | 0 | 29 (402) |
| x86-64-3, EPYC 7763 | 0 | 2 | 0 | 32 (311) |
| x86-64-4, Xeon 8370C | 1 (290) | 26 | 17 | 40 (416) |
| x86-64-5, EPYC 9V74 | 0 | 2 | 0 | 28 (400) |
| x86-64-6, Xeon 6975P-C | 0 | 28 | 13 | 38 (444) |
| aarch64, Neoverse-V3 | 0 | 6 | 31 | 36 (339) |

- **Quiet:** the median is 9 MB on every host, for all three builds. Over all builds and hosts, 1 run of 840 went
  above 64 MB.
- **Concurrent collections:** a quiet run of `fad` completes about 543 on average. In every host and setting with runs
  on both sides, the runs of `fad` above 64 MB completed fewer on average (66-473) than the runs at or below it
  (461-543). The `runs above 64 MB`
  and `runs at most 64 MB` rows of each table give the counters, the CPU times and the context switches.
- **The `fix` and `fadn` builds** show the same pattern; their rows are in the same tables. `fix` ran quiet and with
  the sampler only (0 of 40 quiet on every host; 0-9 of 40 with the sampler); `fadn` ran in every setting.

## Files

Each host's folder has the run's tables (`boot-depth0-chunk.md`, `.results.tsv`, `.verdict.txt`, `.run.txt`), every
run's line (`load.tsv`: peak, times, context switches, faults and the collector's counters), the host's `lscpu`
(`host.txt`), the builds (`builds.txt`) and the probe's own note (`notes.txt`). The CI artifacts expire after 7 days.

I used AI coding assistants (large language models) to help run this probe, store its tables and write this page. I've checked it against the folders myself.
