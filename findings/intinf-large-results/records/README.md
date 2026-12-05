# Linux records for `intinf-large-results/` (from the notes' `records/pr-247-intinf-large-results`)

**Finding:** IntInf results larger than a block (runtime only). **Numbers:** upstream PR 247 (merged 2026-11-24) / fork PR 12; fork PR 3 (closed) in history. **Topic name (review suggestion):** `intinf-large-results/`.

**What the Linux runs show:** intinf on main: store and par segfault (1/3 right); runtime-only fix 3/3 (2026-11-18 and 11-19); #247's head e121f6954 right on release and debug; debug heartbeat cases right; bigvec-seq debug trips the new enter() assertion as intended.

History = fork PR 3 (compiler + runtime version, closed). The early logs number it #3 (fork numbering) or #7 (time-intinf, 2026-11-15/16, pre-renumbering).

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-18 13:43 to 2026-11-19 16:19: `repro/verify-prs.sh`

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 5 6 8 9 10 with:1,2,3,11,4,7,5,6,8,9,10 with:1,3,7 with:1,3,7,6`, then `./verify-prs.sh 3`, `./verify-prs.sh 6`, `./verify-prs.sh 3` (the log's '###' lines)
- **Refs:** 13:43 round 2: upstream main 194301ef5 vs main + refs/bundle/p5-review, p6-review, p8-review, p9-review, p10-review, and all eleven merged; 23:18 #3 on 254325b59 + refs/bundle/p3-rt (9c2c7c3b9); 23:19 #6 on 254325b59 + fork/fix-join-bytes-needed; 2026-11-19 16:19 #3 on 254325b59 + refs/bundle/fix-large-intinf-results-rt (295a38175)
- **Note:** Cumulative log: wsl2-2026-11-18g/verify.log and wsl2-2026-11-18k/verify.log are earlier prefixes of it.
- `linux-2026-11-18-1343-verify-prs-round2-and-later-verify.log` (15,794 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-19d/verify.log`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-22/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-18 23:21: `repro/time-p3rt.sh`

