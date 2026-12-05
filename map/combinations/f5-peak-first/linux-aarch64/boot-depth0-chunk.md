### The boot thread's depth-0 chunk: upstream main against fork PR 5

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 20:29 UTC, 37 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| peak4: top-ref, fix, procs 4 | 30 right of 30 | 0.06 s | right (5050) | - |
| peak4: top-ref peak memory, fix, procs 4 | median 43 MB, largest 82 MB, over 64 MB in 6 of 30 | - | - | - |
| peak4: top-ref, call, procs 4 | 30 right of 30 | 0.07 s | right (5050) | - |
| peak4: top-ref peak memory, call, procs 4 | median 49 MB, largest 89 MB, over 64 MB in 11 of 30 | - | - | - |
| peak4: top-ref, crest, procs 4 | 30 right of 30 | 0.07 s | right (5050) | - |
| peak4: top-ref peak memory, crest, procs 4 | median 51 MB, largest 92 MB, over 64 MB in 11 of 30 | - | - | - |

- TEMPORARY (branch tmp-f5-peak): top-ref 100000 at procs 4, 30 runs per build, interleaved: fix = fork PR 5 alone (f5, on upstream main 5677a3830); call = combo-all 2127d8211 (27 open fork PRs on ad125186b); crest = combo-rest bfaa2be05 (16 PRs outside group 1).

Builds:
- `c-all`: `combo-all (27 open fork PRs, temporary)` (fork:2127d8211554c79bef9f6cc4f68fa5d6e3ef8eaf), tree 14876ebb3, built by common/build.sh (fresh)
- `c-rest`: `combo-rest (16 open fork PRs outside group 1, temporary)` (fork:bfaa2be056a2f42ce37a78131db5ade8f0f756ff), tree 75956e313, built by common/build.sh (fresh)
- `f5`: `fix-boot-depth0-chunk (fork PR 5)` (fork:a0d46dd851aadc753be2c3f4f5156582930eec5c), tree a2b33dbd9, built by common/build.sh (fresh)
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 92; each run's in runs.tsv.

