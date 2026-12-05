### The GC statistics of issue 106: fork PRs 24-29, each against upstream main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 19:44 UTC, 89 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| PR 24 currentHeapSize: check1, procs 1 | 1 right of 1 | 3.10 s | runs right | yes |
| PR 24 currentHeapSize: check1, procs 1, the figure | current 455.5 MiB after the build; peak memory 700 MB; between the tree's 305.2 MiB and the peak: yes | - | macOS: 412-420 MiB, between 305 and the peak (607-759) | yes |
| PR 24 currentHeapSize: check1, procs 4 | 1 right of 1 | 0.56 s | runs right | yes |
| PR 24 currentHeapSize: check1, procs 4, the figure | current 465.5 MiB after the build; peak memory 877 MB; between the tree's 305.2 MiB and the peak: yes | - | macOS: 412-420 MiB, between 305 and the peak (607-759) | yes |
| PR 25 maxHeapSize: heapsize, procs 1 | 1 right of 1 | 3.77 s | runs right | yes |
| PR 25 maxHeapSize: heapsize, procs 1, the figures | maxHeapSize 698.0 MiB, peak memory 706 MB: at most it and within 20%: yes; the reader's min 456.1 MiB, not below the tree (456.0): yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 25 maxHeapSize: heapsize, procs 4 | 1 right of 1 | 0.82 s | runs right | yes |
| PR 25 maxHeapSize: heapsize, procs 4, the figures | maxHeapSize 891.3 MiB, peak memory 950 MB: at most it and within 20%: yes; the reader's min 466.6 MiB, not below the tree (466.6): yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 26 gc-summary heap lines: heapsize, procs 1 | 1 right of 1 | 3.83 s | runs right | yes |
| PR 26 gc-summary heap lines: heapsize, procs 1, the figures | maxHeapSize 751.5 MiB, peak memory 760 MB: at most it and within 20%: yes; the reader's min 453.8 MiB, not below the tree (453.8): yes; gc-summary's Heap section, peak 788029440 bytes, within 20% of the peak memory: yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 26 gc-summary heap lines: heapsize, procs 4 | 1 right of 1 | 0.97 s | runs right | yes |
| PR 26 gc-summary heap lines: heapsize, procs 4, the figures | maxHeapSize 912.9 MiB, peak memory 928 MB: at most it and within 20%: yes; the reader's min 454.5 MiB, not below the tree (454.5): yes; gc-summary's Heap section, peak 957231104 bytes, within 20% of the peak memory: yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| check5, main, procs 1 | 1 right of 1 | 4.19 s | runs right, the tree's two sums agree | yes |
| check5, pr27, procs 1 | 1 right of 1 | 4.23 s | runs right, the tree's two sums agree | yes |
| check5, pr29, procs 1 | 1 right of 1 | 4.21 s | runs right, the tree's two sums agree | yes |
| PR 27 CPU time: check5, procs 1 | 1 local and 1 concurrent CPU-time lines for 1 processors: yes; largest GC share 75.6%, at most 100%: yes | - | one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design) | yes |
| PR 29 bytes in scope: check5, procs 1 | summed over the local collections: main 339.85 GB, PR 29 0.91 GB; smaller: yes | - | macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated) | yes |
| check5, main, procs 4 | 1 right of 1 | 0.85 s | runs right, the tree's two sums agree | yes |
| check5, pr27, procs 4 | 1 right of 1 | 0.86 s | runs right, the tree's two sums agree | yes |
| check5, pr29, procs 4 | 1 right of 1 | 1.02 s | runs right, the tree's two sums agree | yes |
| PR 27 CPU time: check5, procs 4 | 4 local and 4 concurrent CPU-time lines for 4 processors: yes; largest GC share 86.6%, at most 100%: yes | - | one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design) | yes |
| PR 29 bytes in scope: check5, procs 4 | summed over the local collections: main 1.75 GB, PR 29 1.15 GB; smaller: yes | - | macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated) | yes |
| PR 28 removed statistics: check4-removed | with PR 28: does not compile; with main: compiles | - | with PR 28: does not compile (bytesPromoted is gone); with main: compiles | yes |
| check4, main, JSON summary | 1 right of 1 | 0.05 s | runs right, 8 of 8 statistics printed | yes |
| check4, pr28, JSON summary | 1 right of 1 | 0.04 s | runs right, 8 of 8 statistics printed | yes |
| PR 28 removed statistics: check4's JSON | fields per thread: main 17, PR 28 4; the JSON parses and has fewer: yes | - | main 17, PR 28 4 | yes |

Expectations (manifest.sh, finding): 26 of 26 rows match.

- n 4000000 leaves, 20 churn rounds (check5 40), compiled with `-default-type int64`; one run per row. Peak memory is lib.sh's (`/usr/bin/time`'s maximum resident size, and on macOS the larger of it and the peak footprint). Each PR runs on its own build: 25 on 24, 26 on 25, 27 on 26, 28 on 27, as on GitHub.
- Not here: PR 29's check of the live-block counter (never negative), which needs MPL's tracing runtime and the trace decoder from the source tree; it is in the owner's notes (repro/linux-catchup-a.sh part S, trace6).
- TEMPORARY (branch tmp-combo-rest): the builds f5 cf2-a cf2-b cf2-ab bfix-ab300 d0-a gcs-24 gcs-25 gcs-26 gcs-27 gcs-28 gcs-29 ge st rd rr rr47 ebr are all the combination combo-rest (bfaa2be05: fork PRs 5 10 18 21 23 28 29 30 31 39 40 44 47 48 51 53, on upstream main ad125186b), not the PR alone that this folder's other notes describe.

Builds:
- `gcs-24`: `combo-rest in place of gcs-24 (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `gcs-25`: `combo-rest in place of gcs-25 (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `gcs-26`: `combo-rest in place of gcs-26 (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `gcs-27`: `combo-rest in place of gcs-27 (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `gcs-28`: `combo-rest in place of gcs-28 (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `gcs-29`: `combo-rest in place of gcs-29 (temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1261; each run's in runs.tsv.

