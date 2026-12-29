### Read barrier: an entangled read of an object whose chunk was freed (issue 287)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-29 06:55 UTC, 1031 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| group A, release: main, procs 2 | 5 right of 5 | 15.94 s | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | no (soft): bad>=1 |
| group A, release: p52, procs 2 | 5 right of 5 | 15.54 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 2 | 5 right of 5 | 15.52 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 4 | 0 right of 5; 5 crashed (exit 1 x2, SIGBUS, SIGSEGV in Chunk_7, SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 4 | 5 right of 5 | 15.45 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 4 | 5 right of 5 | 15.98 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| group A, release: main, procs 8 | 0 right of 5; 5 crashed (SIGSEGV in HM_HH_rememberAtLevel.part.0.isra.0 x3, exit 1, SIGSEGV in pinObjectInfo) | - | fails: crashes, Fail: Sequence.length or WRONG (Linux 48 of 50 runs, macOS 7 of 9) | yes |
| group A, release: p52, procs 8 | 5 right of 5 | 16.45 s | right (x86-64: some runs WRONG at procs 8, the fast-path order) | yes |
| group A, release: p52nts, procs 8 | 5 right of 5 | 16.41 s | right (p52 with -cc-opt -fno-tree-sink) | yes |
| control (r in the parent's heap): main, procs 4 | 3 right of 3 | 22.24 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 4 | 3 right of 3 | 21.97 s | right | yes |
| control (r in the parent's heap): main, procs 8 | 3 right of 3 | 22.73 s | right (Linux 20 of 20, macOS 6 of 6) | yes |
| control (r in the parent's heap): p52, procs 8 | 3 right of 3 | 23.31 s | right | yes |
| group A, debug runtime: main, procs 2 | 3 right of 3 | 18.27 s | stops at an assertion (CHUNK_MAGIC or numSuspects; Linux 4 of 4 at procs 2) | no (soft): bad>=1 |
| group A, debug runtime: p52, procs 2 | 3 right of 3 | 18.37 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 13 of 15 rows match; 2 don't (0 on a hard expectation).

- The read happens inside the read barrier's window while the object's owner collects; the failure needs that timing, so a few runs can be right.
- Builds: main = upstream main 41dbc1ad9; p52 = fix-src-acq-window 16033e420 (fork PR 52, on main 41dbc1ad9). ../header-atomics/ runs the same program on the same main.

Builds:
- `p52-1603`: `fix-src-acq-window 16033e420 (fork PR 52, on main 41dbc1ad9)` (fork:16033e4205be0d3e269068fa00f3031da5c55451), tree 83838025b, built by common/build.sh (fresh)
- `up-41db`: `upstream main 41dbc1ad9 (PR 292's merge)` (up:41dbc1ad9dc1bea9e97898f9a84aa973d7a9e202), tree 36c0dfdb7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 148; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (6)</summary>

```
group A, release: main, procs 8 run 1: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 2: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 4 run 3: SIGSEGV, fault address 0xff0fff6909e0, frames: Chunk_7 < Parallel_run < MLton_threadFunc < libc.so.6+0x857bc
group A, release: main, procs 4 run 4: SIGSEGV, fault address 0x1400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 4: SIGSEGV, fault address 0xab8092a3da90, frames: pinObjectInfo < make_entangled < manage_entangled < Chunk_7
group A, release: main, procs 8 run 5: SIGSEGV, fault address 0x400, frames: HM_HH_rememberAtLevel.part.0.isra.0 < make_entangled < manage_entangled < Chunk_7
```
</details>

