### A concurrent collection frees reachable objects after a join: main against fork PR 85

Platform: `darwin-arm64` (Darwin 25.6.0 arm64, 3 cores), 2027-01-01 06:26 UTC, 80 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| one collection, procs 2: main | 0 right of 20; 14 crashed (SIGBUS in tryMarkAndAddToWorkList x5, SIGABRT, SIGSEGV in tryMarkAndAddToWorkList x8); 6 wrong | - | wrong or crashed in nearly every run | yes |
| one collection, procs 2: 85 | 20 right of 20 | 0.21 s | right | yes |
| one collection, procs 4: main | 0 right of 20; 1 crashed (SIGBUS in tryMarkAndAddToWorkList); 19 wrong | - | wrong or crashed in nearly every run | yes |
| one collection, procs 4: 85 | 20 right of 20 | 0.30 s | right | yes |
| control, procs 4: main | 10 right of 10 | 0.50 s | right | yes |
| control, procs 4: 85 | 10 right of 10 | 0.51 s | right | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- Builds: main = upstream 45d66a4e0; 85 = the same with fix-cc-filter-depth 2b94ac9de (fork PR 85) merged in. The programs' source is in this folder.

Builds:
- `ccfd-45d6`: `upstream main 45d66a4e0 + fix-cc-filter-depth 2b94ac9de (fork PR 85)` (up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:2b94ac9dedd3d99e745643c108b244dd2aca0d5f), tree 9fa3c72a2, built by common/build.sh (reused)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (reused)

Peak memory per run (MB, from /usr/bin/time -l): largest 508; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (14)</summary>

```
one collection, procs 2: main run 2: SIGBUS, fault address 0x1031b4042, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 5: SIGBUS, fault address 0x104a881d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 7: SIGSEGV, fault address 0x1031d01d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 8: SIGBUS, fault address 0x102a027aa, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 9: SIGBUS, fault address 0x1008e41d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 11: SIGSEGV, fault address 0x102580206, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 12: SIGSEGV, fault address 0x1045401d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 13: SIGSEGV, fault address 0x1049781d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 14: SIGBUS, fault address 0x100c481d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 15: SIGSEGV, fault address 0x104cec1d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 16: SIGSEGV, fault address 0x1027481d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 17: SIGSEGV, fault address 0x100ad01d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 20: SIGSEGV, fault address 0x1008781d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 4: main run 20: SIGBUS, fault address 0x104d241d6, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
```
</details>

