### EBR memory ordering: ebr.c under stress on hardware, upstream main against fork PR 51

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-14 18:44 UTC, 613 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| mp0, 1+1, main, aarch64 | 3 right of 3 | 3.00 s | may fail: the finding | - |
| mp0, 1+1, fix, aarch64 | 3 right of 3 | 3.00 s | never fails | yes |
| mp0, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.00 s | never fails | yes |
| mp0, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp0, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp1, 1+1, main, aarch64 | 3 right of 3 | 3.09 s | may fail: the finding | - |
| mp1, 1+1, fix, aarch64 | 3 right of 3 | 3.09 s | never fails | yes |
| mp1, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.10 s | never fails | yes |
| mp1, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp1, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3, 1+1, main, aarch64 | 3 right of 3 | 3.09 s | may fail: the finding | no (soft): crashed>=1 |
| mp3, 1+1, fix, aarch64 | 3 right of 3 | 3.09 s | never fails | yes |
| mp3, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.09 s | never fails | yes |
| mp3, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp3, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3-nolag, 1+1, main, aarch64 | 3 right of 3 | 3.09 s | may fail: the finding | no (soft): crashed>=1 |
| mp3-nolag, 1+1, fix, aarch64 | 3 right of 3 | 3.10 s | never fails | yes |
| mp3-nolag, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.10 s | never fails | yes |
| mp3-nolag, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp3-nolag, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb0, 1+1, main, aarch64 | 1 right of 3; 2 crashed (exit 1 x2) | 3.00 s | may fail: the finding | yes |
| sb0, 1+1, fix, aarch64 | 3 right of 3 | 3.00 s | never fails | yes |
| sb0, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.00 s | never fails | yes |
| sb0, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb0, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb1, 1+1, main, aarch64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| sb1, 1+1, fix, aarch64 | 3 right of 3 | 3.09 s | never fails | yes |
| sb1, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.09 s | never fails | yes |
| sb1, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb1, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb3, 1+1, main, aarch64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| sb3, 1+1, fix, aarch64 | 3 right of 3 | 3.09 s | never fails | yes |
| sb3, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.09 s | never fails | yes |
| sb3, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb3, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3, 1+3, main, aarch64 | 1 right of 2; 1 crashed (exit 1) | 3.11 s | may fail: the finding | - |
| mp3, 1+3, fix, aarch64 | 2 right of 2 | 3.11 s | never fails | yes |
| mp3, 1+3, ctl-sc, aarch64 | 2 right of 2 | 3.11 s | never fails | yes |
| sb0, 1+3, main, aarch64 | 2 right of 2 | 3.01 s | may fail: the finding | - |
| sb0, 1+3, fix, aarch64 | 2 right of 2 | 3.00 s | never fails | yes |
| sb0, 1+3, ctl-sc, aarch64 | 2 right of 2 | 3.01 s | never fails | yes |
| sb3, 1+3, main, aarch64 | 0 right of 2; 2 crashed (exit 1 x2) | - | may fail: the finding | - |
| sb3, 1+3, fix, aarch64 | 2 right of 2 | 3.11 s | never fails | yes |
| sb3, 1+3, ctl-sc, aarch64 | 2 right of 2 | 3.10 s | never fails | yes |
| mp0 10s, 1+1, main, aarch64 | 5 right of 5 | 10.00 s | may fail: the finding | - |
| mp0 10s, 1+1, fix, aarch64 | 5 right of 5 | 10.01 s | never fails | yes |
| mp1 10s, 1+1, main, aarch64 | 4 right of 5; 1 crashed (exit 1) | 10.09 s | may fail: the finding | - |
| mp1 10s, 1+1, fix, aarch64 | 5 right of 5 | 10.11 s | never fails | yes |
| sb0 10s, 1+1, main, aarch64 | 1 right of 5; 4 crashed (exit 1 x4) | 10.01 s | may fail: the finding | yes |
| sb0 10s, 1+1, fix, aarch64 | 5 right of 5 | 10.01 s | never fails | yes |

Expectations (manifest.sh, finding): 41 of 43 rows match; 2 don't (0 on a hard expectation).

- Sources: src-main: ad125186b0d759956577a3525c307dd9509d529d; src-fix: 953e54630902f5d80f243b54796aa5d2f0799101 (fork PR 51's head, the same tree as 852739f23). Controls: main's ebr.c with one change each (build.sh). Compiler: cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, -O2.
- base: 1 writer + 1 reader, 3 runs of 3 s per row (the two failing controls: 1 run).
- threads: 2 runs of 3 s per row; left out (more threads than the 4 cores): 2+6 1+14.
- long: 5 runs of 10 s per row (rows "CONFIG 10s": mp0 mp1 sb0, as in base, run longer).
- Runs that detected a use after free, per build and architecture: main, aarch64 16 of 42; fix, aarch64 0 of 42; ctl-sc, aarch64 0 of 27; ctl-twobags, aarch64 7 of 7; ctl-skipcheck, aarch64 7 of 7.
- Per-row detections (poison, changed, waf), reader iterations and frees: detections.tsv (row names with _ for punctuation).

Builds:

Peak memory per run (MB, from /usr/bin/time -v): largest 71; each run's in runs.tsv.

