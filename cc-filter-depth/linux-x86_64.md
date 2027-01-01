### A concurrent collection frees reachable objects after a join: main against fork PR 85

Platform: `linux-x86_64` (Linux 7.0.0-1024-azure x86_64, 4 cores), 2027-01-01 06:21 UTC, 91 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| one collection, procs 2: main | 0 right of 20; 10 crashed (SIGSEGV in tryMarkAndAddToWorkList x10); 10 wrong | - | wrong or crashed in nearly every run | yes |
| one collection, procs 2: 85 | 20 right of 20 | 0.23 s | right | yes |
| one collection, procs 4: main | 0 right of 20; 20 wrong | - | wrong or crashed in nearly every run | yes |
| one collection, procs 4: 85 | 20 right of 20 | 0.28 s | right | yes |
| control, procs 4: main | 10 right of 10 | 0.51 s | right | yes |
| control, procs 4: 85 | 10 right of 10 | 0.52 s | right | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- Builds: main = upstream 45d66a4e0; 85 = the same with fix-cc-filter-depth 2b94ac9de (fork PR 85) merged in. The programs' source is in this folder.

Builds:
- `ccfd-45d6`: `upstream main 45d66a4e0 + fix-cc-filter-depth 2b94ac9de (fork PR 85)` (up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:2b94ac9dedd3d99e745643c108b244dd2aca0d5f), tree 9fa3c72a2, built by common/build.sh (fresh)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 539; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (10)</summary>

```
one collection, procs 2: main run 3: SIGSEGV, fault address 0x563281776bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 5: SIGSEGV, fault address 0x557bbb300bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 6: SIGSEGV, fault address 0x55cad61e3bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 9: SIGSEGV, fault address 0x55d9fe704bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 11: SIGSEGV, fault address 0x555c69df7bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 14: SIGSEGV, fault address 0x55b7406a0bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 15: SIGSEGV, fault address 0x55d12d56fbb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 17: SIGSEGV, fault address 0x55876e4d6bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 18: SIGSEGV, fault address 0x5581e7e81bb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 19: SIGSEGV, fault address 0x56000745dbb0, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
```
</details>

