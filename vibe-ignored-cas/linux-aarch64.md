### vibe-arm64 leaves out a compare-and-swap whose result is unused: main against fork PR 86

Platform: `linux-aarch64` (Linux 7.0.0-1020-azure aarch64, 4 cores), 2026-12-29 04:38 UTC, 106 s.

| Run | Result | Median time of the right runs | Expected | Matches expected |
|---|---|---|---|---|
| example, vibe-arm64: main | 0 right of 2; 2 wrong | - | wrong (prints 0 0) | yes |
| every type, vibe-arm64, release, procs 1: main | 0 right of 2; 2 wrong | - | wrong in every run | yes |
| every type, vibe-arm64, debug runtime, procs 1: main | 0 right of 2; 2 wrong | - | wrong in every run | yes |
| every type, vibe-arm64, release, procs 4: main | 0 right of 2; 2 wrong | - | wrong in every run | yes |
| every type, vibe-arm64, debug runtime, procs 4: main | 0 right of 2; 2 wrong | - | wrong in every run | yes |
| example, vibe-arm64: 86 | 2 right of 2 | 0.00 s | right (prints 1 1) | yes |
| every type, vibe-arm64, release, procs 1: 86 | 2 right of 2 | 0.10 s | right | yes |
| every type, vibe-arm64, debug runtime, procs 1: 86 | 2 right of 2 | 3.14 s | right | yes |
| every type, vibe-arm64, release, procs 4: 86 | 2 right of 2 | 0.05 s | right | yes |
| every type, vibe-arm64, debug runtime, procs 4: 86 | 2 right of 2 | 0.81 s | right | yes |
| example, c: main | 2 right of 2 | 0.00 s | right (prints 1 1) | yes |
| every type, c, release, procs 1: main | 2 right of 2 | 0.10 s | right | yes |
| every type, c, debug runtime, procs 1: main | 2 right of 2 | 3.24 s | right | yes |
| every type, c, release, procs 4: main | 2 right of 2 | 0.05 s | right | yes |
| every type, c, debug runtime, procs 4: main | 2 right of 2 | 0.80 s | right | yes |
| example, c: 86 | 2 right of 2 | 0.00 s | right (prints 1 1) | yes |
| every type, c, release, procs 1: 86 | 2 right of 2 | 0.10 s | right | yes |
| every type, c, debug runtime, procs 1: 86 | 2 right of 2 | 3.28 s | right | yes |
| every type, c, release, procs 4: 86 | 2 right of 2 | 0.05 s | right | yes |
| every type, c, debug runtime, procs 4: 86 | 2 right of 2 | 0.79 s | right | yes |

Expectations (manifest.sh, finding): 20 of 20 rows match.

- Builds: main = upstream 45d66a4e0; 86 = fix-vibe-arm64-ignored-cas 198904085 (fork PR 86, one commit on it). vibe-arm64 is chosen with -codegen vibe-arm64; the default code generator is C.

Builds:
- `up-45d6`: `upstream main 45d66a4e0 (PR 296's merge)` (up:45d66a4e02212a4f142479490f28f71154cbd059), tree 9daa86063, built by common/build.sh (fresh)
- `vcas-1989`: `fix-vibe-arm64-ignored-cas 198904085 (fork PR 86, one commit on main 45d66a4e0)` (fork:198904085fc069bb0337cf26d614e30c16827579), tree 4a9a562ea, built by common/build.sh (fresh)

Peak memory per run (MB, from /usr/bin/time -v): largest 21; each run's in runs.tsv.

