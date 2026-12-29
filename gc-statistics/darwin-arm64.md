### The GC statistics of issue 106: fork PRs 24-29, each against upstream main

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-29 07:50 UTC, 64 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| PR 24 currentHeapSize: check1, procs 1 | 1 right of 1 | 2.14 s | runs right | yes |
| PR 24 currentHeapSize: check1, procs 1, the figure | current 412.2 MiB after the build; peak memory 610 MB; between the tree's 305.2 MiB and the peak: yes | - | macOS: 412-420 MiB, between 305 and the peak (607-759) | yes |
| PR 24 currentHeapSize: check1, procs 3 | 1 right of 1 | 0.63 s | runs right | yes |
| PR 24 currentHeapSize: check1, procs 3, the figure | current 419.2 MiB after the build; peak memory 587 MB; between the tree's 305.2 MiB and the peak: yes | - | macOS: 412-420 MiB, between 305 and the peak (607-759) | yes |
| PR 25 maxHeapSize: heapsize, procs 1 | 1 right of 1 | 2.53 s | runs right | yes |
| PR 25 maxHeapSize: heapsize, procs 1, the figures | maxHeapSize 778.5 MiB, peak memory 788 MB: at most it and within 20%: yes; the reader's min 412.4 MiB, not below the tree (412.4): yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 25 maxHeapSize: heapsize, procs 3 | 1 right of 1 | 0.76 s | runs right | yes |
| PR 25 maxHeapSize: heapsize, procs 3, the figures | maxHeapSize 640.0 MiB, peak memory 654 MB: at most it and within 20%: yes; the reader's min 411.8 MiB, not below the tree (411.7): yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 26 gc-summary heap lines: heapsize, procs 1 | 1 right of 1 | 2.42 s | runs right | yes |
| PR 26 gc-summary heap lines: heapsize, procs 1, the figures | maxHeapSize 773.5 MiB, peak memory 782 MB: at most it and within 20%: yes; the reader's min 412.0 MiB, not below the tree (412.0): yes; gc-summary's Heap section, peak 811073536 bytes, within 20% of the peak memory: yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 26 gc-summary heap lines: heapsize, procs 3 | 1 right of 1 | 0.72 s | runs right | yes |
| PR 26 gc-summary heap lines: heapsize, procs 3, the figures | maxHeapSize 625.5 MiB, peak memory 637 MB: at most it and within 20%: yes; the reader's min 419.7 MiB, not below the tree (419.7): yes; gc-summary's Heap section, peak 655884288 bytes, within 20% of the peak memory: yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| check5, main, procs 1 | 1 right of 1 | 2.89 s | runs right, the tree's two sums agree | yes |
| check5, pr27, procs 1 | 1 right of 1 | 2.97 s | runs right, the tree's two sums agree | yes |
| check5, pr29, procs 1 | 1 right of 1 | 2.97 s | runs right, the tree's two sums agree | yes |
| PR 27 CPU time: check5, procs 1 | 1 local and 1 concurrent CPU-time lines for 1 processors: yes; largest GC share 79.8%, at most 100%: yes | - | one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design) | yes |
| PR 29 bytes in scope: check5, procs 1 | summed over the local collections: main 585.93 GB, PR 29 1.09 GB; smaller: yes | - | macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated) | yes |
| check5, main, procs 3 | 1 right of 1 | 0.85 s | runs right, the tree's two sums agree | yes |
| check5, pr27, procs 3 | 1 right of 1 | 0.74 s | runs right, the tree's two sums agree | yes |
| check5, pr29, procs 3 | 1 right of 1 | 1.04 s | runs right, the tree's two sums agree | yes |
| PR 27 CPU time: check5, procs 3 | 3 local and 3 concurrent CPU-time lines for 3 processors: yes; largest GC share 50.3%, at most 100%: yes | - | one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design) | yes |
| PR 29 bytes in scope: check5, procs 3 | summed over the local collections: main 21.71 GB, PR 29 1.21 GB; smaller: yes | - | macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated) | yes |
| PR 28 removed statistics: check4-removed | with PR 28: does not compile; with main: compiles | - | with PR 28: does not compile (bytesPromoted is gone); with main: compiles | yes |
| check4, main, JSON summary | 1 right of 1 | 0.04 s | runs right, 8 of 8 statistics printed | yes |
| check4, pr28, JSON summary | 1 right of 1 | 0.03 s | runs right, 8 of 8 statistics printed | yes |
| PR 28 removed statistics: check4's JSON | fields per thread: main 17, PR 28 4; the JSON parses and has fewer: yes | - | main 17, PR 28 4 | yes |

Expectations (manifest.sh, finding): 26 of 26 rows match.

- n 4000000 leaves, 20 churn rounds (check5 40), compiled with `-default-type int64`; one run per row. Peak memory is lib.sh's (`/usr/bin/time`'s maximum resident size, and on macOS the larger of it and the peak footprint). Each PR runs on its own build: 25 on 24, 26 on 25, 27 on 26, 28 on 27, as on GitHub.
- Not here: PR 29's check of the live-block counter (never negative), which needs MPL's tracing runtime and the trace decoder from the source tree; it is in the owner's notes (repro/linux-catchup-a.sh part S, trace6).

Builds:
- `gcs-24`: `gc-current-heap-size 6f7290436 (fork PR 24)` (fork:6f729043693dfb1e4f7e5b15b300acf496866ec4), tree a901a7fba, built by common/build.sh (reused)
- `gcs-25`: `gc-max-heap-size daf0b4f03 (fork PR 25)` (fork:daf0b4f033115b6981888bd6eadd6161c8b8800c), tree b3ed6df55, built by common/build.sh (reused)
- `gcs-26`: `gc-summary-heap-size b5935445c (fork PR 26)` (fork:b5935445ca4f8c120e672fe4f1669a8a7b1a9835), tree 75d9979ad, built by common/build.sh (reused)
- `gcs-27`: `gc-cpu-time 35f7db457 (fork PR 27)` (fork:35f7db4577efdf2d961f62f1786a2ec0f3155d80), tree d0fe4ee12, built by common/build.sh (reused)
- `gcs-28`: `gc-retire-dead-stats 3aee0f618 (fork PR 28)` (fork:3aee0f618cdcc3585e4f56aab21928ab6b57bc1d), tree 0a277a63c, built by common/build.sh (reused)
- `gcs-29`: `gc-stat-counter-fixes (fork PR 29)` (fork:7aafbf3b49759465b0048e9d8fc3780b3971ed4c), tree e55d4ae35, built by common/build.sh (reused)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 875; each run's in runs.tsv.

