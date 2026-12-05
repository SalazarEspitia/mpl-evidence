### Debug write barrier: NULL passed to traverseAndCheck (issue 286)

Platform: `linux-x86_64` (Linux 7.0.0-1018-aws x86_64, 4 cores), 2026-12-05 19:13 UTC, 140 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main: link, -debug true -detect-entanglement false | fails (rc 1): undefined reference to `traverseAndCheck' | - | main: fails (traverseAndCheck undefined); the fix: links | yes |
| fix: link, -debug true -detect-entanglement false | links | - | main: fails (traverseAndCheck undefined); the fix: links | yes |
| main: wnull2, debug runtime | 0 right of 3; 3 crashed (SIGSEGV x2, SIGSEGV in traverseAndCheck) | - | main: SIGSEGV (macOS 3 of 3); the fix: right (macOS 3 of 3) | yes |
| main: wnull2, release | 3 right of 3 | 0.01 s | right (control; the call is debug-only) | yes |
| fix: wnull2, debug runtime | 3 right of 3 | 0.08 s | main: SIGSEGV (macOS 3 of 3); the fix: right (macOS 3 of 3) | yes |
| fix: wnull2, release | 3 right of 3 | 0.01 s | right (control; the call is debug-only) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- wnull2 20000 10, procs 4; right = bad 0, and with the debug runtime at least one entanglement (the barrier's last branch was reached).
- TEMPORARY (branch tmp-combo-pins): the builds mes pin cap w286 p52 w55 r56 are all the combination combo-pins (bbbaabf5f: fork PRs 38 45 46 50 52 55 56, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `w286`: `combo-pins in place of w286 (temporary)` (fork:bbbaabf5f175c4d3bdf3c62f7400cd737447965a), tree 026366bd1, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 9; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (3)</summary>

```
main: wnull2, debug runtime run 1: SIGSEGV, fault address (nil), frames: none
main: wnull2, debug runtime run 2: SIGSEGV, fault address (nil), frames: none
main: wnull2, debug runtime run 3: SIGSEGV, fault address (nil), frames: traverseAndCheck < Assignable_writeBarrier < Chunk_3 < MLton_trampoline
```
</details>

