### Write barrier: issue 270's reproducers on main 8fc581924 and with the depth cap

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:21 UTC, 617 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main: wb217, debug runtime | 0 right of 3; 3 crashed (SIGABRT: Assertion depth <= thread->currentDepth failed. x3) | - | main: the assertion depth <= thread->currentDepth; the cap: end (macOS arm64: 2 of 2 / 3 of 3) | yes |
| main: wb217b nowrite, release (control) | 5 right of 5 | 1.67 s | right | yes |
| main: wb217b write, release | 0 right of 5; 3 crashed (SIGSEGV in Chunk_125 x3); 2 hung | - | main: crashes or hangs; the cap: right (macOS: 3 of 3 fail / 5 of 5 right) | yes |
| main: forkleftgc write, release | 0 right of 5; 5 hung | - | main: the join is lost (hangs) or crashes; the cap: right (macOS: 3 of 3 hung / 9 of 9 right) | yes |
| main: nofork write, release | 0 right of 2; 2 crashed (killed over 3000 MB x2) | - | main: grows without a collection on E (macOS: past 3 GB); the cap: right | yes |
| main: gcbefore write, release | 0 right of 2; 1 crashed (SIGSEGV in HM_storeInChunkListWithPurpose); 1 hung | - | main: crashes (macOS: 2 of 2 SIGSEGV); the cap: right | yes |
| main: join write, release, max-cc-depth 1 | 0 right of 5; 5 hung | - | main: crashes or hangs; the cap: right (macOS: 3 of 3 fail / 5 of 5 right) | yes |
| main: join nowrite, release, max-cc-depth 1 (control) | 2 right of 2 | 0.01 s | right | yes |
| cap: wb217, debug runtime | 3 right of 3 | 0.16 s | main: the assertion depth <= thread->currentDepth; the cap: end (macOS arm64: 2 of 2 / 3 of 3) | yes |
| cap: wb217b nowrite, release (control) | 5 right of 5 | 1.67 s | right | yes |
| cap: wb217b write, release | 5 right of 5 | 1.67 s | main: crashes or hangs; the cap: right (macOS: 3 of 3 fail / 5 of 5 right) | yes |
| cap: forkleftgc write, release | 5 right of 5 | 1.63 s | main: the join is lost (hangs) or crashes; the cap: right (macOS: 3 of 3 hung / 9 of 9 right) | yes |
| cap: nofork write, release | 2 right of 2 | 2.68 s | main: grows without a collection on E (macOS: past 3 GB); the cap: right | yes |
| cap: gcbefore write, release | 2 right of 2 | 1.67 s | main: crashes (macOS: 2 of 2 SIGSEGV); the cap: right | yes |
| cap: join write, release, max-cc-depth 1 | 5 right of 5 | 0.01 s | main: crashes or hangs; the cap: right (macOS: 3 of 3 fail / 5 of 5 right) | yes |
| cap: join nowrite, release, max-cc-depth 1 (control) | 2 right of 2 | 0.01 s | right | yes |
| cap: forkleftgc write, release, procs 2 | 3 right of 3 | 1.63 s | right | yes |
| cap: forkleftgc write, debug runtime | 2 right of 2 | 1.66 s | right (macOS: 2 of 2) | yes |

Expectations (manifest.sh, finding): 18 of 18 rows match.

- procs 4 (forkleftgc also 2). The programs need particular steals; output lines saying the schedule wasn't reached (timeout (...), not stolen, not concurrent): 0.
- limit 30 s and 3000 MB per run; a hang or the memory cap counts as a failure.
- TEMPORARY (branch tmp-combo-pins): the builds mes pin cap w286 p52 w55 r56 are all the combination combo-pins (bbbaabf5f: fork PRs 38 45 46 50 52 55 56, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `cap`: `combo-pins in place of cap (temporary)` (fork:bbbaabf5f175c4d3bdf3c62f7400cd737447965a), tree 026366bd1, built by common/build.sh (fresh)
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 3497; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (4)</summary>

```
main: wb217b write, release run 1: SIGSEGV, fault address 0x8, frames: Chunk_125 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main: wb217b write, release run 2: SIGSEGV, fault address 0x8, frames: Chunk_125 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main: wb217b write, release run 3: SIGSEGV, fault address 0x8, frames: Chunk_125 < Parallel_run < MLton_threadFunc < libc.so.6+0x8580c
main: gcbefore write, release run 1: SIGSEGV, fault address 0x4043ff540000a8, frames: HM_storeInChunkListWithPurpose < tryUnpinOrKeepPinned < HM_foreachPrivate < HM_HHC_collectLocal
```
</details>

