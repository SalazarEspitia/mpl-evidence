# Linux records for `stale-suspects/` (the part `wcspace`)

**Finding:** stale suspect entries; the part `wcspace` runs a second program on upstream main, the base and weak cells. **Numbers:** issues MPLLang/mpl#260, MPLLang/mpl#261 / fork PR SalazarEspitia/mpl#36 (weak cells).

**What the Linux runs show:** wcspace (cell `deep`, procs 4-16) right in 13 of 30 runs of main dc5ddf163 (part A) and 9 of 30 (part C), mostly crashes at 0x18 in `HM_foreachPublic`; the base 5336a5cc4 17 of 30 (crashes in the local collector, mostly at procs 8 and 16; never in `HM_foreachPublic`); weak cells c08f29257 29 of 30 and 28 of 30 (the crashes left are in `localFreeBlocks`, which main shows too). All right at procs 1.

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only: each run's `summary.txt` and `runs.tsv`; binaries and per-run outputs stay in the sources. Copied 2026-11-28 and checked against their sources with a byte comparison after the path change below. Times are the Linux machine's local time (PST), as the files give them.

## 2026-11-27 22:07: `repro/linux-entangle-wrong.sh`, parts A, B and K

- **Script:** repro/linux-entangle-wrong.sh (2026-11-27). Part A: wcspace on main and weak cells, cells steady (`small 200 40 4000 1 20000`) and deep (`small 20 200 2000 4 20000`, `max-cc-depth 6`), 10 runs at procs 4, 8 and 16, 5 at procs 1, builds alternating; also wcspace-p2 on main. Parts B (t269s, issue 269's wide payloads) and K (block size 16K) are in the same files and are not this folder's.
- **Command:** `./linux-entangle-wrong.sh` (the default parts, A B K)
- **Refs:** main dc5ddf163; weak c08f29257 (the fork's `refs/history/cc-suspects-weakcells-pre-5677a38`); fix 9d284b36d (part B only)
- `linux-2026-11-27-2207-linux-entangle-wrong-summary.txt` (67,114 bytes)
  - source: `mpl-gc/repro/out/linux-entangle-wrong/20261127-220752/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; processors: 32` (from the file itself)
- `linux-2026-11-27-2207-linux-entangle-wrong-runs.tsv` (43,337 bytes): one line per run
  - source: `mpl-gc/repro/out/linux-entangle-wrong/20261127-220752/runs.tsv`

## 2026-11-28 00:04: `repro/linux-entangle-wrong.sh`, part C

- **Script:** repro/linux-entangle-wrong.sh part C: wcspace on main, base and weak cells, cells steady and deep, 10 runs at procs 4, 8 and 16, the three builds alternating
- **Command:** `PARTS=C ./linux-entangle-wrong.sh`
- **Refs:** main dc5ddf163; base 5336a5cc4 (the fork's `refs/history/cc261-base-pre-5677a38`); weak c08f29257
- `linux-2026-11-28-0004-linux-entangle-wrong-summary.txt` (21,082 bytes)
  - source: `mpl-gc/repro/out/linux-entangle-wrong/20261128-000425/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; page size: 4096; processors: 32` (from the file itself)
- `linux-2026-11-28-0004-linux-entangle-wrong-runs.tsv` (12,803 bytes): one line per run
  - source: `mpl-gc/repro/out/linux-entangle-wrong/20261128-000425/runs.tsv`

Part D of the same script (main against each of base's fixes alone) is in `crash-family-2/records/`.

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
