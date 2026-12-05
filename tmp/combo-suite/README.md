# TEMPORARY branch tmp-combo-acq: open fork PRs tested together (not for merging)

The combination **combo-acq**: fork branch `combo-acq`, commit `47e00d9a9e47d309ee31380b01408535091d1d19` (tree `a332ad9d5`), made on
2026-12-05 by `repro/combo-merge.py` in the owner's working repository: upstream main `ad125186b`, then each PR's
head merged in a fixed order. Correctness only (no timing): which bugs go away together, which don't, and whether
new or different failures show up.

**Fork PRs merged (5):**

| fork PR | branch |
|---|---|
| 51 | `fix-ebr-ordering` |
| 52 | `fix-src-acq-window` |
| 54 | `fix-hdr-atomics` |
| 57 | `fix-cas-forwarded` (contains 43 and 52) |
| 59 | `fix-rb-fastpath-release` (contains 58) |

**Conflicts resolved by hand** (the same way on every combination branch):

- 54 after 57, `hierarchical-heap-collection.c` (`markAndAdd`'s two write-backs): PR 57's CAS write-back stays; a full barrier, it also gives PR 54's release

**Builds redefined as the combination** (`common/refs.sh`, the last definition counts), each a finding's fix build
whose fork PRs are all in it: `lcw`, `p52`, `hdr`, `hdr52`, `f57`, `rbf`, `p52rbf`. Their rows run on the combination against
expectations written for the PR alone, so a mismatch is a difference the combination makes. `common/lib.sh` adds a
note naming the combination to every folder's table.

**Folders to run** (Linux x86-64 and aarch64 only): cas-forwarded header-atomics lost-store rb-fastpath src-acq combo-suite.
