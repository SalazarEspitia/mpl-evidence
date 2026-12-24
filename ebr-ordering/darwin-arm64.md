### EBR memory ordering: ebr.c under stress on hardware, upstream main against fork PR 51

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2026-12-24 03:19 UTC, 1183 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| mp0, 1+1, main, arm64 | 3 right of 3 | 3.09 s | may fail: the finding | - |
| mp0, 1+1, fix, arm64 | 3 right of 3 | 3.10 s | never fails | yes |
| mp0, 1+1, ctl-sc, arm64 | 3 right of 3 | 3.08 s | never fails | yes |
| mp0, 1+1, ctl-twobags, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp0, 1+1, ctl-skipcheck, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp1, 1+1, main, arm64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| mp1, 1+1, fix, arm64 | 3 right of 3 | 3.25 s | never fails | yes |
| mp1, 1+1, ctl-sc, arm64 | 3 right of 3 | 3.21 s | never fails | yes |
| mp1, 1+1, ctl-twobags, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp1, 1+1, ctl-skipcheck, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3, 1+1, main, arm64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| mp3, 1+1, fix, arm64 | 3 right of 3 | 3.17 s | never fails | yes |
| mp3, 1+1, ctl-sc, arm64 | 3 right of 3 | 3.19 s | never fails | yes |
| mp3, 1+1, ctl-twobags, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp3, 1+1, ctl-skipcheck, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3-nolag, 1+1, main, arm64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| mp3-nolag, 1+1, fix, arm64 | 3 right of 3 | 3.32 s | never fails | yes |
| mp3-nolag, 1+1, ctl-sc, arm64 | 3 right of 3 | 3.23 s | never fails | yes |
| mp3-nolag, 1+1, ctl-twobags, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp3-nolag, 1+1, ctl-skipcheck, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb0, 1+1, main, arm64 | 1 right of 3; 2 crashed (exit 1 x2) | 3.12 s | may fail: the finding | - |
| sb0, 1+1, fix, arm64 | 3 right of 3 | 3.10 s | never fails | yes |
| sb0, 1+1, ctl-sc, arm64 | 3 right of 3 | 3.06 s | never fails | yes |
| sb0, 1+1, ctl-twobags, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb0, 1+1, ctl-skipcheck, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb1, 1+1, main, arm64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| sb1, 1+1, fix, arm64 | 3 right of 3 | 3.15 s | never fails | yes |
| sb1, 1+1, ctl-sc, arm64 | 3 right of 3 | 3.14 s | never fails | yes |
| sb1, 1+1, ctl-twobags, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb1, 1+1, ctl-skipcheck, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb3, 1+1, main, arm64 | 0 right of 3; 3 crashed (exit 1 x3) | - | may fail: the finding | yes |
| sb3, 1+1, fix, arm64 | 3 right of 3 | 3.23 s | never fails | yes |
| sb3, 1+1, ctl-sc, arm64 | 3 right of 3 | 3.28 s | never fails | yes |
| sb3, 1+1, ctl-twobags, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb3, 1+1, ctl-skipcheck, arm64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp0, 1+1, main, x86_64 | 3 right of 3 | 3.24 s | may fail: the finding | yes |
| mp0, 1+1, fix, x86_64 | 3 right of 3 | 3.16 s | never fails | yes |
| mp0, 1+1, ctl-sc, x86_64 | 3 right of 3 | 3.12 s | never fails | yes |
| mp0, 1+1, ctl-twobags, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp0, 1+1, ctl-skipcheck, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp1, 1+1, main, x86_64 | 3 right of 3 | 3.38 s | may fail: the finding | yes |
| mp1, 1+1, fix, x86_64 | 3 right of 3 | 3.44 s | never fails | yes |
| mp1, 1+1, ctl-sc, x86_64 | 3 right of 3 | 3.35 s | never fails | yes |
| mp1, 1+1, ctl-twobags, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp1, 1+1, ctl-skipcheck, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3, 1+1, main, x86_64 | 3 right of 3 | 3.41 s | may fail: the finding | yes |
| mp3, 1+1, fix, x86_64 | 3 right of 3 | 3.36 s | never fails | yes |
| mp3, 1+1, ctl-sc, x86_64 | 3 right of 3 | 3.34 s | never fails | yes |
| mp3, 1+1, ctl-twobags, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp3, 1+1, ctl-skipcheck, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp3-nolag, 1+1, main, x86_64 | 3 right of 3 | 3.35 s | may fail: the finding | yes |
| mp3-nolag, 1+1, fix, x86_64 | 3 right of 3 | 3.27 s | never fails | yes |
| mp3-nolag, 1+1, ctl-sc, x86_64 | 3 right of 3 | 3.29 s | never fails | yes |
| mp3-nolag, 1+1, ctl-twobags, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| mp3-nolag, 1+1, ctl-skipcheck, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb0, 1+1, main, x86_64 | 1 right of 3; 2 crashed (exit 1 x2) | 3.12 s | may fail: the finding | - |
| sb0, 1+1, fix, x86_64 | 3 right of 3 | 3.14 s | never fails | yes |
| sb0, 1+1, ctl-sc, x86_64 | 3 right of 3 | 3.14 s | never fails | yes |
| sb0, 1+1, ctl-twobags, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb0, 1+1, ctl-skipcheck, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb1, 1+1, main, x86_64 | 1 right of 3; 2 crashed (exit 1 x2) | 3.40 s | may fail: the finding | yes |
| sb1, 1+1, fix, x86_64 | 3 right of 3 | 3.33 s | never fails | yes |
| sb1, 1+1, ctl-sc, x86_64 | 3 right of 3 | 3.45 s | never fails | yes |
| sb1, 1+1, ctl-twobags, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb1, 1+1, ctl-skipcheck, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| sb3, 1+1, main, x86_64 | 1 right of 3; 2 crashed (exit 1 x2) | 3.32 s | may fail: the finding | yes |
| sb3, 1+1, fix, x86_64 | 3 right of 3 | 3.33 s | never fails | yes |
| sb3, 1+1, ctl-sc, x86_64 | 3 right of 3 | 3.40 s | never fails | yes |
| sb3, 1+1, ctl-twobags, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails (a free one epoch early) | yes |
| sb3, 1+1, ctl-skipcheck, x86_64 | 0 right of 1; 1 crashed (exit 1) | - | fails in every run (no protection) | yes |
| mp0 10s, 1+1, main, arm64 | 5 right of 5 | 10.15 s | may fail: the finding | - |
| mp0 10s, 1+1, fix, arm64 | 5 right of 5 | 10.08 s | never fails | yes |
| mp1 10s, 1+1, main, arm64 | 0 right of 5; 5 crashed (exit 1 x5) | - | may fail: the finding | yes |
| mp1 10s, 1+1, fix, arm64 | 5 right of 5 | 10.13 s | never fails | yes |
| sb0 10s, 1+1, main, arm64 | 2 right of 5; 3 crashed (exit 1 x3) | 10.12 s | may fail: the finding | - |
| sb0 10s, 1+1, fix, arm64 | 5 right of 5 | 10.10 s | never fails | yes |
| mp0 10s, 1+1, main, x86_64 | 5 right of 5 | 10.17 s | may fail: the finding | yes |
| mp0 10s, 1+1, fix, x86_64 | 5 right of 5 | 10.14 s | never fails | yes |
| mp1 10s, 1+1, main, x86_64 | 5 right of 5 | 10.33 s | may fail: the finding | yes |
| mp1 10s, 1+1, fix, x86_64 | 5 right of 5 | 10.31 s | never fails | yes |
| sb0 10s, 1+1, main, x86_64 | 0 right of 5; 5 crashed (exit 1 x5) | - | may fail: the finding | - |
| sb0 10s, 1+1, fix, x86_64 | 5 right of 5 | 10.15 s | never fails | yes |

