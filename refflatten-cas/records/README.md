# Linux records for `refflatten-cas/` (from the notes' `records/issue-268-refflatten-cas`)

**Finding:** refFlatten ties a CAS's expected and new values to the contents. **Numbers:** issue 268 comment; fork PR 37. **Topic name (review suggestion):** `refflatten-cas/`.

**What the Linux runs show:** main fails SSA2's type check on the issue's program and 10 of 12 variants; fix prints what main prints with refFlatten off, 12 of 12; suite = main's + ref-flatten-cas PASS.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-27 10:53: `repro/linux-f5-268.sh`

- **Script:** repro/linux-f5-268.sh (parts F fork 5 top-ref peaks, S fork 5 stress vs MLton, R issue 268 programs and variants, U MPL's regression suite)
- **Command:** `./linux-f5-268.sh`; results copied back into repro/out/linux-f5-268/
- **Refs:** main dc5ddf163; f5 = + fork/fix-boot-depth0-chunk 28c4bef9b; rf = + fork/fix-refflatten-cas-unify 3d5f7bdd2
- `linux-2026-11-27-1053-linux-f5-268-summary.txt` (4,712 bytes)
  - source: `mpl-gc/repro/out/linux-f5-268/20261127-105357/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)
- `linux-2026-11-27-1053-linux-f5-268-reg-main-results.txt` (4,115 bytes)
  - source: `mpl-gc/repro/out/linux-f5-268/20261127-105357/reg/main/results.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the run's summary.txt two levels up)
- `linux-2026-11-27-1053-linux-f5-268-reg-rf-results.txt` (4,107 bytes)
  - source: `mpl-gc/repro/out/linux-f5-268/20261127-105357/reg/rf/results.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the run's summary.txt two levels up)
- `linux-2026-11-27-1053-linux-f5-268-reg-diff.txt` (66 bytes)
  - source: `mpl-gc/repro/out/linux-f5-268/20261127-105357/reg/diff.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the run's summary.txt one level up)

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
