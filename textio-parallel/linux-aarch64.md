### TextIO streams opened and closed by parallel tasks: crashes, lost output and memory on upstream main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2027-01-01 06:29 UTC, 509 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| write, procs 4 | 0 right of 10; 8 crashed (SIGSEGV in streams-par+0x4060c x5, SIGSEGV in core x2, SIGBUS in streams-par+0x4060c); 2 hung | - | crashes, or hangs until the time limit | yes |
| read, procs 4 | 0 right of 10; 10 crashed (SIGSEGV in streams-par+0x4060c x10) | - | crashes, or hangs until the time limit | yes |
| write, debug runtime, procs 4 | 0 right of 3; 3 crashed (SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed. x3) | - | a failed assertion or a crash | yes |
| read, debug runtime, procs 4 | 0 right of 3; 3 crashed (SIGABRT: Assertion chunk->magic == CHUNK_MAGIC failed. x2, SIGABRT: Assertion !hasFwdPtr(objptrToPointer(fop, NULL)) failed.) | - | a failed assertion or a crash | yes |
| write, procs 1 | 10 right of 10 | 0.38 s | right | yes |
| posix, procs 4 | 10 right of 10 | 0.22 s | right | yes |
| lock, procs 4 | 0 right of 10; 8 crashed (SIGSEGV in streams-opt+0x4320c x5, SIGABRT, SIGSEGV in core, SIGBUS in streams-opt+0x4320c); 2 hung | - | crashes: a lock doesn't help | yes |
| outside, procs 4 | 10 right of 10 | 0.22 s | right | yes |
| forced order, procs 4 | 9 right of 10; 1 crashed (SIGSEGV in forced+0x4532c) | 0.06 s | crashes in many runs | yes |
| forced order, control, procs 4 | 10 right of 10 | 0.06 s | right | yes |
| lost output, procs 4 | 9 right of 10; 1 wrong | 0.48 s | exit code 0 with empty files in some runs (it depends on timing) | yes |
| lost output, procs 1 | 10 right of 10 | 0.53 s | right | yes |
| addExnMessager's list, procs 4 | 0 right of 10; 10 wrong | - | writes are lost, with exit code 0 | yes |
| atExit's list, procs 4 | 0 right of 10; 10 wrong | - | writes are lost, with exit code 0 | yes |
| memory, out, procs 1 | 11 MB after 1,000 opens, 523 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: yes | - | grows | yes |
| memory, in, procs 1 | 13 MB after 1,000 opens, 646 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: yes | - | grows | yes |
| memory, posix, procs 1 | 3 MB after 1,000 opens, 4 MB after 60,000 (exit codes 0 and 0); grows by more than 64 MB: no | - | doesn't grow | yes |

Expectations (manifest.sh, finding): 17 of 17 rows match.

- One build, upstream main 45d66a4e0. 10 runs per row (3 on the debug runtime). A run is right when the program exits with 0 and every file is as it should be (check.sh).

Builds:
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 129; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (26)</summary>

```
write, procs 4 run 1: SIGSEGV, fault address (nil), frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
read, procs 4 run 1: SIGSEGV, fault address (nil), frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
write, procs 4 run 2: SIGSEGV, fault address (nil), frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
read, procs 4 run 2: SIGSEGV, fault address 0xff7f00004561, frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x1ce04 < streams-par+0x13924
lock, procs 4 run 2: SIGSEGV, fault address 0xff2700000000, frames: streams-opt+0x4320c < __kernel_rt_sigreturn < streams-opt+0x44244 < streams-opt+0x458fc
write, procs 4 run 3: SIGSEGV, fault address 0xff9c710522e0, frames: core < dumped
read, procs 4 run 3: SIGSEGV, fault address 0x2f14, frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x1ce00 < streams-par+0x13924
read, procs 4 run 4: SIGSEGV, fault address 0x20, frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x49ce4 < streams-par+0x5aa20
lock, procs 4 run 4: SIGSEGV, fault address (nil), frames: core < dumped
write, procs 4 run 5: SIGSEGV, fault address 0xff9800002873, frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x1de24 < streams-par+0x13924
read, procs 4 run 5: SIGSEGV, fault address (nil), frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
write, procs 4 run 6: SIGSEGV, fault address (nil), frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
read, procs 4 run 6: SIGSEGV, fault address 0xff2400003747, frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x44124 < streams-par+0x497cc
lock, procs 4 run 6: SIGSEGV, fault address 0xff45000018c7, frames: streams-opt+0x4320c < __kernel_rt_sigreturn < streams-opt+0x1b89c < streams-opt+0x144e4
write, procs 4 run 7: SIGSEGV, fault address (nil), frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
read, procs 4 run 7: SIGSEGV, fault address 0xff9a4df2b1a0, frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x1ce00 < streams-par+0x13b30
lock, procs 4 run 7: SIGBUS, fault address 0xdb, frames: streams-opt+0x4320c < __kernel_rt_sigreturn < streams-opt+0x538f4 < streams-opt+0x53dc4
write, procs 4 run 8: SIGBUS, fault address 0xfff40000277a, frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
read, procs 4 run 8: SIGSEGV, fault address (nil), frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
lock, procs 4 run 8: SIGSEGV, fault address (nil), frames: streams-opt+0x4320c < __kernel_rt_sigreturn < streams-opt+0x538f4 < streams-opt+0x53dc4
forced order, procs 4 run 8: SIGSEGV, fault address 0xab5a9319bdb0, frames: forced+0x4532c < __kernel_rt_sigreturn < forced+0x4a700 < forced+0x4ab6c
write, procs 4 run 9: SIGSEGV, fault address (nil), frames: core < dumped
read, procs 4 run 9: SIGSEGV, fault address 0x1000020, frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x41700 < streams-par+0x42cfc
lock, procs 4 run 9: SIGSEGV, fault address 0xffa30000387b, frames: streams-opt+0x4320c < __kernel_rt_sigreturn < streams-opt+0x1b89c < streams-opt+0x146f0
read, procs 4 run 10: SIGSEGV, fault address (nil), frames: streams-par+0x4060c < __kernel_rt_sigreturn < streams-par+0x50cf4 < streams-par+0x511c4
lock, procs 4 run 10: SIGSEGV, fault address 0x100, frames: streams-opt+0x4320c < __kernel_rt_sigreturn < streams-opt+0x4c8a4 < streams-opt+0x5d620
```
</details>

