### Walk bug 1: main against fork PR 55 (change (a))

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-23 01:22 UTC, 154 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| walkclear, release: main, procs 4 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 2 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, release: main, procs 8 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 8, rd 2 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 1 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, debug runtime: main, procs 4 | 0 right of 2; 2 wrong | - | wrong (writes lost), no assertion | yes |
| walkgap, debug runtime: main, procs 4, rd 2 | 0 right of 2; 1 crashed (SIGSEGV in Chunk_17); 1 wrong | - | wrong (writes lost), no assertion | yes |
| control (no walk): walkclear, main, procs 4 | 1 right of 1 | 0.24 s | right | yes |
| control (no walk): walkgap, main, procs 4 | 1 right of 1 | 0.26 s | right | yes |
| walkclear, release: w55, procs 4 | 3 right of 3 | 0.25 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 2 | 3 right of 3 | 0.25 s | right (0 lost) | yes |
| walkclear, release: w55, procs 8 | 3 right of 3 | 0.31 s | right (0 lost) | yes |
| walkgap, release: w55, procs 8, rd 2 | 3 right of 3 | 0.30 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 1 | 3 right of 3 | 0.25 s | right (0 lost) | yes |
| walkclear, debug runtime: w55, procs 4 | 2 right of 2 | 4.76 s | right, no assertion | yes |
| walkgap, debug runtime: w55, procs 4, rd 2 | 2 right of 2 | 4.94 s | right, no assertion | yes |
| control (no walk): walkclear, w55, procs 4 | 1 right of 1 | 0.25 s | right | yes |
| control (no walk): walkgap, w55, procs 4 | 1 right of 1 | 0.25 s | right | yes |

Expectations (manifest.sh, finding): 18 of 18 rows match.

- Builds: main = upstream ad125186b; w55 = fix-walk-list-depth c9184d549 (fork PR 55, one commit on ad125186b). A run is right when the program's summary line says lost 0.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `w55`: `fix-walk-list-depth (fork PR 55, change (a))` (fork:c9184d5496f8889047e6013c5db571a90d6981c3), tree 538933301, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 31; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (1)</summary>

```
walkgap, debug runtime: main, procs 4, rd 2 run 1: SIGSEGV, fault address 0x55a3b5751a60, frames: Chunk_17 < MLton_trampoline < MLton_threadFunc < libc.so.6+0xabf2b
```
</details>

