# Upstream `main` at procs 4 with the same garbage at depth 1: peak memory with and without other processes beside it

[`f5-load/`](../f5-load/) found that fork PR 5's peak at procs 4 spreads when other processes take CPU time from the
program. It couldn't say whether upstream `main` does the same, because `main` keeps every value of that program
either way. This probe ran a control program on `main`: the ref is created after a large array, and by then the
thread allocates at depth 1 on `main` too, so the ref's old values are freed by the concurrent collector with or
without fork PR 5.

**Result:** with nothing beside it, the control stays at 28 MB in every run, on `main` and with fork PR 5. With two
busy loops beside it, upstream `main` goes above 64 MB in 17-32 of 40 runs per host (largest 461 MB), and so does
fork PR 5 on the same base. So the spread under CPU contention isn't specific to fork PR 5.

## How it was run

Temporary branch `tmp-f5s-late` (commit 477e78485, not merged), the `late` part of [`probe/run.sh`](probe/run.sh).
One CI run per host, 2026-12-05. The program is `top-ref` with the ref created after a 100,000-element array and the
collector's counters printed at exit ([`probe/top-ref-late-stats.sml`](probe/top-ref-late-stats.sml)), 100,000 updates
at procs 4. Each run is timed by GNU `time -v`, 40 runs per build and setting, interleaved. The settings are those of
`f5-load/`:

- **quiet:** nothing beside the program;
- **sampler:** the memory sampler of the evidence harness (`common/lib.sh`, the process tree's memory every 0.2 s)
  beside it, as the folders' own runs have;
- **load1, load2:** one or two busy shell loops beside it.

Builds: `main` is upstream `5677a3830`; `ad12` is upstream `ad125186b`; `fad` is fork PR 5 merged onto upstream
`ad125186b`.

## Hosts

Every host has 4 CPUs. The x86-64 hosts are 2 cores with 2 threads each; the aarch64 host is 4 cores. The
hypervisor's steal share was 0.00% on every host.

| folder | CI run | CPU |
|---|---|---|
| [`linux-x86_64-1`](linux-x86_64-1/) | [47582480480](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47582480480) | Intel Xeon 6975P-C (AWS) |
| [`linux-x86_64-2`](linux-x86_64-2/) | [47582482345](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47582482345) | Intel Xeon 6975P-C (AWS) |
| [`linux-x86_64-3`](linux-x86_64-3/) | [47582484419](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47582484419) | AMD EPYC 9V45 (Azure) |
| [`linux-x86_64-4`](linux-x86_64-4/) | [47582486515](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47582486515) | AMD EPYC 7763 (Azure) |
| [`linux-x86_64-5`](linux-x86_64-5/) | [47582488806](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47582488806) | AMD EPYC 9V74 (Azure) |
| [`linux-x86_64-6`](linux-x86_64-6/) | [47582490881](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47582490881) | AMD EPYC 9V74 (Azure) |
| [`linux-aarch64`](linux-aarch64/) | [47582492931](https://github.com/SalazarEspitia/mpl-evidence/actions/runs/47582492931) | Neoverse-N2 (Azure) |

## Results

Runs above 64 MB out of 40, per host, as `main` / `ad12` / `fad`. The last column is the largest peak with two busy
loops, in MB. Every output was right, in every build and setting.

| host | quiet | sampler | load1 | load2 | largest, load2 |
|---|---|---|---|---|---|
| x86-64-1, Xeon 6975P-C | 0 / 0 / 0 | 1 / 0 / 0 | 0 / 0 / 0 | 19 / 26 / 27 | 409 / 457 / 380 |
| x86-64-2, Xeon 6975P-C | 0 / 0 / 0 | 0 / 2 / 1 | 1 / 0 / 1 | 20 / 21 / 24 | 461 / 387 / 387 |
| x86-64-3, EPYC 9V45 | 0 / 0 / 0 | 4 / 5 / 9 | 1 / 0 / 0 | 32 / 28 / 34 | 259 / 227 / 321 |
| x86-64-4, EPYC 7763 | 0 / 0 / 0 | 2 / 2 / 4 | 0 / 1 / 0 | 25 / 17 / 13 | 285 / 267 / 318 |
| x86-64-5, EPYC 9V74 | 0 / 0 / 0 | 1 / 2 / 0 | 0 / 1 / 0 | 27 / 23 / 19 | 431 / 324 / 207 |
| x86-64-6, EPYC 9V74 | 0 / 0 / 0 | 3 / 1 / 1 | 0 / 0 / 0 | 25 / 27 / 19 | 238 / 410 / 177 |
| aarch64, Neoverse-N2 | 0 / 0 / 0 | 0 / 0 / 1 | 4 / 3 / 7 | 22 / 18 / 13 | 156 / 323 / 238 |

- **Quiet:** the median is 28 MB on every host, for all three builds. No run of 840 went above 64 MB; the largest
  was 29 MB.
- **Two busy loops:** `main` goes above 64 MB in 19-32 of 40 runs per host, `ad12` in 17-28, `fad` in 13-34.
- **The sampler or one busy loop** does less to this program than to `top-ref` in `f5-load/`: 0-9 of 40 with the
  sampler and 0-7 of 40 with one busy loop, over all builds and hosts.
- **Concurrent collections:** a quiet run completes 98, in every build, each given 5.4 MB on average (`top-ref` in
  `f5-load/` completes about 543, of 0.9 MB each). With two busy loops, the runs above 64 MB completed 49-81 on
  average per host and build, and the runs at or below it 96-98. The `runs above 64 MB` and `runs at most 64 MB`
  rows of each table give the counters, the CPU times and the context switches.

## Files

Each host's folder has the run's tables (`boot-depth0-chunk.md`, `.results.tsv`, `.verdict.txt`, `.run.txt`), every
run's line (`load.tsv`: peak, times, context switches, faults and the collector's counters), the host's `lscpu`
(`host.txt`), the builds (`builds.txt`) and the probe's own note (`notes.txt`). The CI artifacts expire after 7 days.

---

I used AI coding assistants (large language models) to help run this probe, store its tables and write this page. I've checked it against the folders myself.
