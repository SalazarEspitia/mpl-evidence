### Two overlapping concurrent collections of one chain free reachable objects: default options against max-cc-chain-length 1

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2027-01-01 06:25 UTC, 88 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| the issue's program, default | 16 right of 20; 4 wrong | 0.47 s | wrong or crashed in some runs (it depends on timing) | yes |
| the issue's program, chain length 1 | 20 right of 20 | 0.49 s | right | yes |
| the control, default | 10 right of 10 | 0.54 s | right | yes |
| the filter's other case, default | 0 right of 10; 9 crashed (SIGSEGV in tryMarkAndAddToWorkList x5, SIGBUS in tryMarkAndAddToWorkList x3, exit 1); 1 wrong | - | wrong or crashed in most runs | yes |
| the filter's other case, chain length 1 | 10 right of 10 | 1.71 s | right | yes |

Expectations (manifest.sh, finding): 5 of 5 rows match.

- One build, upstream main 45d66a4e0; procs 3. "chain length 1" is the runtime option `max-cc-chain-length 1` (the default is 3). The other case runs 3 rounds per run and is right only when all are.

Builds:
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 845; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (8)</summary>

```
the filter's other case, default run 1: SIGSEGV, fault address 0x1045332b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 2: SIGSEGV, fault address 0x1048872b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 3: SIGSEGV, fault address 0x1025072b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 4: SIGBUS, fault address 0x104ddf2b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 5: SIGBUS, fault address 0x1009cf2b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 7: SIGSEGV, fault address 0x1027bf2b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 9: SIGSEGV, fault address 0x1044ab2b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 10: SIGBUS, fault address 0x104a5b2b6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
```
</details>

