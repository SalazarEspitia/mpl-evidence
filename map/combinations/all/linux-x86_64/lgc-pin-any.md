### The local collector and PIN_ANY objects make_entangled re-pinned (issue 282): upstream main 8fc581924 against fork PR 45

Platform: `linux-x86_64` (Linux 7.0.0-1020-azure x86_64, 4 cores), 2026-12-05 19:48 UTC, 91 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| t269s vvec1: main, procs 8 | 1 right of 5; 4 crashed (SIGABRT x2, exit 1, SIGSEGV in makeInitialElem) | 0.82 s | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vvec1: fix, procs 8 | 5 right of 5 | 0.91 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vtup2: main, procs 8 | 0 right of 5; 5 crashed (SIGABRT, SIGSEGV in saveNoForward, SIGSEGV in makeInitialElem x2, SIGSEGV in copyStackObject) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vtup2: fix, procs 8 | 5 right of 5 | 1.56 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |
| t269s vlist: main, procs 8 | 0 right of 5; 5 crashed (SIGABRT x2, SIGSEGV in Chunk_1 x2, SIGSEGV in tryMarkAndAddToWorkList) | - | wrong or crashed in most runs (macOS procs 8: 4 of 15 right over the three payloads; Linux x86-64 procs 8 and 16: 7 of 30) | yes |
| t269s vlist: fix, procs 8 | 5 right of 5 | 0.83 s | all right (macOS 15 of 15, Linux 30 of 30) | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- `t269s MODE 1500 N 10 0 l` (issue 269's racy list build, its cells holding vectors whose elements live in a deeper heap; N is 500 for vvec1, 2000 otherwise), 5 runs per row, builds alternating, procs 8, default runtime settings. Right: exit 0 and a first line ending ` ok`. main's failures: wrong results, `Fail: Sequence.length`, segfaults or bus errors, or `cannot handle tag N` from the concurrent collector. The race needs several processors: at procs 2 the rule never fired.
- TEMPORARY (branch tmp-combo-all): the builds f5 mes cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd lcw pin cap w286 p52 rr rr47 hdr hdr52 w55 r56 f57 rbf p52rbf ebr are all the combination combo-all (2127d8211: fork PRs 5 10 18 21 23 28 29 30 31 38 39 40 43 44 45 46 47 48 50 51 52 53 54 55 56 57 59, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `m8fc`: `upstream main 8fc581924 (PR 278's merge)` (up:8fc5819248dfadc78eabec06a4f8350ad98ddbf3), tree 420e71a5f, built by common/build.sh (fresh)
- `pin`: `combo-all in place of pin (temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 932; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
t269s vvec1: main, procs 8 run 5: SIGSEGV, fault address (nil), frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vtup2: main, procs 8 run 2: SIGSEGV, fault address 0x30, frames: saveNoForward < tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots
t269s vtup2: main, procs 8 run 3: SIGSEGV, fault address (nil), frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vtup2: main, procs 8 run 4: SIGSEGV, fault address (nil), frames: copyStackObject < relocateObject < markAndAdd < LGC_markAndScan
t269s vtup2: main, procs 8 run 5: SIGSEGV, fault address (nil), frames: makeInitialElem < CC_workList_push < markLoop < CC_collectWithRoots
t269s vlist: main, procs 8 run 3: SIGSEGV, fault address 0x135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
t269s vlist: main, procs 8 run 4: SIGSEGV, fault address 0x135, frames: Chunk_1 < Parallel_run < MLton_threadFunc < libc.so.6+0xabdeb
t269s vlist: main, procs 8 run 5: SIGSEGV, fault address 0x570583bf1920, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
```
</details>

