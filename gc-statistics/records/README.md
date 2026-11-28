# Linux records for `gc-statistics/` (from the notes' `records/issue-106-gc-statistics`)

**Finding:** heap size and statistics (currentHeapSize, maxHeapSize, gc-summary heap, CPU time, retire dead stats, counter fixes). **Numbers:** issue 106; fork PRs 24-29. **Topic name (review suggestion):** `gc-statistics/`.

**What the Linux runs show:** each of the six PRs builds alone with main's warnings and its check runs as expected; timing geomeans over two runs: heap/main 0.993-1.003, cpu/main 0.982-1.002.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-22 21:10: `repro/linux-catchup-a.sh`

- **Script:** repro/linux-catchup-a.sh parts M S Z (merge train; the issue 106 PRs each alone; issue 229's alternatives)
- **Command:** second package (owner's run)
- **Refs:** main ddb5b5c08; merge train of cases/merge-train/merge-order.txt (pass-gcstate groups, hh-retire-dependants 10b1a27dc, fix-lgc-stale-suspects 1375820da, fix-groups-empty a49e30d6e, the issue 106 branches ...); issue 229 alternatives hh-free-dependants-payload / -die
- `linux-2026-11-22-2110-linux-catchup-a-summary.txt` (8,832 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22-second-package-partial/linux-catchup-a/20261122-211059/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-22b/linux-catchup-a/20261122-211059/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-23 01:32: `repro/linux-catchup-a.sh`

- **Script:** repro/linux-catchup-a.sh parts M S Z
- **Command:** `./linux-now.sh` step A
- **Refs:** as the 2026-11-22 21:10 run (fork refs instead of refs/catchup-a)
- `linux-2026-11-23-0132-linux-catchup-a-summary.txt` (8,699 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/linux-catchup-a/20261123-013254/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23b/linux-catchup-a/20261123-013254/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-22 23:38: `repro/linux-catchup-a.sh`

- **Script:** repro/linux-catchup-a.sh part T (the issue 106 timing through bench-pmb.sh)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ddb5b5c08 vs fork/gc-summary-heap-size c44256985 (PRs 1-3) and fork/gc-cpu-time 2904c5b86 (PR 5)
- `linux-2026-11-22-2338-linux-catchup-a-summary.txt` (1,283 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-second-package-rest/linux-catchup-a/20261122-233836/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23/linux-catchup-a/20261122-233836/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-22 23:38: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** `./linux-catchup-a.sh` part T (called bench-pmb.sh)
- **Refs:** main ddb5b5c08; heap = fork/gc-summary-heap-size c44256985; cpu = fork/gc-cpu-time 2904c5b86
- `linux-2026-11-22-2338-bench-pmb-summary.txt` (2,788 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-second-package-rest/pmb/20261122-233837/summary.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-23-second-package-rest/linux-catchup-a/20261122-233836/pmb-summary.txt`, `mpl-gc/notes/wsl2-2026-11-23/linux-catchup-a/20261122-233836/pmb-summary.txt`, `mpl-gc/notes/wsl2-2026-11-23/pmb/20261122-233837/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-22-2338-bench-pmb-machine.txt` (496 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-second-package-rest/pmb/20261122-233837/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23/pmb/20261122-233837/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-22-2338-bench-pmb-raw.tsv` (11,504 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-second-package-rest/pmb/20261122-233837/raw.tsv`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-23-second-package-rest/linux-catchup-a/20261122-233836/pmb-raw.tsv`, `mpl-gc/notes/wsl2-2026-11-23/pmb/20261122-233837/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-23 03:51: `repro/linux-catchup-a.sh`

- **Script:** repro/linux-catchup-a.sh part T (second run)
- **Command:** `./linux-now.sh` step T
- **Refs:** as the first T run
- `linux-2026-11-23-0351-linux-catchup-a-summary.txt` (1,283 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/linux-catchup-a/20261123-035147/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23b/linux-catchup-a/20261123-035147/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-23 03:51: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** `./linux-now.sh` step T (linux-catchup-a.sh part T)
- **Refs:** main ddb5b5c08; heap = fork/gc-summary-heap-size c44256985; cpu = fork/gc-cpu-time 2904c5b86
- `linux-2026-11-23-0351-bench-pmb-summary.txt` (2,788 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/pmb/20261123-035148/summary.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/linux-catchup-a/20261123-035147/pmb-summary.txt`, `mpl-gc/notes/wsl2-2026-11-23b/linux-catchup-a/20261123-035147/pmb-summary.txt`, `mpl-gc/notes/wsl2-2026-11-23b/pmb/20261123-035148/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-23-0351-bench-pmb-machine.txt` (496 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/pmb/20261123-035148/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23b/pmb/20261123-035148/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-23-0351-bench-pmb-raw.tsv` (11,523 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/pmb/20261123-035148/raw.tsv`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/linux-catchup-a/20261123-035147/pmb-raw.tsv`, `mpl-gc/notes/wsl2-2026-11-23b/pmb/20261123-035148/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
