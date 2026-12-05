### Debug write barrier: NULL passed to traverseAndCheck (issue 286)

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 18:46 UTC, 127 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| main: link, -debug true -detect-entanglement false | fails (rc 1): undefined reference to `traverseAndCheck' | - | main: fails (traverseAndCheck undefined); the fix: links | yes |
| fix: link, -debug true -detect-entanglement false | links | - | main: fails (traverseAndCheck undefined); the fix: links | yes |
| main: wnull2, debug runtime | 0 right of 3; 3 crashed (SIGSEGV x2, SIGSEGV in traverseAndCheck) | - | main: SIGSEGV (macOS 3 of 3); the fix: right (macOS 3 of 3) | yes |
| main: wnull2, release | 3 right of 3 | 0.01 s | right (control; the call is debug-only) | yes |
| fix: wnull2, debug runtime | 3 right of 3 | 0.11 s | main: SIGSEGV (macOS 3 of 3); the fix: right (macOS 3 of 3) | yes |
| fix: wnull2, release | 3 right of 3 | 0.01 s | right (control; the call is debug-only) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- wnull2 20000 10, procs 4; right = bad 0, and with the debug runtime at least one entanglement (the barrier's last branch was reached).
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `w286`: `combo-all in place of w286 (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 8; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (2)</summary>

```
main: wnull2, debug runtime run 1: SIGSEGV, fault address (nil), frames: none
main: wnull2, debug runtime run 2: SIGSEGV, fault address (nil), frames: traverseAndCheck < Assignable_writeBarrier < Chunk_3 < MLton_trampoline
```
</details>

