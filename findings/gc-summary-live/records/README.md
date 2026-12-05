# Linux records for `gc-summary-live/` (from the notes' `records/pr-255-gc-summary-live`)

**Finding:** gc-summary prints live statistics. **Numbers:** upstream PR 255 (merged 2026-11-20) / fork PR 9. **Topic name (review suggestion):** `gc-summary-live/`.

**What the Linux runs show:** main: 0 live / 6 dead counter lines, JSON rejected; fix: 4 live / 0 dead, JSON parses; with all eleven fixes the live-top-rounds summary parses.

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

## 2026-11-18 13:43: `repro/round2.sh`

- **Script:** repro/round2.sh (verify-prs round 2, #6 at 64K/128K blocks, #9 gc-summary, pmb)
- **Command:** `./round2.sh` (the log's first line)
- **Refs:** upstream main 194301ef5; #1+#3+#7 (verify-3228382923) with and without #6 (p6-review); all eleven merged
- `linux-2026-11-18-1343-round2-round2.log` (4,174 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/round2.log`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18g/round2.log`
  - machine: `no uname line; the file's paths are under ~/ (the Linux machine's home)` (from the file itself)

## 2026-11-18 14:02: `repro/round2.sh`

- **Script:** repro/round2.sh part 3 (gc-summary of live-top-rounds, 30 rounds, procs 4, all eleven fixes)
- **Command:** `./round2.sh` part 3
- **Refs:** upstream main 194301ef5 + all eleven fork PRs merged (verify-1035840759 chain)
- `linux-2026-11-18-1402-round2-gc-summary.txt` (3,655 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/round2-gc-summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18g/round2-gc-summary.txt`
  - machine: `no uname line; round2.log beside it has paths under ~/ (the Linux machine's home)` (from round2.log beside it)
- `linux-2026-11-18-1402-round2-gc-summary.json` (3,470 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/round2-gc-summary.json`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-18g/round2-gc-summary.json`
  - machine: `no uname line; round2.log beside it has paths under ~/ (the Linux machine's home)` (from round2.log beside it)


Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
