# Linux records for `groups-empty/` (from the notes' `records/fork-21-groups-empty`)

**Finding:** leave big static transfers alone in restrictAllocInBlock. **Numbers:** fork PR 21 (open); issue draft not posted. **Topic name (review suggestion):** `groups-empty/`.

**What the Linux runs show:** main: 'restrictAllocInBlock: groups empty' at shift 24,192+ bits (intinf-const-378); fix compiles and prints the right value.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-22 11:14: `repro/linux-next.sh`

- **Script:** repro/linux-next.sh parts D0 GE PR SS G256
- **Command:** `./linux-now.sh` (first package; runs linux-next.sh), 2026-11-22 11:14 PST
- **Refs:** main a3c3237c8 / ddb5b5c08; refs/bundle/gc-depth0-before-scheduler b7a28bbcc; refs/bundle/fix-groups-empty 08ae32d0e; refs/bundle/cc-mark-sense-main bb6c582d2; refs/bundle/fix-lgc-stale-suspects 1877d883e (fix v1); refs/bundle/es-race-probe b8b371f6b; pass-gcstate groups 619f37ee6, cd8ab8393, 2a5bf3da5, 5dbfaa2f8
- `linux-2026-11-22-1114-linux-next-summary.txt` (6,794 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22-first-package/linux-next/20261122-111437/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-22/linux-next/20261122-111437/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; cores: 32` (from the file itself)

## 2026-11-19 17:03: `repro/linux-checks.sh`

- **Script:** repro/linux-checks.sh (1. IntInf constants, compile only; 2. debug runtime heartbeat)
- **Command:** the exact command line is not recorded (the archive NOTE: 'the transcripts hold no command for a Linux run')
- **Refs:** main 254325b59; fix = fork/fix-large-intinf-results-rt 98f0ff1f9
- `linux-2026-11-19-1703-linux-checks-summary.txt` (864 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-22/linux-checks/20261119-170351/summary.txt`
  - identical copies: `mpl-gc/notes/wsl2-2026-11-19e/linux-checks/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096` (from the file itself)

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
