### The GC statistics of issue 106: fork PRs 24-29, each against upstream main

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-11-28 19:13 UTC, 105 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| PR 24 currentHeapSize: check1, procs 1 | 1 right of 1 | 3.21 s | runs right | yes |
| PR 24 currentHeapSize: check1, procs 1, the figure | current 412.3 MiB after the build; peak memory 604 MB; between the tree's 305.2 MiB and the peak: yes | - | macOS: 412-420 MiB, between 305 and the peak (607-759) | yes |
| PR 24 currentHeapSize: check1, procs 3 | 1 right of 1 | 1.10 s | runs right | yes |
| PR 24 currentHeapSize: check1, procs 3, the figure | current 419.0 MiB after the build; peak memory 646 MB; between the tree's 305.2 MiB and the peak: yes | - | macOS: 412-420 MiB, between 305 and the peak (607-759) | yes |
| PR 25 maxHeapSize: heapsize, procs 1 | 1 right of 1 | 3.29 s | runs right | yes |
| PR 25 maxHeapSize: heapsize, procs 1, the figures | maxHeapSize 774.0 MiB, peak memory 783 MB: at most it and within 20%: yes; the reader's min 412.3 MiB, not below the tree (412.3): yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 25 maxHeapSize: heapsize, procs 3 | 1 right of 1 | 1.84 s | runs right | yes |
| PR 25 maxHeapSize: heapsize, procs 3, the figures | maxHeapSize 657.0 MiB, peak memory 667 MB: at most it and within 20%: yes; the reader's min 419.4 MiB, not below the tree (419.4): yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 26 gc-summary heap lines: heapsize, procs 1 | 1 right of 1 | 3.43 s | runs right | yes |
| PR 26 gc-summary heap lines: heapsize, procs 1, the figures | maxHeapSize 775.5 MiB, peak memory 784 MB: at most it and within 20%: yes; the reader's min 412.5 MiB, not below the tree (412.5): yes; gc-summary's Heap section, peak 813170688 bytes, within 20% of the peak memory: yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| PR 26 gc-summary heap lines: heapsize, procs 3 | 1 right of 1 | 1.10 s | runs right | yes |
| PR 26 gc-summary heap lines: heapsize, procs 3, the figures | maxHeapSize 655.5 MiB, peak memory 668 MB: at most it and within 20%: yes; the reader's min 418.0 MiB, not below the tree (418.0): yes; gc-summary's Heap section, peak 687341568 bytes, within 20% of the peak memory: yes | - | macOS: the peak 1.2-1.8% below the peak memory; the reader's min the tree's size | yes |
| check5, main, procs 1 | 1 right of 1 | 4.23 s | runs right, the tree's two sums agree | yes |
| check5, pr27, procs 1 | 1 right of 1 | 3.85 s | runs right, the tree's two sums agree | yes |
| check5, pr29, procs 1 | 1 right of 1 | 3.91 s | runs right, the tree's two sums agree | yes |
| PR 27 CPU time: check5, procs 1 | 1 local and 1 concurrent CPU-time lines for 1 processors: yes; largest GC share 75.8%, at most 100%: yes | - | one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design) | yes |
| PR 29 bytes in scope: check5, procs 1 | summed over the local collections: main 505.88 GB, PR 29 1.06 GB; smaller: yes | - | macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated) | yes |
| check5, main, procs 3 | 1 right of 1 | 1.55 s | runs right, the tree's two sums agree | yes |
| check5, pr27, procs 3 | 1 right of 1 | 1.68 s | runs right, the tree's two sums agree | yes |
| check5, pr29, procs 3 | 1 right of 1 | 2.09 s | runs right, the tree's two sums agree | yes |
| PR 27 CPU time: check5, procs 3 | 3 local and 3 concurrent CPU-time lines for 3 processors: yes; largest GC share 81.8%, at most 100%: yes | - | one of each per processor; GC share at most 100% (one processor's total time can read 'not recorded', by design) | yes |
| PR 29 bytes in scope: check5, procs 3 | summed over the local collections: main 49.62 GB, PR 29 1.25 GB; smaller: yes | - | macOS: main 615 GB at procs 1 and 54 GB at procs 4, PR 29 about 1.2 GB (about 2.9 GB allocated) | yes |
| PR 28 removed statistics: check4-removed | with PR 28: does not compile; with main: compiles | - | with PR 28: does not compile (bytesPromoted is gone); with main: compiles | yes |
| check4, main, JSON summary | 1 right of 1 | 0.10 s | runs right, 8 of 8 statistics printed | yes |
| check4, pr28, JSON summary | 1 right of 1 | 0.09 s | runs right, 8 of 8 statistics printed | yes |
| PR 28 removed statistics: check4's JSON | fields per thread: main 17, PR 28 4; the JSON parses and has fewer: yes | - | main 17, PR 28 4 | yes |

Expectations (manifest.sh, finding): 26 of 26 rows match.

- n 4000000 leaves, 20 churn rounds (check5 40), compiled with `-default-type int64`; one run per row. Peak memory is lib.sh's (`/usr/bin/time`'s maximum resident size, and on macOS the larger of it and the peak footprint). Each PR runs on its own build: 25 on 24, 26 on 25, 27 on 26, 28 on 27, as on GitHub.
- Not here: PR 29's check of the live-block counter (never negative), which needs MPL's tracing runtime and the trace decoder from the source tree; it is in the owner's notes (repro/linux-catchup-a.sh part S, trace6).

Builds:
- `gcs-24`: `gc-current-heap-size (fork PR 24)` (fork:c7c2fab2d5541b2a8944ce69452333ab4aad5d47), tree 2251693a6, built by common/build.sh (reused)
- `gcs-25`: `gc-max-heap-size (fork PR 25)` (fork:7e63fd3556ecc8f3a0b29d373b1b5b8c5d928a48), tree f0a748a45, built by common/build.sh (reused)
- `gcs-26`: `gc-summary-heap-size (fork PR 26)` (fork:26f5e6b7420f7f9ff8eb94a83c3a88f2596926c0), tree 8eb9cf925, built by common/build.sh (reused)
- `gcs-27`: `gc-cpu-time (fork PR 27)` (fork:1b10d0add357634b9018ec717b243464a57151c0), tree dc7c2fecd, built by common/build.sh (reused)
- `gcs-28`: `gc-retire-dead-stats (fork PR 28)` (fork:b8aac140ff518ecc79f3a57ebeaea3df15dddddc), tree 23ad974aa, built by common/build.sh (reused)
- `gcs-29`: `gc-stat-counter-fixes (fork PR 29)` (fork:7aafbf3b49759465b0048e9d8fc3780b3971ed4c), tree e55d4ae35, built by common/build.sh (reused)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -l): largest 887; each run's in runs.tsv.

