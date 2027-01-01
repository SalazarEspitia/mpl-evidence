### TextIO streams opened and closed by parallel tasks: crashes, lost output and memory on upstream main

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2027-01-01 06:27 UTC, 460 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| write, procs 4 | 0 right of 10; 10 crashed (SIGSEGV in streams-par+0x439e0 x6, SIGSEGV in core x4) | - | crashes, or hangs until the time limit | yes |
| read, procs 4 | 0 right of 10; 7 crashed (SIGSEGV in streams-par+0x439e0 x5, SIGSEGV in core, SIGABRT); 3 hung | - | crashes, or hangs until the time limit | yes |
| write, debug runtime, procs 4 | 0 right of 3; 3 crashed (SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed. x3) | - | a failed assertion or a crash | yes |
| read, debug runtime, procs 4 | 0 right of 3; 3 crashed (SIGABRT: Assertion isObjptrInToSpace(fop, args) failed., SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed., SIGSEGV in streams-par.dbg+0x43560) | - | a failed assertion or a crash | yes |
| write, procs 1 | 10 right of 10 | 0.46 s | right | yes |
| posix, procs 4 | 10 right of 10 | 0.36 s | right | yes |
| lock, procs 4 | 0 right of 10; 10 crashed (SIGSEGV in core, SIGSEGV in streams-opt+0x4685b x9) | - | crashes: a lock doesn't help | yes |
| outside, procs 4 | 10 right of 10 | 0.38 s | right | yes |
| forced order, procs 4 | 3 right of 10; 7 crashed (SIGSEGV in forced+0x48fb3 x7) | 0.10 s | crashes in many runs | yes |
| forced order, control, procs 4 | 10 right of 10 | 0.10 s | right | yes |
| lost output, procs 4 | 10 right of 10 | 0.83 s | exit code 0 with empty files in some runs (it depends on timing) | no (soft): bad>=1 |
| lost output, procs 1 | 10 right of 10 | 0.84 s | right | yes |
| addExnMessager's list, procs 4 | 0 right of 10; 10 wrong | - | writes are lost, with exit code 0 | yes |
| atExit's list, procs 4 | 0 right of 10; 10 wrong | - | writes are lost, with exit code 0 | yes |
| memory, out, procs 1 | 11 MB after 1,000 opens, 523 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: yes | - | grows | yes |
| memory, in, procs 1 | 13 MB after 1,000 opens, 648 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: yes | - | grows | yes |
| memory, posix, procs 1 | 3 MB after 1,000 opens, 4 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: no | - | doesn't grow | yes |

Expectations (manifest.sh, finding): 16 of 17 rows match; 1 don't (0 on a hard expectation).

- One build, upstream main 45d66a4e0. 10 runs per row (3 on the debug runtime). A run is right when the program exits with 0 and every file is as it should be (check.sh).

Builds:
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 144; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (34)</summary>

