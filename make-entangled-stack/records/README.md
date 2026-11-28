# Linux records for `make-entangled-stack/` (from the notes' `records/issue-269-make-entangled-stack`)

**Finding:** make_entangled's recursion overflows the stack. **Numbers:** issue 269; fork PR 38. **Topic name (review suggestion):** `make-entangled-stack/`.

**What the Linux runs show:** main crashes (exit 139) at n >= 100000 (procs 4 n 500000 0/5; procs 16 n 100000 0/5); fix 5/5 everywhere, debug right, dedup output identical.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-27 06:23: `repro/linux-269.sh`

- **Script:** repro/linux-269.sh (parts S release, D debug, P pmb dedup-entangled; t269.sml n 20000-500000, procs 4 and 16)
- **Command:** `./linux-269.sh`; results copied back into repro/out/linux-269/
- **Refs:** main dc5ddf163 vs refs/bundle/up-make-entangled-worklist 430be9162
- `linux-2026-11-27-0623-linux-269-summary.txt` (1,719 bytes)
  - source: `mpl-gc/repro/out/linux-269/20261127-062345/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; cores: 32` (from the file itself)

## 2026-11-27 10:22: `repro/linux-269.sh`

- **Script:** repro/linux-269.sh (as above)
- **Command:** `./linux-269.sh`; results copied back into repro/out/linux-269/
- **Refs:** main dc5ddf163 vs refs/bundle/up-make-entangled-worklist f6aa1b9eb (make_entangled kept out of line)
- `linux-2026-11-27-1022-linux-269-summary.txt` (1,681 bytes)
  - source: `mpl-gc/repro/out/linux-269/20261127-102255/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; cores: 32` (from the file itself)

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
