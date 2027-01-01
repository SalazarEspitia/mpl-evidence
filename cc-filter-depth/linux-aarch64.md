### A concurrent collection frees reachable objects after a join: main against fork PR 85

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2027-01-01 06:22 UTC, 86 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| one collection, procs 2: main | 0 right of 20; 11 crashed (SIGSEGV in tryMarkAndAddToWorkList x11); 9 wrong | - | wrong or crashed in nearly every run | yes |
| one collection, procs 2: 85 | 20 right of 20 | 0.21 s | right | yes |
| one collection, procs 4: main | 0 right of 20; 20 wrong | - | wrong or crashed in nearly every run | yes |
| one collection, procs 4: 85 | 20 right of 20 | 0.21 s | right | yes |
| control, procs 4: main | 10 right of 10 | 0.37 s | right | yes |
| control, procs 4: 85 | 10 right of 10 | 0.37 s | right | yes |

Expectations (manifest.sh, finding): 6 of 6 rows match.

- Builds: main = upstream 45d66a4e0; 85 = the same with fix-cc-filter-depth 2b94ac9de (fork PR 85) merged in. The programs' source is in this folder.

Builds:
- `ccfd-45d6`: `upstream main 45d66a4e0 + fix-cc-filter-depth 2b94ac9de (fork PR 85)` (up:45d66a4e02212a4f142479490f28f71154cbd059 + fork:2b94ac9dedd3d99e745643c108b244dd2aca0d5f), tree 9fa3c72a2, built by common/build.sh (fresh)
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 547; each run's in runs.tsv.

<details><summary>Crashes with a backtrace (11)</summary>

```
one collection, procs 2: main run 2: SIGSEGV, fault address 0xab6a583a7610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 4: SIGSEGV, fault address 0xab1f2e7bf610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 5: SIGSEGV, fault address 0xaaad0c5f5610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 6: SIGSEGV, fault address 0xaaee66c47610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 7: SIGSEGV, fault address 0xaaf0e38c3610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 10: SIGSEGV, fault address 0xaabc4f5bd610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 11: SIGSEGV, fault address 0xaba859ef5610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 13: SIGSEGV, fault address 0xab9a5ce8d610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 14: SIGSEGV, fault address 0xaadf0aa35610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 17: SIGSEGV, fault address 0xaab310455610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
one collection, procs 2: main run 20: SIGSEGV, fault address 0xab8b39895610, frames: tryMarkAndAddToWorkList < markLoop < CC_collectWithRoots < CC_collectAtRoot
```
</details>

