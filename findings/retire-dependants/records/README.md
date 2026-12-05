# Linux records for `retire-dependants/` (from the notes' `records/fork-18-retire-dependants`)

**Finding:** always retire the dependants in HM_HH_freeAllDependants. **Numbers:** fork PR 18 (open); issue 229. **Topic name (review suggestion):** `retire-dependants/`.

**What the Linux runs show:** merged in the train onto ddb5b5c08: builds, warnings as main's, examples pass; issue 229's two alternatives build (no failing case exists).

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-22 21:10: `repro/linux-catchup-a.sh`

- **Script:** repro/linux-catchup-a.sh parts M S Z (merge train; the issue 106 PRs each alone; issue 229's alternatives)
- **Command:** second package (owner's run)
- **Refs:** main ddb5b5c08; merge train of cases/merge-train/merge-order.txt (pass-gcstate groups, hh-retire-dependants 10b1a27dc, fix-lgc-stale-suspects 1375820da, fix-groups-empty a49e30d6e, the issue 106 branches ...); issue 229 alternatives hh-free-dependants-payload / -die
- `linux-2026-11-22-2110-linux-catchup-a-summary.txt` (8,832 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22-second-package-partial/linux-catchup-a/20261122-211059/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-22b/linux-catchup-a/20261122-211059/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-23 01:32: `repro/linux-catchup-a.sh`

- **Script:** repro/linux-catchup-a.sh parts M S Z
- **Command:** `./linux-now.sh` step A
- **Refs:** as the 2026-11-22 21:10 run (fork refs instead of refs/catchup-a)
- `linux-2026-11-23-0132-linux-catchup-a-summary.txt` (8,699 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-23-linux-now-0106/linux-catchup-a/20261123-013254/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-23b/linux-catchup-a/20261123-013254/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