Expectations (manifest.sh, finding): 76 of 76 rows match.

- Sources: src-main: ad125186b0d759956577a3525c307dd9509d529d; src-fix: 953e54630902f5d80f243b54796aa5d2f0799101 (fork PR 51's head, the same tree as 852739f23). Controls: main's ebr.c with one change each (build.sh). Compiler: Apple clang version 21.0.0 (clang-2100.1.1.101), -O2.
- base: 1 writer + 1 reader, 3 runs of 3 s per row (the two failing controls: 1 run).
- threads: 2 runs of 3 s per row; left out (more threads than the 3 cores): 1+3 2+6 1+14.
- long: 5 runs of 10 s per row (rows "CONFIG 10s": mp0 mp1 sb0, as in base, run longer).
- Runs that detected a use after free, per build and architecture: main, arm64 25 of 36; fix, arm64 0 of 36; ctl-sc, arm64 0 of 21; ctl-twobags, arm64 7 of 7; ctl-skipcheck, arm64 7 of 7; main, x86_64 11 of 36; fix, x86_64 0 of 36; ctl-sc, x86_64 0 of 21; ctl-twobags, x86_64 7 of 7; ctl-skipcheck, x86_64 7 of 7.
- Per-row detections (poison, changed, waf), reader iterations and frees: detections.tsv (row names with _ for punctuation).

Builds:

Peak memory per run (MB, from /usr/bin/time -l): largest 75; each run's in runs.tsv.

