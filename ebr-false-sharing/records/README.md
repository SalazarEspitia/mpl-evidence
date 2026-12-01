# Linux records for `ebr-false-sharing/` (from the notes' `records/issue-271-ebr-false-sharing`)

**Finding:** EBR blocks share cache lines (malloc's 16-byte alignment). **Numbers:** issue 271; fork PR 39. **Topic name (review suggestion):** `ebr-false-sharing/`.

**What the Linux runs show:** aligned EBR blocks: keepA = weakA at every procs count, 2-40% faster than unaligned at 3-8 procs; pmb geomean ebr/main 0.994-1.002; the single-program shifts vanish in -align builds.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-26 04:05: `repro/linux-weakcells-perf.sh`

- **Script:** repro/linux-weakcells-perf.sh (msvspots cells; perf stat / perf record; keep vs weak); parts S R
- **Command:** `./linux-weakcells-perf.sh` (parts S and R; archive NOTE)
- **Refs:** keep 510d69f83 vs weak 7f0b0f289
- `linux-2026-11-26-0405-linux-weakcells-perf-summary.txt` (10,454 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-weakcells-perf/20261126-040552/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-26 05:40: `repro/linux-weakcells-perf.sh`

- **Script:** repro/linux-weakcells-perf.sh (msvspots cells; perf stat / perf record; keep vs weak); parts S A L
- **Command:** `PARTS="S A L" PF_CELLS="p3.ewt p4.ewt p5.ewt p6.ewt p8.ewt" ./linux-weakcells-perf.sh` (archive NOTE)
- **Refs:** keep 510d69f83 vs weak 7f0b0f289
- `linux-2026-11-26-0540-linux-weakcells-perf-summary.txt` (8,051 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-weakcells-perf2/20261126-054018/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-26 06:42: `repro/linux-weakcells-perf.sh`

- **Script:** repro/linux-weakcells-perf.sh (msvspots cells; perf stat / perf record; keep vs weak); part P (EBR blocks on cache lines of their own)
- **Command:** `PARTS="P" PF_CELLS="p3.ewt p4.ewt p5.ewt p6.ewt p8.ewt" ./linux-weakcells-perf.sh` (archive NOTE)
- **Refs:** keep 510d69f83, weak 7f0b0f289, keepA = refs/bundle/ebr-align-keep 6a2387b44, weakA = refs/bundle/ebr-align-weak 8197c7f20
- `linux-2026-11-26-0642-linux-weakcells-perf-summary.txt` (6,211 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-weakcells-perfP/20261126-064235/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-26 07:11: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 73b576a61 (origin/main then); ebr = refs/bundle/gc-ebr-align (fb5828e01 line)
- `linux-2026-11-26-0711-bench-pmb-summary.txt` (5,295 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-ebr-pmb/20261126-071130/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-26-0711-bench-pmb-machine.txt` (471 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-ebr-pmb/20261126-071130/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-26-0711-bench-pmb-raw.tsv` (29,244 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-ebr-pmb/20261126-071130/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-26 09:41: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 73b576a61; ebr = refs/bundle/gc-ebr-align; main-align and ebr-align = the same with fixed code alignment
- `linux-2026-11-26-0941-bench-pmb-summary.txt` (2,655 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-ebr-align-placement/20261126-094110/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-26-0941-bench-pmb-machine.txt` (543 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-ebr-align-placement/20261126-094110/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-26-0941-bench-pmb-raw.tsv` (21,985 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-ebr-align-placement/20261126-094110/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

- `linux-2026-12-01-0852-ebrlayout-summary.txt`: where EBR's six blocks land and how many EBR operations run in the
  slowdown's builds (`ebrlayout-linux.sh` in the owner's repro package; a diagnostic build, untimed: its times are not a
  measurement). In every pair of builds the one with more sharing of a 64-byte line between hot EBR words was the
  slower in the earlier timed runs; rotations and epoch-advance CASes were 2-5 times higher in the slow layouts.
  - machine: the owner's Linux machine (WSL2 x86-64, 16 cores, 32 threads), 2026-12-01 08:52

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
