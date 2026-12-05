# Linux records for `pass-gcstate/` (from the notes' `records/pr-263-266-pass-gcstate`)

**Finding:** pass the GC_state (issue 256 groups 1, 2+3, 4, 4-parallel). **Numbers:** upstream PRs 263-266 (merged 2026-11-25) / fork PRs 14-17; issue 256. **Topic name (review suggestion):** `pass-gcstate/`.

**What the Linux runs show:** each group builds alone and all four merged, no warnings outside block-allocator.c; examples 13/13 release and debug at procs 1 and 4; merge train builds.

The Linux runs used group heads 619f37ee6, cd8ab8393, 2a5bf3da5 and 5dbfaa2f8 / 7c864c118, not every final head.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-22 11:14: `repro/linux-next.sh`

- **Script:** repro/linux-next.sh parts D0 GE PR SS G256
- **Command:** `./linux-now.sh` (first package; runs linux-next.sh), 2026-11-22 11:14 PST
- **Refs:** main a3c3237c8 / ddb5b5c08; refs/bundle/gc-depth0-before-scheduler b7a28bbcc; refs/bundle/fix-groups-empty 08ae32d0e; refs/bundle/cc-mark-sense-main bb6c582d2; refs/bundle/fix-lgc-stale-suspects 1877d883e (fix v1); refs/bundle/es-race-probe b8b371f6b; pass-gcstate groups 619f37ee6, cd8ab8393, 2a5bf3da5, 5dbfaa2f8
- `linux-2026-11-22-1114-linux-next-summary.txt` (6,794 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22-first-package/linux-next/20261122-111437/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-22/linux-next/20261122-111437/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-22 21:10: `repro/linux-catchup-a.sh`

- **Script:** repro/linux-catchup-a.sh parts M S Z (merge train; the #106 PRs each alone; #229's alternatives)
- **Command:** second package (owner's run)
- **Refs:** main ddb5b5c08; merge train of cases/merge-train/merge-order.txt (pass-gcstate groups, hh-retire-dependants 10b1a27dc, fix-lgc-stale-suspects 1375820da, fix-groups-empty a49e30d6e, the #106 branches ...); #229 alternatives hh-free-dependants-payload / -die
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
