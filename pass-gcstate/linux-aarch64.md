### The GC_state passed, not looked up (upstream PRs 263-266, issue 256): before and after the merges, and main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-29 04:58 UTC, 991 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| parallel lock, before, opt, procs 1 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, before, opt, procs 4 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, before, dbg, procs 1 | 2 right of 2 | 0.27 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, before, dbg, procs 4 | 2 right of 2 | 0.10 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, before, nodetect, procs 1 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, before, nodetect, procs 4 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, after, opt, procs 1 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, after, opt, procs 4 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, after, dbg, procs 1 | 2 right of 2 | 0.27 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, after, dbg, procs 4 | 2 right of 2 | 0.11 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, after, nodetect, procs 1 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, after, nodetect, procs 4 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, opt, procs 1 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, opt, procs 4 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, dbg, procs 1 | 2 right of 2 | 0.27 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, dbg, procs 4 | 2 right of 2 | 0.11 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, nodetect, procs 1 | 2 right of 2 | 0.01 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| parallel lock, main, nodetect, procs 4 | 2 right of 2 | 0.02 s | right (macOS, on ddb5b5c08 and with the four merged: 3 of 3 at procs 1, 4 and 20) | yes |
| examples, before | 51 right of 52; 1 crashed (dbg procs 4 nqueens: hung) | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | no (soft): right=all |
| examples, after | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, main | 52 right of 52 | 0.01 s | 13 of 13 pass in each flavour (release, debug) and processor count (1, 4): 52 runs | yes |
| examples, before against after, run by run | differ, run by run | - | identical | no: text~^identical |

Expectations (manifest.sh, guard): 20 of 22 rows match; 2 don't (1 on a hard expectation): **the guard fails**.

- lock: `test_parallel_lock` compiled three ways (opt: `-default-type int64`; dbg: plus `-debug true -debug-runtime true`; nodetect: plus `-detect-entanglement false`), 2 runs per row. Right: exit 0 and `PASS: nprocs=P counter=64000`.
- examples: MPL's 13 examples with upstream's examples workflow's commands and outputs (common/examples.sh), flavours rel dbg, procs 1 4.

Builds:
- `main`: `upstream main 5677a3830` (up:5677a3830ffc7fd3ce7cf99750b6a89940fee150), tree dcc9ff2ce, built by common/build.sh (fresh)
- `up-73b5`: `upstream main 73b576a61 (PR 264's merge, the last of 263-266)` (up:73b576a619fb7ac725c56622e3b0cb3012a168d2), tree 1040ce6d6, built by common/build.sh (fresh)
- `up-bd82`: `upstream main bd820dc40 (before PRs 263-266)` (up:bd820dc405babd8949b911c43472ab4446ea90ab), tree 81b9bc4d7, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 11; each run's in runs.tsv.

