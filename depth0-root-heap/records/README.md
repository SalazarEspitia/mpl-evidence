# Linux records for `depth0-root-heap/` (from the notes' `records/issue-115-depth0`)

**Finding:** collect at depth 0 before the scheduler boots. **Numbers:** issue 115 comments; fork PRs 23 (A), 34 (E), 35 (option 1); upstream PR 250 / fork PR 4 (closed) in history. **Topic name (review suggestion):** `depth0/`.

**What the Linux runs show:** main's loop peaks 3,596 MB, every design 3 MB with outputs as MLton's; verify-115 134 PASS 0 FAIL on the current fork heads; pmb geomean o1 0.989-1.013, E 0.996-1.015.

History = upstream PR 250 / fork PR 4 (collect depth 1 at depth 1), closed unmerged 2026-11-20.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-22 11:14: `repro/linux-next.sh`

- **Script:** repro/linux-next.sh parts D0 GE PR SS G256
- **Command:** `./linux-now.sh` (first package; runs linux-next.sh), 2026-11-22 11:14 PST
- **Refs:** main a3c3237c8 / ddb5b5c08; refs/bundle/gc-depth0-before-scheduler b7a28bbcc; refs/bundle/fix-groups-empty 08ae32d0e; refs/bundle/cc-mark-sense-main bb6c582d2; refs/bundle/fix-lgc-stale-suspects 1877d883e (fix v1); refs/bundle/es-race-probe b8b371f6b; pass-gcstate groups 619f37ee6, cd8ab8393, 2a5bf3da5, 5dbfaa2f8
- `linux-2026-11-22-1114-linux-next-summary.txt` (6,794 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22-first-package/linux-next/20261122-111437/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-22/linux-next/20261122-111437/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-22 22:02: `repro/linux-next.sh`

- **Script:** repro/linux-next.sh part D0
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main a3c3237c8; refs/bundle/gc-depth0-before-scheduler 6623ca4c9
- `linux-2026-11-22-2202-linux-next-summary.txt` (3,026 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-second-package-rest/linux-next/20261122-220236/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23/linux-next/20261122-220236/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-23 02:14: `repro/linux-next.sh`

- **Script:** repro/linux-next.sh part D0
- **Command:** `./linux-now.sh` step D0 (follow-up package)
- **Refs:** main a3c3237c8; fork/gc-depth0-before-scheduler 6623ca4c9
- `linux-2026-11-23-0214-linux-next-summary.txt` (3,019 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/linux-next/20261123-021401/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23b/linux-next/20261123-021401/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-23 05:09: `repro/linux-d0dbg.sh`

- **Script:** repro/linux-d0dbg.sh (parts S stuck-or-slow under /proc and gdb, C, M; the depth-0 debug boot)
- **Command:** `./linux-d0dbg.sh` (notes/wsl2-2026-11-23b/README.md)
- **Refs:** main a3c3237c8; fork/gc-depth0-before-scheduler 6623ca4c9; refs/bundle/probe-d0-dbg-walks bdfa22518
- `linux-2026-11-23-0509-linux-d0dbg-summary.txt` (4,645 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-d0dbg/linux-d0dbg/20261123-050940/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23b/linux-d0dbg/20261123-050940/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-25 02:16: `repro/linux-d0opt1.sh`

- **Script:** repro/linux-d0opt1.sh (parts W D T R E P: warnings, depth-0 cases vs MLton, ..., regression suite, pmb)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ddb5b5c08; option 1 = refs/bundle/d0-opt1-pr cd88f82a1 (fork 35 prototype)
- `linux-2026-11-25-0216-linux-d0opt1-summary.txt` (12,821 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/linux-d0opt1/20261125-021605/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-25/linux-d0opt1/20261125-021605/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)
- `linux-2026-11-25-0216-linux-d0opt1-reg-main-results.txt` (4,094 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/linux-d0opt1/20261125-021605/reg/main/results.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/linux-d0opt1/20261125-021605/reg/o1/results.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the run's summary.txt two levels up)
- `linux-2026-11-25-0216-linux-d0opt1-reg-o1-results.txt` (4,094 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/linux-d0opt1/20261125-021605/reg/o1/results.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/linux-d0opt1/20261125-021605/reg/main/results.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the run's summary.txt two levels up)

## 2026-11-25 04:15: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** `./linux-d0opt1.sh` part P
- **Refs:** main ddb5b5c08; o1 = refs/bundle/d0-opt1-pr cd88f82a1 (fork 35 prototype)
- `linux-2026-11-25-0415-bench-pmb-summary.txt` (5,290 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/pmb/20261125-041547/summary.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/linux-d0opt1/20261125-021605/pmb-summary.txt`, `mpl-gc/notes/wsl2-2026-11-25/linux-d0opt1/20261125-021605/pmb-summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-25-0415-bench-pmb-machine.txt` (466 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/pmb/20261125-041547/machine.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/linux-d0opt1/20261125-021605/pmb-machine.txt`, `mpl-gc/notes/wsl2-2026-11-25/linux-d0opt1/20261125-021605/pmb-machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-25-0415-bench-pmb-raw.tsv` (29,062 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/pmb/20261125-041547/raw.tsv`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0opt1/linux-d0opt1/20261125-021605/pmb-raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-25 10:05: `repro/linux-d0opt1dbg.sh`

- **Script:** repro/linux-d0opt1dbg.sh (parts S R B M: option 1 on the debug runtime)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ddb5b5c08; refs/bundle/d0-opt1-pr cd88f82a1
- `linux-2026-11-25-1005-linux-d0opt1dbg-summary.txt` (4,373 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0opt1dbg/20261125-100515/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-25 10:42: `repro/linux-d0optE.sh`

- **Script:** repro/linux-d0optE.sh (parts W D T R E P)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main b15d33857; option 1 cd88f82a1; E = refs/bundle/d0-optE 14baabf54 (fork 34 prototype)
- `linux-2026-11-25-1042-linux-d0optE-summary.txt` (18,634 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0optE/20261125-104221/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)
- `linux-2026-11-25-1042-linux-d0optE-reg-main-results.txt` (4,086 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0optE/20261125-104221/reg/main/results.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0optE/20261125-104221/reg/e/results.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the run's summary.txt two levels up)
- `linux-2026-11-25-1042-linux-d0optE-reg-e-results.txt` (4,086 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0optE/20261125-104221/reg/e/results.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0optE/20261125-104221/reg/main/results.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the run's summary.txt two levels up)

## 2026-11-25 12:56: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** `./linux-d0optE.sh` part P
- **Refs:** main b15d33857; e = refs/bundle/d0-optE 14baabf54 (fork 34 prototype)
- `linux-2026-11-25-1256-bench-pmb-summary.txt` (5,281 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/pmb/20261125-125654/summary.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0optE/20261125-104221/pmb-summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-25-1256-bench-pmb-machine.txt` (462 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/pmb/20261125-125654/machine.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0optE/20261125-104221/pmb-machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-25-1256-bench-pmb-raw.tsv` (28,815 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/pmb/20261125-125654/raw.tsv`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optE/linux-d0optE/20261125-104221/pmb-raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-25 16:25: `repro/linux-d0optEchk.sh`

- **Script:** repro/linux-d0optEchk.sh (parts M B G D P: dense-matmul placement, checks of design E)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main b15d33857; E = refs/bundle/d0-optE 14baabf54
- `linux-2026-11-25-1625-linux-d0optEchk-summary.txt` (5,550 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optEchk/linux-d0optEchk/20261125-162514/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-25 16:25: `repro/bench-pmb.sh`

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** `./linux-d0optEchk.sh` part M
- **Refs:** main b15d33857; e = refs/bundle/d0-optE 14baabf54; main-align, e-align (dense-matmul only)
- `linux-2026-11-25-1625-bench-pmb-summary.txt` (1,647 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optEchk/pmb/20261125-162515/summary.txt`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optEchk/linux-d0optEchk/20261125-162514/M-summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `linux-2026-11-25-1625-bench-pmb-machine.txt` (525 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optEchk/pmb/20261125-162515/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `linux-2026-11-25-1625-bench-pmb-raw.tsv` (7,896 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optEchk/pmb/20261125-162515/raw.tsv`
  - identical copies: `mpl-gc-linux-archive/transfer-out-2026-11-25-d0optEchk/linux-d0optEchk/20261125-162514/M-raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

## 2026-11-25 20:05: `repro/verify-115-prs.sh`

- **Script:** repro/verify-115-prs.sh (parts D depth-0 cases vs MLton, W weak pointers before the boot, L nested callbacks)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main b15d33857; PR 23 (A) 2d010ca15; PR 35 (option 1) 03fd1f0fb; PR 34 (E) b45eddb4c
- **Note:** Fork heads before the EBR-quiescence commits; superseded by the 2026-11-26 00:40 run.
- `linux-2026-11-25-2005-verify-115-prs-summary.txt` (14,091 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-pr267-cc261-verify115/verify-115/20261125-200508/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-26 00:40: `repro/verify-115-prs.sh`

- **Script:** repro/verify-115-prs.sh (parts D depth-0 cases vs MLton, W weak pointers before the boot, L nested callbacks)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main b15d33857; PR 23 (A) 6fc1540f1; PR 35 (option 1) ce2826308; PR 34 (E) 7ecbbee07 (the current fork heads)
- `linux-2026-11-26-0040-verify-115-prs-summary.txt` (14,077 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-weakcells-verify115/verify-115/20261126-004049/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-18 00:09: `repro/verify-prs.sh` (history)

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 4 upto4`
- **Refs:** upstream main ca16e27ea vs main + fork/gc-top-level-depth1 (fork 4 = upstream PR 250); reused builds
- `history-linux-2026-11-18-0009-verify-prs-4-upto4-verify.log` (1,727 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18/verify.log`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the same session folder's time/20261118-001035/machine.txt (the log has no machine line or paths; it ends at 00:10, when that run started))

## 2026-11-18 00:42: `repro/verify-prs.sh` (history)

- **Script:** repro/verify-prs.sh (build main and main + each fork branch, run each PR's cases from repro/cases)
- **Command:** `./verify-prs.sh 4 upto4`
- **Refs:** upstream main ca16e27ea vs main + fork/gc-top-level-depth1 (ff85b6c6a merge); PRs 1-4 stack 191f1ce15
- `history-linux-2026-11-18-0042-verify-prs-4-upto4-verify.log` (2,814 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18b/verify.log`
  - machine: `no uname line; the file's paths are under the Linux machine's home folder` (from the file itself)

## 2026-11-18 00:10: `repro/time-prs.sh` (history)

- **Script:** repro/time-prs.sh (examples, large and live sets: main vs a stack of fixes, 6 repetitions, procs 1 4 8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea vs main + decheck 598149703 + cgc 9d1a9d950 + large-intinf b25400e8a + gc-top-level-depth1 da1161ae9
- `history-linux-2026-11-18-0010-time-prs-summary.txt` (2,683 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18/time/20261118-001035/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-18-0010-time-prs-machine.txt` (789 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18/time/20261118-001035/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-18 00:50: `repro/time-prs.sh` (history)

- **Script:** repro/time-prs.sh (examples, large and live sets: main vs a stack of fixes, 6 repetitions, procs 1 4 8)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea vs the same stack with gc-top-level-depth1 6865ab2a1
- `history-linux-2026-11-18-0050-time-prs-summary.txt` (2,679 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18b/time/20261118-005011/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-18-0050-time-prs-machine.txt` (789 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18b/time/20261118-005011/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)

## 2026-11-18 02:45: `repro/investigate-linearrec.sh` (history)

- **Script:** repro/investigate-linearrec.sh (linearrec -n 200000000, procs 4, 3 rounds: main, pr4, experiment toggles)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr4 = + fork/gc-top-level-depth1 6865ab2a1; exp = refs/bundle/exp-p4-toggles d7c734e18
- `history-linux-2026-11-18-0245-investigate-linearrec-linearrec-summary-log.txt` (3,976 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18e/linearrec/20261118-024508/summary-log.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the same session's time/20261118-024508/machine.txt (same timestamp))

## 2026-11-18 02:55: `repro/investigate-linearrec.sh` (history)

- **Script:** repro/investigate-linearrec.sh (linearrec -n 200000000, procs 4, 3 rounds: main, pr4, experiment toggles)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr4 6865ab2a1; exp = refs/bundle/exp-p4-toggles 7bea81c8f (adds exp-sep)
- `history-linux-2026-11-18-0255-investigate-linearrec-linearrec-summary-log.txt` (5,192 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18f/linearrec/20261118-025459/summary-log.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the same session's time/20261118-025459/machine.txt (same timestamp))

## 2026-11-18 01:00: `repro/bench-pmb.sh` (history)

- **Script:** repro/bench-pmb.sh (parallel-ml-bench 342bfd3; median repetition time; ratio = build / main)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main ca16e27ea; pr4 = main + fork/gc-top-level-depth1 (fork 4 = upstream PR 250)
- `history-linux-2026-11-18-0100-bench-pmb-summary.txt` (4,040 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18b/pmb/20261118-010043/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)
- `history-linux-2026-11-18-0100-bench-pmb-machine.txt` (480 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18b/pmb/20261118-010043/machine.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from the file itself)
- `history-linux-2026-11-18-0100-bench-pmb-raw.tsv` (21,828 bytes)
  - source: `mpl-gc/notes/wsl2-2026-11-18b/pmb/20261118-010043/raw.tsv`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64` (from machine.txt beside it)

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
