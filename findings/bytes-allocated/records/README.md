# Linux records for `bytes-allocated/` (from the notes' `records/pr-254-bytes-allocated`)

**Finding:** count only the program's allocation. **Numbers:** upstream PR 254 (merged 2026-11-20) / fork PR 8; issue 228 comment. **Topic name (review suggestion):** `bytes-allocated/`.

**What the Linux runs show:** alloc-count ratio with/without collection: main 1.13, fix 1.00; parallel-ml-bench geomean pr8/main 0.998-1.010.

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

## 2026-11-18 13:43 to 2026-11-19 16:19: `repro/verify-prs.sh`

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 5 6 8 9 10 with:1,2,3,11,4,7,5,6,8,9,10 with:1,3,7 with:1,3,7,6`, then `./verify-prs.sh 3`, `./verify-prs.sh 6`, `./verify-prs.sh 3` (the log's '###' lines)
- **Refs:** 13:43 round 2: upstream main 194301ef5 vs main + refs/bundle/p5-review, p6-review, p8-review, p9-review, p10-review, and all eleven merged; 23:18 #3 on 254325b59 + refs/bundle/p3-rt (9c2c7c3b9); 23:19 #6 on 254325b59 + fork/fix-join-bytes-needed; 2026-11-19 16:19 #3 on 254325b59 + refs/bundle/fix-large-intinf-results-rt (295a38175)
- **Note:** Cumulative log: wsl2-2026-11-18g/verify.log and wsl2-2026-11-18k/verify.log are earlier prefixes of it.
- `linux-2026-11-18-1343-verify-prs-round2-and-later-verify.log` (15,794 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-19d/verify.log`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-22/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-18 14:02: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** `./round2.sh` part 4
- **Refs:** main 194301ef5; b24 = + cgc-stale-marks + gc-top-level-depth1; b245 = b24 + refs/bundle/p5-review; pr8 = main + fork/fix-bytes-allocated-stat
- `linux-2026-11-18-1402-bench-pmb-summary.txt` (6,815 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261118-140215/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18g/pmb/20261118-140215/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-18-1402-bench-pmb-machine.txt` (639 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261118-140215/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18g/pmb/20261118-140215/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-18-1402-bench-pmb-raw.tsv` (43,540 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261118-140215/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18g/pmb/20261118-140215/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-18 18:13: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main f541b82d5 (after PR 245's merge); pr8 = main + fork/fix-bytes-allocated-stat
- `linux-2026-11-18-1813-bench-pmb-summary.txt` (4,037 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261118-181230/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18i/20261118-181230/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-18-1813-bench-pmb-machine.txt` (485 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261118-181230/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18i/20261118-181230/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-18-1813-bench-pmb-raw.tsv` (21,828 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/pmb/20261118-181230/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18i/20261118-181230/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)


Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
