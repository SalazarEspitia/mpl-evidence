# Linux records for `cgc-stale-marks/` (from the notes' `records/pr-246-cgc-stale-marks`)

**Finding:** CGC: unmark exactly what was marked. **Numbers:** upstream PR 246 (merged 2026-11-24) / fork PR 2; PR 258 comment; #246 comments; fork PR 20 (closed) in history. **Topic name (review suggestion):** `cgc-stale-marks/`.

**What the Linux runs show:** cgc at procs 4: main 0, 4 and 1 of 5 right, fix 5/5; on #258 at cc-seq-threshold-ratio 2 every #258 head gives 0/8 right (exit 139), with #246 8/8 (C6).

History: C7 (design 3, the sweep) and C8 (design 4, the per-chunk mark sense = fork PR 20, closed when #246 merged), and linux-next part PR (primes 500 runs with design 4). The 2026-11-22 linux-next summary also holds parts D0, GE, SS and G256 for other folders.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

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

## 2026-11-21 06:15: `repro/linux-revival.sh`

- **Script:** repro/linux-revival.sh (mutate.sml, right answer 1099149, 8 runs per case; cases C1-C8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** 5fc8b6d33 (#258's first version); 2728a66a7 (#258 then); refs/bundle/fix-revival-stale-marks 0d85c4fca; cases C1-C3
- `linux-2026-11-21-0615-linux-revival-summary.txt` (2,503 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-revival/20261121-061502/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-21 07:35: `repro/linux-revival.sh`

- **Script:** repro/linux-revival.sh (mutate.sml, right answer 1099149, 8 runs per case; cases C1-C8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** 2728a66a7 + fork/fix-cgc-stale-marks 9d1a9d950 (#246); case C6
- `linux-2026-11-21-0735-linux-revival-summary.txt` (877 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-revival/20261121-073444/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-21 09:09: `repro/linux-revival.sh`

- **Script:** repro/linux-revival.sh (mutate.sml, right answer 1099149, 8 runs per case; cases C1-C8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** eab16a6e8 (#258) alone and + #246 / + fix-revival-stale-marks; cases C2-C6
- `linux-2026-11-21-0909-linux-revival-summary.txt` (2,599 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-revival/20261121-090825/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/linux-revival/20261121-090825/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-21 10:46: `repro/linux-revival.sh`

- **Script:** repro/linux-revival.sh (mutate.sml, right answer 1099149, 8 runs per case; cases C1-C8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** a70663f8d (#258) alone and + #246 / + fix-revival-stale-marks; cases C2-C6
- `linux-2026-11-21-1046-linux-revival-summary.txt` (2,947 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-revival/20261121-104524/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/linux-revival/20261121-104524/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-21 11:45: `repro/linux-revival.sh`

- **Script:** repro/linux-revival.sh (mutate.sml, right answer 1099149, 8 runs per case; cases C1-C8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** 668a529ca (#258) alone and + #246 / + fix-revival-stale-marks; cases C2-C6
- `linux-2026-11-21-1145-linux-revival-summary.txt` (2,793 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-revival/20261121-114447/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/linux-revival/20261121-114447/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-21 09:32: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 695aa7360; r258 = eab16a6e8 (#258); r258f246 = + fork/fix-cgc-stale-marks (#246); r258ours = + refs/bundle/fix-revival-stale-marks
- `linux-2026-11-21-0932-bench-pmb-summary.txt` (4,511 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-093251/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-093251/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-21-0932-bench-pmb-machine.txt` (557 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-093251/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-093251/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-21-0932-bench-pmb-raw.tsv` (21,093 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-093251/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-093251/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-21 12:10: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 695aa7360; operation counts: refs/bundle/cc-op-counts, cc-op-counts-246, cc-op-counts-ours (1 repetition)
- `linux-2026-11-21-1210-bench-pmb-summary.txt` (2,478 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-120915/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-120915/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-21-1210-bench-pmb-machine.txt` (541 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-120915/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-120915/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-21-1210-bench-pmb-raw.tsv` (7,315 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-120915/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-120915/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-21 12:32: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main a3c3237c8; r258 eab16a6e8; r258f246; r258ours (procs 4 8 16)
- `linux-2026-11-21-1232-bench-pmb-summary.txt` (1,241 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-123159/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-123159/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-21-1232-bench-pmb-machine.txt` (562 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-123159/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-123159/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-21-1232-bench-pmb-raw.tsv` (3,135 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-123159/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-123159/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-21 13:10: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main a3c3237c8; counts: cc-op-counts, -246, -ours, -sweep
- `linux-2026-11-21-1310-bench-pmb-summary.txt` (997 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-131041/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-131041/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-21-1310-bench-pmb-machine.txt` (595 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-131041/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-131041/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-21-1310-bench-pmb-raw.tsv` (1,344 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-131041/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-131041/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-21 13:19: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main a3c3237c8; r258, r258f246, r258ours, r258sweep (refs/bundle/fix-sweep-marks)
- `linux-2026-11-21-1319-bench-pmb-summary.txt` (2,690 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-131931/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-131931/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-21-1319-bench-pmb-machine.txt` (619 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-131931/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-131931/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-21-1319-bench-pmb-raw.tsv` (15,597 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-131931/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-131931/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-21 18:57: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main a3c3237c8; r258, r258f246, r258ours, r258sweep, r258ms (refs/bundle/cc-mark-sense, design 4)
- `linux-2026-11-21-1857-bench-pmb-summary.txt` (3,192 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-185647/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-185647/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-21-1857-bench-pmb-machine.txt` (669 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-185647/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-185647/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-21-1857-bench-pmb-raw.tsv` (18,664 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261121-185647/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/pmb/20261121-185647/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-21 13:01: `repro/linux-revival.sh` (history)

- **Script:** repro/linux-revival.sh (mutate.sml, right answer 1099149, 8 runs per case; cases C1-C8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** 668a529ca + the sweep (design 3, refs/bundle/fix-sweep-marks); case C7
- `history-linux-2026-11-21-1301-linux-revival-summary.txt` (886 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-revival/20261121-130104/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/linux-revival/20261121-130104/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-21 18:45: `repro/linux-revival.sh` (history)

- **Script:** repro/linux-revival.sh (mutate.sml, right answer 1099149, 8 runs per case; cases C1-C8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** 668a529ca + per-chunk mark sense (design 4 = fork 20); case C8
- `history-linux-2026-11-21-1845-linux-revival-summary.txt` (906 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-revival/20261121-184451/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-21/linux-revival/20261121-184451/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-22 11:51: `repro/linux-revival.sh` (history)

- **Script:** repro/linux-revival.sh (mutate.sml, right answer 1099149, 8 runs per case; cases C1-C8)
- **Command:** `./linux-now.sh` (first package), 2026-11-22
- **Refs:** a3c3237c8 (#258 merged) + per-chunk mark sense (design 4 = fork 20); case C8
- `history-linux-2026-11-22-1151-linux-revival-summary.txt` (907 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22-first-package/linux-revival/20261122-115158/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-22/linux-revival/20261122-115158/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-22 11:14: `repro/linux-next.sh` (history)

- **Script:** repro/linux-next.sh parts D0 GE PR SS G256
- **Command:** `./linux-now.sh` (first package; runs linux-next.sh), 2026-11-22 11:14 PST
- **Refs:** main a3c3237c8 / ddb5b5c08; refs/bundle/gc-depth0-before-scheduler b7a28bbcc; refs/bundle/fix-groups-empty 08ae32d0e; refs/bundle/cc-mark-sense-main bb6c582d2; refs/bundle/fix-lgc-stale-suspects 1877d883e (fix v1); refs/bundle/es-race-probe b8b371f6b; pass-gcstate groups 619f37ee6, cd8ab8393, 2a5bf3da5, 5dbfaa2f8
- `history-linux-2026-11-22-1114-linux-next-summary.txt` (6,794 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22-first-package/linux-next/20261122-111437/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-22/linux-next/20261122-111437/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)


Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
