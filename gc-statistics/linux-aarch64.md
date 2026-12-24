### The GC statistics of issue 106: fork PRs 24-29, each against upstream main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-24 02:59 UTC, 94 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| PR 24 currentHeapSize: check1, procs 1 | 1 right of 1 | 3.16 s | runs right | yes |
| PR 24 currentHeapSize: check1, procs 1, the figure | current 455.7 MiB after the build; peak memory 688 MB; between the tree's 305.2 MiB and the peak: yes | - | macOS: 412-420 MiB, between 305 and the peak (607-759) | yes |
| PR 24 currentHeapSize: check1, procs 4 | 1 right of 1 | 0.57 s | runs right | yes |
| PR 24 currentHeapSize: check1, procs 4, the figure | current 466.0 MiB after the build; peak memory 887 MB; between the tree's 305.2 MiB and the peak: yes | - | macOS: 412-420 MiB, between 305 and the peak (607-759) | yes |
| PR 25 maxHeapSize: heapsize, procs 1 | 1 right of 1 | 3.79 s | runs right | yes |
| PR 25 maxHeapSize: heapsize, procs 1, the figures | maxHeapSize 699.3 MiB, peak memory 708 MB: at most it and within 20%: yes; the reader's min 455.8 MiB, not below the tree (455.8): yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 25 maxHeapSize: heapsize, procs 4 | 1 right of 1 | 0.87 s | runs right | yes |
| PR 25 maxHeapSize: heapsize, procs 4, the figures | maxHeapSize 884.8 MiB, peak memory 955 MB: at most it and within 20%: yes; the reader's min 458.7 MiB, not below the tree (458.7): yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 26 gc-summary heap lines: heapsize, procs 1 | 1 right of 1 | 3.86 s | runs right | yes |
| PR 26 gc-summary heap lines: heapsize, procs 1, the figures | maxHeapSize 746.9 MiB, peak memory 756 MB: at most it and within 20%: yes; the reader's min 455.4 MiB, not below the tree (455.4): yes; gc-summary's Heap section, peak 783224832 bytes, within 20% of the peak memory: yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 26 gc-summary heap lines: heapsize, procs 4 | 1 right of 1 | 0.82 s | runs right | yes |
| PR 26 gc-summary heap lines: heapsize, procs 4, the figures | maxHeapSize 848.0 MiB, peak memory 910 MB: at most it and within 20%: yes; the reader's min 465.7 MiB, not below the tree (465.7): yes; gc-summary's Heap section, peak 889192448 bytes, within 20% of the peak memory: yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| check5, main, procs 1 | 1 right of 1 | 4.30 s | runs right, the tree's two sums agree | yes |
| check5, pr27, procs 1 | 1 right of 1 | 4.36 s | runs right, the tree's two sums agree | yes |
| check5, pr29, procs 1 | 1 right of 1 | 4.29 s | runs right, the tree's two sums agree | yes |
| PR 27 CPU time: check5, procs 1 | 1 local and 1 concurrent CPU-time lines for 1 processors: yes; largest GC share 75.1%, at most 100%: yes | - | one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design) | yes |
| PR 29 bytes in scope: check5, procs 1 | summed over the local collections: main 324.23 GB, PR 29 0.92 GB; smaller: yes | - | macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated) | yes |
| check5, main, procs 4 | 1 right of 1 | 0.87 s | runs right, the tree's two sums agree | yes |
| check5, pr27, procs 4 | 1 right of 1 | 0.89 s | runs right, the tree's two sums agree | yes |
| check5, pr29, procs 4 | 1 right of 1 | 0.86 s | runs right, the tree's two sums agree | yes |
| PR 27 CPU time: check5, procs 4 | 4 local and 4 concurrent CPU-time lines for 4 processors: yes; largest GC share 74.2%, at most 100%: yes | - | one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design) | yes |
| PR 29 bytes in scope: check5, procs 4 | summed over the local collections: main 2.03 GB, PR 29 1.17 GB; smaller: yes | - | macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated) | yes |
| PR 28 removed statistics: check4-removed | with PR 28: does not compile; with main: compiles | - | with PR 28: does not compile (bytesPromoted is gone); with main: compiles | yes |
| check4, main, JSON summary | 1 right of 1 | 0.05 s | runs right, 8 of 8 statistics printed | yes |
| check4, pr28, JSON summary | 1 right of 1 | 0.05 s | runs right, 8 of 8 statistics printed | yes |
| PR 28 removed statistics: check4's JSON | fields per thread: main 17, PR 28 4; the JSON parses and has fewer: yes | - | main 17, PR 28 4 | yes |

Expectations (manifest.sh, finding): 26 of 26 rows match.

- n 4000000 leaves, 20 churn rounds (check5 40), compiled with `-default-type int64`; one run per row. Peak memory is lib.sh's (`/usr/bin/time`'s maximum resident size, and on macOS the larger of it and the peak footprint). Each PR runs on its own build: 25 on 24, 26 on 25, 27 on 26, 28 on 27, as on GitHub.
- Not here: PR 29's check of the live-block counter (never negative), which needs MPL's tracing runtime and the trace decoder from the source tree; it is in the owner's notes (repro/linux-catchup-a.sh part S, trace6).

Builds:
- `gcs-24`: `gc-current-heap-size 6f7290436 (fork PR 24)` (fork:6f729043693dfb1e4f7e5b15b300acf496866ec4), tree a901a7fba, built by common/build.sh (fresh)
- `gcs-25`: `gc-max-heap-size daf0b4f03 (fork PR 25)` (fork:daf0b4f033115b6981888bd6eadd6161c8b8800c), tree b3ed6df55, built by common/build.sh (fresh)
- `gcs-26`: `gc-summary-heap-size b5935445c (fork PR 26)` (fork:b5935445ca4f8c120e672fe4f1669a8a7b1a9835), tree 75d9979ad, built by common/build.sh (fresh)
- `gcs-27`: `gc-cpu-time 35f7db457 (fork PR 27)` (fork:35f7db4577efdf2d961f62f1786a2ec0f3155d80), tree d0fe4ee12, built by common/build.sh (fresh)
- `gcs-28`: `gc-retire-dead-stats 3aee0f618 (fork PR 28)` (fork:3aee0f618cdcc3585e4f56aab21928ab6b57bc1d), tree 0a277a63c, built by common/build.sh (fresh)
- `gcs-29`: `gc-stat-counter-fixes (fork PR 29)` (fork:7aafbf3b49759465b0048e9d8fc3780b3971ed4c), tree e55d4ae35, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 1256; each run's in runs.tsv.

