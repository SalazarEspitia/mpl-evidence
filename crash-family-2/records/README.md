# Linux records for `crash-family-2/` (from the notes' `records/crash-family-2`)

**Finding:** HM_foreachPublic and the appended chunk (A); release/acquire publication (B); entangled store into a freed public remset chunk (C). **Numbers:** upstream PRs 272, 273, issue 274 / fork PRs 30, 31. **Topic name (review suggestion):** `crash-family-2/`.

**What the Linux runs show:** class A ends 50/80 runs of main dc5ddf163 and 43/80 with B alone, 0/160 with A; class B never seen on Linux (0 in 800 runs over three sessions); class C remains with A and B (ab: 7 of 20 runs at procs 16, 14 of 20 at procs 32).

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-22 20:52: `repro/linux-crash2.sh`

- **Script:** repro/linux-crash2.sh part A (ccscope.sml `2 6 1000 ewr`, builds alternating one run at a time, 20 runs per build and procs 4/8/16/32; each crash classed A/B/C/barrier/other from its stack); parts A P D
- **Command:** second package (owner's run)
- **Refs:** main ddb5b5c08; base = refs/bundle/crash2-base d9e59104f; fixab = base line + the macOS study's A c16dfee2f and B 72059cb8c; probe refs/bundle/crash2-probe 2f672f0d1
- `linux-2026-11-22-2052-linux-crash2-summary.txt` (30,666 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22-second-package-partial/linux-crash2/20261122-205255/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-22b/linux-crash2/20261122-205255/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-23 01:19: `repro/linux-crash2.sh`

- **Script:** repro/linux-crash2.sh part A (ccscope.sml `2 6 1000 ewr`, builds alternating one run at a time, 20 runs per build and procs 4/8/16/32; each crash classed A/B/C/barrier/other from its stack); parts A P D
- **Command:** `./linux-now.sh` step CRASH2
- **Refs:** main ddb5b5c08; base d9e59104f; fixab = main + fork tips A 7b0bd5c3f and B 5521113f5; probe 2f672f0d1
- `linux-2026-11-23-0119-linux-crash2-summary.txt` (33,146 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/linux-crash2/20261123-011936/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23b/linux-crash2/20261123-011936/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-26 12:24: `repro/linux-crash2.sh`

- **Script:** repro/linux-crash2.sh part A (ccscope.sml `2 6 1000 ewr`, builds alternating one run at a time, 20 runs per build and procs 4/8/16/32; each crash classed A/B/C/barrier/other from its stack); part A only, builds main a b ab
- **Command:** `./linux-crash2.sh` part A with `C2_BUILDS="main a b ab"`, `MAIN_REF=dc5ddf163` (inventory-prs.md, fork PR 30 row)
- **Refs:** main dc5ddf163; a = + fix-foreach-public-appended 36ce2e291 (PR 272); b = + fix-public-remset-publish ecef7ab9c (PR 273); ab = both
- `linux-2026-11-26-1224-linux-crash2-summary.txt` (35,475 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-crash2-up/20261126-122359/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
