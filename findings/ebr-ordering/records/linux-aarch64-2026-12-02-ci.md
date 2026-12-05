### EBR memory ordering: ebr.c under stress on hardware, upstream main against fork PR 51

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-02 02:29 UTC, 621 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| mp0, 1+1, main, aarch64 | 3 right of 3 | 3.00 s | may fail: the finding | - |
| mp0, 1+1, fix, aarch64 | 3 right of 3 | 3.00 s | never fails | yes |
| mp0, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.00 s | never fails | yes |
| mp0, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | - |
| mp0, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp1, 1+1, main, aarch64 | 3 right of 3 | 3.12 s | may fail: the finding | no (soft): crashed>=1 |
| mp1, 1+1, fix, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| mp1, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| mp1, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | - |
| mp1, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3, 1+1, main, aarch64 | 2 right of 3; 1 crashed (exit 1) | 3.12 s | may fail: the finding | yes |
| mp3, 1+1, fix, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| mp3, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| mp3, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | - |
| mp3, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3-nolag, 1+1, main, aarch64 | 1 right of 3; 2 crashed (exit 1 x2) | 3.12 s | may fail: the finding | yes |
| mp3-nolag, 1+1, fix, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| mp3-nolag, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.13 s | never fails | yes |
| mp3-nolag, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | - |
| mp3-nolag, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb0, 1+1, main, aarch64 | 1 right of 3; 2 crashed (exit 1 x2) | 3.00 s | may fail: the finding | - |
| sb0, 1+1, fix, aarch64 | 3 right of 3 | 3.00 s | never fails | yes |
| sb0, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.00 s | never fails | yes |
| sb0, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | - |
| sb0, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb1, 1+1, main, aarch64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| sb1, 1+1, fix, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| sb1, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| sb1, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | - |
| sb1, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb3, 1+1, main, aarch64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| sb3, 1+1, fix, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| sb3, 1+1, ctl-sc, aarch64 | 3 right of 3 | 3.12 s | never fails | yes |
| sb3, 1+1, ctl-twobags, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | - |
| sb3, 1+1, ctl-skipcheck, aarch64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3, 1+3, main, aarch64 | 2 right of 2 | 3.12 s | may fail: the finding | - |
| mp3, 1+3, fix, aarch64 | 2 right of 2 | 3.12 s | never fails | yes |
| mp3, 1+3, ctl-sc, aarch64 | 2 right of 2 | 3.12 s | never fails | yes |
| sb0, 1+3, main, aarch64 | 2 right of 2 | 3.01 s | may fail: the finding | - |
| sb0, 1+3, fix, aarch64 | 2 right of 2 | 3.01 s | never fails | yes |
| sb0, 1+3, ctl-sc, aarch64 | 2 right of 2 | 3.01 s | never fails | yes |
| sb3, 1+3, main, aarch64 | 0 right of 2; 2 crashed (exit 1 x2) | - | may fail: the finding | - |
| sb3, 1+3, fix, aarch64 | 2 right of 2 | 3.12 s | never fails | yes |
| sb3, 1+3, ctl-sc, aarch64 | 2 right of 2 | 3.12 s | never fails | yes |
| mp0, 1+1, main, aarch64 | 8 right of 8 | 10.01 s | may fail: the finding | - |
| mp0, 1+1, fix, aarch64 | 8 right of 8 | 10.01 s | never fails | yes |
| mp1, 1+1, main, aarch64 | 8 right of 8 | 10.11 s | may fail: the finding | no (soft): crashed>=1 |
| mp1, 1+1, fix, aarch64 | 8 right of 8 | 10.11 s | never fails | yes |
| sb0, 1+1, main, aarch64 | 1 right of 8; 7 crashed (exit 1 x7) | 3.00 s | may fail: the finding | - |
| sb0, 1+1, fix, aarch64 | 8 right of 8 | 10.00 s | never fails | yes |

Expectations (manifest.sh, finding): 34 of 36 rows match; 2 don't (0 on a hard expectation).

- Sources: src-main: ad125186b0d759956577a3525c307dd9509d529d; src-fix: 852739f235ae9c676c69b8e02e66406e3d963e93; src-c11: 852739f235ae9c676c69b8e02e66406e3d963e93. Compiler: cc (Ubuntu 13.3.0-6ubuntu2~24.04.1) 13.3.0, -O2.
- base: 1 writer + 1 reader, 3 runs of 3 s per row (the two failing controls: 1 run).
- threads: 2 runs of 3 s per row.
- long: 5 runs of 10 s per row.
- Per-row detections (poison, changed, waf), reader iterations and frees: detections.tsv (row names with _ for punctuation).
- The C11 probe's rows are missing: its commit couldn't be fetched or built.

Builds:

Peak memory per run (MB, from /usr/bin/time -v): largest 75; each run's in runs.tsv.

