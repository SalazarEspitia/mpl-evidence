### Read barrier fast path: the acquire field load against upstream main

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-05 01:53 UTC, 27 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| vibe: main, vibe-arm64, ldar instructions in rbmp's assembly | 0 | - | 0 | - |
| vibe: acq2, vibe-arm64, ldar instructions in rbmp's assembly | 159 | - | aarch64: one per fast path; x86-64: 0 (a plain mov) | - |
| vibe: main, vibe-arm64, rbrepro wit 200 5000, procs 2 | 5 right of 5 | 1.02 s | x86-64: as the C build if the load order is the same (unknown); aarch64: rare | - |
| vibe: main, skips per run | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |
| vibe: acq2, vibe-arm64, rbrepro wit 200 5000, procs 2 | 5 right of 5 | 1.05 s | no skip | yes |
| vibe: acq2, skips per run | 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed); 0 of 1000000 (0 confirmed) | - | - | - |

Expectations (manifest.sh, finding): 1 of 1 rows match.

- Builds: main = upstream ad125186b; acq = fix-rb-fastpath-acquire faf05bc08 (on ad125186b): the fast path's field load is an acquire load (CPointer_loadObjptrAcquire); acq2 = its second commit d0eca883a (the native code generators).

Builds:
- `acq2`: `fix-rb-fastpath-acquire d0eca883a (+ the native code generators)` (fork:d0eca883a3efec2153dbf571425d8798f34edc7b), tree cfce7e4fc, built by common/build.sh (fresh)
- `ad12`: `upstream main ad125186b (PR 280's merge)` (up:ad125186b0d759956577a3525c307dd9509d529d), tree 967196310, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 8; each run's in runs.tsv.