- **Script:** repro/time-p3rt.sh (IntInf timing: main, old #3 = fork 3 b25400e8a, runtime-only versions)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 254325b59; old #3 b25400e8a; runtime-only refs/bundle/p3-rt 280160c95 (first try: 167-byte summary)
- `linux-2026-11-18-2321-time-p3rt-summary.txt` (167 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261118-232115/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18k/time-p3rt-first/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-18-2321-time-p3rt-raw.tsv` (54 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261118-232115/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18k/time-p3rt-first/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-18-2321-time-p3rt-machine.txt` (404 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261118-232115/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18k/time-p3rt-first/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-19 08:19: `repro/time-p3rt.sh`

- **Script:** repro/time-p3rt.sh (IntInf timing: main, old #3 = fork 3 b25400e8a, runtime-only versions)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 254325b59; old #3 b25400e8a; runtime-only refs/bundle/p3-rt 280160c95
- `linux-2026-11-19-0819-time-p3rt-summary.txt` (1,159 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-081926/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19a/time-p3rt/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-19-0819-time-p3rt-raw.tsv` (9,646 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-081926/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19a/time-p3rt/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-19-0819-time-p3rt-machine.txt` (404 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-081926/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19a/time-p3rt/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-19 13:43: `repro/time-p3rt.sh`

- **Script:** repro/time-p3rt.sh (IntInf timing: main, old #3 = fork 3 b25400e8a, runtime-only versions)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 254325b59; old #3 b25400e8a; runtime-only refs/bundle/p3-rt 1df819d3d; prev b7fd373a2
- `linux-2026-11-19-1343-time-p3rt-summary.txt` (1,933 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-134325/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19b/time-p3rt/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-19-1343-time-p3rt-raw.tsv` (13,484 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-134325/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19b/time-p3rt/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-19-1343-time-p3rt-machine.txt` (503 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-134325/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19b/time-p3rt/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-19 14:57: `repro/time-p3rt.sh`

- **Script:** repro/time-p3rt.sh (IntInf timing: main, old #3 = fork 3 b25400e8a, runtime-only versions)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 254325b59; old #3 b25400e8a; new p3-alt 93d06be60; prev p3-rt 1df819d3d
- `linux-2026-11-19-1457-time-p3rt-summary.txt` (1,917 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-145703/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19c/time-p3rt/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-19-1457-time-p3rt-raw.tsv` (13,491 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-145703/raw.tsv`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19c/time-p3rt/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-19-1457-time-p3rt-machine.txt` (508 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/time-p3rt/20261119-145703/machine.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19c/time-p3rt/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-19 17:03: `repro/linux-checks.sh`

- **Script:** repro/linux-checks.sh (1. IntInf constants, compile only; 2. debug runtime heartbeat)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 254325b59; fix = fork/fix-large-intinf-results-rt 98f0ff1f9
- `linux-2026-11-19-1703-linux-checks-summary.txt` (864 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-checks/20261119-170351/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19e/linux-checks/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096` (from the file itself)

## 2026-11-21 04:21: `repro/linux-review.sh`

- **Script:** repro/linux-review.sh (#247 release + debug cases, examples, bigvec-seq, top-shift; #257 pin and markpr)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 695aa7360; #247 = fork/fix-large-intinf-results-rt e121f6954; #257 = refs/bundle/fix-intinf-pinned-header 6ad236eaf
- `linux-2026-11-21-0421-linux-review-summary.txt` (3,010 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-review/20261121-041756/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096` (from the file itself)

## 2026-11-21 06:14: `repro/linux-debug-heartbeat.sh`

- **Script:** repro/linux-debug-heartbeat.sh (#247 on the debug runtime, heartbeat every 100 ms)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** #247 = fork/fix-large-intinf-results-rt e121f6954
- `linux-2026-11-21-0614-linux-debug-heartbeat-summary.txt` (523 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-debug-heartbeat/20261121-061413/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096` (from the file itself)

## 2026-11-16 15:13: `repro/verify-prs.sh` (history)

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 1 2 3 4 5 6 7 8 9 10 all` (first line of the log)
- **Refs:** upstream main ca16e27ea; fork branch tips built alone (debug-decheck 598149703, cgc-stale-marks 68c12489d, large-intinf c863d2749 (fork 3), gc-top-level-depth1 da1161ae9, block-size 2f1b8e275, bytes-allocated e6582bd19, gc-summary-live 1a1aea69c, splittypes 00f58423a); see the log's '### verify-N =' lines
- **Note:** The run's PR numbers are the fork's renumbered ones (#1 = debug-rt ... #10 = splittypes).
- `history-linux-2026-11-16-1513-verify-prs-1-10-all-verify.log` (11,935 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16b/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-16 20:41: `repro/verify-prs.sh` (history)

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 1 2 3 4 5 6 7 8 9 10 11 all`
- **Refs:** upstream main ca16e27ea; each fork branch merged onto it (merge hashes in the log); PR 11 = refs/bundle/fix-gctask-handoff
- `history-linux-2026-11-16-2041-verify-prs-1-11-all-verify.log` (13,523 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-16 23:25: `repro/verify-prs.sh` (history)

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 1 2 3 4 5 6 7 8 9 10 11 all upto3`
- **Refs:** upstream main ca16e27ea; each fork branch merged onto it; PR 11 = fork/fix-gctask-handoff; 'upto3' = #1-#3 combined
- `history-linux-2026-11-16-2325-verify-prs-1-11-all-upto3-verify.log` (14,433 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-17 18:09: `repro/verify-prs.sh` (history)

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 3 upto3`
- **Refs:** upstream main ca16e27ea vs main + fork/fix-large-intinf-results (fork 3 first version, by then b25400e8a's parent line)
- `history-linux-2026-11-17-1809-verify-prs-3-upto3-verify.log` (2,247 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17e/verify.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-15 23:13: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 3dcd76076 (old #7 with main's insert-checks.fun) vs old #7 = fork 3 6645cf89a
- `history-linux-2026-11-15-2313-time-intinf-summary.txt` (565 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-15/time-intinf-20261115-231257/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-15-2313-time-intinf-machine.txt` (269 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-15/time-intinf-20261115-231257/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-16 01:01: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 4677c1ba5 vs fork 3 7ed18715b
- `history-linux-2026-11-16-0101-time-intinf-summary.txt` (506 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16/time-intinf-20261116-010126/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-16-0101-time-intinf-machine.txt` (269 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16/time-intinf-20261116-010126/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-16 01:04: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 4677c1ba5 vs fork 3 7ed18715b
- `history-linux-2026-11-16-0104-time-intinf-summary.txt` (962 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16/time-intinf-20261116-010443/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-16-0104-time-intinf-machine.txt` (269 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16/time-intinf-20261116-010443/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-16 21:17: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline c22903edc vs fork 3 c863d2749
- `history-linux-2026-11-16-2117-time-intinf-summary.txt` (506 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/time-intinf/20261116-211712/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-16-2117-time-intinf-machine.txt` (265 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/time-intinf/20261116-211712/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-16 21:20: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline c22903edc vs fork 3 c863d2749
- `history-linux-2026-11-16-2120-time-intinf-summary.txt` (962 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/time-intinf/20261116-212027/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-16-2120-time-intinf-machine.txt` (265 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/time-intinf/20261116-212027/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-17 00:02: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 5b48c666f vs fork 3 c863d2749
- `history-linux-2026-11-17-0002-time-intinf-summary.txt` (506 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/time-intinf/20261117-000135/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-0002-time-intinf-machine.txt` (265 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/time-intinf/20261117-000135/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-17 00:04: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 5b48c666f vs fork 3 c863d2749
- `history-linux-2026-11-17-0004-time-intinf-summary.txt` (962 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/time-intinf/20261117-000443/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-0004-time-intinf-machine.txt` (265 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/time-intinf/20261117-000443/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-17 18:19: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 18d9a39f2 (fork 3 without the check after IntInf calls) vs fork 3 b25400e8a
- `history-linux-2026-11-17-1819-time-intinf-summary.txt` (506 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17e/time-intinf/20261117-181636/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-1819-time-intinf-machine.txt` (263 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17e/time-intinf/20261117-181636/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-17 18:22: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 18d9a39f2 vs fork 3 b25400e8a
- `history-linux-2026-11-17-1822-time-intinf-summary.txt` (962 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17e/time-intinf/20261117-182223/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-1822-time-intinf-machine.txt` (263 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17e/time-intinf/20261117-182223/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-17 21:39: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 18d9a39f2 vs fork 3 b25400e8a
- `history-linux-2026-11-17-2139-time-intinf-summary.txt` (506 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17f/time-intinf/20261117-213923/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-2139-time-intinf-machine.txt` (263 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17f/time-intinf/20261117-213923/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-17 21:42: `repro/time-intinf.sh` (history)

- **Script:** repro/time-intinf.sh (IntInf micro-benchmarks, fork 3 against its baseline)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** baseline 18d9a39f2 vs fork 3 b25400e8a
- `history-linux-2026-11-17-2142-time-intinf-summary.txt` (962 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17f/time-intinf/20261117-214209/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-2142-time-intinf-machine.txt` (263 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17f/time-intinf/20261117-214209/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-16 21:27: `repro/bench-pmb.sh` (history)

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr3 = main + fork/fix-large-intinf-results (fork 3); pr11 = main + refs/bundle/fix-gctask-handoff
- `history-linux-2026-11-16-2127-bench-pmb-summary.txt` (5,431 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/pmb/20261116-212712/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-16-2127-bench-pmb-machine.txt` (540 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/pmb/20261116-212712/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `history-linux-2026-11-16-2127-bench-pmb-raw.tsv` (32,733 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-16c/pmb/20261116-212712/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-17 00:11: `repro/bench-pmb.sh` (history)

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr3 = main + fork/fix-large-intinf-results; pr11 = main + fork/fix-gctask-handoff
- `history-linux-2026-11-17-0011-bench-pmb-summary.txt` (5,428 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/pmb/20261117-001102/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-0011-bench-pmb-machine.txt` (533 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/pmb/20261117-001102/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `history-linux-2026-11-17-0011-bench-pmb-raw.tsv` (32,748 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17/pmb/20261117-001102/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-17 04:00: `repro/bench-pmb.sh` (history)

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea, main-align, pr3, pr3-align (code-alignment check of fork 3)
- `history-linux-2026-11-17-0400-bench-pmb-summary.txt` (4,887 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17d/pmb/20261117-040036/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-0400-bench-pmb-machine.txt` (572 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17d/pmb/20261117-040036/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `history-linux-2026-11-17-0400-bench-pmb-raw.tsv` (30,132 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17d/pmb/20261117-040036/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-17 18:28: `repro/bench-pmb.sh` (history)

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr3 = main + fork/fix-large-intinf-results
- `history-linux-2026-11-17-1828-bench-pmb-summary.txt` (4,038 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17e/pmb/20261117-182826/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-1828-bench-pmb-machine.txt` (485 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17e/pmb/20261117-182826/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `history-linux-2026-11-17-1828-bench-pmb-raw.tsv` (21,812 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17e/pmb/20261117-182826/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-17 21:48: `repro/bench-pmb.sh` (history)

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr3 = main + fork/fix-large-intinf-results
- `history-linux-2026-11-17-2148-bench-pmb-summary.txt` (4,038 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17f/pmb/20261117-214841/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-17-2148-bench-pmb-machine.txt` (485 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17f/pmb/20261117-214841/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `history-linux-2026-11-17-2148-bench-pmb-raw.tsv` (21,827 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-17f/pmb/20261117-214841/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)


Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
