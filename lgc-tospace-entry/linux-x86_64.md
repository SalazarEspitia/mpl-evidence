### A local collection drops a pinned object's remembered entry: main against fork PR 83

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2026-12-29 06:43 UTC, 1105 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| stress, early, release: main | 147 right of 150; 1 crashed (SIGSEGV in forwardHHObjptr); 2 wrong | 1.74 s | rarely wrong (a kept cell holds a newer allocation); a run here may show none | yes |
| stress, early, release: 83 | 150 right of 150 | 1.76 s | never wrong; a rare crash (issue 287) | yes |
| stress, early, release: 83 + 52 | 50 right of 50 | 1.80 s | right | yes |
| stress, early, release: 83, first version | 50 right of 50 | 1.75 s | never wrong; a rare crash (issue 287) | yes |
| stress, early, release: 82 | 49 right of 50; 1 wrong | 1.75 s | rarely wrong or crashed, as main | yes |
| stress, early, release: 82 + 83 | 50 right of 50 | 1.74 s | never wrong; a rare crash (issue 287) | yes |
| stress, early, debug runtime: main | 2 right of 2 | 22.83 s | right in these few runs, no assertion | yes |
| stress, early, debug runtime: 83 | 2 right of 2 | 24.02 s | right, no assertion | yes |

Expectations (manifest.sh, finding): 8 of 8 rows match.

- Builds: main = upstream 45d66a4e0; 83 = fix-lgc-tospace-entry c259c8eb9 (fork PR 83, one commit on that main); 82 = that main with fix-cc-chain-suspect 83fbbe534 (fork PR 82) merged in; 82 + 83 = the two merged; 83 + 52 = fork PR 83 with fix-src-acq-window 16033e420 (fork PR 52) merged in; 83, first version = that main with e56dced85 merged in. A run is right when the program's summary line says wrong 0. Release runs: 10 rounds; debug runs: 3 rounds, heartbeat-us 5000.

Builds:
- `s82-45d6`: `upstream main 45d66a4e0 + fix-cc-chain-suspect 83fbbe534 (fork PR 82)` (up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d), tree 5410c1214, built by common/build.sh (fresh)
- `s82t83-45d6`: `fix-lgc-tospace-entry + fix-cc-chain-suspect (fork PRs 83 and 82, on main 45d66a4e0)` (fork:c259c8eb999975cc63914a699e87de2c24351cb8 + fork:83fbbe534f5019a2fbf7f9197feef79c7eaf958d), tree f5d36008b, built by common/build.sh (fresh)
- `t83-c259`: `fix-lgc-tospace-entry c259c8eb9 (fork PR 83, one commit on main 45d66a4e0)` (fork:c259c8eb999975cc63914a699e87de2c24351cb8), tree bf58f72af, built by common/build.sh (fresh)
- `t83p52-45d6`: `fix-lgc-tospace-entry + fix-src-acq-window (fork PRs 83 and 52, on main 45d66a4e0)` (fork:c259c8eb999975cc63914a699e87de2c24351cb8 + fork:16033e4205be0d3e269068fa00f3031da5c55451), tree 3756db015, built by common/build.sh (fresh)
- `t83v1-45d6`: `upstream main 45d66a4e0 + fork PR 83's first version e56dced85` (up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:e56dced85e8d37065569eae71733de101f4a9327), tree b7a77e2f0, built by common/build.sh (fresh)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 464; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (1)</summary>

```
stress, early, release: main run 128: SIGSEGV, fault address (nil), frames: forwardHHObjptr < HM_HHC_collectLocal < HM_ensureHierarchicalHeapAssurances < GC_collect
```
</details>

