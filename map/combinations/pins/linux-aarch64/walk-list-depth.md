### Walk bug 1: main against fork PR 55 (change (a))

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:19 UTC, 185 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| walkclear, release: main, procs 4 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 2 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, release: main, procs 8 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 8, rd 2 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 1 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, debug runtime: main, procs 4 | 0 right of 2; 1 crashed (SIGSEGV in Chunk_17); 1 wrong | - | wrong (writes lost), no assertion | yes |
| walkgap, debug runtime: main, procs 4, rd 2 | 0 right of 2; 2 crashed (SIGSEGV in Chunk_17 x2) | - | wrong (writes lost), no assertion | yes |
| control (no walk): walkclear, main, procs 4 | 1 right of 1 | 0.21 s | right | yes |
| control (no walk): walkgap, main, procs 4 | 1 right of 1 | 0.21 s | right | yes |
| walkclear, release: w55, procs 4 | 3 right of 3 | 0.21 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 2 | 3 right of 3 | 0.21 s | right (0 lost) | yes |
| walkclear, release: w55, procs 8 | 3 right of 3 | 0.24 s | right (0 lost) | yes |
| walkgap, release: w55, procs 8, rd 2 | 3 right of 3 | 0.23 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 1 | 3 right of 3 | 0.21 s | right (0 lost) | yes |
| walkclear, debug runtime: w55, procs 4 | 2 right of 2 | 4.37 s | right, no assertion | yes |
| walkgap, debug runtime: w55, procs 4, rd 2 | 2 right of 2 | 4.43 s | right, no assertion | yes |
| control (no walk): walkclear, w55, procs 4 | 1 right of 1 | 0.21 s | right | yes |
| control (no walk): walkgap, w55, procs 4 | 1 right of 1 | 0.22 s | right | yes |

Expectations (manifest.sh, finding): 18 of 18 rows match.

- Builds: main = upstream ad125186b; w55 = fix-walk-list-depth c9184d549 (fork PR 55, one commit on ad125186b). A run is right when the program's summary line says lost 0.
- TEMPORARY (branch tmp-combo-pins): the builds mes pin cap w286 p52 w55 r56 are all the combination combo-pins (bbbaabf5f: fork PRs 38 45 46 50 52 55 56, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `w55`: `combo-pins in place of w55 (temporary)` (fork:bbbaabf5f175c4d3bdf3c62f7400cd737447965a), tree 026366bd1, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 32; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (3)</summary>

```
walkgap, debug runtime: main, procs 4, rd 2 run 1: SIGSEGV, fault address 0xab64a86f7a38, frames: Chunk_17 < MLton_trampoline < MLton_threadFunc < libc.so.6+0x8580c
walkclear, debug runtime: main, procs 4 run 2: SIGSEGV, fault address 0xaae9b86c46a0, frames: Chunk_17 < MLton_trampoline < MLton_threadFunc < libc.so.6+0x8580c
walkgap, debug runtime: main, procs 4, rd 2 run 2: SIGSEGV, fault address 0xaabc26307a38, frames: Chunk_17 < MLton_trampoline < MLton_threadFunc < libc.so.6+0x8580c
```
</details>

