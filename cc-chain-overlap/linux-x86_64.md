### Two overlapping concurrent collections of one chain free reachable objects: default options against max-cc-chain-length 1

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2027-01-01 06:21 UTC, 83 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| the issue's program, default | 13 right of 20; 7 wrong | 0.64 s | wrong or crashed in some runs (it depends on timing) | yes |
| the issue's program, chain length 1 | 20 right of 20 | 0.64 s | right | yes |
| the control, default | 10 right of 10 | 0.61 s | right | yes |
| the filter's other case, default | 0 right of 10; 3 crashed (SIGSEGV in tryMarkAndAddToWorkList x3); 7 wrong | - | wrong or crashed in most runs | yes |
| the filter's other case, chain length 1 | 10 right of 10 | 1.01 s | right | yes |

Expectations (manifest.sh, finding): 5 of 5 rows match.

- One build, upstream main 45d66a4e0; procs 4. "chain length 1" is the runtime option `max-cc-chain-length 1` (the default is 3). The other case runs 3 rounds per run and is right only when all are.

Builds:
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 704; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (3)</summary>

```
the filter's other case, default run 1: SIGSEGV, fault address 0x55ab50726bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 8: SIGSEGV, fault address 0x556109af2bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
the filter's other case, default run 10: SIGSEGV, fault address 0x55ceec06fbb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
```
</details>

