# Linux records for `block-size-alignment/` (from the notes' `records/pr-251-block-size-alignment`)

**Finding:** align mmapped blocks to the block size. **Numbers:** upstream PR 251 (merged 2026-11-19) / fork PR 7. **Topic name (review suggestion):** `block-size-alignment/`.

**What the Linux runs show:** release main: every procs-4 run segfaults at 32K/64K/128K (0/5 each); debug main: misaligned assertion; fix 5/5 everywhere; 48K refused.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-15 21:28: `repro/check-block-align.sh`

- **Script:** repro/check-block-align.sh (trivial.sml at block-size 32K/64K/128K, procs 1 and 4, release and debug; 5 runs each)
- **Command:** `./check-block-align.sh` (log's first line)
- **Refs:** upstream main 1daa6a426 (verify-3245870997) vs fork/fix-block-size-alignment (verify-1024934455, not merged onto main); debug: main + #4 (old numbering: decheck)
- `linux-2026-11-15-2128-check-block-align-summary.txt` (705 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-15/block-align/summary.txt`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from log.txt beside it)
- `linux-2026-11-15-2128-check-block-align-results.tsv` (3,591 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-15/block-align/results.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-15/block-align-2/results.tsv`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from log.txt beside it)
- `linux-2026-11-15-2128-check-block-align-log.txt` (5,306 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-15/block-align/log.txt`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-15 21:48: `repro/check-block-align.sh`

- **Script:** repro/check-block-align.sh (trivial.sml at block-size 32K/64K/128K, procs 1 and 4, release and debug; 5 runs each)
- **Command:** `./check-block-align.sh`
- **Refs:** same builds as the 21:28 run (all reused)
- `linux-2026-11-15-2148-check-block-align-summary.txt` (705 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-15/block-align-2/summary.txt`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from log.txt beside it)
- `linux-2026-11-15-2148-check-block-align-results.tsv` (3,591 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-15/block-align-2/results.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-15/block-align/results.tsv`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from log.txt beside it)
- `linux-2026-11-15-2148-check-block-align-log.txt` (4,990 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-15/block-align-2/log.txt`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-16 21:01: `repro/check-block-align.sh`

- **Script:** repro/check-block-align.sh (trivial.sml at block-size 32K/64K/128K, procs 1 and 4, release and debug; 5 runs each)
- **Command:** `./check-block-align.sh`
- **Refs:** upstream main ca16e27ea (verify-2609468275) vs main + fork/fix-block-size-alignment (verify-2701258347); debug with + decheck fix
- `linux-2026-11-16-2101-check-block-align-summary.txt` (705 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/block-align/20261116-210136/summary.txt`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from log.txt beside it)
- `linux-2026-11-16-2101-check-block-align-results.tsv` (3,591 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/block-align/20261116-210136/results.tsv`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from log.txt beside it)
- `linux-2026-11-16-2101-check-block-align-log.txt` (5,319 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/block-align/20261116-210136/log.txt`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-16 23:46: `repro/check-block-align.sh`

- **Script:** repro/check-block-align.sh (trivial.sml at block-size 32K/64K/128K, procs 1 and 4, release and debug; 5 runs each)
- **Command:** `./check-block-align.sh`
- **Refs:** as the 21:01 run (main ca16e27ea vs main + fork/fix-block-size-alignment)
- `linux-2026-11-16-2346-check-block-align-summary.txt` (727 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/block-align/20261116-234603/summary.txt`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from log.txt beside it)
- `linux-2026-11-16-2346-check-block-align-results.tsv` (3,608 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/block-align/20261116-234603/results.tsv`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from log.txt beside it)
- `linux-2026-11-16-2346-check-block-align-log.txt` (5,561 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/block-align/20261116-234603/log.txt`
  - machine: `Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-16 15:13: `repro/verify-prs.sh`

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 1 2 3 4 5 6 7 8 9 10 all` (first line of the log)
- **Refs:** upstream main ca16e27ea; fork branch tips built alone (debug-decheck 598149703, cgc-stale-marks 68c12489d, large-intinf c863d2749 (fork 3), gc-top-level-depth1 da1161ae9, block-size 2f1b8e275, bytes-allocated e6582bd19, gc-summary-live 1a1aea69c, splittypes 00f58423a); see the log's '### verify-N =' lines
- **Note:** The run's PR numbers are the fork's renumbered ones (#1 = debug-rt ... #10 = splittypes).
- `linux-2026-11-16-1513-verify-prs-1-10-all-verify.log` (11,935 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16b/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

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


Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