```
write, procs 4 run 1: SIGSEGV, fault address 0x7fe600000fbf, frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x1f70e < streams-par+0x14447
read, procs 4 run 1: SIGSEGV, fault address (nil), frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x559c3 < streams-par+0x55e56
lock, procs 4 run 1: SIGSEGV, fault address 0x7f970000370e, frames: core < dumped
forced order, procs 4 run 1: SIGSEGV, fault address 0x5638e4988a20, frames: forced+0x48fb3 < libc.so.6+0x47dd0 < forced+0x4eac0 < forced+0x4eeb1
write, procs 4 run 2: SIGSEGV, fault address (nil), frames: core < dumped
lock, procs 4 run 2: SIGSEGV, fault address 0x7fc499c8c000, frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x47b8c < streams-opt+0x491eb
forced order, procs 4 run 2: SIGSEGV, fault address 0x5561740a9a20, frames: forced+0x48fb3 < libc.so.6+0x47dd0 < forced+0x4eac0 < forced+0x4eeb1
write, procs 4 run 3: SIGSEGV, fault address 0x7fab00004a45, frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x1f70e < streams-par+0x14447
read, procs 4 run 3: SIGSEGV, fault address (nil), frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x559c3 < streams-par+0x55e56
lock, procs 4 run 3: SIGSEGV, fault address 0x800, frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x58843 < streams-opt+0x58cd6
forced order, procs 4 run 3: SIGSEGV, fault address 0x557dd839ca20, frames: forced+0x48fb3 < libc.so.6+0x47dd0 < forced+0x4eac0 < forced+0x4eeb1
write, procs 4 run 4: SIGSEGV, fault address 0x7f2b000011fa, frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x1f70e < streams-par+0x14447
read, procs 4 run 4: SIGSEGV, fault address 0xe7, frames: core < dumped
lock, procs 4 run 4: SIGSEGV, fault address 0x7fdd00000d80, frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x1d3ad < streams-opt+0x155ed
write, procs 4 run 5: SIGSEGV, fault address (nil), frames: core < dumped
read, procs 4 run 5: SIGSEGV, fault address (nil), frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x559c3 < streams-par+0x55e56
lock, procs 4 run 5: SIGSEGV, fault address 0x7fba00000d27, frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x1d3ad < streams-opt+0x15407
write, procs 4 run 6: SIGSEGV, fault address (nil), frames: core < dumped
lock, procs 4 run 6: SIGSEGV, fault address (nil), frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x49647 < streams-opt+0x5d0ad
write, procs 4 run 7: SIGSEGV, fault address 0x7fba78bdd000, frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x44d0c < streams-par+0x4636b
lock, procs 4 run 7: SIGSEGV, fault address 0x7f670000205e, frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x1d3ad < streams-opt+0x15407
forced order, procs 4 run 7: SIGSEGV, fault address 0x55df56b2ea20, frames: forced+0x48fb3 < libc.so.6+0x47dd0 < forced+0x4eac0 < forced+0x4eeb1
write, procs 4 run 8: SIGSEGV, fault address 0x7f86000009f3, frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x1f70e < streams-par+0x1462d
lock, procs 4 run 8: SIGSEGV, fault address 0x3ad8, frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x1d3ad < streams-opt+0x15407
forced order, procs 4 run 8: SIGSEGV, fault address 0x557e600a9a20, frames: forced+0x48fb3 < libc.so.6+0x47dd0 < forced+0x4eac0 < forced+0x4eeb1
write, procs 4 run 9: SIGSEGV, fault address 0x7f280000015a, frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x1f70e < streams-par+0x14447
read, procs 4 run 9: SIGSEGV, fault address (nil), frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x559c3 < streams-par+0x55e56
lock, procs 4 run 9: SIGSEGV, fault address 0x7f94c6fdd000, frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x47b8c < streams-opt+0x491eb
forced order, procs 4 run 9: SIGSEGV, fault address 0x55acdb215a20, frames: forced+0x48fb3 < libc.so.6+0x47dd0 < forced+0x4eac0 < forced+0x4eeb1
write, procs 4 run 10: SIGSEGV, fault address 0x7f0d00001d5e, frames: core < dumped
read, procs 4 run 10: SIGSEGV, fault address (nil), frames: streams-par+0x439e0 < libc.so.6+0x47dd0 < streams-par+0x559c3 < streams-par+0x55e56
lock, procs 4 run 10: SIGSEGV, fault address 0x1b52, frames: streams-opt+0x4685b < libc.so.6+0x47dd0 < streams-opt+0x1d3ad < streams-opt+0x15407
forced order, procs 4 run 10: SIGSEGV, fault address 0x5571c64a8a20, frames: forced+0x48fb3 < libc.so.6+0x47dd0 < forced+0x4eac0 < forced+0x4eeb1
read, debug runtime, procs 4 run 3: SIGSEGV, fault address (nil), frames: streams-par.dbg+0x43560 < libc.so.6+0x47dd0 < streams-par.dbg+0x1e0e9 < streams-par.dbg+0x141ad
```
</details>

