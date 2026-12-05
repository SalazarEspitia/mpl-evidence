# TEMPORARY branch tmp-combo-g1b: open fork PRs tested together (not for merging)

The combination **combo-g1b**: fork branch `combo-g1b`, commit `0867004d277e1aa04ae867d1774199b5cff1cebc` (tree `a04abcc30`), made on
2026-12-05 by `repro/combo-merge.py` in the owner's working repository: upstream main `ad125186b`, then each PR's
head merged in a fixed order. Correctness only (no timing): which bugs go away together, which don't, and whether
new or different failures show up.

**Fork PRs merged (11):**

| fork PR | branch |
|---|---|
| 38 | `fix-make-entangled-worklist` |
| 43 | `lgc-cas-writeback` |
| 45 | `fix-lgc-drop-pin-any` |
| 46 | `fix-wb-traverse-null` |
| 50 | `fix-entangled-unpin-depth` |
| 52 | `fix-src-acq-window` |
| 54 | `fix-hdr-atomics` |
| 55 | `fix-walk-list-depth` |
| 56 | `fix-root-entry-rfixed` |
| 57 | `fix-cas-forwarded` (contains 43 and 52) |
| 59 | `fix-rb-fastpath-release` (contains 58) |

**Conflicts resolved by hand** (the same way on every combination branch):

- 54 after 57, `hierarchical-heap-collection.c` (`markAndAdd`'s two write-backs): PR 57's CAS write-back stays; a full barrier, it also gives PR 54's release
- 50 after 54, `decheck.c` (`manage_entangled`): PR 50's two caps, then PR 54's relaxed header load
- 38 last, `decheck.c` (`make_entangled`): PR 38's worklist replaces the recursion; what PRs 54, 55 and 56 changed in the recursive version is ported onto it, each only if that PR is in the combination

**Builds redefined as the combination** (`common/refs.sh`, the last definition counts), each a finding's fix build
whose fork PRs are all in it: `mes`, `lcw`, `pin`, `cap`, `w286`, `p52`, `hdr`, `hdr52`, `w55`, `r56`, `f57`, `rbf`, `p52rbf`. Their rows run on the combination against
expectations written for the PR alone, so a mismatch is a difference the combination makes. `common/lib.sh` adds a
note naming the combination to every folder's table.

**Folders to run** (Linux x86-64 and aarch64 only): cas-forwarded header-atomics lgc-pin-any lost-store make-entangled-stack rb-fastpath root-entry-rfixed src-acq walk-list-depth write-barrier-depth-fix write-barrier-null combo-suite.
