### Walk bug 1: main against fork PR 55 (change (a))

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 18:46 UTC, 144 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| walkclear, release: main, procs 4 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 2 | 0 right of 3; 1 crashed (SIGSEGV in Chunk_17); 2 wrong | - | wrong (writes lost) | yes |
| walkclear, release: main, procs 8 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 8, rd 2 | 0 right of 3; 1 crashed (SIGSEGV in Chunk_17); 2 wrong | - | wrong (writes lost) | yes |
| walkgap, release: main, procs 4, rd 1 | 0 right of 3; 3 wrong | - | wrong (writes lost) | yes |
| walkclear, debug runtime: main, procs 4 | 0 right of 2; 2 wrong | - | wrong (writes lost), no assertion | yes |
| walkgap, debug runtime: main, procs 4, rd 2 | 0 right of 2; 1 crashed (SIGSEGV in Chunk_17); 1 wrong | - | wrong (writes lost), no assertion | yes |
| control (no walk): walkclear, main, procs 4 | 1 right of 1 | 0.26 s | right | yes |
| control (no walk): walkgap, main, procs 4 | 1 right of 1 | 0.25 s | right | yes |
| walkclear, release: w55, procs 4 | 3 right of 3 | 0.27 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 2 | 3 right of 3 | 0.28 s | right (0 lost) | yes |
| walkclear, release: w55, procs 8 | 3 right of 3 | 0.35 s | right (0 lost) | yes |
| walkgap, release: w55, procs 8, rd 2 | 3 right of 3 | 0.36 s | right (0 lost) | yes |
| walkgap, release: w55, procs 4, rd 1 | 3 right of 3 | 0.27 s | right (0 lost) | yes |
| walkclear, debug runtime: w55, procs 4 | 2 right of 2 | 4.95 s | right, no assertion | yes |
| walkgap, debug runtime: w55, procs 4, rd 2 | 2 right of 2 | 5.24 s | right, no assertion | yes |
| control (no walk): walkclear, w55, procs 4 | 1 right of 1 | 0.28 s | right | yes |
| control (no walk): walkgap, w55, procs 4 | 1 right of 1 | 0.27 s | right | yes |

Expectations (manifest.sh, finding): 18 of 18 rows match.

- Builds: main = upstream ad125186b; w55 = fix-walk-list-depth c9184d549 (fork PR 55, one commit on ad125186b). A run is right when the program's summary line says lost 0.
- TEMPORARY (branch tmp-combo-g1b): the builds mes lcw pin cap w286 p52 hdr hdr52 w55 r56 f57 rbf p52rbf are all the combination combo-g1b (0867004d2: fork PRs 38 43 45 46 50 52 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)
- `w55`: `combo-g1b in place of w55 (temporary)` (fork:0867004d277e1aa04ae867d1774199b5cff1cebc), tree a04abcc30, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 32; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (3)</summary>

```
walkgap, release: main, procs 8, rd 2 run 2: SIGSEGV, fault address 0x63e4e5db7980, frames: Chunk_17 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
walkgap, release: main, procs 4, rd 2 run 3: SIGSEGV, fault address 0x5f69fcf16980, frames: Chunk_17 < MLton_threadFunc < MLton_main < libc.so.6+0x2a8c1
walkgap, debug runtime: main, procs 4, rd 2 run 1: SIGSEGV, fault address 0x61fb66801a60, frames: Chunk_17 < MLton_trampoline < MLton_threadFunc < libc.so.6+0xabdeb
```
</details>

