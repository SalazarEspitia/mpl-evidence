# Linux records for `write-barrier-depth/` (from the notes' `records/issue-270-write-barrier-depth`)

**Finding:** the write barrier's unpin depth. **Numbers:** issue 270 and its Linux gdb follow-up. **Topic name (review suggestion):** `write-barrier-depth/`.

**What the Linux runs show:** wb217b with the write, release, procs 4: 8 of 8 hung (scheduler idle loop); without the write 3/3 right; debug: the assertion via make_entangled (decheck.c:449).

Copies of the small text results of real Linux runs (WSL2 x86-64, 16 cores / 32 threads, 4 KiB pages) only; binaries, per-run outputs and core files stay in the sources. Each copy is byte-identical to its source (checked with a byte comparison when copied, 2026-11-27). Times are the Linux machine's local time (PST), as the files give them. Files named `history-*` back a superseded version of the change. Machine line: where the file itself has no `uname` line, it comes from the file named.

## 2026-11-26 17:27: `repro/linux-wb270.sh`

- **Script:** repro/linux-wb270.sh (parts R wb217b write, C nowrite control, D wb217 debug; procs 4, under gdb)
- **Command:** `./linux-wb270.sh` (archive NOTE)
- **Refs:** main dc5ddf163
- `linux-2026-11-26-1727-linux-wb270-summary.txt` (3,143 bytes)
  - source: `mpl-gc-linux-archive/transfer-out-2026-11-26-wb270/20261126-172745/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; cores: 32` (from the file itself)


## 2026-11-27 18:39: `repro/linux-wb270b.sh` (added when the folder was made, 2026-11-28)

- **Script:** repro/linux-wb270b.sh (parts L forkleftgc/forkrightgc, C forkpure/healpure, G gcbefore, N nofork, P the probe's debug runtime; procs 4, under gdb, 60 s limit)
- **Command:** `./linux-wb270b.sh` (owner's run); results copied back into repro/out/linux-wb270b/
- **Refs:** main dc5ddf163; probe refs/bundle/wb270-probe 12c12cca9 (measurement only, not pushed)
- `linux-2026-11-27-1839-linux-wb270b-summary.txt` (16,261 bytes)
  - source: `mpl-gc/repro/out/linux-wb270b/20261127-183904/summary.txt`
  - machine: `uname: Linux 6.18.33.2-microsoft-standard-WSL2 x86_64; cores: 32` (from the file itself)

Paths: the Linux machine's home directory is written `~` in these files (it was spelled out in the originals, which
are otherwise unchanged and kept in the owner's local archive).
