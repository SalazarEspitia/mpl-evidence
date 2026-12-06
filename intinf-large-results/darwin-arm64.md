### IntInf results larger than a block (upstream PR 247, issue 126): before and after the merge, and main

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-06 04:21 UTC, 70 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| intinf-store, before, procs 1 | 0 right of 3; 3 crashed (SIGBUS in Chunk_5 x3) | - | crashes (macOS: bus error, 0 of 3; Linux: segfault) | yes |
| intinf-par, before, procs 3 | 0 right of 3; 3 crashed (SIGSEGV in forwardHHObjptr x3) | - | crashes (macOS: bus error, 0 of 3; Linux: segfault) | yes |
| intinf-bitops, before, procs 1 | 3 right of 3 | 0.03 s | right (macOS 3 of 3): it checks that the fix keeps the bitwise operations right (fork PR 3's first version broke them) | - |
| top-shift, before, procs 1 | 3 right of 3 | 0.03 s | right here too (macOS 6 of 6): an edge case for the fix, a large result as the first allocation | - |
| top-shift, before, procs 3 | 3 right of 3 | 0.03 s | right here too (macOS 6 of 6): an edge case for the fix, a large result as the first allocation | - |
| intinf-store, after, procs 1 | 3 right of 3 | 0.16 s | right in every run | yes |
| intinf-par, after, procs 3 | 3 right of 3 | 0.10 s | right in every run | yes |
| intinf-bitops, after, procs 1 | 3 right of 3 | 0.03 s | right in every run | yes |
| top-shift, after, procs 1 | 3 right of 3 | 0.03 s | right in every run (Linux: 1 of 1 at procs 1 and 4) | yes |
| top-shift, after, procs 3 | 3 right of 3 | 0.03 s | right in every run (Linux: 1 of 1 at procs 1 and 4) | yes |
| intinf-store, main, procs 1 | 3 right of 3 | 0.16 s | right in every run | yes |
| intinf-par, main, procs 3 | 3 right of 3 | 0.10 s | right in every run | yes |
| intinf-bitops, main, procs 1 | 3 right of 3 | 0.03 s | right in every run | yes |
| top-shift, main, procs 1 | 3 right of 3 | 0.03 s | right in every run (Linux: 1 of 1 at procs 1 and 4) | yes |
| top-shift, main, procs 3 | 3 right of 3 | 0.03 s | right in every run (Linux: 1 of 1 at procs 1 and 4) | yes |
| bigvec-seq, debug runtime, before, procs 1 | 0 right of 1; 1 crashed (SIGABRT: Assertion failed: (bytesRequested + sizeof(struct HM_chunk) <= s->controls->blockSize)) | - | stops on GC_collect's assertion (a request larger than a block) | yes |
| bigvec-seq, debug runtime, after, procs 1 | 0 right of 1; 1 crashed (SIGABRT: Assertion failed: ((size_t)(HM_getChunkLimit(getThreadCurrent(s)->currentChunk) - (pointer) | - | stops on enter()'s assertion (the current chunk larger than a block): the intended catch | yes |
| bigvec-seq, debug runtime, main, procs 1 | 0 right of 1; 1 crashed (SIGABRT: Assertion failed: ((size_t)(HM_getChunkLimit(getThreadCurrent(s)->currentChunk) - (pointer) | - | stops on enter()'s assertion (the current chunk larger than a block): the intended catch | yes |

Expectations (manifest.sh, guard): 15 of 15 rows match.

- intinf: `intinf-store 200` and `intinf-bitops` at procs 1, `intinf-par 10` at procs 3, `top-shift` at procs 1 and 3; 3 runs per row. Right: exit 0 and the program's `ok` line.
- static: `bigvec-seq` on the debug runtime, one run per side. Its vector literal of 3,000 non-constant elements is one statically sized allocation of about 23 KB, larger than a block, which the compiler's limit check doesn't split; PR 247 is about requests whose size is known only at run time, and leaves this case as it was (its "Not fixed"), but its new assertion in enter() catches it on the debug runtime, as GC_collect's did before. On Linux the release runtime ran it right on main and with the PR (records/).

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-6384`: `upstream main 6384f3815 (PR 246's merge; before PR 247)` (up:6384f3815806725f8a2683db253dc8264e9a0661), tree 228ec6b9c, built by common/build.sh (reused)
- `up-9418`: `upstream main 9418c55ce (PR 247's merge)` (up:9418c55cef7de2c49b7564070497b65cfc14cf08), tree 1c5f5d54f, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 36; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (6)</summary>

```
intinf-store, before, procs 1 run 1: SIGBUS, fault address 0xa44454c1662255fb, frames: Chunk_5 < Chunk_5 < MLton_threadFunc < MLton_main
intinf-store, before, procs 1 run 2: SIGBUS, fault address 0xa44454c1662255fb, frames: Chunk_5 < Chunk_5 < MLton_threadFunc < MLton_main
intinf-store, before, procs 1 run 3: SIGBUS, fault address 0xa44454c1662255fb, frames: Chunk_5 < Chunk_5 < MLton_threadFunc < MLton_main
intinf-par, before, procs 3 run 1: SIGSEGV, fault address 0x7f2, frames: forwardHHObjptr < foreachObjptrInObject < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
intinf-par, before, procs 3 run 2: SIGSEGV, fault address 0x0, frames: forwardHHObjptr < foreachObjptrInObject < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
intinf-par, before, procs 3 run 3: SIGSEGV, fault address 0x6230c1168439aa07, frames: forwardHHObjptr < foreachObjptrInObject < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances
```
</details>

