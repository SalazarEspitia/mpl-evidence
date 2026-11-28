# Linux records for `intinf-pinned-header/` (from the notes' `records/pr-259-intinf-pinned-header`)

**Finding:** toBignum's assertion compares type index and valid bit. **Numbers:** upstream PR 259 (merged 2026-11-22) / fork PR 13; issue 257. **Topic name (review suggestion):** `intinf-pinned-header/`.

**What the Linux runs show:** debug runtime: main fails toBignum's assertion (pin procs 1, markpr 3/3 at procs 4); fix prints 1267650600228229401496703205378 and 0 everywhere.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-21 04:21: `repro/linux-review.sh`

- **Script:** repro/linux-review.sh (#247 release + debug cases, examples, bigvec-seq, top-shift; #257 pin and markpr)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 695aa7360; #247 = fork/fix-large-intinf-results-rt e121f6954; #257 = refs/bundle/fix-intinf-pinned-header 6ad236eaf
- `linux-2026-11-21-0421-linux-review-summary.txt` (3,010 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-review/20261121-041756/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096` (from the file itself)


Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
