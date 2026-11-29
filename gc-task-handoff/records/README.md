# Linux records for `gc-task-handoff/` (from the notes' `records/pr-248-gctask-handoff`)

**Finding:** hand the GC task over without pinning. **Numbers:** upstream PR 248 (merged 2026-11-19) / fork PR 11; issue 236. **Topic name (review suggestion):** `gctask-handoff/`.

**What the Linux runs show:** gc-task-pins on main: +1 pinned per CGC (1,704-1,920 pinned after the last, 3 sessions); fix 0; paregex procs 1: 6,101-6,177 pinned vs 0.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-16 20:41: `repro/verify-prs.sh`

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 1 2 3 4 5 6 7 8 9 10 11 all`
- **Refs:** upstream main ca16e27ea; each fork branch merged onto it (merge hashes in the log); PR 11 = refs/bundle/fix-gctask-handoff
- `linux-2026-11-16-2041-verify-prs-1-11-all-verify.log` (13,523 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-16 23:25: `repro/verify-prs.sh`

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 1 2 3 4 5 6 7 8 9 10 11 all upto3`
- **Refs:** upstream main ca16e27ea; each fork branch merged onto it; PR 11 = fork/fix-gctask-handoff; 'upto3' = #1-#3 combined
- `linux-2026-11-16-2325-verify-prs-1-11-all-upto3-verify.log` (14,433 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-18 02:26: `repro/verify-prs.sh`

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 11`
- **Refs:** upstream main ca16e27ea vs main + fork/fix-gctask-handoff (merge 895fe7e3d)
- `linux-2026-11-18-0226-verify-prs-11-verify.log` (1,661 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18c/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-17 03:09: `repro/investigate.sh`

- **Script:** repro/investigate.sh (part leak: ocaml-lu-decomp at block sizes, pinned objects per CC; part dmm)
- **Command:** `./investigate.sh leak dmm` (log's first line)
- **Refs:** upstream main ca16e27ea vs pr11 = main + fix-gctask-handoff
- `linux-2026-11-17-0309-investigate-leak-summary.txt` (2,121 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17b/investigate/20261117-030903/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-17c/investigate/20261117-030903/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64;  AMD RYZEN AI MAX+ 395 w/ Radeon 8060S` (from log.txt beside it)

## 2026-11-16 21:27: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr3 = main + fork/fix-large-intinf-results (fork 3); pr11 = main + refs/bundle/fix-gctask-handoff
- `linux-2026-11-16-2127-bench-pmb-summary.txt` (5,431 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/pmb/20261116-212712/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-16-2127-bench-pmb-machine.txt` (540 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/pmb/20261116-212712/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-16-2127-bench-pmb-raw.tsv` (32,733 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/pmb/20261116-212712/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-17 00:11: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr3 = main + fork/fix-large-intinf-results; pr11 = main + fork/fix-gctask-handoff
- `linux-2026-11-17-0011-bench-pmb-summary.txt` (5,428 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/pmb/20261117-001102/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-17-0011-bench-pmb-machine.txt` (533 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/pmb/20261117-001102/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-17-0011-bench-pmb-raw.tsv` (32,748 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/pmb/20261117-001102/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)


Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
